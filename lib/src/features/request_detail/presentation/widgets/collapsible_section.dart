import 'package:material_ui/material_ui.dart';

import '../../../../core/widgets/keep_alive.dart';
import '../../../../theme/dio_lens_theme.dart';

/// Titled section that expands and collapses on tap.
class CollapsibleSection extends StatefulWidget {
  /// Creates the section.
  const CollapsibleSection({
    super.key,
    required this.title,
    required this.child,
    this.trailingLabel,
    this.initiallyExpanded = false,
  });

  /// Section title.
  final String title;

  /// Content shown while expanded.
  final Widget child;

  /// Optional text at the end of the header, e.g. a line count.
  final String? trailingLabel;

  /// Whether the section starts expanded.
  final bool initiallyExpanded;

  @override
  State<CollapsibleSection> createState() => _CollapsibleSectionState();
}

class _CollapsibleSectionState extends State<CollapsibleSection>
    with AutomaticKeepAliveClientMixin, KeepAliveOnceChanged {
  late bool _expanded = widget.initiallyExpanded;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final theme = DioLensTheme.of(context);
    final trailing = widget.trailingLabel;
    final radius = BorderRadius.circular(theme.radiusMedium);
    return Container(
      decoration: BoxDecoration(color: theme.surface, borderRadius: radius),
      // The border is painted over the content, so the header's fill does not
      // hide it at the corners.
      foregroundDecoration: BoxDecoration(
        border: Border.all(color: theme.border),
        borderRadius: radius,
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            button: true,
            expanded: _expanded,
            child: Material(
              color: theme.surface2,
              child: InkWell(
                onTap: () {
                  markChanged();
                  setState(() => _expanded = !_expanded);
                },
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 13,
                    vertical: 11,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          widget.title,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: theme.text,
                          ),
                        ),
                      ),
                      if (trailing != null) ...[
                        Text(
                          trailing,
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            color: theme.textFaint,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                        const SizedBox(width: 8),
                      ],
                      AnimatedRotation(
                        turns: _expanded ? 0.25 : 0,
                        duration: const Duration(milliseconds: 180),
                        child: Icon(
                          Icons.chevron_right_rounded,
                          size: 18,
                          color: theme.textFaint,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          if (_expanded)
            Padding(
              padding: const EdgeInsets.fromLTRB(13, 10, 13, 13),
              child: widget.child,
            ),
        ],
      ),
    );
  }
}
