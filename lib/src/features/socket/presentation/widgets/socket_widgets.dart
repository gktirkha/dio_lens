import 'package:material_ui/material_ui.dart';

import '../../../../core/utils/format_utils.dart';
import '../../../../core/widgets/dio_lens_tag.dart';
import '../../../../theme/dio_lens_theme.dart';
import '../../../request_detail/domain/entities/request_detail_entity.dart';
import '../../../request_detail/presentation/widgets/body_view.dart';
import '../../../request_home/presentation/widgets/status_filter_bar.dart';
import '../../domain/entities/socket_session_entity.dart';

/// `LIVE` while a recorded subscription runs, then how it ended.
class SocketStateTag extends StatelessWidget {
  /// Creates the tag; a null [end] means live.
  const SocketStateTag({super.key, this.end});

  /// How the subscription ended; null while live.
  final SocketEnd? end;

  @override
  Widget build(BuildContext context) {
    final theme = DioLensTheme.of(context);
    final end = this.end;
    final (fg, bg) = switch (end) {
      null || SocketEnd.completed => (theme.success, theme.successBackground),
      SocketEnd.cancelled => (theme.pending, theme.pendingBackground),
      _ => (theme.danger, theme.dangerBackground),
    };
    return DioLensTag(
      label: end == null ? 'LIVE' : end.label.toUpperCase(),
      foreground: fg,
      background: bg,
      leading: end == null
          ? Icon(Icons.circle, size: 7, color: fg)
          : end.isClean
          ? null
          : Icon(Icons.error_outline_rounded, size: 12, color: fg),
    );
  }
}

/// `12 events`.
String socketEventsLabel(int events) =>
    '$events event${events == 1 ? '' : 's'}';

/// `12 events · 3.4 KB` for a recorded subscription.
String socketCounts(int events, int? bytes) =>
    '${socketEventsLabel(events)} · ${FormatUtils.bytes(bytes)}';

/// Box at the top of a subscription's Overview tab.
class SocketOverviewBox extends StatelessWidget {
  /// Creates the box for [request], which must have a socket.
  const SocketOverviewBox({super.key, required this.request});

  /// The recorded subscription.
  final RequestDetailEntity request;

  @override
  Widget build(BuildContext context) {
    final theme = DioLensTheme.of(context);
    final s = request.socket!;
    final rows = <(String, String)>[
      ('State', s.end?.label ?? 'Live'),
      if (s.closeCode case final code?) ('Close code', '$code'),
      if (request.errorMessage case final m?) ('Reason', m),
      ('Protocol', s.protocol.isEmpty ? '—' : s.protocol),
      ('Results', '${s.dataCount}'),
      ('Errors', '${s.errorCount}'),
      ('Events', socketCounts(s.eventCount, s.bytesReceived)),
      if (s.droppedEvents > 0)
        ('Kept', 'Last ${s.events.length}; ${s.droppedEvents} older dropped'),
    ];
    final label = TextStyle(
      fontSize: 10.5,
      fontWeight: FontWeight.w600,
      letterSpacing: 0.6,
      color: theme.textFaint,
    );
    return Container(
      decoration: BoxDecoration(
        color: theme.surface,
        border: Border.all(color: theme.border),
        borderRadius: BorderRadius.circular(12),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            color: theme.surface2,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
            // Wraps: the state tag goes under the title on narrow phones.
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 8,
              runSpacing: 6,
              children: [
                Text(
                  'SUBSCRIPTION',
                  style: label.copyWith(fontSize: 11, color: theme.text),
                ),
                SocketStateTag(end: s.end),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final (name, value) in rows)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(name.toUpperCase(), style: label),
                        const SizedBox(height: 3),
                        Text(
                          value,
                          style: theme.monoTextStyle.copyWith(
                            fontSize: 12.5,
                            color: theme.text,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

enum _EventFilter {
  all('All'),
  data('Data'),
  errors('Errors'),
  connection('Connection');

  const _EventFilter(this.label);

  final String label;

  bool matches(SocketEventEntity e) => switch (this) {
    _EventFilter.all => true,
    _EventFilter.data => e.isData,
    _EventFilter.errors => e.hasErrors,
    _EventFilter.connection => e.direction == SocketDirection.connection,
  };
}

/// A subscription's frames, newest first, with filters; each opens to show
/// its payload.
class SocketEventsTab extends StatefulWidget {
  /// Creates the tab for [request], already masked for the screen.
  const SocketEventsTab({super.key, required this.request});

  /// The recorded subscription.
  final RequestDetailEntity request;

  @override
  State<SocketEventsTab> createState() => _SocketEventsTabState();
}

class _SocketEventsTabState extends State<SocketEventsTab> {
  _EventFilter _filter = _EventFilter.all;

  @override
  Widget build(BuildContext context) {
    final theme = DioLensTheme.of(context);
    final s = widget.request.socket!;
    final shown = [
      for (final e in s.events.reversed)
        if (_filter.matches(e)) e,
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
          child: Row(
            children: [
              for (final f in _EventFilter.values) ...[
                DioLensFilterChip(
                  label: f.label,
                  selected: _filter == f,
                  onTap: () => setState(() => _filter = f),
                ),
                const SizedBox(width: 6),
              ],
            ],
          ),
        ),
        if (s.droppedEvents > 0)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
            child: Text(
              'Showing the last ${s.events.length} of ${s.eventCount} events.',
              style: TextStyle(fontSize: 11.5, color: theme.textFaint),
            ),
          ),
        Expanded(
          child: shown.isEmpty
              ? Center(
                  child: Text(
                    'No events.',
                    style: TextStyle(color: theme.textFaint),
                  ),
                )
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                  itemCount: shown.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 6),
                  itemBuilder: (context, i) => _EventRow(
                    // Keyed by position from the oldest, so open rows stay
                    // open as new events arrive at the top.
                    key: ValueKey(s.eventCount - i),
                    event: shown[i],
                    startedAt: widget.request.startedAt,
                  ),
                ),
        ),
      ],
    );
  }
}

class _EventRow extends StatefulWidget {
  const _EventRow({super.key, required this.event, required this.startedAt});

  final SocketEventEntity event;
  final DateTime startedAt;

  @override
  State<_EventRow> createState() => _EventRowState();
}

class _EventRowState extends State<_EventRow> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    final theme = DioLensTheme.of(context);
    final e = widget.event;
    final (icon, color) = switch (e.direction) {
      SocketDirection.sent => (Icons.north_east_rounded, theme.accent),
      SocketDirection.received => (Icons.south_west_rounded, theme.success),
      SocketDirection.connection => (Icons.power_rounded, theme.textMuted),
    };
    final typeColor = e.hasErrors ? theme.danger : theme.text;
    final offset = e.at.difference(widget.startedAt);
    final hasPayload = e.payload != null;
    return Container(
      decoration: BoxDecoration(
        color: theme.surface,
        border: Border.all(color: e.hasErrors ? theme.danger : theme.border),
        borderRadius: BorderRadius.circular(10),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InkWell(
            onTap: hasPayload ? () => setState(() => _open = !_open) : null,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
              child: Row(
                children: [
                  Icon(icon, size: 15, color: color),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      e.type,
                      overflow: TextOverflow.ellipsis,
                      style: theme.monoTextStyle.copyWith(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: typeColor,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    [
                      if (e.size > 0) FormatUtils.bytes(e.size),
                      offset.isNegative
                          ? FormatUtils.clockTime(e.at)
                          : '+${FormatUtils.duration(offset)}',
                    ].join(' · '),
                    style: TextStyle(
                      fontSize: 11,
                      color: theme.textFaint,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                  if (hasPayload)
                    Icon(
                      _open
                          ? Icons.expand_less_rounded
                          : Icons.expand_more_rounded,
                      size: 18,
                      color: theme.textFaint,
                    ),
                ],
              ),
            ),
          ),
          if (_open && hasPayload)
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 0, 10, 10),
              child: BodyView(
                body: e.payload,
                contentType: e.payload is String
                    ? 'text/plain'
                    : 'application/json',
                emptyLabel: 'No payload.',
              ),
            ),
        ],
      ),
    );
  }
}
