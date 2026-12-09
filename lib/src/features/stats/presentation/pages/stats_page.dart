import 'package:material_ui/material_ui.dart';

import '../../../../core/enums/export_format.dart';
import '../../../../core/navigation/dio_lens_navigator.dart';
import '../../../../core/utils/format_utils.dart';
import '../../../../core/widgets/dio_lens_refresh_indicator.dart';
import '../../../../theme/dio_lens_theme.dart';
import '../../../settings/presentation/widgets/settings_widgets.dart';
import '../../domain/entities/request_stats_entity.dart';
import '../controllers/stats_controller.dart';
import '../models/stats_ranking.dart';
import 'stats_ranking_page.dart';
import '../widgets/graphql_operation_list.dart';
import '../widgets/ranked_list.dart';
import '../widgets/stat_card.dart';
import '../widgets/stats_header.dart';
import '../widgets/stats_panel.dart';
import '../widgets/status_distribution.dart';

/// Stats of the captured requests: summary cards, status distribution and
/// ranked lists.
class StatsPage extends StatelessWidget {
  /// Creates the page.
  const StatsPage({
    super.key,
    required this.controller,
    this.onOpenSettings,
    this.onExport,
    this.onClearAll,
    this.showClearAll = true,
    this.onMinimize,
    this.includeSimulated,
    this.onIncludeSimulated,
  });

  /// Whether simulated requests are counted; null hides the switch
  /// (simulation is not available).
  final bool? includeSimulated;

  /// Turns counting simulated requests on or off.
  final ValueChanged<bool>? onIncludeSimulated;

  /// Owned by the caller, which also disposes it.
  final StatsController controller;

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
    return Material(
      color: theme.background,
      child: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            StatsHeader(
              onOpenSettings: onOpenSettings,
              onExport: onExport,
              onClearAll: onClearAll,
              showClearAll: showClearAll,
              onMinimize: onMinimize,
            ),
            if (includeSimulated case final include?)
              _IncludeSimulated(value: include, onChanged: onIncludeSimulated),
            Expanded(
              child: ListenableBuilder(
                listenable: controller,
                builder: (context, _) {
                  if (controller.isLoading) return const SizedBox.shrink();
                  final stats = controller.stats;
                  return DioLensRefreshIndicator(
                    onRefresh: controller.refresh,
                    child: stats.isEmpty
                        ? const _EmptyStats()
                        : _StatsBody(
                            stats: stats,
                            onOpenRanking: (ranking) => _openList(
                              context,
                              ranking.title,
                              (stats) => switch (ranking.items(stats)) {
                                final items when items.isNotEmpty => RankedList(
                                  items: items,
                                ),
                                _ => null,
                              },
                            ),
                            onOpenOperations: () => _openList(
                              context,
                              graphqlOperationsTitle,
                              (stats) => stats.graphqlOperations.isEmpty
                                  ? null
                                  : GraphQLOperationList(
                                      operations: stats.graphqlOperations,
                                    ),
                            ),
                          ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Title of the GraphQL operations panel.
  static const String graphqlOperationsTitle = 'GraphQL operations';

  void _openList(
    BuildContext context,
    String title,
    Widget? Function(RequestStatsEntity stats) content,
  ) {
    pushDioLensPage<void>(
      context,
      builder: (_) => StatsRankingPage(
        controller: controller,
        title: title,
        content: content,
      ),
    );
  }
}

class _StatsBody extends StatelessWidget {
  const _StatsBody({
    required this.stats,
    required this.onOpenRanking,
    required this.onOpenOperations,
  });

  final RequestStatsEntity stats;
  final ValueChanged<StatsRanking> onOpenRanking;
  final VoidCallback onOpenOperations;

  @override
  Widget build(BuildContext context) {
    final theme = DioLensTheme.of(context);
    final successRate = stats.successRate;

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsetsDirectional.fromSTEB(16, 14, 16, 18),
      children: [
        StatCardGrid(
          cards: [
            StatCard(label: 'Total requests', value: '${stats.totalRequests}'),
            StatCard(
              label: 'Success rate',
              value: successRate == null
                  ? '—'
                  : '${(successRate * 100).toStringAsFixed(1)}%',
              valueColor: theme.success,
            ),
            StatCard(
              label: 'Avg latency',
              value: FormatUtils.duration(stats.averageLatency),
            ),
            StatCard(
              label: 'p95 latency',
              value: FormatUtils.duration(stats.p95Latency),
            ),
            StatCard(
              label: 'Data transferred',
              value: FormatUtils.bytes(stats.totalBytes),
            ),
            StatCard(
              label: 'Error count',
              value: '${stats.errorCount}',
              valueColor: theme.danger,
            ),
          ],
        ),
        const SizedBox(height: 16),
        StatsPanel(
          title: 'Status code distribution',
          child: StatusDistribution(
            shares: stats.statusDistribution,
            total: stats.totalRequests,
          ),
        ),
        if (stats.graphqlOperations.isNotEmpty) ...[
          const SizedBox(height: 16),
          StatsPanel(
            title: StatsPage.graphqlOperationsTitle,
            onTap: onOpenOperations,
            child: GraphQLOperationList(
              operations: stats.graphqlOperations
                  .take(StatsRanking.previewCount)
                  .toList(),
            ),
          ),
        ],
        for (final ranking in StatsRanking.values)
          if (ranking.items(stats) case final items when items.isNotEmpty) ...[
            const SizedBox(height: 16),
            StatsPanel(
              title: ranking.title,
              onTap: () => onOpenRanking(ranking),
              child: RankedList(
                items: items.take(StatsRanking.previewCount).toList(),
              ),
            ),
          ],
      ],
    );
  }
}

class _EmptyStats extends StatelessWidget {
  const _EmptyStats();

  @override
  Widget build(BuildContext context) {
    final theme = DioLensTheme.of(context);
    return SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsetsDirectional.fromSTEB(36, 70, 36, 40),
      child: Column(
        // Full width, so the icon and centered text sit in the middle.
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Icon(Icons.bar_chart_rounded, size: 40, color: theme.textFaint),
          const SizedBox(height: 10),
          Text(
            'No stats yet',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: theme.text,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            'Stats appear once Dio Lens has captured some requests.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12.5,
              height: 1.5,
              color: theme.textMuted,
            ),
          ),
        ],
      ),
    );
  }
}

class _IncludeSimulated extends StatelessWidget {
  const _IncludeSimulated({required this.value, required this.onChanged});

  final bool value;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = DioLensTheme.of(context);
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: theme.border)),
      ),
      child: Row(
        children: [
          Icon(Icons.science_outlined, size: 16, color: theme.simulation),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Include simulated',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: theme.text,
                  ),
                ),
                Text(
                  value
                      ? 'Fake responses count toward these stats'
                      : 'Simulated requests are left out',
                  style: TextStyle(fontSize: 11.5, color: theme.textFaint),
                ),
              ],
            ),
          ),
          DioLensSwitch(
            value: value,
            semanticLabel: 'Include simulated requests',
            onChanged: (v) => onChanged?.call(v),
          ),
        ],
      ),
    );
  }
}
