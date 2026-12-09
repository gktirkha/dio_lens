import 'dart:convert';
import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../../../core/widgets/dio_lens_confirm_dialog.dart';
import '../../../../core/widgets/dio_lens_icon_button.dart';
import '../../../../core/widgets/dio_lens_sheet_route.dart';
import '../../../../theme/dio_lens_theme.dart';
import '../../../../theme/dio_lens_theme_scope.dart';
import '../../../graphql/domain/entities/graphql_payload.dart';
import '../../../request_detail/domain/entities/request_detail_entity.dart';
import '../../../settings/domain/entities/dio_lens_settings.dart';
import '../../../settings/presentation/widgets/settings_widgets.dart';
import '../../data/dio_lens_simulation_store.dart';
import '../../domain/entities/dio_lens_simulation_rule.dart';
import '../../domain/utils/simulation_labels.dart';
import '../widgets/simulation_body_editor.dart';
import '../widgets/simulation_editor_fields.dart';
import '../widgets/simulation_graphql_fields.dart';
import '../widgets/simulation_request_section.dart';
import '../widgets/simulation_widgets.dart';
import '../../../../core/utils/http_methods.dart';

/// The request a new rule starts from: its method, host, path and query.
@immutable
class SimulationSeed {
  /// Creates a seed.
  const SimulationSeed({
    required this.method,
    required this.host,
    required this.path,
    this.query = '',
    this.scheme = 'https',
    this.requestId,
    this.requestHeaders = const {},
    this.responseHeaders = const {},
    this.operation,
    this.variables = const {},
    this.hasUploads = false,
  });

  /// The seed of a captured request.
  factory SimulationSeed.fromRequest(RequestDetailEntity request) =>
      SimulationSeed(
        method: request.method,
        host: request.host,
        path: request.path,
        query: request.query ?? '',
        scheme: request.uri.scheme.isEmpty ? 'https' : request.uri.scheme,
        requestId: request.id,
        requestHeaders: request.requestHeaders,
        responseHeaders: request.responseHeaders,
        operation: switch (request.graphql) {
          final g? => (type: g.type, name: g.name),
          null => null,
        },
        variables: _variablesOf(request),
        hasUploads: request.graphql?.hasUploads ?? false,
      );

  /// The seed of an existing rule's match.
  factory SimulationSeed.fromMatch(DioLensSimulationMatch match) =>
      SimulationSeed(
        method: match.method == DioLensSimulationMatch.anyMethod
            ? 'GET'
            : match.method,
        host: match.host,
        path: match.path == DioLensSimulationMatch.anyPath ? '/' : match.path,
        query: match.query ?? '',
        operation: match.operationType == null && match.operationName == null
            ? null
            : (type: match.operationType ?? 'query', name: match.operationName),
      );

  /// The GraphQL variables [request] sent, each as JSON text.
  static Map<String, String> _variablesOf(RequestDetailEntity request) {
    final graphql = request.graphql;
    if (graphql == null) return const {};
    final payload = GraphQLPayload.read(
      uri: request.uri,
      body: request.requestBody,
      contentType: request.requestContentType,
      keys: graphql.keys,
    );
    return {
      for (final e
          in payload?.variables?.entries ?? <MapEntry<String, dynamic>>[])
        e.key: jsonEncode(e.value),
    };
  }

  /// Upper-case method.
  final String method;

  /// Host.
  final String host;

  /// Path.
  final String path;

  /// Query without `?`.
  final String query;

  /// `https` or `http`.
  final String scheme;

  /// Headers the app sent; empty without a captured request.
  final Map<String, String> requestHeaders;

  /// Headers the server answered with; empty without a captured request.
  final Map<String, String> responseHeaders;

  /// The GraphQL operation; null when the request is not GraphQL.
  final DioLensGraphQLOperation? operation;

  /// The GraphQL variables sent, as JSON text; empty without any.
  final Map<String, String> variables;

  /// Whether the request uploaded files.
  final bool hasUploads;

  /// Query parameters, decoded, the last value of each name.
  Map<String, String> get queryParameters => {
    for (final (k, v) in DioLensRequestRewrite.queryPairs(uri)) k: v,
  };

  /// Id of the captured request.
  final String? requestId;

  /// The request URL.
  Uri get uri => Uri(
    scheme: scheme,
    host: host,
    path: path,
    query: query.isEmpty ? null : query,
  );
}

/// Opens the rule editor over the current Dio Lens page: [rule] to edit it,
/// or a new rule made from [seed] (or empty). [confirmsDelete] says whether
/// deleting asks first.
Future<void> showSimulationEditor(
  BuildContext context, {
  required DioLensSimulationStore store,
  DioLensSimulationRule? rule,
  SimulationSeed? seed,
  bool confirmsDelete = false,
}) {
  final themeController = DioLensThemeScope.controllerOf(context);
  final mode = DioLensThemeScope.modeOf(context);
  return Navigator.of(context).push(
    DioLensSheetRoute<void>(
      barrierLabel: MaterialLocalizations.of(context).scrimLabel,
      builder: (_) => DioLensThemeScope(
        controller: themeController,
        mode: mode,
        child: SimulationEditorSheet(
          store: store,
          rule: rule,
          seed: seed,
          confirmsDelete: confirmsDelete,
        ),
      ),
    ),
  );
}

/// Which requests a rule matches, as picked in the editor.
enum SimulationMatchPreset {
  /// Method, host, path and query.
  request,

  /// Method, host and path; any query.
  endpoint,

  /// Host and path; any method.
  path,

  /// Every request to the host.
  host,
}

/// Which GraphQL requests a rule matches, as picked in the editor.
enum _GraphQLPreset {
  /// The operation: type and name.
  operation,

  /// Any operation of its type.
  type,

  /// Any GraphQL request to the endpoint.
  any,
}

/// Edits a simulation rule: which requests it matches, what happens, the
/// delay and how often it applies.
class SimulationEditorSheet extends StatefulWidget {
  /// Creates the editor.
  const SimulationEditorSheet({
    super.key,
    required this.store,
    this.rule,
    this.seed,
    this.confirmsDelete = false,
  });

  /// Where the rule is saved.
  final DioLensSimulationStore store;

  /// The rule to edit; null makes a new one.
  final DioLensSimulationRule? rule;

  /// The request a new rule starts from.
  final SimulationSeed? seed;

  /// Whether Delete asks first.
  final bool confirmsDelete;

  @override
  State<SimulationEditorSheet> createState() => _SimulationEditorSheetState();
}

class _SimulationEditorSheetState extends State<SimulationEditorSheet> {
  late DioLensSimulationRule _draft;
  late final bool _isNew = widget.rule == null;
  late SimulationSeed? _seed;
  SimulationMatchPreset? _preset;
  _GraphQLPreset? _graphqlPreset;
  bool _advanced = false;
  bool _headersOpen = false;
  bool _nameEdited = false;
  bool _statusPending = false;

  late final TextEditingController _name;
  late final TextEditingController _host;
  late final TextEditingController _path;
  late final TextEditingController _client;
  late final TextEditingController _operationName;

  static const _methods = [DioLensSimulationMatch.anyMethod, ...httpMethods];

  @override
  void initState() {
    super.initState();
    final rule = widget.rule;
    _seed =
        widget.seed ??
        (rule == null ? null : SimulationSeed.fromMatch(rule.match));
    if (rule != null) {
      _draft = rule;
      _nameEdited = true;
      _preset = _presetOf(rule.match);
    } else {
      final seed = _seed;
      final match = seed == null
          ? const DioLensSimulationMatch(host: '')
          : _matchFor(SimulationMatchPreset.endpoint, seed, ids: false);
      _draft = DioLensSimulationRule(
        id: widget.store.newRuleId(),
        name: '',
        match: match,
        statusCode: 500,
        sourceRequestId: seed?.requestId,
      );
      _preset = seed == null ? null : SimulationMatchPreset.endpoint;
      _advanced = seed == null;
      if (seed?.operation != null) {
        _graphqlPreset = _GraphQLPreset.operation;
        _draft = _draft.copyWith(
          kind: DioLensSimulationKind.graphql,
          match: _graphqlMatchFor(_GraphQLPreset.operation, seed!),
          behavior: DioLensSimulationBehavior.mockResponse,
          statusCode: 200,
          bodyType: DioLensSimulatedBodyType.json,
          graphqlErrors: const [
            DioLensGraphQLError(
              message: 'Simulated error',
              code: 'INTERNAL_SERVER_ERROR',
            ),
          ],
        );
      }
      _draft = _draft.copyWith(name: _defaultName(_draft.match));
    }
    _name = TextEditingController(text: _draft.name);
    _host = TextEditingController(text: _draft.match.host);
    _path = TextEditingController(text: _draft.match.path);
    _client = TextEditingController(text: _draft.match.client ?? '');
    _operationName = TextEditingController(
      text: _draft.match.operationName ?? '',
    );
    if (rule != null && rule.isGraphQL && _seed?.operation != null) {
      _graphqlPreset = _graphqlPresetOf(rule.match);
    }
  }

  @override
  void dispose() {
    _name.dispose();
    _host.dispose();
    _path.dispose();
    _client.dispose();
    _operationName.dispose();
    super.dispose();
  }

  static SimulationMatchPreset _presetOf(DioLensSimulationMatch m) {
    if (m.query != null) return SimulationMatchPreset.request;
    final anyMethod = m.method == DioLensSimulationMatch.anyMethod;
    if (anyMethod && m.path == DioLensSimulationMatch.anyPath) {
      return SimulationMatchPreset.host;
    }
    if (anyMethod) return SimulationMatchPreset.path;
    return SimulationMatchPreset.endpoint;
  }

  static DioLensSimulationMatch _matchFor(
    SimulationMatchPreset preset,
    SimulationSeed seed, {
    required bool ids,
  }) {
    final path = ids
        ? DioLensSimulationMatch.wildcardIds(seed.path)
        : seed.path;
    return switch (preset) {
      SimulationMatchPreset.request => DioLensSimulationMatch(
        method: seed.method,
        host: seed.host,
        path: path,
        query: seed.query,
        treatIdsAsWildcards: ids,
      ),
      SimulationMatchPreset.endpoint => DioLensSimulationMatch(
        method: seed.method,
        host: seed.host,
        path: path,
        treatIdsAsWildcards: ids,
      ),
      SimulationMatchPreset.path => DioLensSimulationMatch(
        host: seed.host,
        path: path,
        treatIdsAsWildcards: ids,
      ),
      SimulationMatchPreset.host => DioLensSimulationMatch(host: seed.host),
    };
  }

  static _GraphQLPreset? _graphqlPresetOf(DioLensSimulationMatch m) {
    final name = (m.operationName ?? '').trim().isNotEmpty;
    final type = (m.operationType ?? '').isNotEmpty;
    if (name) return _GraphQLPreset.operation;
    if (type) return _GraphQLPreset.type;
    return _GraphQLPreset.any;
  }

  static DioLensSimulationMatch _graphqlMatchFor(
    _GraphQLPreset preset,
    SimulationSeed seed,
  ) {
    final base = DioLensSimulationMatch(
      host: seed.host,
      path: seed.path,
      graphqlOnly: true,
    );
    final op = seed.operation;
    return switch (preset) {
      _GraphQLPreset.operation when op != null => base.copyWith(
        operationType: op.type,
        operationName: op.name,
      ),
      _GraphQLPreset.type when op != null => base.copyWith(
        operationType: op.type,
      ),
      _ => base,
    };
  }

  void _pickGraphQLPreset(_GraphQLPreset preset) {
    final seed = _seed;
    if (seed == null) return;
    _graphqlPreset = preset;
    final match = _graphqlMatchFor(preset, seed);
    _operationName.text = match.operationName ?? '';
    _setMatch(match.copyWith(client: _draft.match.client));
  }

  /// Switches the rule between HTTP and GraphQL.
  void _setKind(DioLensSimulationKind kind) {
    if (kind == _draft.kind) return;
    final seed = _seed;
    if (kind == DioLensSimulationKind.graphql) {
      final preset = seed?.operation == null ? null : _GraphQLPreset.operation;
      _graphqlPreset = preset;
      final match = preset != null
          ? _graphqlMatchFor(
              preset,
              seed!,
            ).copyWith(client: _draft.match.client)
          : _draft.match.copyWith(graphqlOnly: true);
      _operationName.text = match.operationName ?? '';
      setState(() {
        _draft = _draft.copyWith(kind: kind);
        if (_draft.behavior == DioLensSimulationBehavior.mockResponse) {
          _draft = _draft.copyWith(bodyType: DioLensSimulatedBodyType.json);
        }
      });
      _setMatch(match);
    } else {
      _graphqlPreset = null;
      _operationName.text = '';
      setState(() => _draft = _draft.copyWith(kind: kind));
      _setMatch(
        _draft.match.copyWith(
          graphqlOnly: false,
          clearOperationType: true,
          clearOperationName: true,
        ),
      );
    }
  }

  /// Operation names offered: the request's and the other rules'.
  List<String> get _operationSuggestions {
    final names = <String>[];
    void add(String? n) {
      if (n != null && n.trim().isNotEmpty && !names.contains(n.trim())) {
        names.add(n.trim());
      }
    }

    add(_seed?.operation?.name);
    for (final r in widget.store.state.value.rules) {
      add(r.match.operationName);
    }
    return names;
  }

  static String _defaultName(DioLensSimulationMatch m) {
    if (m.isGraphQL) {
      final op = m.operationLabel;
      return op == 'GraphQL' ? 'GraphQL ${m.path}' : op;
    }
    final method = m.method == DioLensSimulationMatch.anyMethod
        ? ''
        : '${m.method} ';
    final path = m.path == DioLensSimulationMatch.anyPath
        ? '${m.host}/*'
        : m.path;
    return '$method$path';
  }

  /// Applies [match]. [syncFields] writes it into the Host and Path fields;
  /// false while the user types in them, so their text stays as typed.
  void _setMatch(DioLensSimulationMatch match, {bool syncFields = true}) {
    if (match.client == null && _draft.match.client != null) {
      match = match.copyWith(client: _draft.match.client);
    }
    setState(() {
      _draft = _draft.copyWith(match: match);
      if (!_nameEdited) {
        _draft = _draft.copyWith(name: _defaultName(match));
        _name.text = _draft.name;
      }
      if (syncFields) {
        if (_host.text != match.host) _host.text = match.host;
        if (_path.text != match.path) _path.text = match.path;
      }
    });
  }

  void _pickPreset(SimulationMatchPreset preset) {
    final seed = _seed;
    if (seed == null) return;
    _preset = preset;
    _setMatch(_matchFor(preset, seed, ids: _draft.match.treatIdsAsWildcards));
  }

  void _setBehavior(DioLensSimulationBehavior behavior) {
    setState(() {
      var d = _draft.copyWith(behavior: behavior);
      final keepReal = d.canKeepRealStatus;
      if (!keepReal && d.statusCode == null) {
        d = d.copyWith(
          statusCode: behavior == DioLensSimulationBehavior.httpError
              ? 500
              : 200,
        );
      }
      if (behavior == DioLensSimulationBehavior.realResponse &&
          _draft.behavior != behavior) {
        d = d.copyWith(clearStatusCode: true);
      }
      if (behavior == DioLensSimulationBehavior.httpError &&
          !d.bodyType.isText) {
        d = d.copyWith(bodyType: DioLensSimulatedBodyType.none);
      }
      if (behavior == DioLensSimulationBehavior.mockResponse &&
          d.bodyType == DioLensSimulatedBodyType.none) {
        d = d.copyWith(bodyType: DioLensSimulatedBodyType.json);
      }
      _draft = d;
    });
  }

  String? get _problem {
    if (_draft.match.host.trim().isEmpty) return 'Add a host to match';
    if (_statusPending &&
        _draft.behavior != DioLensSimulationBehavior.networkFailure) {
      return 'Type a status code from 100 to 599';
    }
    if (!_draft.changesSomething) {
      return 'Change the request, the status, a header or add a delay';
    }
    return null;
  }

  void _save() {
    if (_problem != null) return;
    final rule = _draft.trimmed.copyWith(
      name: _draft.name.trim().isEmpty
          ? _defaultName(_draft.match)
          : _draft.name.trim(),
    );
    widget.store.save(rule);
    Navigator.of(context).pop();
    ScaffoldMessenger.maybeOf(context)
      ?..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            rule.enabled ? 'Simulating ${rule.match.label}' : 'Rule saved',
          ),
          duration: const Duration(milliseconds: 1600),
        ),
      );
  }

  Future<void> _delete() async {
    if (widget.confirmsDelete &&
        !await showDioLensConfirmDialog(
          context,
          title: 'Delete simulation?',
          message: 'Delete ${_draft.name}? This cannot be undone.',
          action: 'Delete',
        )) {
      return;
    }
    widget.store.delete(_draft.id);
    if (mounted) Navigator.of(context).pop();
  }

  void _duplicate() {
    widget.store.save(_draft);
    widget.store.duplicate(_draft.id);
    Navigator.of(context).pop();
  }

  Map<String, String> get _autoHeaders {
    if (_draft.callsServer ||
        _draft.behavior == DioLensSimulationBehavior.networkFailure) {
      return const {};
    }
    if (_draft.behavior == DioLensSimulationBehavior.malformedBody) {
      return {
        'Content-Type': _draft.malformedBody == DioLensMalformedBody.html
            ? 'text/html; charset=utf-8'
            : 'application/json; charset=utf-8',
        'Content-Length':
            '${utf8Length(malformedBodyLabel(_draft.malformedBody).body)}',
      };
    }
    final body = _draft.responseBody;
    final type = switch (body.type) {
      DioLensSimulatedBodyType.file => body.file?.contentType,
      DioLensSimulatedBodyType.multipart =>
        'multipart/form-data; boundary=<generated>',
      _ => body.type.contentType,
    };
    final length = switch (body.type) {
      DioLensSimulatedBodyType.none => '0',
      DioLensSimulatedBodyType.file => '${body.file?.size ?? 0}',
      DioLensSimulatedBodyType.multipart => 'set when sent',
      DioLensSimulatedBodyType.urlEncoded =>
        '${utf8Length(body.sentFields.where((f) => !f.isFile).map((f) => '${Uri.encodeQueryComponent(f.key)}=${Uri.encodeQueryComponent(f.value)}').join('&'))}',
      _ => '${utf8Length(body.text)}',
    };
    return {'Content-Type': ?type, 'Content-Length': length};
  }

  List<String> get _hostSuggestions {
    final hosts = <String>[];
    for (final r in widget.store.state.value.rules) {
      for (final h in [r.match.host, r.request.redirectHost]) {
        if (h.isNotEmpty && !hosts.contains(h)) hosts.add(h);
      }
    }
    return hosts;
  }

  String _template(DioLensSimulatedBodyType type) {
    // Only an error gets a ready-made body; a mock starts empty.
    if (_draft.behavior != DioLensSimulationBehavior.httpError) return '';
    final status = _draft.statusCode ?? 500;
    final reason = statusReason(status);
    return switch (type) {
      DioLensSimulatedBodyType.json =>
        const JsonEncoder.withIndent('  ').convert({
          'error': {
            'code': reason
                .toUpperCase()
                .replaceAll(RegExp('[^A-Z]+'), '_')
                .replaceAll(RegExp(r'^_|_$'), ''),
            'message': reason,
          },
        }),
      DioLensSimulatedBodyType.text => '$status $reason',
      DioLensSimulatedBodyType.html =>
        '<html><body><h1>$status $reason</h1></body></html>',
      _ => '',
    };
  }

  static int utf8Length(String s) => const Utf8Encoder().convert(s).length;

  @override
  Widget build(BuildContext context) {
    final theme = DioLensTheme.of(context);
    final height = MediaQuery.sizeOf(context).height;
    final keyboard = MediaQuery.viewInsetsOf(context).bottom;
    return Padding(
      padding: EdgeInsets.only(bottom: keyboard),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: keyboard > 0 ? height - keyboard : height * 0.94,
        ),
        child: Material(
          color: theme.surface,
          shape: RoundedRectangleBorder(
            side: BorderSide(color: theme.border),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(22)),
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  margin: const EdgeInsets.only(top: 10, bottom: 2),
                  decoration: BoxDecoration(
                    color: theme.borderStrong,
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
              ),
              _Head(
                title: _isNew ? 'Simulate' : _draft.name,
                subtitle: _isNew ? 'New rule' : 'Edit rule',
                enabled: _draft.enabled,
                onEnabled: (v) =>
                    setState(() => _draft = _draft.copyWith(enabled: v)),
              ),
              Flexible(child: _body(context)),
              _footer(context),
            ],
          ),
        ),
      ),
    );
  }

  /// Whether the picked status has no body (204 No Content, 304 Not
  /// Modified).
  bool get _noBody => _draft.statusCode == 204 || _draft.statusCode == 304;

  DioLensSettings get _settings =>
      widget.store.tools.settings?.call() ?? const DioLensSettings();

  bool _uiRedacted(String name) => _settings.isHeaderRedacted(name);

  /// Why a response header edit may not do what is expected.
  String? _headerWarning(DioLensHeaderEdit e) {
    if (!e.enabled || e.op == DioLensHeaderOp.remove) return null;
    final name = e.name.trim().toLowerCase();
    final d = _draft;
    final madeUp = !d.callsServer;
    if (name == 'content-type') {
      final declared = _kindOf(e.value);
      final actual = !madeUp
          ? null
          : d.behavior == DioLensSimulationBehavior.malformedBody
          ? (d.malformedBody == DioLensMalformedBody.html ? 'html' : 'json')
          : _bodyKind(d.bodyType);
      if (declared != null && actual != null && declared != actual) {
        return 'Content-Type says ${_kindLabel[declared]} but the body is '
            '${_kindLabel[actual]}. Fine for testing parse errors.';
      }
    }
    if (name == 'content-length' && madeUp) {
      final bytes = _autoHeaders['Content-Length'];
      if (bytes != null &&
          int.tryParse(bytes) != null &&
          bytes != e.value.trim()) {
        return "Content-Length doesn't match the body ($bytes bytes).";
      }
    }
    if (name == 'location') {
      final status = d.statusCode;
      if (status == null || (status != 201 && (status < 300 || status > 399))) {
        return 'Location without a 3xx or 201 status is ignored by most '
            'clients.';
      }
    }
    return null;
  }

  static const _kindLabel = {
    'json': 'JSON',
    'html': 'HTML',
    'text': 'text',
    'urlEncoded': 'a URL-encoded form',
    'multipart': 'a multipart form',
  };

  static String? _kindOf(String contentType) {
    final v = contentType.toLowerCase();
    if (v.contains('json')) return 'json';
    if (v.contains('html')) return 'html';
    if (v.contains('x-www-form')) return 'urlEncoded';
    if (v.contains('multipart')) return 'multipart';
    if (v.contains('text/')) return 'text';
    return null;
  }

  static String? _bodyKind(DioLensSimulatedBodyType type) => switch (type) {
    DioLensSimulatedBodyType.json => 'json',
    DioLensSimulatedBodyType.html => 'html',
    DioLensSimulatedBodyType.text => 'text',
    DioLensSimulatedBodyType.urlEncoded => 'urlEncoded',
    DioLensSimulatedBodyType.multipart => 'multipart',
    _ => null,
  };

  Widget _body(BuildContext context) {
    final theme = DioLensTheme.of(context);
    final d = _draft;
    final network = d.behavior == DioLensSimulationBehavior.networkFailure;
    final conflict = _conflict();
    // One column, not a lazy list: fields scrolled out of view (e.g. when
    // the keyboard opens) keep their state.
    return SingleChildScrollView(
      key: const PageStorageKey('editor'),
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_attention case final note?) ...[
            const SizedBox(height: 8),
            SimulationNote(note, warning: true),
          ],
          const SimulationFieldLabel('Rule name'),
          TextField(
            controller: _name,
            decoration: const InputDecoration(isDense: true),
            onChanged: (v) {
              _nameEdited = true;
              _draft = _draft.copyWith(name: v);
            },
          ),
          const SimulationSectionLabel('Which requests'),
          SimulationSegmented<DioLensSimulationKind>(
            options: DioLensSimulationKind.values,
            selected: d.kind,
            labelOf: (k) => switch (k) {
              DioLensSimulationKind.http => 'HTTP',
              DioLensSimulationKind.graphql => 'GraphQL',
            },
            onChanged: _setKind,
          ),
          const SizedBox(height: 8),
          if (d.isGraphQL) ..._graphqlMatch(theme),
          if (_seed case final seed? when !d.isGraphQL)
            for (final preset in SimulationMatchPreset.values)
              SimulationChoiceCard(
                title: switch (preset) {
                  SimulationMatchPreset.request => 'This request',
                  SimulationMatchPreset.endpoint => 'This endpoint',
                  SimulationMatchPreset.path => 'This path, any method',
                  SimulationMatchPreset.host => 'Whole host',
                },
                badge: preset == SimulationMatchPreset.endpoint
                    ? 'Default'
                    : null,
                subtitle: _matchFor(
                  preset,
                  seed,
                  ids: d.match.treatIdsAsWildcards,
                ).label,
                monoSubtitle: true,
                selected: _preset == preset,
                onTap: () => _pickPreset(preset),
              ),
          _Disclosure(
            label: 'Advanced',
            open: _advanced,
            onTap: () => setState(() => _advanced = !_advanced),
          ),
          if (_advanced) ...[
            const SimulationFieldLabel('Method'),
            SettingsSelect<String>(
              value: d.match.method,
              options: _methods,
              labelOf: (m) => m == DioLensSimulationMatch.anyMethod ? 'Any' : m,
              onChanged: (m) {
                _preset = null;
                _setMatch(d.match.copyWith(method: m));
              },
              semanticLabel: 'Method',
            ),
            const SimulationFieldLabel('Host'),
            TextField(
              autocorrect: false,
              smartQuotesType: SmartQuotesType.disabled,
              smartDashesType: SmartDashesType.disabled,
              controller: _host,
              keyboardType: TextInputType.url,
              textDirection: TextDirection.ltr,
              style: theme.monoTextStyle.copyWith(fontSize: 13),
              decoration: const InputDecoration(
                isDense: true,
                hintText: 'api.example.com',
              ),
              onChanged: (v) {
                _preset = null;
                _setMatch(
                  _draft.match.copyWith(host: v.trim()),
                  syncFields: false,
                );
              },
            ),
            const SimulationFieldLabel('Path'),
            TextField(
              autocorrect: false,
              smartQuotesType: SmartQuotesType.disabled,
              smartDashesType: SmartDashesType.disabled,
              controller: _path,
              keyboardType: TextInputType.url,
              textDirection: TextDirection.ltr,
              style: theme.monoTextStyle.copyWith(fontSize: 13),
              decoration: const InputDecoration(
                isDense: true,
                hintText: '/v1/users/*  (* matches one segment)',
              ),
              onChanged: (v) {
                _preset = null;
                _setMatch(
                  _draft.match.copyWith(
                    path: v.trim().isEmpty ? '*' : v.trim(),
                  ),
                  syncFields: false,
                );
              },
            ),
            SettingsRow(
              title: 'Treat IDs as wildcards',
              description: 'Numbers and UUIDs in the path match any value',
              control: DioLensSwitch(
                value: d.match.treatIdsAsWildcards,
                semanticLabel: 'Treat IDs as wildcards',
                onChanged: (v) {
                  final seed = _seed;
                  if (seed != null && _preset != null) {
                    _setMatch(_matchFor(_preset!, seed, ids: v));
                  } else {
                    _setMatch(
                      d.match.copyWith(
                        treatIdsAsWildcards: v,
                        path: v
                            ? DioLensSimulationMatch.wildcardIds(d.match.path)
                            : d.match.path,
                      ),
                    );
                  }
                },
              ),
            ),
            SimulationFieldLabel(
              'Client name',
              trailing: Text(
                'Optional',
                style: TextStyle(fontSize: 11, color: theme.textFaint),
              ),
            ),
            TextField(
              autocorrect: false,
              smartQuotesType: SmartQuotesType.disabled,
              smartDashesType: SmartDashesType.disabled,
              controller: _client,
              textDirection: TextDirection.ltr,
              style: theme.monoTextStyle.copyWith(fontSize: 13),
              decoration: const InputDecoration(
                isDense: true,
                hintText: 'Any client',
                helperText: 'Matches DioLensInterceptor(name:)',
              ),
              onChanged: (v) => setState(
                () => _draft = _draft.copyWith(
                  match: DioLensSimulationMatch(
                    method: _draft.match.method,
                    host: _draft.match.host,
                    path: _draft.match.path,
                    query: _draft.match.query,
                    treatIdsAsWildcards: _draft.match.treatIdsAsWildcards,
                    client: v.trim().isEmpty ? null : v.trim(),
                    graphqlOnly: _draft.match.graphqlOnly,
                    operationType: _draft.match.operationType,
                    operationName: _draft.match.operationName,
                  ),
                ),
              ),
            ),
          ],
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              _matchCount(),
              style: TextStyle(fontSize: 11.5, color: theme.textFaint),
            ),
          ),
          const SizedBox(height: 12),
          SimulationRequestSection(
            rewrite: d.request,
            original: (_seed ?? SimulationSeed.fromMatch(d.match)).uri,
            method: _seed?.method ?? 'GET',
            pathPattern: d.match.path,
            madeUp: !d.callsServer,
            hostSuggestions: _hostSuggestions,
            tools: widget.store.tools,
            requestHeaderSuggestions: headerSuggestions(
              _settings.suggestedRequestHeaders,
            ),
            originalHeaders: _seed?.requestHeaders ?? const {},
            originalQuery: _seed?.queryParameters ?? const {},
            isRedacted: _uiRedacted,
            onChanged: (rw) =>
                setState(() => _draft = _draft.copyWith(request: rw)),
          ),
          if (d.isGraphQL && d.callsServer) ...[
            const SimulationFieldLabel('GraphQL variables'),
            SimulationHeaderEditor(
              edits: d.request.variables,
              kind: SimulationEditKind.variables,
              original: _seed?.variables ?? const {},
              onChanged: (e) => setState(
                () => _draft = _draft.copyWith(
                  request: _draft.request.copyWith(variables: e),
                ),
              ),
            ),
            const SimulationFieldLabel('Send as'),
            SimulationGraphQLSendAs(
              sendAs: d.request.sendAs,
              hasUploads: _seed?.hasUploads ?? false,
              onChanged: (a) => setState(
                () => _draft = _draft.copyWith(
                  request: a == null
                      ? _draft.request.copyWith(clearSendAs: true)
                      : _draft.request.copyWith(sendAs: a),
                ),
              ),
            ),
          ],
          const SimulationSectionLabel('What happens'),
          _BehaviorGrid(selected: d.behavior, onChanged: _setBehavior),
          if (network) ..._networkPanel(theme) else ..._responsePanel(),
          const SimulationSectionLabel('Delay'),
          ..._delaySection(theme),
          const SimulationSectionLabel('Apply'),
          ..._applySection(theme),
          if (conflict != null) ...[
            const SizedBox(height: 12),
            SimulationNote(conflict, warning: true),
          ],
        ],
      ),
    );
  }

  List<Widget> _graphqlMatch(DioLensTheme theme) {
    final d = _draft;
    final seed = _seed;
    final op = seed?.operation;
    return [
      if (seed != null && op != null)
        for (final preset in _GraphQLPreset.values)
          SimulationChoiceCard(
            title: switch (preset) {
              _GraphQLPreset.operation =>
                op.name == null
                    ? 'This anonymous ${op.type}'
                    : 'This operation',
              _GraphQLPreset.type => 'Any ${op.type}',
              _GraphQLPreset.any => 'Any GraphQL request',
            },
            badge: preset == _GraphQLPreset.operation ? 'Default' : null,
            subtitle: _graphqlMatchFor(preset, seed).label,
            monoSubtitle: true,
            selected: _graphqlPreset == preset,
            onTap: () => _pickGraphQLPreset(preset),
          ),
      const SimulationFieldLabel('Operation type'),
      SimulationSegmented<String?>(
        options: const [null, 'query', 'mutation'],
        selected: d.match.operationType,
        labelOf: (t) => t ?? 'Any',
        onChanged: (t) {
          _graphqlPreset = null;
          _setMatch(
            t == null
                ? d.match.copyWith(clearOperationType: true)
                : d.match.copyWith(operationType: t),
          );
        },
      ),
      SimulationFieldLabel(
        'Operation name',
        trailing: Text(
          'Optional',
          style: TextStyle(fontSize: 11, color: theme.textFaint),
        ),
      ),
      TextField(
        autocorrect: false,
        smartQuotesType: SmartQuotesType.disabled,
        smartDashesType: SmartDashesType.disabled,
        controller: _operationName,
        textDirection: TextDirection.ltr,
        style: theme.monoTextStyle.copyWith(fontSize: 13),
        decoration: const InputDecoration(
          isDense: true,
          hintText: 'Any operation',
          helperText: 'Matched exactly, e.g. GetUser',
        ),
        onChanged: (v) {
          _graphqlPreset = null;
          _setMatch(
            v.trim().isEmpty
                ? _draft.match.copyWith(clearOperationName: true)
                : _draft.match.copyWith(operationName: v.trim()),
            syncFields: false,
          );
        },
      ),
      if (_operationSuggestions
              .where((n) => n != d.match.operationName)
              .toList()
          case final names when names.isNotEmpty) ...[
        const SizedBox(height: 6),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (final n in names)
              ActionChip(
                label: Text(n, textDirection: TextDirection.ltr),
                visualDensity: VisualDensity.compact,
                onPressed: () {
                  _graphqlPreset = null;
                  _operationName.text = n;
                  _setMatch(_draft.match.copyWith(operationName: n));
                },
              ),
          ],
        ),
      ],
    ];
  }

  String? get _attention {
    final redacted = _draft.redactedValues;
    final missing = _draft.missingFiles.length;
    final bits = [
      if (redacted > 0)
        'Fill in $redacted redacted ${redacted == 1 ? 'value' : 'values'}',
      if (missing > 0)
        'Choose $missing missing ${missing == 1 ? 'file' : 'files'}',
    ];
    return bits.isEmpty ? null : '${bits.join(' · ')} from the import.';
  }

  String _matchCount() {
    if (_draft.match.host.isEmpty) return 'Add a host to match requests';
    return 'Matches ${_draft.match.label}';
  }

  String? _conflict() {
    final others = widget.store.overlapping(_draft);
    if (others.isEmpty) return null;
    final other = others.first;
    final mine = _draft.match.specificity;
    final theirs = other.match.specificity;
    final state = other.enabled ? '' : ', which is off';
    final verdict = mine > theirs
        ? 'This rule is more specific and wins.'
        : mine < theirs
        ? 'That rule is more specific and wins for the requests both match.'
        : 'Both are equally specific, so the newer one wins.';
    final more = others.length > 1 ? ' (and ${others.length - 1} more)' : '';
    return 'Also matched by ${other.name}$state '
        '(${other.match.label})$more. $verdict';
  }

  List<Widget> _networkPanel(DioLensTheme theme) => [
    const SizedBox(height: 4),
    const SimulationNote(
      'No response reaches the app, so there is no status code',
    ),
    for (final failure in DioLensNetworkFailure.values) ...[
      SimulationChoiceCard(
        title: networkFailureLabel(failure).title,
        subtitle: networkFailureLabel(failure).description,
        icon: switch (failure) {
          DioLensNetworkFailure.connectionTimeout =>
            Icons.hourglass_empty_rounded,
          DioLensNetworkFailure.sendTimeout => Icons.upload_rounded,
          DioLensNetworkFailure.receiveTimeout => Icons.schedule_rounded,
          DioLensNetworkFailure.connectionError => Icons.wifi_off_rounded,
          DioLensNetworkFailure.badCertificate => Icons.lock_outline_rounded,
          DioLensNetworkFailure.cancel => Icons.block_rounded,
        },
        selected: _draft.networkFailure == failure,
        onTap: () =>
            setState(() => _draft = _draft.copyWith(networkFailure: failure)),
      ),
      if (_draft.networkFailure == failure && failure.isTimeout)
        Padding(
          padding: const EdgeInsetsDirectional.only(start: 28, bottom: 8),
          child: SimulationSegmented<bool>(
            options: const [true, false],
            selected: _draft.waitForTimeout,
            labelOf: (wait) =>
                wait ? "Wait for the app's timeout" : 'Fail immediately',
            onChanged: (wait) =>
                setState(() => _draft = _draft.copyWith(waitForTimeout: wait)),
          ),
        ),
    ],
  ];

  List<Widget> _responsePanel() {
    final d = _draft;
    final malformed = d.behavior == DioLensSimulationBehavior.malformedBody;
    final madeUpBody =
        d.behavior == DioLensSimulationBehavior.httpError ||
        d.behavior == DioLensSimulationBehavior.mockResponse;
    final headerCount = enabledEdits(d.responseHeaders).length;
    return [
      if (malformed) ...[
        const SimulationFieldLabel('Source'),
        SimulationSegmented<bool>(
          options: const [false, true],
          selected: d.corruptRealResponse,
          labelOf: (corrupt) =>
              corrupt ? 'Corrupt the real response' : 'Made-up body',
          onChanged: (corrupt) => setState(() {
            _draft = _draft.copyWith(corruptRealResponse: corrupt);
            if (!corrupt && _draft.statusCode == null) {
              _draft = _draft.copyWith(statusCode: 200);
            }
          }),
        ),
      ],
      const SimulationFieldLabel('Status'),
      SimulationStatusPicker(
        key: ValueKey(('status', d.behavior)),
        status: d.statusCode,
        allowKeepReal: d.canKeepRealStatus,
        errorsFirst: d.behavior == DioLensSimulationBehavior.httpError,
        onPendingChanged: (pending) => setState(() => _statusPending = pending),
        onChanged: (s) => setState(
          () => _draft = s == null
              ? _draft.copyWith(clearStatusCode: true)
              : _draft.copyWith(statusCode: s),
        ),
      ),
      if (d.behavior == DioLensSimulationBehavior.realResponse &&
          d.statusCode != null)
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: SimulationNote(
            _noBody
                ? 'A ${d.statusCode} response has no body, so the real body '
                      'is dropped'
                : 'The real body is kept; only the status changes',
          ),
        ),
      if (malformed) ...[
        const SimulationFieldLabel('Broken body'),
        for (final kind in DioLensMalformedBody.values)
          SimulationChoiceCard(
            title: malformedBodyLabel(kind).title,
            subtitle: malformedBodyLabel(kind).preview,
            monoSubtitle: true,
            selected: d.malformedBody == kind,
            onTap: () =>
                setState(() => _draft = _draft.copyWith(malformedBody: kind)),
          ),
      ],
      const SizedBox(height: 10),
      SimulationCollapsible(
        title: 'Response headers',
        summary: headerCount == 0
            ? 'Add header'
            : '$headerCount ${headerCount == 1 ? 'header' : 'headers'} changed',
        open: _headersOpen,
        onToggle: () => setState(() => _headersOpen = !_headersOpen),
        child: SimulationHeaderEditor(
          edits: d.responseHeaders,
          status: d.statusCode,
          madeUp: !d.callsServer,
          autoHeaders: _autoHeaders,
          suggestions: suggestedHeaders(
            d.statusCode,
            common: _settings.suggestedResponseHeaders,
          ),
          original: d.callsServer
              ? (_seed?.responseHeaders ?? const {})
              : const {},
          isRedacted: _uiRedacted,
          warningFor: _headerWarning,
          onChanged: (edits) =>
              setState(() => _draft = _draft.copyWith(responseHeaders: edits)),
        ),
      ),
      if (d.buildsGraphQLResponse) ..._graphqlResponse(),
      if (madeUpBody && !d.buildsGraphQLResponse) ...[
        const SimulationFieldLabel('Response body'),
        if (_noBody && d.bodyType != DioLensSimulatedBodyType.none)
          SimulationNote(
            'A ${d.statusCode} response has no body, so this body is not sent',
          ),
        SimulationBodyEditor(
          key: ValueKey(('body', d.behavior)),
          body: d.responseBody,
          tools: widget.store.tools,
          segmented: d.behavior == DioLensSimulationBehavior.httpError,
          types: d.behavior == DioLensSimulationBehavior.httpError
              ? const [
                  DioLensSimulatedBodyType.none,
                  DioLensSimulatedBodyType.json,
                  DioLensSimulatedBodyType.text,
                  DioLensSimulatedBodyType.html,
                ]
              : const [
                  DioLensSimulatedBodyType.json,
                  DioLensSimulatedBodyType.text,
                  DioLensSimulatedBodyType.html,
                  DioLensSimulatedBodyType.urlEncoded,
                  DioLensSimulatedBodyType.multipart,
                  DioLensSimulatedBodyType.file,
                ],
          templateFor: _template,
          onChanged: (b) => setState(
            () => _draft = _draft.copyWith(
              bodyType: b.type,
              body: b.text,
              formFields: b.fields,
              bodyFile: b.file,
              clearBodyFile: b.file == null,
            ),
          ),
        ),
      ],
    ];
  }

  List<Widget> _graphqlResponse() {
    final d = _draft;
    final hasErrors = d.graphqlErrors.any((e) => e.message.trim().isNotEmpty);
    return [
      const SimulationFieldLabel('Data'),
      if (hasErrors && !d.graphqlPartial)
        const SimulationNote(
          'With errors the data is sent as null; turn on Partial data to send '
          'it too',
        ),
      SimulationBodyEditor(
        key: const ValueKey('graphql-data'),
        body: DioLensSimulatedBody(text: d.body),
        tools: widget.store.tools,
        types: const [DioLensSimulatedBodyType.json],
        templateFor: (_) => '{\n  \n}',
        onChanged: (b) => setState(
          () => _draft = _draft.copyWith(
            bodyType: DioLensSimulatedBodyType.json,
            body: b.text,
          ),
        ),
      ),
      const SimulationFieldLabel('Errors'),
      SimulationGraphQLErrorsEditor(
        errors: d.graphqlErrors,
        onChanged: (e) =>
            setState(() => _draft = _draft.copyWith(graphqlErrors: e)),
      ),
      if (d.graphqlErrors.isNotEmpty)
        SettingsRow(
          title: 'Partial data',
          description: 'Send the data next to the errors',
          control: DioLensSwitch(
            value: d.graphqlPartial,
            semanticLabel: 'Partial data',
            onChanged: (v) =>
                setState(() => _draft = _draft.copyWith(graphqlPartial: v)),
          ),
        ),
      const SimulationFieldLabel('Preview'),
      SimulationGraphQLPreview(rule: d),
    ];
  }

  List<Widget> _delaySection(DioLensTheme theme) {
    final delay = _draft.delay;
    return [
      SettingsRow(
        title: 'Delay response',
        description: 'Applies to every behavior',
        control: DioLensSwitch(
          value: delay != null,
          semanticLabel: 'Delay response',
          onChanged: (on) => setState(
            () => _draft = on
                ? _draft.copyWith(
                    delay: const DioLensSimulationDelay.fixed(
                      Duration(seconds: 2),
                    ),
                  )
                : _draft.copyWith(clearDelay: true),
          ),
        ),
      ),
      if (delay != null) ...[
        Row(
          children: [
            Expanded(
              child: delay.isRange
                  ? RangeSlider(
                      values: RangeValues(_secs(delay.min), _secs(delay.max)),
                      max: 30,
                      divisions: 60,
                      labels: RangeLabels(
                        formatSeconds(delay.min),
                        formatSeconds(delay.max),
                      ),
                      onChanged: (v) => setState(
                        () => _draft = _draft.copyWith(
                          delay: DioLensSimulationDelay(
                            min: _dur(v.start),
                            max: _dur(max(v.end, v.start + 0.5)),
                          ),
                        ),
                      ),
                    )
                  : Slider(
                      value: _secs(delay.min),
                      max: 30,
                      divisions: 60,
                      label: formatSeconds(delay.min),
                      onChanged: (v) => setState(
                        () => _draft = _draft.copyWith(
                          delay: DioLensSimulationDelay.fixed(_dur(v)),
                        ),
                      ),
                    ),
            ),
            SizedBox(
              width: 76,
              child: Text(
                delayLabel(delay),
                textAlign: TextAlign.end,
                style: theme.monoTextStyle.copyWith(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: theme.text,
                ),
              ),
            ),
          ],
        ),
        SettingsRow(
          title: 'Random range',
          description: 'Picks a delay between two values each time',
          control: DioLensSwitch(
            value: delay.isRange,
            semanticLabel: 'Random range',
            onChanged: (range) => setState(
              () => _draft = _draft.copyWith(
                delay: range
                    ? DioLensSimulationDelay(
                        min: delay.min,
                        max: delay.min + const Duration(seconds: 2),
                      )
                    : DioLensSimulationDelay.fixed(delay.min),
              ),
            ),
          ),
        ),
      ],
    ];
  }

  static double _secs(Duration d) =>
      (d.inMilliseconds / 1000).clamp(0, 30).toDouble();
  static Duration _dur(double s) => Duration(milliseconds: (s * 1000).round());

  List<Widget> _applySection(DioLensTheme theme) {
    final limit = _draft.limit;
    return [
      SimulationSegmented<DioLensSimulationLimitMode>(
        options: DioLensSimulationLimitMode.values,
        selected: limit.mode,
        labelOf: (m) => switch (m) {
          DioLensSimulationLimitMode.always => 'Always',
          DioLensSimulationLimitMode.next => 'Next N',
          DioLensSimulationLimitMode.percent => 'Sometimes',
        },
        onChanged: (m) => setState(
          () => _draft = _draft.copyWith(limit: limit.copyWith(mode: m)),
        ),
      ),
      if (limit.mode == DioLensSimulationLimitMode.next)
        SettingsRow(
          title:
              'Next ${limit.count} ${limit.count == 1 ? 'request' : 'requests'}',
          description: 'Then the rule turns itself off',
          control: SettingsMiniStepper(
            label: '${limit.count}',
            semanticName: 'request count',
            onDecrease: limit.count > 1
                ? () => setState(
                    () => _draft = _draft.copyWith(
                      limit: limit.copyWith(
                        count: limit.count - 1,
                        remaining: limit.count - 1,
                      ),
                    ),
                  )
                : null,
            onIncrease: limit.count < 99
                ? () => setState(
                    () => _draft = _draft.copyWith(
                      limit: limit.copyWith(
                        count: limit.count + 1,
                        remaining: limit.count + 1,
                      ),
                    ),
                  )
                : null,
          ),
        ),
      if (limit.mode == DioLensSimulationLimitMode.percent) ...[
        const SizedBox(height: 6),
        Row(
          children: [
            Expanded(
              child: Slider(
                value: limit.percent.toDouble(),
                min: 5,
                max: 100,
                divisions: 19,
                label: '${limit.percent}%',
                onChanged: (v) => setState(
                  () => _draft = _draft.copyWith(
                    limit: limit.copyWith(percent: v.round()),
                  ),
                ),
              ),
            ),
            SizedBox(
              width: 120,
              child: Text(
                '${limit.percent}% of requests',
                textAlign: TextAlign.end,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: theme.text,
                ),
              ),
            ),
          ],
        ),
      ],
    ];
  }

  Widget _footer(BuildContext context) {
    final theme = DioLensTheme.of(context);
    final problem = _problem;
    return Container(
      padding: EdgeInsets.fromLTRB(
        16,
        10,
        16,
        12 + MediaQuery.paddingOf(context).bottom,
      ),
      decoration: BoxDecoration(
        color: theme.surface,
        border: Border(top: BorderSide(color: theme.border)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (problem != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(
                problem,
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12, color: theme.warning),
              ),
            ),
          // On a narrow phone, Delete and Duplicate keep only their icons.
          LayoutBuilder(
            builder: (context, constraints) {
              final iconsOnly = constraints.maxWidth < 360;
              Widget side({
                required VoidCallback onPressed,
                required IconData icon,
                required String label,
                required ButtonStyle style,
              }) => iconsOnly
                  ? Tooltip(
                      message: label,
                      child: OutlinedButton(
                        onPressed: onPressed,
                        style: style.copyWith(
                          padding: const WidgetStatePropertyAll(
                            EdgeInsets.symmetric(horizontal: 12),
                          ),
                        ),
                        child: Icon(icon, size: 18, semanticLabel: label),
                      ),
                    )
                  : OutlinedButton.icon(
                      onPressed: onPressed,
                      icon: Icon(icon, size: 17),
                      label: Text(label),
                      style: style,
                    );
              return Row(
                children: [
                  if (!_isNew) ...[
                    side(
                      onPressed: _delete,
                      icon: Icons.delete_outline_rounded,
                      label: 'Delete',
                      style: OutlinedButton.styleFrom(
                        foregroundColor: theme.danger,
                        backgroundColor: theme.dangerBackground,
                        side: BorderSide(
                          color: theme.danger.withValues(alpha: 0.4),
                        ),
                        minimumSize: const Size(0, 44),
                      ),
                    ),
                    const SizedBox(width: 8),
                    side(
                      onPressed: _duplicate,
                      icon: Icons.copy_rounded,
                      label: 'Duplicate',
                      style: OutlinedButton.styleFrom(
                        foregroundColor: theme.text,
                        backgroundColor: theme.surface2,
                        side: BorderSide(color: theme.border),
                        minimumSize: const Size(0, 44),
                      ),
                    ),
                    const SizedBox(width: 8),
                  ],
                  Expanded(
                    child: FilledButton(
                      onPressed: problem == null ? _save : null,
                      style: FilledButton.styleFrom(
                        backgroundColor: theme.accent,
                        foregroundColor: theme.onAccent,
                        minimumSize: const Size(0, 44),
                      ),
                      child: const Text('Save'),
                    ),
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _Head extends StatelessWidget {
  const _Head({
    required this.title,
    required this.subtitle,
    required this.enabled,
    required this.onEnabled,
  });

  final String title;
  final String subtitle;
  final bool enabled;
  final ValueChanged<bool>? onEnabled;

  @override
  Widget build(BuildContext context) {
    final theme = DioLensTheme.of(context);
    return Container(
      padding: const EdgeInsetsDirectional.fromSTEB(16, 4, 8, 8),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: theme.border)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: theme.text,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 11.5, color: theme.textFaint),
                ),
              ],
            ),
          ),
          if (onEnabled case final onEnabled?)
            DioLensSwitch(
              value: enabled,
              semanticLabel: 'Rule enabled',
              onChanged: onEnabled,
            ),
          const SizedBox(width: 4),
          DioLensIconButton(
            icon: Icons.close_rounded,
            tooltip: 'Close editor',
            onPressed: () => Navigator.of(context).maybePop(),
          ),
        ],
      ),
    );
  }
}

class _Disclosure extends StatelessWidget {
  const _Disclosure({
    required this.label,
    required this.open,
    required this.onTap,
  });

  final String label;
  final bool open;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = DioLensTheme.of(context);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          children: [
            AnimatedRotation(
              turns: open ? 0.25 : 0,
              duration: const Duration(milliseconds: 150),
              child: Icon(
                Icons.chevron_right_rounded,
                size: 18,
                color: theme.textMuted,
              ),
            ),
            const SizedBox(width: 4),
            Text(
              label,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: theme.textMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BehaviorGrid extends StatelessWidget {
  const _BehaviorGrid({required this.selected, required this.onChanged});

  final DioLensSimulationBehavior selected;
  final ValueChanged<DioLensSimulationBehavior> onChanged;

  static IconData _icon(DioLensSimulationBehavior b) => switch (b) {
    DioLensSimulationBehavior.realResponse => Icons.public_rounded,
    DioLensSimulationBehavior.httpError => Icons.warning_amber_rounded,
    DioLensSimulationBehavior.networkFailure => Icons.wifi_off_rounded,
    DioLensSimulationBehavior.malformedBody => Icons.code_rounded,
    DioLensSimulationBehavior.mockResponse => Icons.inventory_2_outlined,
  };

  @override
  Widget build(BuildContext context) {
    const all = DioLensSimulationBehavior.values;
    Widget option(DioLensSimulationBehavior b) => _BehaviorTile(
      label: behaviorLabel(b),
      icon: _icon(b),
      selected: selected == b,
      onTap: () => onChanged(b),
    );
    return Column(
      children: [
        for (var i = 0; i < all.length; i += 2) ...[
          if (i > 0) const SizedBox(height: 8),
          Row(
            children: [
              Expanded(child: SizedBox(height: 42, child: option(all[i]))),
              if (i + 1 < all.length) ...[
                const SizedBox(width: 8),
                Expanded(child: option(all[i + 1])),
              ],
            ],
          ),
        ],
      ],
    );
  }
}

class _BehaviorTile extends StatelessWidget {
  const _BehaviorTile({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = DioLensTheme.of(context);
    final color = selected ? theme.accent : theme.text;
    return Semantics(
      selected: selected,
      button: true,
      child: Material(
        color: selected
            ? Color.alphaBlend(
                theme.accent.withValues(alpha: 0.12),
                theme.surface2,
              )
            : theme.surface2,
        shape: RoundedRectangleBorder(
          side: BorderSide(color: selected ? theme.accent : theme.border),
          borderRadius: BorderRadius.circular(12),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 46),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: Row(
                children: [
                  Icon(
                    icon,
                    size: 16,
                    color: selected ? theme.accent : theme.textMuted,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      label,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: color,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
