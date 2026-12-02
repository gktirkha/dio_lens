import 'package:material_ui/material_ui.dart';

import '../../../../core/enums/export_format.dart';
import '../../../../core/widgets/dio_lens_icon_button.dart';
import '../../../../core/widgets/dio_lens_menu.dart';
import '../../../../theme/dio_lens_theme.dart';

/// Header of the stats page: title, theme toggle and the overflow menu.
class StatsHeader extends StatelessWidget {
  /// Creates the header.
  const StatsHeader({
    super.key,
    this.onOpenSettings,
    this.onExport,
    this.onClearAll,
    this.showClearAll = true,
    this.onMinimize,
  });

  /// Opens the settings sheet.
  final VoidCallback? onOpenSettings;

  /// Exports in the chosen format; null disables export.
  final ValueChanged<DioLensExportFormat>? onExport;

  /// Removes every request.
  final VoidCallback? onClearAll;

  /// Whether the menu offers Clear all; false when deleting isn't allowed.
  final bool showClearAll;

  /// Closes Dio Lens.
  final VoidCallback? onMinimize;

  @override
  Widget build(BuildContext context) {
    final theme = DioLensTheme.of(context);

    return DecoratedBox(
      decoration: BoxDecoration(
        color: theme.background,
        border: Border(bottom: BorderSide(color: theme.border)),
      ),
      child: Padding(
        padding: EdgeInsetsDirectional.fromSTEB(
          onMinimize == null ? 16 : 6,
          10,
          10,
          10,
        ),
        child: Row(
          children: [
            if (onMinimize case final onMinimize?) ...[
              DioLensIconButton(
                icon: Icons.chevron_left_rounded,
                tooltip: 'Close Dio Lens',
                onPressed: onMinimize,
              ),
              const SizedBox(width: 4),
            ],
            Expanded(
              child: Text(
                'Stats',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.17,
                  color: theme.text,
                ),
              ),
            ),
            const DioLensThemeToggleButton(),
            DioLensOverflowMenu(
              onOpenSettings: onOpenSettings,
              onExport: onExport,
              onClearAll: onClearAll,
              showClearAll: showClearAll,
              onMinimize: onMinimize,
            ),
          ],
        ),
      ),
    );
  }
}
