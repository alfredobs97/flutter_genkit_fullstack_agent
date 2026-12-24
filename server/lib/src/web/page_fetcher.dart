import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:isolate';

import '../sample_site.dart';
import 'deadline.dart';
import 'page_text.dart';
import 'public_address.dart';

/// A page the model can read.
class FetchedPage {
  FetchedPage({
    required this.url,
    required this.title,
    required this.text,
    required this.links,
    this.part = 1,
    this.parts = 1,
    this.notes = const [],
  });

  /// Final address, after redirects.
  final String url;
  final String title;
  final String text;
  final List<PageLink> links;

  /// Which piece of a long page [text] is, from 1 to [parts].
  final int part;
  final int parts;

  /// What the model should know about the limits of this reading.
  final List<String> notes;

  Map<String, dynamic> toJson() => {
    'url': url,
    'title': title,
    // The model does not know the date, and pages often leave out the year.
    'today': DateTime.now().toIso8601String().substring(0, 10),
    if (notes.isNotEmpty) 'notes': notes,
    if (parts > 1) 'part': '$part of $parts',
    'text': text,
    'links': [
      for (final link in links) {'label': link.label, 'url': link.url},
    ],
  };
}

/// Why a page could not be read, in words that are safe to give to the model.
class PageFetchException implements Exception {
  PageFetchException(this.message);
  final String message;

  @override
  String toString() => message;
}

const _htmlTypes = {'text/html', 'application/xhtml+xml'};

typedef HostLookup = Future<List<InternetAddress>> Function(String host);
typedef SocketConnect = Future<Socket> Function(InternetAddress to, int port);

typedef _Download = ({Uri url, String source, bool isJson, bool isCut});

// Outside the class because a closure in a method could capture the fetcher,
// which can't be sent to another isolate.
Future<PageContent> _readContent(_Download page, Duration limit) =>
    runWithDeadline(
      () =>
          page.isJson ? readJson(page.source) : readHtml(page.source, page.url),
      limit,
    );

/// Reads public web pages for the agent.
///
/// The model chooses the URLs, and a hostile page can influence the model, so
/// this must never reach the network that the server lives in (SSRF).
class PageFetcher {
  PageFetcher({
    this.samplePort,
    HostLookup? lookup,
    SocketConnect? connect,
    this.timeout = const Duration(seconds: 15),
    this.maxRedirects = 5,
    this.maxBytes = 3 * 1024 * 1024,
    this.maxPartLength = 40000,
    this.maxLinks = 80,
  }) : _lookup = lookup ?? InternetAddress.lookup,
       _connect =
           connect ??
           ((to, port) => Socket.connect(to, port, timeout: timeout));

  /// Port of this server, to recognise links to its own sample website.
  final int? samplePort;
  final HostLookup _lookup;
  final SocketConnect _connect;

  /// Limit for the whole operation, redirects included.
  final Duration timeout;
  final int maxRedirects;
  final int maxBytes;

  /// Longer pages are read in several calls, to leave room in the context of the
  /// model and to let it stop early.
  final int maxPartLength;
  final int maxLinks;

  Future<FetchedPage> fetch(String address, {int part = 1}) async {
    final elapsed = Stopwatch()..start();
    final client = HttpClient()
      ..userAgent = 'LanyardExample/1.0'
      // A proxy would resolve the host again, out of our control.
      ..findProxy = ((_) => 'DIRECT')
      ..connectionFactory = (url, _, _) async {
        // Awaited here: a failed socket inside the task would be reported as
        // an unhandled error, which stops the server.
        final socket = await _openSocket(url);
        return ConnectionTask.fromSocket(Future.value(socket), socket.destroy);
      };
    try {
      final download = await _download(
        client,
        _parse(address),
      ).timeout(timeout);
      final content = await _readContent(download, timeout - elapsed.elapsed);
      return _toPage(content, download, part);
    } on PageFetchException {
      rethrow;
    } on TimeoutException {
      throw PageFetchException(
        'The page took more than ${timeout.inSeconds} seconds.',
      );
    } on RemoteError {
      // For example, thousands of nested tags overflow the stack.
      throw PageFetchException('The page is too complex to read.');
    } on TlsException {
      throw PageFetchException('The website has no valid certificate.');
    } on IOException {
      throw PageFetchException('Could not connect to the website.');
    } finally {
      client.close(force: true);
    }
  }

  Uri _parse(String address) {
    final url = Uri.tryParse(address.trim());
    if (url == null || !{'http', 'https'}.contains(url.scheme)) {
      throw PageFetchException('Only http and https addresses can be read.');
    }
    if (url.host.isEmpty || url.userInfo.isNotEmpty || url.port > 65535) {
      throw PageFetchException('That is not a valid website address.');
    }
    return url.removeFragment();
  }

  Future<_Download> _download(HttpClient client, Uri url) async {
    for (var hop = 0; hop <= maxRedirects; hop++) {
      if (_ownPage(url) case final source?) {
        return (url: url, source: source, isJson: false, isCut: false);
      }

      final request = await client.getUrl(url)
        ..followRedirects = false
        ..headers.set('accept', 'text/html,application/json;q=0.5');
      final response = await request.close();

      final location = response.headers.value('location');
      if (response.isRedirect && location != null) {
        final target = Uri.tryParse(location);
        if (target == null) {
          throw PageFetchException('The page redirects to a broken address.');
        }
        url = _parse('${url.resolveUri(target)}');
        continue;
      }
      if (response.statusCode != HttpStatus.ok) {
        throw PageFetchException(
          'The website answered ${response.statusCode}.',
        );
      }
      final type = response.headers.contentType;
      final isJson = type?.mimeType == 'application/json';
      if (!isJson && !{null, ..._htmlTypes}.contains(type?.mimeType)) {
        throw PageFetchException(
          'Only HTML and JSON can be read, and this is ${type?.mimeType}.',
        );
      }

      final bytes = <int>[];
      await for (final chunk in response) {
        bytes.addAll(chunk);
        if (bytes.length > maxBytes) break;
      }
      final isCut = bytes.length > maxBytes;
      final body = isCut ? bytes.sublist(0, maxBytes) : bytes;
      final source = type?.charset == 'iso-8859-1'
          ? latin1.decode(body)
          : utf8.decode(body, allowMalformed: true);
      return (url: url, source: source, isJson: isJson, isCut: isCut);
    }
    throw PageFetchException('The page redirects too many times.');
  }

  /// Connects to an address that was checked, instead of checking the name and
  /// letting the client resolve it again: a hostile DNS server could answer
  /// with a private address the second time (DNS rebinding).
  Future<Socket> _openSocket(Uri url) async {
    final List<InternetAddress> addresses;
    try {
      addresses = await _lookup(url.host);
    } on SocketException {
      throw PageFetchException('The website ${url.host} does not exist.');
    }
    final allowed = addresses.where(isPublicAddress).toList()
      // Many servers have no IPv6 route.
      ..sort((a, b) => a.rawAddress.length.compareTo(b.rawAddress.length));
    if (allowed.isEmpty) {
      throw PageFetchException('Only public websites can be read.');
    }

    final socket = await _connect(allowed.first, url.port);
    if (url.scheme == 'http') return socket;
    try {
      return await SecureSocket.secure(socket, host: url.host).timeout(timeout);
    } catch (_) {
      socket.destroy();
      rethrow;
    }
  }

  /// The sample website is rendered in memory. Its address is a private one, so
  /// this avoids opening a hole in the rule above.
  String? _ownPage(Uri url) {
    if (url.port != samplePort || !isSampleUrl(url)) return null;
    return samplePage(url.path);
  }

  FetchedPage _toPage(PageContent content, _Download download, int part) {
    final parts = splitText(content.text, maxPartLength);
    if (part < 1 || part > parts.length) {
      throw PageFetchException('The page only has ${parts.length} parts.');
    }
    final isFirst = part == 1;
    return FetchedPage(
      url: '${download.url}',
      title: content.title,
      text: parts[part - 1],
      part: part,
      parts: parts.length,
      links: isFirst ? content.links.take(maxLinks).toList() : const [],
      notes: [
        if (download.isCut) 'The page is too big and its end was lost.',
        if (isFirst && content.links.length > maxLinks)
          'Only $maxLinks of ${content.links.length} links are listed.',
        if (content.hasGridLayout)
          'The page places sessions in a grid with CSS, which is lost here. '
              'Times and rooms may be listed apart from their sessions.',
        if (content.text.length < 500)
          'The page has little text. If something is missing it may need '
              'JavaScript, which is not executed here.',
      ],
    );
  }
}
