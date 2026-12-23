import 'package:material_ui/material_ui.dart';

/// Where to read the agenda from.
class ImportForm extends StatefulWidget {
  const ImportForm({
    super.key,
    required this.sampleSite,
    required this.onImport,
    required this.onSample,
  });

  /// A small website on our own server, to see the agent explore one.
  final String sampleSite;
  final ValueChanged<String> onImport;
  final VoidCallback onSample;

  @override
  State<ImportForm> createState() => _ImportFormState();
}

class _ImportFormState extends State<ImportForm> {
  final _url = TextEditingController();
  String? _error;

  void _submit() {
    final url = normalizeUrl(_url.text);
    if (url != null) return widget.onImport(url);
    setState(() => _error = 'Enter a web address.');
  }

  @override
  void dispose() {
    _url.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      TextField(
        controller: _url,
        keyboardType: TextInputType.url,
        autocorrect: false,
        onSubmitted: (_) => _submit(),
        decoration: InputDecoration(
          labelText: 'Conference website',
          hintText: 'https://flutterconf.es/2026',
          errorText: _error,
        ),
      ),
      const SizedBox(height: 12),
      FilledButton(onPressed: _submit, child: const Text('Read the agenda')),
      const SizedBox(height: 4),
      TextButton(
        onPressed: () => widget.onImport(widget.sampleSite),
        child: const Text('Read the sample website'),
      ),
      const SizedBox(height: 16),
      Text('No server running?', style: Theme.of(context).textTheme.labelLarge),
      const SizedBox(height: 8),
      OutlinedButton(
        onPressed: widget.onSample,
        child: const Padding(
          padding: EdgeInsets.symmetric(vertical: 8),
          child: Text(
            'Load the sample conference',
            textAlign: TextAlign.center,
          ),
        ),
      ),
    ],
  );
}

/// Accepts `flutterconf.es/2026` as well as a full address. Null when unusable.
String? normalizeUrl(String input) {
  final text = input.trim();
  if (text.isEmpty || text.contains(RegExp(r'\s'))) return null;
  final isLocal = text.startsWith('localhost') || text.startsWith('127.');
  final uri = Uri.tryParse(
    text.contains('://') ? text : '${isLocal ? 'http' : 'https'}://$text',
  );
  if (uri == null || !const {'http', 'https'}.contains(uri.scheme)) return null;
  if (!uri.host.contains('.') && uri.host != 'localhost') return null;
  return uri.toString();
}
