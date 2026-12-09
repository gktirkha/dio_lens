import 'package:material_ui/material_ui.dart';

import '../../../../theme/dio_lens_theme.dart';
import '../../domain/entities/request_status_filter.dart';

/// Row of status filter chips.
class StatusFilterBar extends StatelessWidget {
  /// Creates the bar.
  const StatusFilterBar({
    super.key,
    required this.selected,
    required this.onSelected,
    this.simulatedSelected = false,
    this.onSimulatedToggled,
    this.graphqlErrorsSelected = false,
    this.onGraphqlErrorsToggled,
  });

  /// Whether the GQL errors chip is on.
  final bool graphqlErrorsSelected;

  /// Toggles the GQL errors chip; null hides it.
  final ValueChanged<bool>? onGraphqlErrorsToggled;

  /// Whether the Simulated chip is on.
  final bool simulatedSelected;

  /// The selected chip.
  final RequestStatusFilter selected;

  /// Called when a chip is picked.
  final ValueChanged<RequestStatusFilter> onSelected;

  /// Toggles the Simulated chip; null hides it.
  final ValueChanged<bool>? onSimulatedToggled;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsetsDirectional.fromSTEB(16, 10, 16, 12),
      child: Row(
        children: [
          for (final filter in RequestStatusFilter.values) ...[
            if (filter != RequestStatusFilter.values.first)
              const SizedBox(width: 6),
            DioLensFilterChip(
              label: filter.label,
              selected: filter == selected,
              onTap: () => onSelected(filter),
            ),
          ],
          if (onSimulatedToggled case final toggle?) ...[
            const SizedBox(width: 6),
            DioLensFilterChip(
              label: 'Simulated',
              icon: Icons.science_outlined,
              selected: simulatedSelected,
              onTap: () => toggle(!simulatedSelected),
            ),
          ],
          if (onGraphqlErrorsToggled case final toggle?) ...[
            const SizedBox(width: 6),
            DioLensFilterChip(
              label: 'GQL errors',
              icon: Icons.error_outline_rounded,
              selected: graphqlErrorsSelected,
              onTap: () => toggle(!graphqlErrorsSelected),
            ),
          ],
        ],
      ),
    );
  }
}

/// Rounded filter chip of the request list and the Events tab.
class DioLensFilterChip extends StatelessWidget {
  /// Creates the chip.
  const DioLensFilterChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.icon,
  });

  /// The text shown.
  final String label;

  /// Shown before [label].
  final IconData? icon;

  /// Whether the chip is on.
  final bool selected;

  /// Called when tapped.
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = DioLensTheme.of(context);
    final fg = selected ? theme.onAccent : theme.textMuted;

    return Semantics(
      selected: selected,
      button: true,
      child: Material(
        color: selected ? theme.accent : theme.surface2,
        shape: StadiumBorder(
          side: BorderSide(color: selected ? theme.accent : theme.border),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Container(
            height: 30,
            padding: const EdgeInsets.symmetric(horizontal: 13),
            alignment: Alignment.center,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (icon case final icon?) ...[
                  Icon(icon, size: 14, color: fg),
                  const SizedBox(width: 5),
                ],
                Text(
                  label,
                  style: TextStyle(
                    color: fg,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
