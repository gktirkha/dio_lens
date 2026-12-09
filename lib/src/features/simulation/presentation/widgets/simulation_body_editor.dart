import 'dart:convert';

import 'package:material_ui/material_ui.dart';

import '../../../../core/utils/format_utils.dart';
import '../../../../theme/dio_lens_theme.dart';
import '../../../../theme/dio_lens_theme_scope.dart';
import '../../../settings/presentation/widgets/settings_widgets.dart';
import '../../data/simulation_tools.dart';
import '../../domain/entities/dio_lens_file_pick.dart';
import '../../domain/entities/dio_lens_simulated_body.dart';
import 'simulation_widgets.dart';

/// Shown where a file would be picked when the app gives no `onPickFile`.
const String noFilePickerNote =
    "Your app doesn't provide a file picker. Pass onPickFile to "
    'DioLens.init to choose files here.';

/// A body of a made-up response or a replaced request: a type, then a text
/// editor, a form field list or a file.
class SimulationBodyEditor extends StatefulWidget {
  /// Creates the editor.
  const SimulationBodyEditor({
    super.key,
    required this.body,
    required this.onChanged,
    required this.types,
    this.tools = const SimulationTools(),
    this.segmented = false,
    this.templateFor,
    this.fileHint = 'Choose a file to return as the response body',
    this.title = 'Response body',
  });

  /// Title of the full-screen text editor.
  final String title;

  /// The body.
  final DioLensSimulatedBody body;

  /// Called with the new body.
  final ValueChanged<DioLensSimulatedBody> onChanged;

  /// Types offered.
  final List<DioLensSimulatedBodyType> types;

  /// The app's file picker and limits.
  final SimulationTools tools;

  /// Picks the type with segments instead of a menu.
  final bool segmented;

  /// Text that fills an empty text body when its type is picked.
  final String Function(DioLensSimulatedBodyType type)? templateFor;

  /// Text of the empty File body slot.
  final String fileHint;

  @override
  State<SimulationBodyEditor> createState() => _SimulationBodyEditorState();
}

class _SimulationBodyEditorState extends State<SimulationBodyEditor> {
  late final TextEditingController _text = TextEditingController(
    text: widget.body.text,
  );

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  DioLensSimulatedBody get _body => widget.body;

  void _setType(DioLensSimulatedBodyType type) {
    var body = _body.copyWith(type: type);
    if (type.isText && _text.text.trim().isEmpty) {
      final template = widget.templateFor?.call(type) ?? '';
      _text.text = template;
      body = body.copyWith(text: template);
    }
    widget.onChanged(body);
  }

  @override
  Widget build(BuildContext context) {
    final type = _body.type;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (widget.types.length < 2)
          const SizedBox.shrink()
        else if (widget.segmented)
          SimulationSegmented<DioLensSimulatedBodyType>(
            options: widget.types,
            selected: type,
            labelOf: (t) => t.label,
            onChanged: _setType,
          )
        else ...[
          const SimulationFieldLabel('Body type'),
          SettingsSelect<DioLensSimulatedBodyType>(
            value: type,
            options: widget.types,
            labelOf: (t) => t.label,
            onChanged: _setType,
            semanticLabel: 'Body type',
          ),
        ],
        const SizedBox(height: 8),
        if (type.isText)
          SimulationTextEditor(
            controller: _text,
            type: type,
            title: widget.title,
            onChanged: (t) => widget.onChanged(_body.copyWith(text: t)),
          )
        else if (type.isForm)
          SimulationFormEditor(
            fields: _body.fields,
            multipart: type == DioLensSimulatedBodyType.multipart,
            tools: widget.tools,
            onChanged: (f) => widget.onChanged(_body.copyWith(fields: f)),
          )
        else if (type == DioLensSimulatedBodyType.file)
          SimulationFileSlot(
            file: _body.file,
            tools: widget.tools,
            hint: widget.fileHint,
            onChanged: (f) => widget.onChanged(
              f == null
                  ? _body.copyWith(clearFile: true)
                  : _body.copyWith(file: f),
            ),
          ),
      ],
    );
  }
}

/// A mono text editor with Format and Validate for JSON.
class SimulationTextEditor extends StatefulWidget {
  /// Creates the editor over [controller].
  const SimulationTextEditor({
    super.key,
    required this.controller,
    required this.type,
    required this.onChanged,
    this.title = 'Body',
    this.fullScreen = false,
  });

  /// Title of the full-screen editor, e.g. `Response body`.
  final String title;

  /// Whether this is the full-screen editor (taller, no Expand button).
  final bool fullScreen;

  /// The text.
  final TextEditingController controller;

  /// JSON, text or HTML.
  final DioLensSimulatedBodyType type;

  /// Called with the new text.
  final ValueChanged<String> onChanged;

  @override
  State<SimulationTextEditor> createState() => _SimulationTextEditorState();
}

/// Where a JSON text fails to parse; null when it parses or is empty.
({int line, int column, String message})? jsonErrorOf(String text) {
  if (text.trim().isEmpty) return null;
  try {
    jsonDecode(text);
    return null;
  } on FormatException catch (e) {
    final trimmed = text.trimRight().length;
    final offset = (e.offset ?? trimmed).clamp(0, text.length);
    final before = text.substring(0, offset).split('\n');
    final line = before.length, column = before.last.length + 1;
    final atEnd = offset >= trimmed;
    return (
      line: line,
      column: column,
      message:
          '${atEnd ? 'Unexpected end of input' : 'Unexpected token'} '
          'at line $line, column $column',
    );
  }
}

class _SimulationTextEditorState extends State<SimulationTextEditor> {
  TextEditingController get _text => widget.controller;
  final ScrollController _horizontal = ScrollController();

  static const double _fontSize = 12.5;
  static const double _lineHeight = 1.45;

  @override
  void dispose() {
    _horizontal.dispose();
    super.dispose();
  }

  ({int line, int column, String message})? get _jsonError =>
      widget.type == DioLensSimulatedBodyType.json
      ? jsonErrorOf(_text.text)
      : null;

  Future<void> _expand() async {
    final themeController = DioLensThemeScope.controllerOf(context);
    final mode = DioLensThemeScope.modeOf(context);
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        fullscreenDialog: true,
        builder: (_) => DioLensThemeScope(
          controller: themeController,
          mode: mode,
          child: _FullScreenEditor(
            title: '${widget.title} · ${widget.type.label}',
            child: SimulationTextEditor(
              controller: _text,
              type: widget.type,
              title: widget.title,
              fullScreen: true,
              onChanged: widget.onChanged,
            ),
          ),
        ),
      ),
    );
    if (mounted) setState(() {});
  }

  void _validate() {
    final error = _jsonError;
    ScaffoldMessenger.maybeOf(context)
      ?..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            _text.text.trim().isEmpty
                ? 'The body is empty'
                : error?.message ?? 'Valid JSON',
          ),
          duration: const Duration(milliseconds: 1600),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final theme = DioLensTheme.of(context);
    final error = _jsonError;
    final isJson = widget.type == DioLensSimulatedBodyType.json;
    final style = theme.monoTextStyle.copyWith(
      fontSize: _fontSize,
      height: _lineHeight,
      color: theme.text,
    );
    const strut = StrutStyle(
      fontSize: _fontSize,
      height: _lineHeight,
      forceStrutHeight: true,
    );
    final lines = _text.text.split('\n');
    final minLines = widget.fullScreen ? 18 : 6;
    final shown = lines.length < minLines ? minLines : lines.length;
    final painter = TextPainter(
      text: TextSpan(
        text: lines.reduce((a, b) => a.length >= b.length ? a : b),
        style: style,
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    final textWidth = painter.width + 24;
    painter.dispose();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Wrap(
                spacing: 6,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  if (isJson) ...[
                    SimulationToolButton(
                      icon: Icons.format_align_left_rounded,
                      label: 'Format',
                      onTap: error != null || _text.text.trim().isEmpty
                          ? null
                          : () {
                              _text.text = const JsonEncoder.withIndent('  ')
                                  .convert(jsonDecode(_text.text));
                              widget.onChanged(_text.text);
                              setState(() {});
                            },
                    ),
                    SimulationToolButton(
                      icon: Icons.check_rounded,
                      label: 'Validate',
                      onTap: _validate,
                    ),
                  ] else
                    Text(
                      widget.type.label,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: theme.textMuted,
                      ),
                    ),
                ],
              ),
            ),
            if (!widget.fullScreen)
              IconButton(
                tooltip: 'Expand editor',
                visualDensity: VisualDensity.compact,
                onPressed: _expand,
                icon: Icon(
                  Icons.open_in_full_rounded,
                  size: 18,
                  color: theme.textMuted,
                ),
              ),
          ],
        ),
        const SizedBox(height: 8),
        Container(
          decoration: BoxDecoration(
            color: theme.surface2,
            border: Border.all(
              color: error != null ? theme.danger : theme.border,
            ),
            borderRadius: BorderRadius.circular(10),
          ),
          clipBehavior: Clip.antiAlias,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Line numbers, in step with the text: both use the same strut.
              ExcludeSemantics(
                child: Container(
                  padding: const EdgeInsets.fromLTRB(8, 10, 8, 10),
                  decoration: BoxDecoration(
                    color: theme.surface3.withValues(alpha: 0.5),
                    border: BorderDirectional(
                      end: BorderSide(color: theme.border),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      for (var n = 1; n <= shown; n++)
                        Text(
                          n <= lines.length ? '$n' : '',
                          strutStyle: strut,
                          style: style.copyWith(
                            color: error?.line == n
                                ? theme.danger
                                : theme.textFaint,
                            fontWeight: error?.line == n
                                ? FontWeight.w700
                                : null,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              Expanded(
                child: LayoutBuilder(
                  builder: (context, box) => SingleChildScrollView(
                    controller: _horizontal,
                    scrollDirection: Axis.horizontal,
                    child: SizedBox(
                      width: textWidth > box.maxWidth
                          ? textWidth
                          : box.maxWidth,
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(10, 10, 10, 10),
                        child: TextField(
                          autocorrect: false,
                          smartQuotesType: SmartQuotesType.disabled,
                          smartDashesType: SmartDashesType.disabled,
                          controller: _text,
                          minLines: minLines,
                          maxLines: null,
                          keyboardType: TextInputType.multiline,
                          textDirection: TextDirection.ltr,
                          strutStyle: strut,
                          style: style,
                          decoration: InputDecoration(
                            isCollapsed: true,
                            contentPadding: EdgeInsets.zero,
                            border: InputBorder.none,
                            enabledBorder: InputBorder.none,
                            focusedBorder: InputBorder.none,
                            filled: false,
                            hintText: isJson
                                ? 'Paste or type JSON'
                                : 'Type the ${widget.type.label} body',
                          ),
                          onChanged: (t) {
                            widget.onChanged(t);
                            setState(() {});
                          },
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        if (isJson && _text.text.trim().isNotEmpty) ...[
          const SizedBox(height: 6),
          Row(
            children: [
              Icon(
                error == null
                    ? Icons.check_rounded
                    : Icons.error_outline_rounded,
                size: 15,
                color: error == null ? theme.success : theme.danger,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  error == null ? 'Valid JSON' : error.message,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: error == null ? theme.success : theme.danger,
                  ),
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }
}

class _FullScreenEditor extends StatelessWidget {
  const _FullScreenEditor({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = DioLensTheme.of(context);
    return Material(
      color: theme.surface,
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsetsDirectional.fromSTEB(16, 8, 12, 8),
              decoration: BoxDecoration(
                border: Border(bottom: BorderSide(color: theme.border)),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      title,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: theme.text,
                      ),
                    ),
                  ),
                  FilledButton(
                    onPressed: () => Navigator.of(context).maybePop(),
                    style: FilledButton.styleFrom(
                      backgroundColor: theme.accent,
                      foregroundColor: theme.onAccent,
                    ),
                    child: const Text('Done'),
                  ),
                ],
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: EdgeInsets.fromLTRB(
                  16,
                  12,
                  16,
                  16 + MediaQuery.viewInsetsOf(context).bottom,
                ),
                child: child,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A small outlined button of the editors' toolbars.
class SimulationToolButton extends StatelessWidget {
  /// Creates the button; [onTap] null disables it.
  const SimulationToolButton({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
    this.danger = false,
  });

  /// Leading icon.
  final IconData icon;

  /// Label.
  final String label;

  /// Called on tap.
  final VoidCallback? onTap;

  /// Tints it as destructive.
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final theme = DioLensTheme.of(context);
    return OutlinedButton.icon(
      onPressed: onTap,
      icon: Icon(icon, size: 15),
      label: Text(label),
      style: OutlinedButton.styleFrom(
        foregroundColor: danger ? theme.danger : theme.textMuted,
        backgroundColor: theme.surface2,
        side: BorderSide(color: theme.border),
        minimumSize: const Size(0, 32),
        padding: const EdgeInsets.symmetric(horizontal: 10),
        visualDensity: VisualDensity.compact,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        textStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
      ),
    );
  }
}

/// What happened to the last pick of a file slot.
sealed class _PickState {
  const _PickState();
}

class _Idle extends _PickState {
  const _Idle();
}

class _Waiting extends _PickState {
  const _Waiting();
}

class _Failed extends _PickState {
  const _Failed();
}

class _Refused extends _PickState {
  const _Refused(this.added, this.refused);
  final int added;
  final List<DioLensPickedFile> refused;
}

/// Asks the app's picker for files and splits them into those that fit the
/// limit and those refused.
Future<({List<DioLensFormFile> ok, List<DioLensPickedFile> refused})?> _pick(
  SimulationTools tools, {
  String? fieldKey,
  bool multiple = false,
}) async {
  final picker = tools.pickFile;
  if (picker == null) return null;
  final picked = await picker(
    DioLensFilePickRequest(
      fieldKey: fieldKey,
      maxBytes: tools.maxFileBytes,
      allowMultiple: multiple,
    ),
  );
  final ok = <DioLensFormFile>[];
  final refused = <DioLensPickedFile>[];
  for (final f in picked) {
    if (f.bytes.length > tools.maxFileBytes) {
      refused.add(f);
    } else {
      ok.add(
        DioLensFormFile(
          fileName: f.name,
          bytes: f.bytes,
          contentType: f.contentType,
        ),
      );
    }
  }
  return (ok: ok, refused: refused);
}

String _refusedText(List<DioLensPickedFile> refused, int limit) =>
    '${refused.map((f) => '${f.name} (${FormatUtils.bytes(f.bytes.length)})').join(', ')}'
    ' · limit ${FormatUtils.bytes(limit)}';

IconData _fileIcon(String contentType) => contentType.startsWith('image/')
    ? Icons.image_outlined
    : contentType.contains('pdf')
    ? Icons.picture_as_pdf_outlined
    : Icons.insert_drive_file_outlined;

/// The single file of a File body.
class SimulationFileSlot extends StatefulWidget {
  /// Creates the slot.
  const SimulationFileSlot({
    super.key,
    required this.file,
    required this.onChanged,
    required this.tools,
    this.hint = 'Choose a file to return as the response body',
  });

  /// The file; null when none.
  final DioLensFormFile? file;

  /// Called with the new file, or null when removed.
  final ValueChanged<DioLensFormFile?> onChanged;

  /// The app's picker.
  final SimulationTools tools;

  /// Text of the empty slot.
  final String hint;

  @override
  State<SimulationFileSlot> createState() => _SimulationFileSlotState();
}

class _SimulationFileSlotState extends State<SimulationFileSlot> {
  _PickState _state = const _Idle();
  late final TextEditingController _type = TextEditingController(
    text: widget.file?.contentType ?? '',
  );

  @override
  void dispose() {
    _type.dispose();
    super.dispose();
  }

  Future<void> _choose() async {
    setState(() => _state = const _Waiting());
    try {
      final result = await _pick(widget.tools);
      if (!mounted || result == null) return;
      if (result.ok.isNotEmpty) {
        final f = result.ok.first;
        _type.text = f.contentType;
        widget.onChanged(f);
        setState(() => _state = const _Idle());
      } else if (result.refused.isNotEmpty) {
        setState(() => _state = _Refused(0, result.refused.take(1).toList()));
      } else {
        setState(() => _state = const _Idle());
      }
    } catch (error, stack) {
      debugPrint('DioLens: the app\'s file picker failed: $error\n$stack');
      if (mounted) setState(() => _state = const _Failed());
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = DioLensTheme.of(context);
    final file = widget.file;
    final canPick = widget.tools.pickFile != null;
    final status = switch (_state) {
      _Failed() => const SimulationNote("Couldn't add the file", warning: true),
      _Refused(:final refused) => SimulationNote(
        'Too large: ${_refusedText(refused, widget.tools.maxFileBytes)}',
        warning: true,
      ),
      _ => null,
    };
    if (file == null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _DropButton(
            label: widget.hint,
            sublabel: 'Up to ${FormatUtils.bytes(widget.tools.maxFileBytes)}',
            waiting: _state is _Waiting,
            onTap: canPick ? _choose : null,
          ),
          if (!canPick) const SimulationNote(noFilePickerNote),
          ?status,
        ],
      );
    }
    final bytes = file.bytes;
    final image = bytes != null && file.contentType.startsWith('image/');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: theme.surface2,
            border: Border.all(
              color: file.isMissing ? theme.warning : theme.border,
            ),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (image)
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxHeight: 160),
                    child: Image.memory(
                      bytes,
                      fit: BoxFit.contain,
                      errorBuilder: (_, _, _) => Icon(
                        Icons.broken_image_outlined,
                        size: 40,
                        color: theme.textFaint,
                      ),
                    ),
                  ),
                )
              else
                Icon(
                  _fileIcon(file.contentType),
                  size: 40,
                  color: theme.textMuted,
                ),
              const SizedBox(height: 8),
              Text(
                file.fileName,
                textAlign: TextAlign.center,
                style: theme.monoTextStyle.copyWith(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: theme.text,
                ),
              ),
              Text(
                file.isMissing
                    ? 'Missing after import · choose it again'
                    : FormatUtils.bytes(file.size),
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 11.5,
                  color: file.isMissing ? theme.warning : theme.textFaint,
                ),
              ),
            ],
          ),
        ),
        const SimulationFieldLabel('Content-Type'),
        TextField(
          autocorrect: false,
          smartQuotesType: SmartQuotesType.disabled,
          smartDashesType: SmartDashesType.disabled,
          controller: _type,
          textDirection: TextDirection.ltr,
          style: theme.monoTextStyle.copyWith(fontSize: 13),
          decoration: const InputDecoration(isDense: true),
          onChanged: (v) => widget.onChanged(file.copyWith(contentType: v)),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            SimulationToolButton(
              icon: Icons.upload_rounded,
              label: 'Replace',
              onTap: canPick && _state is! _Waiting ? _choose : null,
            ),
            SimulationToolButton(
              icon: Icons.delete_outline_rounded,
              label: 'Remove',
              danger: true,
              onTap: () {
                _type.clear();
                widget.onChanged(null);
              },
            ),
          ],
        ),
        if (!canPick) const SimulationNote(noFilePickerNote),
        ?status,
      ],
    );
  }
}

class _DropButton extends StatelessWidget {
  const _DropButton({
    required this.label,
    required this.onTap,
    this.sublabel,
    this.waiting = false,
  });

  final String label;
  final String? sublabel;
  final bool waiting;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = DioLensTheme.of(context);
    final enabled = onTap != null && !waiting;
    final color = enabled ? theme.accent : theme.textFaint;
    return Semantics(
      button: true,
      enabled: enabled,
      child: Material(
        color: theme.surface2,
        shape: RoundedRectangleBorder(
          side: BorderSide(color: enabled ? theme.borderStrong : theme.border),
          borderRadius: BorderRadius.circular(12),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: enabled ? onTap : null,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 12),
            child: Column(
              children: [
                if (waiting)
                  const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                else
                  Icon(Icons.upload_rounded, color: color),
                const SizedBox(height: 6),
                Text(
                  waiting ? 'Waiting for the file…' : label,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: enabled ? theme.text : theme.textFaint,
                  ),
                ),
                if (sublabel case final s?)
                  Text(
                    s,
                    style: TextStyle(fontSize: 11.5, color: theme.textFaint),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// A Postman-style list of form fields: key, Text or File, value or files,
/// with bulk edit for text fields.
class SimulationFormEditor extends StatefulWidget {
  /// Creates the editor.
  const SimulationFormEditor({
    super.key,
    required this.fields,
    required this.onChanged,
    required this.multipart,
    this.tools = const SimulationTools(),
  });

  /// The fields.
  final List<DioLensFormField> fields;

  /// Called with the new fields.
  final ValueChanged<List<DioLensFormField>> onChanged;

  /// Whether file fields are allowed.
  final bool multipart;

  /// The app's picker.
  final SimulationTools tools;

  @override
  State<SimulationFormEditor> createState() => _SimulationFormEditorState();
}

class _Row {
  _Row(DioLensFormField f)
    : key = TextEditingController(text: f.key),
      value = TextEditingController(text: f.value),
      description = TextEditingController(text: f.description),
      descriptionOn = f.description.isNotEmpty;

  final TextEditingController key;
  final TextEditingController value;
  final TextEditingController description;
  bool descriptionOn;
  bool expanded = false;

  void dispose() {
    key.dispose();
    value.dispose();
    description.dispose();
  }
}

class _SimulationFormEditorState extends State<SimulationFormEditor> {
  final List<_Row> _rows = [];
  bool _bulk = false;
  late final TextEditingController _bulkText = TextEditingController();

  @override
  void initState() {
    super.initState();
    _rows.addAll(widget.fields.map(_Row.new));
  }

  @override
  void dispose() {
    for (final r in _rows) {
      r.dispose();
    }
    _bulkText.dispose();
    super.dispose();
  }

  List<DioLensFormField> get _fields => widget.fields;

  void _emit(List<DioLensFormField> fields) => widget.onChanged(fields);

  void _update(int i, DioLensFormField f) {
    final list = [..._fields];
    list[i] = f;
    _emit(list);
  }

  void _resetRows(List<DioLensFormField> fields) {
    for (final r in _rows) {
      r.dispose();
    }
    _rows
      ..clear()
      ..addAll(fields.map(_Row.new));
  }

  void _add() {
    setState(() => _rows.add(_Row(const DioLensFormField(key: ''))));
    _emit([..._fields, const DioLensFormField(key: '')]);
  }

  void _delete(int i) {
    setState(() => _rows.removeAt(i).dispose());
    _emit([..._fields]..removeAt(i));
  }

  void _move(int from, int to) {
    if (to < 0 || to >= _fields.length || from == to) return;
    setState(() => _rows.insert(to, _rows.removeAt(from)));
    final list = [..._fields];
    list.insert(to, list.removeAt(from));
    _emit(list);
  }

  void _duplicate(int i) {
    final copy = _fields[i];
    setState(() => _rows.insert(i + 1, _Row(copy)));
    _emit([..._fields]..insert(i + 1, copy));
  }

  void _merge(int i) {
    final first = _fields[i];
    final files = [...first.files];
    final list = <DioLensFormField>[];
    for (var j = 0; j < _fields.length; j++) {
      final f = _fields[j];
      if (j > i && f.isFile && f.key == first.key) {
        files.addAll(f.files);
        continue;
      }
      list.add(f);
    }
    list[i] = first.copyWith(files: files);
    setState(() => _resetRows(list));
    _emit(list);
  }

  void _toggleBulk() {
    if (!_bulk) {
      _bulkText.text = [
        for (final f in _fields)
          if (!f.isFile) '${f.enabled ? '' : '// '}${f.key}: ${f.value}',
      ].join('\n');
      setState(() => _bulk = true);
      return;
    }
    final parsed = <DioLensFormField>[];
    for (var line in _bulkText.text.split('\n')) {
      line = line.trim();
      if (line.isEmpty) continue;
      var enabled = true;
      if (line.startsWith('//')) {
        enabled = false;
        line = line.substring(2).trim();
      }
      final i = line.indexOf(':');
      final key = (i < 0 ? line : line.substring(0, i)).trim();
      if (key.isEmpty) continue;
      final previous = _fields
          .where((f) => !f.isFile && f.key == key)
          .firstOrNull;
      parsed.add(
        DioLensFormField(
          key: key,
          value: i < 0 ? '' : line.substring(i + 1).trim(),
          enabled: enabled,
          description: previous?.description ?? '',
        ),
      );
    }
    // File rows keep their places.
    for (var i = 0; i < _fields.length; i++) {
      if (_fields[i].isFile) {
        parsed.insert(i.clamp(0, parsed.length), _fields[i]);
      }
    }
    setState(() {
      _bulk = false;
      _resetRows(parsed);
    });
    _emit(parsed);
  }

  @override
  Widget build(BuildContext context) {
    final theme = DioLensTheme.of(context);
    final count = _fields.length;
    final head = Row(
      children: [
        Expanded(
          child: Text(
            '$count ${count == 1 ? 'field' : 'fields'}',
            style: TextStyle(fontSize: 12, color: theme.textFaint),
          ),
        ),
        TextButton(
          onPressed: _toggleBulk,
          child: Text(_bulk ? 'Done' : 'Bulk edit'),
        ),
      ],
    );
    if (_bulk) {
      final locked = [
        for (final f in _fields)
          if (f.isFile)
            if (f.files.isEmpty)
              '${f.key}: no file'
            else
              for (final x in f.files)
                '${f.key}: ${x.fileName} (${FormatUtils.bytes(x.size)})',
      ];
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          head,
          for (final l in locked)
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Row(
                children: [
                  Icon(Icons.lock_outline, size: 14, color: theme.textFaint),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      l,
                      overflow: TextOverflow.ellipsis,
                      style: theme.monoTextStyle.copyWith(
                        fontSize: 12,
                        color: theme.textMuted,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          TextField(
            autocorrect: false,
            smartQuotesType: SmartQuotesType.disabled,
            smartDashesType: SmartDashesType.disabled,
            controller: _bulkText,
            minLines: 4,
            maxLines: 14,
            textDirection: TextDirection.ltr,
            style: theme.monoTextStyle.copyWith(fontSize: 12.5),
            decoration: const InputDecoration(
              isDense: true,
              hintText: 'key: value',
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'One key: value per line, // turns a line off. File fields stay '
            'as they are.',
            style: TextStyle(fontSize: 11.5, color: theme.textFaint),
          ),
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        head,
        ReorderableListView(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          buildDefaultDragHandles: false,
          onReorderItem: _move,
          children: [
            for (var i = 0; i < _fields.length; i++)
              _FieldRow(
                key: ObjectKey(_rows[i]),
                index: i,
                row: _rows[i],
                field: _fields[i],
                duplicates: _fields[i].key.isEmpty
                    ? 0
                    : _fields.where((f) => f.key == _fields[i].key).length,
                mergeCount: _mergeCount(i),
                multipart: widget.multipart,
                tools: widget.tools,
                isFirst: i == 0,
                isLast: i == _fields.length - 1,
                onChanged: (f) => _update(i, f),
                onDelete: () => _delete(i),
                onDuplicate: () => _duplicate(i),
                onMove: (d) => _move(i, i + d),
                onMerge: () => _merge(i),
                onDescription: () => setState(() {
                  final r = _rows[i];
                  r.descriptionOn = !r.descriptionOn;
                  if (!r.descriptionOn) {
                    r.description.clear();
                    _update(i, _fields[i].copyWith(description: ''));
                  }
                }),
              ),
          ],
        ),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: TextButton.icon(
            onPressed: _add,
            icon: const Icon(Icons.add_rounded, size: 18),
            label: const Text('Add field'),
          ),
        ),
        if (widget.multipart && widget.tools.pickFile == null)
          const SimulationNote(noFilePickerNote),
      ],
    );
  }

  /// How many file rows share row [i]'s key, when it is the first of them.
  int _mergeCount(int i) {
    final f = _fields[i];
    if (!f.isFile || f.key.isEmpty) return 0;
    final same = [
      for (var j = 0; j < _fields.length; j++)
        if (_fields[j].isFile && _fields[j].key == f.key) j,
    ];
    return same.length > 1 && same.first == i ? same.length : 0;
  }
}

class _FieldRow extends StatefulWidget {
  const _FieldRow({
    super.key,
    required this.index,
    required this.row,
    required this.field,
    required this.duplicates,
    required this.mergeCount,
    required this.multipart,
    required this.tools,
    required this.isFirst,
    required this.isLast,
    required this.onChanged,
    required this.onDelete,
    required this.onDuplicate,
    required this.onMove,
    required this.onMerge,
    required this.onDescription,
  });

  final int index;
  final _Row row;
  final DioLensFormField field;
  final int duplicates;
  final int mergeCount;
  final bool multipart;
  final SimulationTools tools;
  final bool isFirst;
  final bool isLast;
  final ValueChanged<DioLensFormField> onChanged;
  final VoidCallback onDelete;
  final VoidCallback onDuplicate;
  final ValueChanged<int> onMove;
  final VoidCallback onMerge;
  final VoidCallback onDescription;

  @override
  State<_FieldRow> createState() => _FieldRowState();
}

class _FieldRowState extends State<_FieldRow> {
  _PickState _state = const _Idle();

  DioLensFormField get _f => widget.field;

  Future<void> _choose({int? replace}) async {
    setState(() => _state = const _Waiting());
    try {
      final result = await _pick(
        widget.tools,
        fieldKey: _f.key,
        multiple: replace == null,
      );
      if (!mounted || result == null) return;
      final files = [..._f.files];
      if (replace != null) {
        if (result.ok.isNotEmpty) files[replace] = result.ok.first;
      } else {
        files.addAll(result.ok);
      }
      final added = replace == null ? result.ok.length : 1;
      if (files.length > 1) widget.row.expanded = true;
      widget.onChanged(_f.copyWith(files: files));
      setState(
        () => _state = result.refused.isEmpty
            ? const _Idle()
            : _Refused(result.ok.isEmpty ? 0 : added, result.refused),
      );
    } catch (error, stack) {
      debugPrint('DioLens: the app\'s file picker failed: $error\n$stack');
      if (mounted) setState(() => _state = const _Failed());
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = DioLensTheme.of(context);
    final f = _f;
    final style = theme.monoTextStyle.copyWith(
      fontSize: 12.5,
      color: theme.text,
    );
    final canPick = widget.tools.pickFile != null;
    return Opacity(
      opacity: f.enabled ? 1 : 0.55,
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.fromLTRB(2, 2, 6, 8),
        decoration: BoxDecoration(
          color: theme.surface2,
          border: Border.all(color: theme.border),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                ReorderableDragStartListener(
                  index: widget.index,
                  child: Padding(
                    padding: const EdgeInsets.all(6),
                    child: Icon(
                      Icons.drag_indicator_rounded,
                      size: 18,
                      color: theme.textFaint,
                      semanticLabel: 'Reorder ${f.key}',
                    ),
                  ),
                ),
                Checkbox(
                  value: f.enabled,
                  visualDensity: VisualDensity.compact,
                  semanticLabel: 'Send field ${f.key}',
                  onChanged: (v) => widget.onChanged(f.copyWith(enabled: v)),
                ),
                Expanded(
                  child: TextField(
                    autocorrect: false,
                    smartQuotesType: SmartQuotesType.disabled,
                    smartDashesType: SmartDashesType.disabled,
                    controller: widget.row.key,
                    style: style,
                    textDirection: TextDirection.ltr,
                    decoration: InputDecoration(
                      isDense: true,
                      hintText: 'Key',
                      suffixText: widget.duplicates > 1
                          ? '×${widget.duplicates}'
                          : null,
                    ),
                    onChanged: (v) => widget.onChanged(f.copyWith(key: v)),
                  ),
                ),
                if (widget.multipart) ...[
                  const SizedBox(width: 6),
                  _TypeToggle(
                    isFile: f.isFile,
                    enabled: canPick || f.isFile,
                    onTap: () => widget.onChanged(
                      f.copyWith(
                        type: f.isFile
                            ? DioLensFormFieldType.text
                            : DioLensFormFieldType.file,
                      ),
                    ),
                  ),
                ],
                PopupMenuButton<String>(
                  tooltip: 'More for ${f.key.isEmpty ? 'field' : f.key}',
                  icon: Icon(
                    Icons.more_vert_rounded,
                    size: 18,
                    color: theme.textMuted,
                  ),
                  onSelected: (v) => switch (v) {
                    'desc' => widget.onDescription(),
                    'dup' => widget.onDuplicate(),
                    'up' => widget.onMove(-1),
                    'down' => widget.onMove(1),
                    _ => widget.onDelete(),
                  },
                  itemBuilder: (_) => [
                    PopupMenuItem(
                      value: 'desc',
                      child: Text(
                        widget.row.descriptionOn
                            ? 'Remove description'
                            : 'Add description',
                      ),
                    ),
                    const PopupMenuItem(
                      value: 'dup',
                      child: Text('Duplicate row'),
                    ),
                    if (!widget.isFirst)
                      const PopupMenuItem(value: 'up', child: Text('Move up')),
                    if (!widget.isLast)
                      const PopupMenuItem(
                        value: 'down',
                        child: Text('Move down'),
                      ),
                    const PopupMenuItem(
                      value: 'delete',
                      child: Text('Delete field'),
                    ),
                  ],
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsetsDirectional.only(start: 12),
              child: f.isFile
                  ? _files(theme, canPick)
                  : TextField(
                      autocorrect: false,
                      smartQuotesType: SmartQuotesType.disabled,
                      smartDashesType: SmartDashesType.disabled,
                      controller: widget.row.value,
                      style: style,
                      textDirection: TextDirection.ltr,
                      decoration: const InputDecoration(
                        isDense: true,
                        hintText: 'Value',
                      ),
                      onChanged: (v) => widget.onChanged(f.copyWith(value: v)),
                    ),
            ),
            if (widget.row.descriptionOn)
              Padding(
                padding: const EdgeInsetsDirectional.only(start: 12, top: 6),
                child: TextField(
                  autocorrect: false,
                  smartQuotesType: SmartQuotesType.disabled,
                  smartDashesType: SmartDashesType.disabled,
                  controller: widget.row.description,
                  style: TextStyle(fontSize: 12.5, color: theme.textMuted),
                  decoration: const InputDecoration(
                    isDense: true,
                    hintText: 'Description, shown only here',
                  ),
                  onChanged: (v) =>
                      widget.onChanged(f.copyWith(description: v)),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _files(DioLensTheme theme, bool canPick) {
    final files = _f.files;
    final waiting = _state is _Waiting;
    final children = <Widget>[];
    if (files.length > 1 && !widget.row.expanded) {
      final total = files.fold<int>(0, (n, x) => n + x.size);
      children.add(
        InkWell(
          onTap: () => setState(() => widget.row.expanded = true),
          borderRadius: BorderRadius.circular(8),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: Row(
              children: [
                Icon(Icons.attach_file_rounded, size: 16, color: theme.accent),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    '${files.length} files · ${FormatUtils.bytes(total)}',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: theme.text,
                    ),
                  ),
                ),
                Text(
                  'Show',
                  style: TextStyle(fontSize: 12, color: theme.accent),
                ),
              ],
            ),
          ),
        ),
      );
    } else {
      for (var j = 0; j < files.length; j++) {
        final x = files[j];
        children.add(
          _FilePill(
            file: x,
            canReplace: canPick && !waiting,
            onReplace: () => _choose(replace: j),
            onRemove: () {
              widget.onChanged(_f.copyWith(files: [...files]..removeAt(j)));
              setState(() => _state = const _Idle());
            },
          ),
        );
      }
    }
    children.add(
      Wrap(
        spacing: 8,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          if (waiting)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 8),
              child: Text('Waiting for files…'),
            )
          else
            TextButton.icon(
              onPressed: canPick ? () => _choose() : null,
              icon: Icon(
                files.isEmpty ? Icons.attach_file_rounded : Icons.add_rounded,
                size: 17,
              ),
              label: Text(
                files.isEmpty
                    ? (_state is _Failed ? 'Retry' : 'Choose files')
                    : 'Add files',
              ),
            ),
          if (files.length > 1 && widget.row.expanded)
            TextButton(
              onPressed: () => setState(() => widget.row.expanded = false),
              child: const Text('Collapse'),
            ),
          if (widget.mergeCount > 1)
            TextButton(
              onPressed: widget.onMerge,
              child: Text(
                'Merge ${widget.mergeCount} "${_f.key}" rows into one',
              ),
            ),
        ],
      ),
    );
    if (_state case _Refused(:final added, :final refused)) {
      children.add(
        SimulationNote(
          '${added > 0 ? '$added added · ' : ''}${refused.length} too large: '
          '${_refusedText(refused, widget.tools.maxFileBytes)}',
          warning: true,
        ),
      );
    }
    if (_state is _Failed) {
      children.add(
        const SimulationNote("Couldn't add the file", warning: true),
      );
    }
    if (!canPick && files.isEmpty) {
      children.add(
        Text(
          'No file · the app has no file picker',
          style: TextStyle(fontSize: 11.5, color: theme.textFaint),
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: children,
    );
  }
}

class _TypeToggle extends StatelessWidget {
  const _TypeToggle({
    required this.isFile,
    required this.enabled,
    required this.onTap,
  });

  final bool isFile;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = DioLensTheme.of(context);
    return Tooltip(
      message: enabled
          ? 'Field type ${isFile ? 'File' : 'Text'}. Tap to change'
          : 'Files need the app to provide onPickFile',
      child: InkWell(
        borderRadius: BorderRadius.circular(99),
        onTap: enabled ? onTap : null,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
          decoration: BoxDecoration(
            border: Border.all(
              color: enabled ? theme.borderStrong : theme.border,
            ),
            borderRadius: BorderRadius.circular(99),
          ),
          child: Text(
            isFile ? 'File' : 'Text',
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              color: enabled ? theme.text : theme.textFaint,
            ),
          ),
        ),
      ),
    );
  }
}

class _FilePill extends StatelessWidget {
  const _FilePill({
    required this.file,
    required this.canReplace,
    required this.onReplace,
    required this.onRemove,
  });

  final DioLensFormFile file;
  final bool canReplace;
  final VoidCallback onReplace;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final theme = DioLensTheme.of(context);
    final missing = file.isMissing;
    return Container(
      margin: const EdgeInsets.only(top: 6),
      padding: const EdgeInsets.fromLTRB(10, 6, 4, 6),
      decoration: BoxDecoration(
        color: missing ? theme.warningBackground : theme.surface,
        border: Border.all(
          color: missing ? theme.warning.withValues(alpha: 0.5) : theme.border,
        ),
        borderRadius: BorderRadius.circular(9),
      ),
      child: Row(
        children: [
          Icon(
            missing ? Icons.warning_amber_rounded : _fileIcon(file.contentType),
            size: 18,
            color: missing ? theme.warning : theme.textMuted,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  file.fileName,
                  overflow: TextOverflow.ellipsis,
                  style: theme.monoTextStyle.copyWith(
                    fontSize: 12,
                    color: theme.text,
                  ),
                ),
                Text(
                  missing
                      ? 'Missing after import · choose it again'
                      : '${FormatUtils.bytes(file.size)} · ${file.contentType}',
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11,
                    color: missing ? theme.warning : theme.textFaint,
                  ),
                ),
              ],
            ),
          ),
          if (canReplace)
            TextButton(onPressed: onReplace, child: const Text('Replace')),
          IconButton(
            tooltip: 'Remove ${file.fileName}',
            visualDensity: VisualDensity.compact,
            onPressed: onRemove,
            icon: Icon(Icons.close_rounded, size: 17, color: theme.danger),
          ),
        ],
      ),
    );
  }
}
