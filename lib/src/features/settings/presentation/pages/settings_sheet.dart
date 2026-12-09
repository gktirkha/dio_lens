import 'package:material_ui/material_ui.dart';

import '../../../../core/enums/export_format.dart';
import '../../../../core/widgets/dio_lens_icon_button.dart';
import '../../../../core/widgets/dio_lens_sheet_route.dart';
import '../../../../theme/dio_lens_theme.dart';
import '../../../../theme/dio_lens_theme_scope.dart';
import '../../domain/entities/dio_lens_settings.dart';
import '../../domain/enums/dio_lens_bubble_position.dart';
import '../../domain/enums/dio_lens_delete_confirmation.dart';
import '../../domain/enums/dio_lens_notification_position.dart';
import '../../domain/enums/dio_lens_redaction_target.dart';
import '../../domain/enums/dio_lens_retention.dart';
import '../controllers/settings_controller.dart';
import '../widgets/capture_fields.dart';
import '../widgets/settings_widgets.dart';

/// Opens the settings sheet over the current Dio Lens page, sharing its theme
/// mode.
Future<void> showDioLensSettings(
  BuildContext context, {
  required SettingsController Function() createController,
  ValueChanged<DioLensExportFormat>? onExport,
}) {
  final themeController = DioLensThemeScope.controllerOf(context);
  final mode = DioLensThemeScope.modeOf(context);
  return Navigator.of(context).push(
    DioLensSheetRoute<void>(
      barrierLabel: MaterialLocalizations.of(context).scrimLabel,
      builder: (_) => DioLensThemeScope(
        controller: themeController,
        mode: mode,
        child: SettingsSheet(
          createController: createController,
          onExport: onExport,
        ),
      ),
    ),
  );
}

/// Every Dio Lens setting, grouped as Appearance, Capture, Entry point,
/// Privacy, Export and Reset. Changes apply as they are made.
class SettingsSheet extends StatefulWidget {
  /// Creates the sheet.
  const SettingsSheet({
    super.key,
    required this.createController,
    this.onExport,
  });

  /// Creates the sheet's controller; the sheet disposes it.
  final SettingsController Function() createController;

  /// Exports in the chosen format; null disables export.
  final ValueChanged<DioLensExportFormat>? onExport;

  @override
  State<SettingsSheet> createState() => _SettingsSheetState();
}

class _SettingsSheetState extends State<SettingsSheet> {
  late final SettingsController _controller = widget.createController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _confirmReset() async {
    final themeController = DioLensThemeScope.controllerOf(context);
    final mode = DioLensThemeScope.modeOf(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => DioLensThemeScope(
        controller: themeController,
        mode: mode,
        child: const _ResetDialog(),
      ),
    );
    if (confirmed ?? false) await _controller.reset();
  }

  @override
  Widget build(BuildContext context) {
    final theme = DioLensTheme.of(context);
    final height = MediaQuery.sizeOf(context).height;
    final keyboard = MediaQuery.viewInsetsOf(context).bottom;
    return Padding(
      padding: EdgeInsets.only(bottom: keyboard),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: keyboard > 0 ? height - keyboard : height * 0.86,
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
              Container(
                padding: const EdgeInsetsDirectional.fromSTEB(16, 4, 8, 6),
                decoration: BoxDecoration(
                  border: Border(bottom: BorderSide(color: theme.border)),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Settings',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: theme.text,
                        ),
                      ),
                    ),
                    DioLensIconButton(
                      icon: Icons.close_rounded,
                      tooltip: 'Close settings',
                      onPressed: () => Navigator.of(context).maybePop(),
                    ),
                  ],
                ),
              ),
              Flexible(
                child: ListenableBuilder(
                  listenable: _controller,
                  builder: (context, _) {
                    if (_controller.isLoading) {
                      return const SizedBox(height: 120);
                    }
                    return _SettingsBody(
                      settings: _controller.settings,
                      storedCount: _controller.storedCount,
                      onChanged: _controller.update,
                      onReset: _confirmReset,
                      onExport: widget.onExport,
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SettingsBody extends StatelessWidget {
  const _SettingsBody({
    required this.settings,
    required this.storedCount,
    required this.onChanged,
    required this.onReset,
    this.onExport,
  });

  final VoidCallback onReset;
  final DioLensSettings settings;
  final int storedCount;
  final Future<void> Function(
    DioLensSettings Function(DioLensSettings settings) change,
  )
  onChanged;
  final ValueChanged<DioLensExportFormat>? onExport;

  /// Read-only redaction rows, when the app locks redaction in code.
  static List<Widget> _lockedRedaction(
    BuildContext context,
    DioLensSettings s,
  ) {
    final theme = DioLensTheme.of(context);
    String keys(List<String> list) => list.isEmpty ? 'None' : list.join(', ');
    return [
      SettingsRow(
        title: 'Redact sensitive values',
        description: 'Set by the app',
        control: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.lock_outline_rounded, size: 14, color: theme.textFaint),
            const SizedBox(width: 6),
            Text(
              _targetsLabel(s.redactionTargets),
              style: TextStyle(fontSize: 12.5, color: theme.textMuted),
            ),
          ],
        ),
      ),
      if (s.redactionTargets.isNotEmpty) ...[
        SettingsRow(
          title: 'Header keys to redact',
          description: keys(s.redactedHeaders),
          control: const SizedBox.shrink(),
        ),
        SettingsRow(
          title: 'Query keys to redact',
          description: keys(s.redactedQueryParams),
          control: const SizedBox.shrink(),
        ),
        SettingsRow(
          title: 'GraphQL variables to redact',
          description: keys(s.redactedVariables),
          control: const SizedBox.shrink(),
        ),
      ],
    ];
  }

  /// The redaction targets, label and icon, in display order.
  static const List<(DioLensRedactionTarget, String, IconData)> _targets = [
    (DioLensRedactionTarget.ui, 'UI', Icons.visibility_outlined),
    (DioLensRedactionTarget.clipboard, 'Clipboard', Icons.content_copy_rounded),
    (DioLensRedactionTarget.console, 'Console', Icons.terminal_rounded),
    (DioLensRedactionTarget.external, 'External', Icons.ios_share_rounded),
  ];

  /// The kinds of delete that can ask first, label and icon, in display
  /// order.
  static const List<(DioLensDeleteConfirmation, String, IconData)>
  _deleteKinds = [
    (
      DioLensDeleteConfirmation.single,
      'One request',
      Icons.delete_outline_rounded,
    ),
    (DioLensDeleteConfirmation.all, 'Clear all', Icons.delete_sweep_outlined),
  ];

  /// [targets] as a short label, e.g. "UI, Console"; "Everywhere" or "Off".
  static String _targetsLabel(Set<DioLensRedactionTarget> targets) {
    if (targets.isEmpty) return 'Off';
    if (targets.length == _targets.length) return 'Everywhere';
    return [
      for (final (target, label, _) in _targets)
        if (targets.contains(target)) label,
    ].join(', ');
  }

  static const Map<DioLensRetention, String> _retentionLabels = {
    DioLensRetention.session: 'This session',
    DioLensRetention.oneHour: '1 hour',
    DioLensRetention.oneDay: '24 hours',
    DioLensRetention.sevenDays: '7 days',
    DioLensRetention.always: 'Always',
  };

  @override
  Widget build(BuildContext context) {
    final s = settings;
    final rtl = Directionality.of(context) == TextDirection.rtl;
    String side(bool start) => start != rtl ? 'left' : 'right';
    String bubbleLabel(DioLensBubblePosition p) => switch (p) {
      DioLensBubblePosition.topStart => 'Top-${side(true)}',
      DioLensBubblePosition.topEnd => 'Top-${side(false)}',
      DioLensBubblePosition.bottomStart => 'Bottom-${side(true)}',
      DioLensBubblePosition.bottomEnd => 'Bottom-${side(false)}',
    };
    final duration = s.notificationDuration.inSeconds;

    return ListView(
      shrinkWrap: true,
      padding: EdgeInsets.fromLTRB(
        16,
        14,
        16,
        24 + MediaQuery.paddingOf(context).bottom,
      ),
      children: [
        SettingsSection(
          title: 'Appearance',
          children: [
            Row(
              children: [
                for (final (mode, label, icon) in const [
                  (ThemeMode.light, 'Light', Icons.light_mode_outlined),
                  (ThemeMode.dark, 'Dark', Icons.dark_mode_outlined),
                  (ThemeMode.system, 'System', Icons.desktop_windows_outlined),
                ]) ...[
                  if (mode != ThemeMode.light) const SizedBox(width: 8),
                  Expanded(
                    child: SettingsOption(
                      label: label,
                      icon: icon,
                      selected: s.themeMode == mode,
                      onTap: () =>
                          onChanged((s) => s.copyWith(themeMode: mode)),
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
        SettingsSection(
          title: 'Capture',
          children: [
            MaxRequestsField(
              value: s.maxRequests,
              storedCount: storedCount,
              onChanged: (n) => onChanged((s) => s.copyWith(maxRequests: n)),
            ),
            SettingsRow(
              title: 'Retention',
              description: 'How long captured requests are kept on device',
              control: SettingsSelect<DioLensRetention>(
                value: s.retention,
                options: DioLensRetention.values,
                labelOf: (r) => _retentionLabels[r]!,
                onChanged: (r) => onChanged((s) => s.copyWith(retention: r)),
                semanticLabel: 'Retention period',
              ),
            ),
            MaxBodySizeField(
              value: s.maxBodyBytes,
              onChanged: (bytes) =>
                  onChanged((s) => s.copyWith(maxBodyBytes: bytes)),
            ),
            if (s.isDeleteAllowed)
              SettingsRow(
                title: 'Ask before deleting',
                description: 'Confirm before a request or all of them go',
                stacked: true,
                control: Row(
                  children: [
                    for (final (kind, label, icon) in _deleteKinds) ...[
                      if (kind != _deleteKinds.first.$1)
                        const SizedBox(width: 8),
                      Expanded(
                        child: SettingsOption(
                          label: label,
                          icon: icon,
                          compact: true,
                          selected: s.confirmsDelete(kind),
                          onTap: () => onChanged(
                            (s) => s.copyWith(
                              deleteConfirmation: s.confirmsDelete(kind)
                                  ? (Set.of(s.deleteConfirmation)..remove(kind))
                                  : {...s.deleteConfirmation, kind},
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
          ],
        ),
        SettingsSection(
          title: 'GraphQL',
          children: [
            SettingsRow(
              title: 'GraphQL errors are failures',
              description:
                  'A 2xx answer with an errors list counts as failed in '
                  'badges, filters and stats',
              control: DioLensSwitch(
                value: s.graphqlErrorsAreFailures,
                semanticLabel: 'GraphQL errors are failures',
                onChanged: (v) =>
                    onChanged((s) => s.copyWith(graphqlErrorsAreFailures: v)),
              ),
            ),
            const _SettingsNote(
              icon: Icons.info_outline_rounded,
              text:
                  "Subscriptions run over a WebSocket, not Dio, so they don't "
                  'appear here. Queries and mutations sent over HTTP do, '
                  'with any method, in the URL or the body.',
            ),
          ],
        ),
        SettingsSection(
          title: 'Entry point',
          children: [
            SettingsRow(
              title: 'Show notification',
              description: 'Banner over your app when a request finishes',
              control: DioLensSwitch(
                value: s.showNotification,
                semanticLabel: 'Show notification',
                onChanged: (v) =>
                    onChanged((s) => s.copyWith(showNotification: v)),
              ),
            ),
            if (s.showNotification) ...[
              SettingsRow(
                title: 'Notification position',
                description: 'Top, center or bottom of screen',
                stacked: true,
                control: Row(
                  children: [
                    for (final (position, label, icon) in const [
                      (
                        DioLensNotificationPosition.top,
                        'Top',
                        Icons.arrow_upward_rounded,
                      ),
                      (
                        DioLensNotificationPosition.center,
                        'Center',
                        Icons.vertical_align_center_rounded,
                      ),
                      (
                        DioLensNotificationPosition.bottom,
                        'Bottom',
                        Icons.arrow_downward_rounded,
                      ),
                    ]) ...[
                      if (position != DioLensNotificationPosition.top)
                        const SizedBox(width: 8),
                      Expanded(
                        child: SettingsOption(
                          label: label,
                          icon: icon,
                          compact: true,
                          selected: s.notificationPosition == position,
                          onTap: () => onChanged(
                            (s) => s.copyWith(notificationPosition: position),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              SettingsRow(
                title: 'Notification duration',
                description:
                    'How long the finished-request alert stays on '
                    'screen',
                control: SettingsMiniStepper(
                  label: '${duration}s',
                  semanticName: 'notification duration',
                  onDecrease:
                      duration >
                          DioLensSettings.minNotificationDuration.inSeconds
                      ? () => onChanged(
                          (s) => s.copyWith(
                            notificationDuration: Duration(
                              seconds: duration - 1,
                            ),
                          ),
                        )
                      : null,
                  onIncrease:
                      duration <
                          DioLensSettings.maxNotificationDuration.inSeconds
                      ? () => onChanged(
                          (s) => s.copyWith(
                            notificationDuration: Duration(
                              seconds: duration + 1,
                            ),
                          ),
                        )
                      : null,
                ),
              ),
            ],
            SettingsRow(
              title: 'Show floating bubble',
              description: 'Tap-to-open bubble overlaid on your app',
              control: DioLensSwitch(
                value: s.showBubble,
                semanticLabel: 'Show floating bubble',
                onChanged: (v) => onChanged((s) => s.copyWith(showBubble: v)),
              ),
            ),
            if (s.showBubble)
              SettingsRow(
                title: 'Bubble position',
                description: 'Corner where the floating bubble starts',
                stacked: true,
                control: GridView.count(
                  crossAxisCount: 2,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  mainAxisSpacing: 8,
                  crossAxisSpacing: 8,
                  childAspectRatio: 4,
                  children: [
                    for (final position in DioLensBubblePosition.values)
                      SettingsOption(
                        label: bubbleLabel(position),
                        compact: true,
                        selected: s.bubblePosition == position,
                        onTap: () => onChanged(
                          (s) => s.copyWith(bubblePosition: position),
                        ),
                      ),
                  ],
                ),
              ),
          ],
        ),
        SettingsSection(
          title: 'Privacy',
          children: [
            if (s.isRedactionLocked)
              ..._lockedRedaction(context, s)
            else ...[
              SettingsRow(
                title: 'Redact sensitive values',
                description:
                    'Where listed headers, query params and GraphQL variables '
                    'are masked; '
                    'External is exports and shared reports',
                stacked: true,
                control: Column(
                  children: [
                    for (var row = 0; row < _targets.length; row += 2) ...[
                      if (row > 0) const SizedBox(height: 8),
                      Row(
                        children: [
                          for (final (target, label, icon)
                              in _targets.skip(row).take(2)) ...[
                            if (target != _targets[row].$1)
                              const SizedBox(width: 8),
                            Expanded(
                              child: SettingsOption(
                                label: label,
                                icon: icon,
                                compact: true,
                                selected: s.redactionTargets.contains(target),
                                onTap: () => onChanged(
                                  (s) => s.copyWith(
                                    redactionTargets:
                                        s.redactionTargets.contains(target)
                                        ? (Set.of(s.redactionTargets)
                                            ..remove(target))
                                        : {...s.redactionTargets, target},
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              if (s.redactionTargets.isNotEmpty) ...[
                SettingsKeyListField(
                  label: 'Header keys to redact',
                  keys: s.redactedHeaders,
                  hint: 'authorization, cookie, x-api-key',
                  onChanged: (keys) =>
                      onChanged((s) => s.copyWith(redactedHeaders: keys)),
                ),
                SettingsKeyListField(
                  label: 'Query keys to redact',
                  keys: s.redactedQueryParams,
                  hint: 'token, apikey, password',
                  onChanged: (keys) =>
                      onChanged((s) => s.copyWith(redactedQueryParams: keys)),
                ),
                SettingsKeyListField(
                  label: 'GraphQL variables to redact',
                  keys: s.redactedVariables,
                  hint: 'password, token, secret',
                  onChanged: (keys) =>
                      onChanged((s) => s.copyWith(redactedVariables: keys)),
                ),
              ],
            ],
          ],
        ),
        if (s.isSimulationAllowed)
          SettingsSection(
            title: 'Simulation',
            children: [
              SettingsKeyListField(
                label: 'Suggested response headers',
                keys: s.suggestedResponseHeaders,
                hint: 'Set-Cookie, Cache-Control, X-Request-Id',
                lowerCase: false,
                onChanged: (keys) => onChanged(
                  (s) => s.copyWith(suggestedResponseHeaders: keys),
                ),
              ),
              SettingsKeyListField(
                label: 'Suggested request headers',
                keys: s.suggestedRequestHeaders,
                hint: 'Authorization, Accept-Language',
                lowerCase: false,
                onChanged: (keys) =>
                    onChanged((s) => s.copyWith(suggestedRequestHeaders: keys)),
              ),
            ],
          ),
        SettingsSection(
          title: 'Export',
          children: [
            Row(
              children: [
                for (final format in DioLensExportFormat.values) ...[
                  if (format != DioLensExportFormat.values.first)
                    const SizedBox(width: 8),
                  Expanded(
                    child: _ExportButton(
                      format: format,
                      onPressed: onExport == null
                          ? null
                          : () => onExport!(format),
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
        SettingsSection(
          title: 'Reset',
          children: [
            SettingsRow(
              title: 'Reset settings',
              description:
                  'Back to the starting values; captured requests '
                  'are kept',
              control: _ResetButton(onPressed: onReset),
            ),
          ],
        ),
      ],
    );
  }
}

/// A muted line of help under a section's rows.
class _SettingsNote extends StatelessWidget {
  const _SettingsNote({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = DioLensTheme.of(context);
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(2, 8, 2, 2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 15, color: theme.textFaint),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                fontSize: 12,
                height: 1.45,
                color: theme.textFaint,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ResetButton extends StatelessWidget {
  const _ResetButton({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final theme = DioLensTheme.of(context);
    return OutlinedButton.icon(
      onPressed: onPressed,
      icon: const Icon(Icons.settings_backup_restore_rounded, size: 16),
      label: const Text('Reset'),
      style: OutlinedButton.styleFrom(
        foregroundColor: theme.danger,
        backgroundColor: theme.dangerBackground,
        side: BorderSide(color: theme.danger.withValues(alpha: 0.4)),
        minimumSize: const Size(0, 34),
        padding: const EdgeInsets.symmetric(horizontal: 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(9)),
        textStyle: Theme.of(context).textTheme.labelLarge
            ?.copyWith(fontSize: 12.5, fontWeight: FontWeight.w600),
      ),
    );
  }
}

class _ResetDialog extends StatelessWidget {
  const _ResetDialog();

  @override
  Widget build(BuildContext context) {
    final theme = DioLensTheme.of(context);
    return AlertDialog(
      title: const Text('Reset settings?'),
      content: Text(
        'Every setting goes back to its starting value. Captured requests '
        'are kept.',
        style: TextStyle(fontSize: 13.5, height: 1.45, color: theme.textMuted),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          style: TextButton.styleFrom(foregroundColor: theme.textMuted),
          child: const Text('Cancel'),
        ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(true),
          style: TextButton.styleFrom(foregroundColor: theme.danger),
          child: const Text('Reset'),
        ),
      ],
    );
  }
}

class _ExportButton extends StatelessWidget {
  const _ExportButton({required this.format, required this.onPressed});

  final DioLensExportFormat format;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final theme = DioLensTheme.of(context);
    return OutlinedButton.icon(
      onPressed: onPressed,
      icon: const Icon(Icons.download_rounded, size: 16),
      label: Text(format.name.toUpperCase()),
      style: OutlinedButton.styleFrom(
        foregroundColor: theme.text,
        backgroundColor: theme.surface2,
        side: BorderSide(color: theme.border),
        minimumSize: const Size(0, 36),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        textStyle: Theme.of(context).textTheme.labelLarge
            ?.copyWith(fontSize: 12.5, fontWeight: FontWeight.w600),
      ),
    );
  }
}
