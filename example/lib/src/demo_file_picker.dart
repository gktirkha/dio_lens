// A stand-in for the app's real file picker, so the example needs no picker
// package. A real app would call file_picker, image_picker or its own
// gallery here and return the bytes.

import 'dart:convert';
import 'dart:typed_data';

import 'package:dio_lens/dio_lens.dart';
import 'package:material_ui/material_ui.dart';

/// A 1×1 PNG.
final Uint8List _png = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNkYPhfDwAChwGA'
  '60e6kgAAAABJRU5ErkJggg==',
);

/// A rules file, as exported by Dio Lens, to try Import with.
String _rulesFile() => const JsonEncoder.withIndent('  ').convert({
  'format': 1,
  'kind': 'dio_lens.simulations',
  'rules': [
    DioLensSimulationRule.httpError(
      id: 'demo-teapot',
      name: 'Teapot (from a file)',
      match: DioLensSimulationMatch.endpoint('GET', 'httpbingo.org', '/get'),
      statusCode: 418,
    ).toJson(),
  ],
});

List<DioLensPickedFile> _samples() => [
  DioLensPickedFile(name: 'avatar.png', bytes: _png),
  DioLensPickedFile(name: 'photo.png', bytes: _png),
  DioLensPickedFile(
    name: 'notes.txt',
    bytes: utf8.encode('Hello from the demo picker'),
  ),
  DioLensPickedFile(
    name: 'dio_lens_simulations_demo.json',
    bytes: utf8.encode(_rulesFile()),
  ),
  // Over the 5 MB default limit, to see a file refused.
  DioLensPickedFile(name: 'video.mp4', bytes: Uint8List(6 * 1024 * 1024)),
];

/// Shows a list of sample files over [navigatorKey]'s navigator.
DioLensFilePicker demoFilePicker(GlobalKey<NavigatorState> navigatorKey) =>
    (request) async {
      final navigator = navigatorKey.currentState;
      if (navigator == null) return const [];
      final files = _samples();
      // Works under a CupertinoApp too: the dialog brings its own Material
      // localizations.
      final picked = await navigator.push(
        RawDialogRoute<List<DioLensPickedFile>>(
          barrierDismissible: true,
          barrierLabel: 'Dismiss',
          barrierColor: Colors.black54,
          pageBuilder: (_, _, _) => Localizations(
            locale: const Locale('en'),
            delegates: const [
              DefaultMaterialLocalizations.delegate,
              DefaultWidgetsLocalizations.delegate,
            ],
            child: _PickerDialog(files: files, multiple: request.allowMultiple),
          ),
        ),
      );
      return picked ?? const [];
    };

class _PickerDialog extends StatefulWidget {
  const _PickerDialog({required this.files, required this.multiple});

  final List<DioLensPickedFile> files;
  final bool multiple;

  @override
  State<_PickerDialog> createState() => _PickerDialogState();
}

class _PickerDialogState extends State<_PickerDialog> {
  final Set<int> _picked = {};

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(
        widget.multiple ? 'Choose files (demo)' : 'Choose a file (demo)',
      ),
      content: SizedBox(
        width: 320,
        child: ListView(
          shrinkWrap: true,
          children: [
            for (var i = 0; i < widget.files.length; i++)
              widget.multiple
                  ? CheckboxListTile(
                      value: _picked.contains(i),
                      title: Text(widget.files[i].name),
                      subtitle: Text('${widget.files[i].bytes.length} bytes'),
                      onChanged: (v) => setState(
                        () => v! ? _picked.add(i) : _picked.remove(i),
                      ),
                    )
                  : ListTile(
                      title: Text(widget.files[i].name),
                      subtitle: Text('${widget.files[i].bytes.length} bytes'),
                      onTap: () => Navigator.of(context).pop([widget.files[i]]),
                    ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () =>
              Navigator.of(context).pop(const <DioLensPickedFile>[]),
          child: const Text('Cancel'),
        ),
        if (widget.multiple)
          FilledButton(
            onPressed: _picked.isEmpty
                ? null
                : () => Navigator.of(context).pop([
                    for (final i in _picked.toList()..sort()) widget.files[i],
                  ]),
            child: Text('Add ${_picked.length}'),
          ),
      ],
    );
  }
}
