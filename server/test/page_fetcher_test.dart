import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:conference_contract/conference_contract.dart';
import 'package:conference_server/conference_server.dart';
import 'package:test/test.dart';

final _public = InternetAddress('93.184.216.34');

void main() {
  late HttpServer web;
  late Map<String, FutureOr<void> Function(HttpResponse)> pages;
  late List<InternetAddress> connectedTo;

  /// Names resolve to [hosts] and every connection lands on the local [web].
  PageFetcher fetcher({
    Map<String, List<InternetAddress>>? hosts,
    Duration timeout = const Duration(seconds: 5),
    int maxBytes = 1 << 20,
    int maxPartLength = 40000,
  }) => PageFetcher(
    timeout: timeout,
    maxBytes: maxBytes,
    maxPartLength: maxPartLength,
    lookup: (host) async =>
        (hosts ??
            {
              'conf.example': [_public],
            })[host] ??
        await InternetAddress.lookup(host),
    connect: (address, port) {
      connectedTo.add(address);
      return Socket.connect(web.address, web.port);
    },
  );

  void html(HttpResponse response, String body) => response
    ..headers.contentType = ContentType.html
    ..write(body);

  void redirect(HttpResponse response, String location) => response
    ..statusCode = HttpStatus.found
    ..headers.set('location', location);

  setUp(() async {
    pages = {};
    connectedTo = [];
    web = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    web.listen((request) async {
      try {
        await pages[request.uri.path]?.call(request.response);
        await request.response.close();
      } on IOException {
        // The fetcher hangs up on purpose in some tests.
      }
    });
  });
  tearDown(() => web.close(force: true));

  Matcher failsWith(String text) => throwsA(
    isA<PageFetchException>().having(
      (e) => e.message,
      'message',
      contains(text),
    ),
  );

  group('text', () {
    test('keeps the structure of an agenda', () async {
      final source = File('test/fixtures/one_room_agenda.html');
      final fixture = source.existsSync()
          ? source
          : File('server/test/fixtures/one_room_agenda.html');
      pages['/2025'] = (r) => html(r, fixture.readAsStringSync());
      final page = await fetcher().fetch('http://conf.example/2025');

      expect(page.title, 'Dash Days 2025 | Agenda');
      expect(page.text, contains('"startDate": "2025-10-17"'));
      expect(
        page.text,
        contains(
          '## Agenda del Evento\n'
          'Día 1 (Octubre 17) (selected tab)\n'
          'Día 2 (Octubre 18) (other tab)\n'
          '08:30\n09:00\n### Bienvenida y networking\n30 min\n'
          '09:15\n09:45\n### Aplicaciones agénticas\nAlba Ruiz\n30 min\n'
          'Hora | Charla\n10:00 | Flame / Con Leo Sanz\n'
          '- Sala única\nEmpieza a las 8:30 (2025-10-17T08:30)',
        ),
      );
      expect(page.text, isNot(contains('secret')));
      expect(page.text, isNot(contains('cup')));
      expect(page.links, [
        (label: 'Edición 2026', url: 'http://conf.example/2026'),
        (label: 'Ver las charlas', url: 'https://video.example/list'),
        (label: 'Dash Days', url: 'http://conf.example/'),
      ]);
    });

    test('says when a page needs JavaScript', () async {
      pages['/'] = (r) => html(r, '<div id="app"></div><script>x()</script>');
      final page = await fetcher().fetch('http://conf.example/');
      expect(page.notes.single, contains('JavaScript'));
    });
  });

  group('scheduling platforms', () {
    test('reads a JSON export without its noise', () async {
      pages['/schedule.json'] = (r) => r
        ..headers.contentType = ContentType.json
        ..write(
          jsonEncode({
            'days': [
              {
                'talks': [
                  {
                    'title': 'Hello',
                    'start': '09:00',
                    'bio': 'long ' * 100,
                    'avatar': 'https://conf.example/a.png',
                    'subtitle': '',
                    'links': <Object>[],
                  },
                ],
              },
            ],
          }),
        );
      final page = await fetcher().fetch('http://conf.example/schedule.json');
      expect(page.text, contains('"title": "Hello",\n"start": "09:00"'));
      expect(page.text, contains('...'));
      expect(page.text, isNot(contains('avatar')));
      expect(page.text, isNot(contains('subtitle')));
      expect(page.text, isNot(contains('links')));
    });

    test('lists links to an agenda before the rest', () async {
      pages['/'] = (r) => html(
        r,
        '<a href="https://ads.example/">Sponsor</a><a href="/team">Team</a>'
        '<a href="https://platform.example/conf">Full schedule</a>',
      );
      final page = await fetcher().fetch('http://conf.example/');
      expect(
        [for (final link in page.links) link.label],
        ['Full schedule', 'Team', 'Sponsor'],
      );
    });

    test('warns when CSS separates times from sessions', () async {
      pages['/'] = (r) => html(
        r,
        '<time aria-label="1:00 PM" style="grid-row: 1">1:00</time>'
        '<div style="grid-row: 1">Talk</div>',
      );
      final page = await fetcher().fetch('http://conf.example/');
      expect(page.text, contains('1:00 (1:00 PM)'));
      expect(page.notes.first, contains('grid'));
    });
  });

  group('only public websites', () {
    for (final url in [
      'http://127.0.0.1/',
      'http://localhost/',
      'http://2130706433/',
      'http://10.1.2.3/',
      'http://172.16.0.1/',
      'http://192.168.1.1/',
      'http://198.18.0.1/',
      'http://198.19.255.255/',
      'http://100.64.0.1/',
      'http://169.254.169.254/latest/meta-data/',
      'http://0.0.0.0/',
      'http://[::1]/',
      'http://[fd00::1]/',
      'http://[fe80::1]/',
      'http://[2002:a00:1::1]/',
      'http://[::ffff:127.0.0.1]/',
      'http://[64:ff9b::a00:1]/',
    ]) {
      test('refuses $url', () async {
        await expectLater(
          fetcher().fetch(url),
          throwsA(isA<PageFetchException>()),
        );
        expect(connectedTo, isEmpty);
      });
    }

    test('refuses other schemes and credentials', () async {
      await expectLater(
        fetcher().fetch('file:///etc/passwd'),
        failsWith('http'),
      );
      await expectLater(fetcher().fetch('nonsense'), failsWith('http'));
      await expectLater(
        fetcher().fetch('http://user:pass@conf.example/'),
        failsWith('valid'),
      );
    });

    test('refuses a public name with a private address', () async {
      final hosts = {
        'evil.example': [InternetAddress('10.0.0.5')],
      };
      await expectLater(
        fetcher(hosts: hosts).fetch('http://evil.example/'),
        failsWith('public'),
      );
      expect(connectedTo, isEmpty);
    });

    test('connects only to the address it checked', () async {
      final hosts = {
        'mixed.example': [InternetAddress('127.0.0.1'), _public],
      };
      pages['/'] = (r) => html(r, 'hello');
      await fetcher(hosts: hosts).fetch('http://mixed.example/');
      expect(connectedTo, [_public]);
    });

    test('checks the address again on a redirect', () async {
      pages['/'] = (r) => redirect(r, 'http://169.254.169.254/latest');
      await expectLater(
        fetcher().fetch('http://conf.example/'),
        failsWith('public'),
      );
      expect(connectedTo, [_public]);
    });

    test('refuses a redirect to another scheme', () async {
      pages['/'] = (r) => redirect(r, 'file:///etc/passwd');
      await expectLater(
        fetcher().fetch('http://conf.example/'),
        failsWith('http'),
      );
    });
  });

  group('limits', () {
    test('follows a normal redirect', () async {
      pages['/'] = (r) => redirect(r, '/agenda');
      pages['/agenda'] = (r) => html(r, 'hello');
      final page = await fetcher().fetch('http://conf.example/');
      expect(page.url, 'http://conf.example/agenda');
    });

    for (final broken in ['http://[bad', 'http://conf.example:99999/']) {
      test('survives a redirect to $broken', () async {
        pages['/'] = (r) => redirect(r, broken);
        await expectLater(
          fetcher().fetch('http://conf.example/'),
          throwsA(isA<PageFetchException>()),
        );
      });
    }

    test('stops a redirect loop', () async {
      pages['/'] = (r) => redirect(r, '/');
      await expectLater(
        fetcher().fetch('http://conf.example/'),
        failsWith('too many'),
      );
    });

    test('says when a page is too big to download whole', () async {
      pages['/'] = (r) => html(r, '<p>${'word ' * 5000}</p>');
      final page = await fetcher(maxBytes: 1000).fetch('http://conf.example/');
      expect(page.text.length, lessThan(1000));
      expect(page.notes.first, contains('end was lost'));
    });

    test('reads a long agenda in parts, without splitting a row', () async {
      final rows = [
        for (var i = 0; i < 300; i++) '<tr><td>09:00</td><td>Talk $i</td></tr>',
      ];
      pages['/'] = (r) =>
          html(r, '<a href="/x">x</a><table>${rows.join()}</table>');
      final reader = fetcher(maxPartLength: 1500);
      final first = await reader.fetch('http://conf.example/');
      expect(first.toJson()['part'], '1 of ${first.parts}');
      final rest = [
        for (var part = 2; part <= first.parts; part++)
          await reader.fetch('http://conf.example/', part: part),
      ];
      expect(
        [first, ...rest].map((p) => p.text).join('\n').split('\n').skip(1),
        [for (var i = 0; i < 300; i++) '09:00 | Talk $i'],
      );
      expect(first.links, hasLength(1));
      expect(rest.last.links, isEmpty);
      await expectLater(
        reader.fetch('http://conf.example/', part: first.parts + 1),
        failsWith('parts'),
      );
    });

    test('gives up on a slow page', () async {
      final never = Completer<void>();
      pages['/'] = (_) => never.future;
      await expectLater(
        fetcher(timeout: const Duration(milliseconds: 200))
            .fetch('http://conf.example/'),
        failsWith('seconds'),
      );
      never.complete();
    });

    test('refuses a page that overflows the stack', () async {
      pages['/'] = (r) => html(r, '<div>' * 5000);
      await expectLater(
        fetcher().fetch('http://conf.example/'),
        failsWith('too complex'),
      );
    });

    test('stops reading a page that never ends, without blocking', () async {
      pages['/'] = (r) => html(r, '<div>' * 60000);
      var ticks = 0;
      final timer = Timer.periodic(
        const Duration(milliseconds: 10),
        (_) => ticks++,
      );
      await expectLater(
        fetcher(timeout: const Duration(milliseconds: 500))
            .fetch('http://conf.example/'),
        failsWith('seconds'),
      );
      timer.cancel();
      expect(ticks, greaterThan(10));
    });

    test('reads only HTML and only good answers', () async {
      pages['/a.pdf'] = (r) =>
          r.headers.contentType = ContentType('application', 'pdf');
      pages['/gone'] = (r) => r.statusCode = HttpStatus.gone;
      await expectLater(
        fetcher().fetch('http://conf.example/a.pdf'),
        failsWith('application/pdf'),
      );
      await expectLater(
        fetcher().fetch('http://conf.example/gone'),
        failsWith('410'),
      );
    });
  });

  test('the sample website is read without opening a connection', () async {
    final sample = PageFetcher(
      samplePort: 8080,
      connect: (_, _) => fail('It must not use the network.'),
    );
    final home = await sample.fetch('http://10.0.2.2:8080/sample');
    expect(home.text, isNot(contains(' - ')));
    final link = home.links.firstWhere((l) => l.label == 'Programme');
    final agenda = await sample.fetch(link.url);
    for (final talk in sampleConference(DateTime.now()).talks) {
      expect(agenda.text, contains(talk.title));
    }
    for (final other in [
      'http://localhost:8080/api/conference',
      'http://localhost:9090/sample',
    ]) {
      await expectLater(sample.fetch(other), failsWith('public'));
    }
  });
}
