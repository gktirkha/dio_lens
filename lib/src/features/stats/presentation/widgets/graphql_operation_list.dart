import 'package:material_ui/material_ui.dart';

import '../../../../core/utils/format_utils.dart';
import '../../../../core/utils/ltr_content.dart';
import '../../../../theme/dio_lens_theme.dart';
import '../../../graphql/domain/entities/graphql_info_entity.dart';
import '../../../graphql/presentation/widgets/graphql_widgets.dart';
import '../../domain/entities/graphql_operation_stats_entity.dart';

/// GraphQL operations with their request count, a bar split into succeeded
/// and failed requests, and a line with average latency, failures and partial
/// results.
class GraphQLOperationList extends StatelessWidget {
  /// Creates the list.
  const GraphQLOperationList({super.key, required this.operations});

  /// The operations, most requests first.
  final List<GraphQLOperationStatsEntity> operations;

  @override
  Widget build(BuildContext context) {
    final max = operations.fold<int>(0, (m, o) => o.count > m ? o.count : m);
    return Column(
      children: [
        for (var i = 0; i < operations.length; i++) ...[
          if (i > 0) const SizedBox(height: 13),
          _OperationRow(operation: operations[i], max: max),
        ],
      ],
    );
  }
}

class _OperationRow extends StatelessWidget {
  const _OperationRow({required this.operation, required this.max});

  final GraphQLOperationStatsEntity operation;
  final int max;

  @override
  Widget build(BuildContext context) {
    final theme = DioLensTheme.of(context);
    final o = operation;
    final small = TextStyle(
      fontSize: 11.5,
      color: theme.textFaint,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
    final details = <InlineSpan>[
      if (o.averageLatency case final latency?)
        TextSpan(text: 'avg ${FormatUtils.duration(latency)}'),
      if (o.failures > 0)
        TextSpan(
          text: '${o.failures} failed',
          style: TextStyle(color: theme.danger, fontWeight: FontWeight.w600),
        ),
      if (o.partials > 0)
        TextSpan(
          text: '${o.partials} partial',
          style: TextStyle(color: theme.warning, fontWeight: FontWeight.w600),
        ),
    ];
    final failedShare = o.count == 0 ? 0.0 : o.failures / o.count;

    return Semantics(
      container: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: GraphQLOperationText(
                  info: GraphQLInfoEntity(
                    type: o.type,
                    name: o.name,
                    source: GraphQLSource.shape,
                  ),
                  fontSize: 12.5,
                  textAlign: LtrContent.align(context),
                ),
              ),
              const SizedBox(width: 10),
              Text(
                '${o.count}×',
                textDirection: LtrContent.direction,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: theme.textMuted,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: SizedBox(
              height: 6,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  ColoredBox(color: theme.surface3),
                  FractionallySizedBox(
                    alignment: AlignmentDirectional.centerStart,
                    widthFactor: max == 0 ? 0 : o.count / max,
                    child: Row(
                      // Stretched: a ColoredBox without a child is otherwise
                      // 0 high.
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (failedShare < 1)
                          Expanded(
                            flex: ((1 - failedShare) * 1000).round(),
                            child: ColoredBox(color: theme.graphql),
                          ),
                        if (failedShare > 0)
                          Expanded(
                            flex: (failedShare * 1000).round(),
                            child: ColoredBox(color: theme.danger),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (details.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text.rich(
              TextSpan(
                style: small,
                children: [
                  for (var i = 0; i < details.length; i++) ...[
                    if (i > 0) const TextSpan(text: ' · '),
                    details[i],
                  ],
                ],
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ],
      ),
    );
  }
}
