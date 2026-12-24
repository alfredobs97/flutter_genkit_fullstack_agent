import 'dart:convert';

import 'package:html/dom.dart';
import 'package:html/parser.dart' as html;

typedef PageLink = ({String label, String url});

const _ignoredTags = {
  'canvas',
  'head',
  'iframe',
  'noscript',
  'script',
  'select',
  'style',
  'svg',
  'template',
};

const _blockTags = {
  'address',
  'article',
  'aside',
  'blockquote',
  'br',
  'button',
  'dd',
  'details',
  'div',
  'dl',
  'dt',
  'figcaption',
  'figure',
  'footer',
  'form',
  'header',
  'hr',
  'main',
  'nav',
  'ol',
  'p',
  'pre',
  'section',
  'summary',
  'table',
  'ul',
};

typedef PageContent = ({
  String title,
  String text,
  List<PageLink> links,
  bool hasGridLayout,
});

/// Reduces an HTML page to the parts that help to find an agenda.
PageContent readHtml(String source, Uri url) {
  final document = html.parse(source);
  final writer = _TextWriter();
  if (document.body case final body?) writer.visit(body);
  final events = _eventData(document);

  return (
    title: _clean(document.querySelector('title')?.text ?? ''),
    text: [
      if (events.isNotEmpty) 'Event data (JSON-LD):\n${events.join('\n')}\n',
      writer.text,
    ].join('\n'),
    links: _links(document, url),
    hasGridLayout: document.querySelector('[style*="grid-row"]') != null,
  );
}

/// Reads structured data, such as the export of a scheduling platform.
PageContent readJson(String source) {
  String text;
  try {
    text = _compactJson(jsonDecode(source));
  } on FormatException {
    text = '';
  }
  return (title: '', text: text, links: const [], hasGridLayout: false);
}

/// Splits [text] at line breaks into pieces of at most [length] characters.
List<String> splitText(String text, int length) {
  final parts = <String>[];
  var rest = text;
  while (rest.length > length) {
    final lineEnd = rest.lastIndexOf('\n', length);
    final end = lineEnd > 0 ? lineEnd : length;
    parts.add(rest.substring(0, end));
    rest = rest.substring(end).trimLeft();
  }
  return parts..add(rest);
}

/// Writes one field per line, without what an agenda does not need: empty
/// values, links and long texts such as biographies.
String _compactJson(Object? json) {
  Object? compact(Object? value) => switch (value) {
    '' || false => null,
    String() when value.startsWith(RegExp('https?://')) => null,
    String(length: > 200) => '${value.substring(0, 200)}...',
    List() => _nullIfEmpty([for (final item in value) ?compact(item)]),
    Map() => _nullIfEmpty({
      for (final MapEntry(:key, :value) in value.entries) key: ?compact(value),
    }),
    _ => value,
  };
  return const JsonEncoder.withIndent('').convert(compact(json));
}

Object? _nullIfEmpty(Object value) => switch (value) {
  List(isEmpty: true) || Map(isEmpty: true) => null,
  _ => value,
};

String _clean(String text) => text.replaceAll(RegExp(r'\s+'), ' ').trim();

/// Writes headings as `## title`, list items as `- item` and rows as `a | b`.
class _TextWriter {
  final _lines = <String>[];
  var _line = StringBuffer();

  String get text {
    _endLine();
    return _lines.join('\n');
  }

  void _endLine() {
    final line = _clean(_line.toString());
    _line = StringBuffer();
    if (line.isEmpty || line == '-' || line.replaceAll('#', '').isEmpty) return;
    // Responsive layouts often repeat a block for each screen size.
    if (_lines.isEmpty || _lines.last != line) _lines.add(line);
  }

  void visit(Node node) {
    if (node is Text) {
      _line.write(node.data);
      return;
    }
    if (node is! Element || _isHidden(node)) return;

    final tag = node.localName ?? '';
    switch (tag) {
      case 'h1' || 'h2' || 'h3' || 'h4' || 'h5' || 'h6':
        _endLine();
        _line.write('${'#' * int.parse(tag[1])} ${_inline(node)}');
        _endLine();
      case 'tr':
        _endLine();
        final cells = [for (final cell in node.children) _inline(cell)];
        // An empty cell still counts, or the next ones would change column.
        if (cells.any((cell) => cell.isNotEmpty)) {
          _line.write(cells.map((c) => c.isEmpty ? '-' : c).join(' | '));
        }
        _endLine();
      case 'li':
        _endLine();
        _line.write('- ');
        node.nodes.forEach(visit);
        _endLine();
      case 'time':
        node.nodes.forEach(visit);
        // The label may be the only place that says AM or PM.
        final value =
            node.attributes['datetime'] ?? node.attributes['aria-label'];
        if (value != null && value != _clean(node.text)) {
          _line.write(' ($value) ');
        }
      case _ when _blockTags.contains(tag):
        _endLine();
        node.nodes.forEach(visit);
        // Agendas often have one tab per day and only load the selected one.
        if (node.attributes['role'] == 'tab') {
          final isSelected = node.attributes['aria-selected'] == 'true';
          _line.write(isSelected ? ' (selected tab)' : ' (other tab)');
        }
        _endLine();
      default:
        // Neighbouring inline elements are often separated only by CSS.
        _line.write(' ');
        node.nodes.forEach(visit);
        _line.write(' ');
    }
  }

  /// The text of [node] on one line, with its blocks separated by ` / `.
  String _inline(Element node) {
    if (_isHidden(node)) return '';
    final writer = _TextWriter();
    node.nodes.forEach(writer.visit);
    return writer.text.replaceAll('\n', ' / ');
  }

  bool _isHidden(Element node) =>
      _ignoredTags.contains(node.localName) ||
      node.attributes.containsKey('hidden');
}

List<PageLink> _links(Document document, Uri url) {
  final links = <String, PageLink>{};
  final base = switch (document.querySelector('base')?.attributes['href']) {
    final href? => _resolve(url, href) ?? url,
    null => url,
  };
  for (final anchor in document.querySelectorAll('a[href]')) {
    final target = _resolve(base, anchor.attributes['href']!)?.removeFragment();
    if (target == null || !{'http', 'https'}.contains(target.scheme)) continue;
    if (target == url.removeFragment()) continue;
    final label = _clean(
      [
        anchor.text,
        anchor.attributes['aria-label'] ?? '',
        anchor.attributes['title'] ?? '',
        anchor.querySelector('img')?.attributes['alt'] ?? '',
      ].firstWhere((text) => text.trim().isNotEmpty, orElse: () => ''),
    );
    final known = links['$target'];
    if (known == null || known.label.isEmpty) {
      links['$target'] = (
        label: label.length > 100 ? label.substring(0, 100) : label,
        url: '$target',
      );
    }
  }
  // Only the first ones reach the model, so the likely ones go first. Links to
  // other websites matter too: the agenda may live on a scheduling platform.
  int rank(PageLink link) => _agendaWords.hasMatch('${link.label} ${link.url}')
      ? 0
      : Uri.parse(link.url).host == url.host
      ? 1
      : 2;
  return [
    for (var i = 0; i <= 2; i++) ...links.values.where((l) => rank(l) == i),
  ];
}

final _agendaWords = RegExp(
  r'agenda|schedule|program|timetable|session|talk|charla|horario|\b20\d\d\b',
  caseSensitive: false,
);

Uri? _resolve(Uri base, String href) {
  try {
    return base.resolve(href.trim());
  } on FormatException {
    return null;
  }
}

/// Schema.org events, which some websites publish for search engines.
List<String> _eventData(Document document) {
  final events = <String>[];
  void collect(Object? json) {
    if (json is List) {
      json.forEach(collect);
    } else if (json is Map) {
      final types = json['@type'];
      final isEvent = (types is List ? types : [types]).any(
        (type) => type is String && type.endsWith('Event'),
      );
      if (isEvent) {
        events.add(_compactJson(json));
      } else {
        collect(json['@graph']);
      }
    }
  }

  for (final script in document.querySelectorAll('script')) {
    if (script.attributes['type']?.trim() != 'application/ld+json') continue;
    try {
      collect(jsonDecode(script.text));
    } on FormatException {
      // Broken metadata is common and the visible text is still there.
    }
  }
  return events;
}
