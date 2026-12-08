import 'package:material_ui/material_ui.dart';

import '../../../../theme/dio_lens_theme.dart';
import '../../../settings/domain/entities/dio_lens_settings.dart';
import '../../../settings/domain/enums/dio_lens_request_kind.dart';

/// All / HTTP / GQL switch above the status chips, shown once GraphQL
/// requests have been captured and more than one tab is configured.
class RequestKindBar extends StatelessWidget {
  /// Creates the switch.
  const RequestKindBar({
    super.key,
    this.kinds = DioLensSettings.defaultRequestKinds,
    required this.selected,
    required this.onSelected,
  });

  /// The segments, in order.
  final Iterable<DioLensRequestKind> kinds;

  /// The picked segment.
  final DioLensRequestKind selected;

  /// Called when a segment is picked.
  final ValueChanged<DioLensRequestKind> onSelected;

  @override
  Widget build(BuildContext context) {
    final theme = DioLensTheme.of(context);
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(16, 10, 16, 0),
      child: Container(
        height: 34,
        padding: const EdgeInsets.all(3),
        decoration: BoxDecoration(
          color: theme.surface2,
          border: Border.all(color: theme.border),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          children: [
            for (final kind in kinds)
              Expanded(
                child: Semantics(
                  button: true,
                  selected: kind == selected,
                  label: switch (kind) {
                    DioLensRequestKind.all => 'All requests',
                    DioLensRequestKind.http => 'HTTP requests',
                    DioLensRequestKind.graphql => 'GraphQL requests',
                  },
                  excludeSemantics: true,
                  child: _Segment(
                    label: kind.label,
                    selected: kind == selected,
                    color: kind == DioLensRequestKind.graphql
                        ? theme.graphql
                        : null,
                    onTap: () => onSelected(kind),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _Segment extends StatelessWidget {
  const _Segment({
    required this.label,
    required this.selected,
    required this.onTap,
    this.color,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  /// Text color of the selected segment; the accent text color when null.
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final theme = DioLensTheme.of(context);
    return Material(
      color: selected ? theme.surface3 : Colors.transparent,
      borderRadius: BorderRadius.circular(7),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Center(
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: selected ? (color ?? theme.text) : theme.textMuted,
            ),
          ),
        ),
      ),
    );
  }
}
