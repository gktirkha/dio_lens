import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:stream_channel/stream_channel.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

import 'core/enums/dio_lens_mode.dart';
import 'core/enums/export_format.dart';
import 'core/runtime/dio_lens_runtime.dart';
import 'core/storage/dio_lens_storage.dart';
import 'core/storage/shared_preferences_dio_lens_storage.dart';
import 'features/simulation/data/dio_lens_simulation_store.dart';
import 'features/export/domain/entities/dio_lens_export_file.dart';
import 'features/settings/domain/entities/dio_lens_settings.dart';
import 'features/simulation/data/simulation_transfer.dart';
import 'features/simulation/domain/entities/dio_lens_file_pick.dart';
import 'features/simulation/domain/entities/dio_lens_simulation_rule.dart';
import 'features/share/domain/entities/dio_lens_share_content.dart';
import 'features/socket/data/graphql_ws_recorder.dart';

/// Dio Lens' public entry point: set it up with [init], add
/// `DioLensInterceptor` to your Dio, and open the inspector with [open] or the
/// floating bubble.
abstract final class DioLens {
  /// Sets Dio Lens up. Call once, before the first request. [navigatorKey] must
  /// be the key given to the app's `MaterialApp`: Dio Lens shows its pages,
  /// banner and bubble through it. [settings] apply until the user changes them
  /// in the settings screen; from then on the stored ones win. [storage]
  /// persists requests and settings (defaults to `shared_preferences`).
  /// [uiMode] picks the build modes in which requests are recorded and the UI
  /// (bubble, banner, pages) is available; [consoleMode] the build modes in
  /// which requests are printed to the console. Both default to debug only.
  /// [onExport] receives exported files and [onShare] shared requests; without
  /// them the export and Share buttons are disabled or hidden. [simulations]
  /// are API simulation rules to start with: each is added once, by id, then
  /// managed in the Simulations tab like any other rule. [onPickFile] shows
  /// the app's own file picker for form file fields, File bodies and
  /// importing rules from a file (Dio Lens has no picker of its own); without
  /// it those options are hidden. [maxSimulationFileBytes] limits each file a
  /// rule holds (5 MB by default).
  static void init({
    required GlobalKey<NavigatorState> navigatorKey,
    DioLensSettings settings = const DioLensSettings(),
    DioLensStorage? storage,
    DioLensMode uiMode = DioLensMode.debug,
    DioLensMode consoleMode = DioLensMode.debug,
    DioLensExportCallback? onExport,
    DioLensShareCallback? onShare,
    List<DioLensSimulationRule> simulations = const [],
    DioLensFilePicker? onPickFile,
    int maxSimulationFileBytes = DioLensRuntime.defaultMaxSimulationFileBytes,
  }) {
    final runtime = DioLensRuntime.current = DioLensRuntime(
      navigatorKey: navigatorKey,
      uiEnabled: uiMode.isEnabled,
      consoleEnabled: consoleMode.isEnabled,
      onExport: onExport,
      onShare: onShare,
      simulations: simulations,
      onPickFile: onPickFile,
      maxSimulationFileBytes: maxSimulationFileBytes,
      initialSettings: settings,
      storage: storage != null
          ? () => storage
          : SharedPreferencesDioLensStorage.new,
    );
    if (runtime.uiEnabled) {
      runtime.store.ready;
      if (runtime.isSimulationAllowed) runtime.simulations.ready;
      runtime.bubble.attach();
    }
  }

  /// Whether [init] was called.
  static bool get isInitialized => DioLensRuntime.current != null;

  /// Whether requests are recorded and the UI is available in this build.
  static bool get isUiEnabled => DioLensRuntime.current?.uiEnabled ?? false;

  /// Whether requests are printed to the console in this build.
  static bool get isConsoleEnabled =>
      DioLensRuntime.current?.consoleEnabled ?? false;

  /// Opens WebSockets for a GraphQL client and records the subscriptions
  /// on them: one entry each, with the operation, its variables and every
  /// result, error and connection change. Pass it where the client opens its
  /// socket, e.g. dio_graphql's `WebSocketTransport(channelFactory: …)`.
  ///
  /// Understands graphql-transport-ws and subscriptions-transport-ws. Use one
  /// per client; [name] tells clients apart. [connect] opens the real socket
  /// (by default `WebSocketChannel.connect`, waiting until it is open). In
  /// builds where Dio Lens does not record, the socket is returned as it is.
  static Future<StreamChannel<dynamic>> Function(
    Uri url,
    Iterable<String> protocols,
  )
  webSocketChannel({
    String? name,
    FutureOr<StreamChannel<dynamic>> Function(
      Uri url,
      Iterable<String> protocols,
    )?
    connect,
  }) => GraphQLWsRecorder(
    connect:
        connect ??
        (url, protocols) async {
          final channel = WebSocketChannel.connect(url, protocols: protocols);
          await channel.ready;
          return channel;
        },
    name: name,
  ).call;

  /// Opens the Dio Lens home over the app.
  static Future<void> open() => _runtime.open();

  /// Opens the detail page of the captured request with [id].
  static Future<void> openRequest(String id) => _runtime.openRequest(id);

  /// Current settings; listen to follow changes.
  static ValueListenable<DioLensSettings> get settings =>
      _runtime.store.settings;

  /// Applies and stores [settings].
  static Future<void> updateSettings(DioLensSettings settings) =>
      _runtime.store.updateSettings(settings);

  /// Deletes the stored settings and goes back to the ones passed to [init].
  /// Captured requests are kept.
  static Future<void> resetSettings() => _runtime.store.resetSettings();

  /// Builds an export of every stored request in [format], in memory, with
  /// values masked as the redaction settings say.
  static Future<DioLensExportFile> export(DioLensExportFormat format) =>
      _runtime.export(format);

  /// Removes every captured request.
  static Future<void> clear() => _runtime.store.clear();

  /// API simulation rules and their switches; listen to follow changes.
  static ValueListenable<DioLensSimulationState> get simulations =>
      _runtime.simulations.state;

  /// Adds [rule], or replaces the rule with the same id.
  static Future<void> addSimulation(DioLensSimulationRule rule) async {
    final simulations = _runtime.simulations;
    await simulations.ready;
    simulations.save(rule);
  }

  /// Turns the simulation rule with [id] on or off.
  static Future<void> setSimulationEnabled(String id, bool enabled) async {
    final simulations = _runtime.simulations;
    await simulations.ready;
    simulations.setEnabled(id, enabled);
  }

  /// Removes the simulation rule with [id].
  static Future<void> removeSimulation(String id) async {
    final simulations = _runtime.simulations;
    await simulations.ready;
    simulations.delete(id);
  }

  /// Pauses or resumes every simulation rule at once.
  static Future<void> pauseSimulations(bool paused) async {
    final simulations = _runtime.simulations;
    await simulations.ready;
    simulations.setPaused(paused);
  }

  /// Exports the simulation rules with [ids] (every rule when null) as a
  /// JSON file, masked for the `external` redaction target. Without
  /// [includeFiles], files are listed by name only and must be chosen again
  /// after importing.
  static Future<DioLensExportFile> exportSimulations({
    List<String>? ids,
    bool includeFiles = true,
  }) async {
    final simulations = _allowedSimulations();
    await simulations.ready;
    final rules = [
      for (final r in simulations.state.value.rules)
        if (ids == null || ids.contains(r.id)) r,
    ];
    return simulations.tools.export(rules, includeFiles: includeFiles);
  }

  /// Imports simulation rules from [json], an export made by Dio Lens. Rules
  /// whose id exists are handled as [onConflict] says; [hosts] maps hosts in
  /// the file to the ones to use. Imported rules arrive off unless [enable],
  /// and always off when they need attention (redacted values, missing
  /// files). Throws a [FormatException] when [json] is not an export, and a
  /// [StateError] when simulation is not allowed in this build.
  static Future<DioLensImportResult> importSimulations(
    String json, {
    DioLensImportConflict onConflict = DioLensImportConflict.replace,
    bool enable = false,
    Map<String, String> hosts = const {},
  }) async {
    final simulations = _allowedSimulations();
    await simulations.ready;
    final preview = SimulationTransfer.preview(
      SimulationTransfer.decode(json),
      existing: simulations.state.value.rules,
      maxFileBytes: simulations.tools.maxFileBytes,
    );
    final rows = preview.rows;
    return simulations.importRules(
      [
        for (final r in rows)
          if (r.checkedByDefault) r.rule,
      ],
      conflict: onConflict,
      enable: enable,
      hosts: hosts,
      skipped: rows.where((r) => r.kind == SimulationImportKind.same).length,
      invalid: [
        for (final r in rows)
          if (r.kind == SimulationImportKind.invalid)
            '${r.rule.name.isEmpty ? r.rule.id : r.rule.name}: ${r.reason}',
      ],
    );
  }

  static DioLensSimulationStore _allowedSimulations() {
    final runtime = _runtime;
    if (!runtime.isSimulationAllowed) {
      throw StateError(
        'API simulation is not allowed in this build: see '
        'DioLensSettings.allowSimulation and the uiMode of DioLens.init.',
      );
    }
    return runtime.simulations;
  }

  static DioLensRuntime get _runtime =>
      DioLensRuntime.current ??
      (throw StateError('DioLens.init must be called before using DioLens.'));
}
