import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../../../core/widgets/dio_lens_confirm_dialog.dart';
import '../../../../core/widgets/dio_lens_icon_button.dart';
import '../../../../core/widgets/dio_lens_menu.dart';
import '../../../../theme/dio_lens_theme.dart';
import '../../../settings/presentation/widgets/settings_widgets.dart';
import '../../data/dio_lens_simulation_store.dart';
import '../../domain/entities/dio_lens_simulation_rule.dart';
import '../../domain/utils/simulation_labels.dart';
import '../widgets/simulation_widgets.dart';
import 'simulation_editor_sheet.dart';
import 'simulation_transfer_sheets.dart';
import '../../../../core/utils/http_methods.dart';

/// Filter chips of the Simulations tab.
enum SimulationRuleFilter {
  /// Every rule.
  all('All'),

  /// Rules that are on.
  active('Active'),

  /// Rules that are off.
  off('Off'),

  /// Rules that fired today.
  firedToday('Fired today');

  const SimulationRuleFilter(this.label);

  /// Chip label.
  final String label;
}

/// The Simulations tab: every rule, a master switch, filters and search.
class SimulationsPage extends StatefulWidget {
  /// Creates the page.
  const SimulationsPage({
    super.key,
    required this.store,
    this.onShowRequests,
    this.onOpenSettings,
    this.onMinimize,
    this.confirmsDelete = false,
    this.confirmsDeleteAll = true,
    this.seedFor,
  });

  /// The captured request with an id, as a seed for the editor's match
  /// presets; null when it is gone.
  final Future<SimulationSeed?> Function(String requestId)? seedFor;

  /// The rules.
  final DioLensSimulationStore store;

  /// Shows the requests simulated by a rule, in the Requests tab.
  final ValueChanged<String>? onShowRequests;

  /// Opens the settings sheet.
  final VoidCallback? onOpenSettings;

  /// Closes Dio Lens.
  final VoidCallback? onMinimize;

  /// Whether deleting one rule asks first.
  final bool confirmsDelete;

  /// Whether Delete all asks first.
  final bool confirmsDeleteAll;

  @override
  State<SimulationsPage> createState() => _SimulationsPageState();
}

class _SimulationsPageState extends State<SimulationsPage> {
  SimulationRuleFilter _filter = SimulationRuleFilter.all;
  bool _searchOpen = false;
  final TextEditingController _search = TextEditingController();
  bool _selecting = false;
  final Set<String> _selected = {};
  Set<String> _highlight = {};
  Timer? _highlightTimer;

  Future<void> _export({
    SimulationExportScope scope = SimulationExportScope.all,
    String? ruleId,
  }) async {
    final done = await showSimulationExport(
      context,
      store: _store,
      scope: scope,
      ruleId: ruleId,
      selected: _selected.toList(),
    );
    if (done && scope == SimulationExportScope.selected && mounted) {
      setState(() {
        _selecting = false;
        _selected.clear();
      });
    }
  }

  Future<void> _import() async {
    final ids = await showSimulationImport(context, store: _store);
    if (!mounted || ids.isEmpty) return;
    setState(() {
      _filter = SimulationRuleFilter.all;
      _search.clear();
      _searchOpen = false;
      _selecting = false;
      _highlight = ids.toSet();
    });
    _highlightTimer?.cancel();
    _highlightTimer = Timer(const Duration(milliseconds: 2400), () {
      if (mounted) setState(() => _highlight = {});
    });
  }

  DioLensSimulationStore get _store => widget.store;

  @override
  void initState() {
    super.initState();
    _store.ready.then((_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _highlightTimer?.cancel();
    _search.dispose();
    super.dispose();
  }

  bool _passes(DioLensSimulationRule r) {
    switch (_filter) {
      case SimulationRuleFilter.active when !r.enabled:
      case SimulationRuleFilter.off when r.enabled:
        return false;
      case SimulationRuleFilter.firedToday:
        final at = r.lastFiredAt;
        final now = DateTime.now();
        if (at == null ||
            at.year != now.year ||
            at.month != now.month ||
            at.day != now.day) {
          return false;
        }
      default:
    }
    final q = _search.text.trim().toLowerCase();
    if (q.isEmpty) return true;
    return '${r.name} ${r.match.host} ${r.match.path}'.toLowerCase().contains(
      q,
    );
  }

  Future<void> _edit(DioLensSimulationRule rule) async {
    // Presets come from the request the rule was made from, when it is still
    // captured; otherwise from the rule's own match.
    final source = rule.sourceRequestId;
    final seed = source == null ? null : await widget.seedFor?.call(source);
    if (!mounted) return;
    await showSimulationEditor(
      context,
      store: _store,
      rule: rule,
      seed: seed,
      confirmsDelete: widget.confirmsDelete,
    );
  }

  void _new() => showSimulationEditor(context, store: _store);

  Future<void> _delete(DioLensSimulationRule rule) async {
    if (widget.confirmsDelete &&
        !await showDioLensConfirmDialog(
          context,
          title: 'Delete simulation?',
          message: 'Delete ${rule.name}? This cannot be undone.',
          action: 'Delete',
        )) {
      return;
    }
    _store.delete(rule.id);
  }

  Future<void> _deleteAll() async {
    final count = _store.state.value.rules.length;
    if (widget.confirmsDeleteAll &&
        !await showDioLensConfirmDialog(
          context,
          title: 'Delete all simulations?',
          message:
              'Delete all $count simulation${count == 1 ? '' : 's'}? '
              'This cannot be undone.',
          action: 'Delete all',
        )) {
      return;
    }
    _store.deleteAll();
  }

  @override
  Widget build(BuildContext context) {
    final theme = DioLensTheme.of(context);
    return Material(
      color: theme.background,
      child: SafeArea(
        bottom: false,
        child: ValueListenableBuilder<DioLensSimulationState>(
          valueListenable: _store.state,
          builder: (context, state, _) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _header(theme, state),
              Expanded(child: _list(theme, state)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _header(DioLensTheme theme, DioLensSimulationState state) {
    final hasRules = state.rules.isNotEmpty;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: theme.background,
        border: Border(bottom: BorderSide(color: theme.border)),
      ),
      child: Padding(
        padding: EdgeInsetsDirectional.fromSTEB(
          widget.onMinimize == null ? 16 : 6,
          10,
          10,
          10,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                if (widget.onMinimize case final onMinimize?) ...[
                  DioLensIconButton(
                    icon: Icons.chevron_left_rounded,
                    tooltip: 'Close Dio Lens',
                    onPressed: onMinimize,
                  ),
                  const SizedBox(width: 4),
                ],
                Expanded(
                  child: Text(
                    'Simulations',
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
                DioLensIconButton(
                  icon: Icons.search_rounded,
                  tooltip: 'Search simulations',
                  active: _searchOpen,
                  onPressed: () => setState(() {
                    _searchOpen = !_searchOpen;
                    if (!_searchOpen) _search.clear();
                  }),
                ),
                MenuAnchor(
                  style: dioLensMenuStyle(theme, minWidth: 220),
                  alignmentOffset: const Offset(0, 4),
                  menuChildren: [
                    MenuItemButton(
                      style: dioLensMenuItemStyle(context),
                      leadingIcon: const Icon(Icons.add_rounded),
                      onPressed: _new,
                      child: const Text('New simulation'),
                    ),
                    MenuItemButton(
                      style: dioLensMenuItemStyle(context),
                      leadingIcon: const Icon(Icons.checklist_rounded),
                      onPressed: hasRules
                          ? () => setState(() {
                              _selecting = true;
                              _selected.clear();
                            })
                          : null,
                      child: const Text('Select rules'),
                    ),
                    MenuItemButton(
                      style: dioLensMenuItemStyle(context),
                      leadingIcon: const Icon(Icons.download_rounded),
                      onPressed: hasRules ? _export : null,
                      child: const Text('Export…'),
                    ),
                    MenuItemButton(
                      style: dioLensMenuItemStyle(context),
                      leadingIcon: const Icon(Icons.upload_rounded),
                      onPressed: _import,
                      child: const Text('Import…'),
                    ),
                    MenuItemButton(
                      style: dioLensMenuItemStyle(context),
                      leadingIcon: const Icon(Icons.block_rounded),
                      onPressed: state.activeCount == 0
                          ? null
                          : _store.turnAllOff,
                      child: const Text('Turn all off'),
                    ),
                    MenuItemButton(
                      style: dioLensMenuItemStyle(
                        context,
                        foreground: theme.danger,
                      ),
                      leadingIcon: const Icon(Icons.delete_outline_rounded),
                      onPressed: hasRules ? _deleteAll : null,
                      child: const Text('Delete all'),
                    ),
                    const DioLensMenuDivider(),
                    MenuItemButton(
                      style: dioLensMenuItemStyle(context),
                      leadingIcon: const Icon(Icons.settings_outlined),
                      onPressed: widget.onOpenSettings,
                      child: const Text('Settings'),
                    ),
                    MenuItemButton(
                      style: dioLensMenuItemStyle(context),
                      leadingIcon: const Icon(
                        Icons.keyboard_arrow_down_rounded,
                      ),
                      onPressed: widget.onMinimize,
                      child: const Text('Minimize Dio Lens'),
                    ),
                  ],
                  builder: (context, controller, _) => DioLensIconButton(
                    icon: Icons.more_vert_rounded,
                    tooltip: 'More options',
                    active: controller.isOpen,
                    onPressed: () => controller.isOpen
                        ? controller.close()
                        : controller.open(),
                  ),
                ),
              ],
            ),
            if (_searchOpen)
              Padding(
                padding: const EdgeInsetsDirectional.only(top: 8, end: 6),
                child: TextField(
                  controller: _search,
                  autofocus: true,
                  decoration: const InputDecoration(
                    isDense: true,
                    prefixIcon: Icon(Icons.search_rounded, size: 18),
                    hintText: 'Search names, hosts and paths',
                  ),
                  onChanged: (_) => setState(() {}),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _list(DioLensTheme theme, DioLensSimulationState state) {
    if (state.rules.isEmpty) {
      return _Empty(
        icon: Icons.science_outlined,
        title: 'No simulations yet',
        body:
            'Open a request and tap Simulate to fake an error, a delay or a '
            'response.',
        action: Wrap(
          spacing: 8,
          alignment: WrapAlignment.center,
          children: [
            TextButton.icon(
              onPressed: _new,
              icon: const Icon(Icons.add_rounded, size: 18),
              label: const Text('New simulation'),
            ),
            TextButton.icon(
              onPressed: _import,
              icon: const Icon(Icons.upload_rounded, size: 18),
              label: const Text('Import'),
            ),
          ],
        ),
      );
    }
    final rules = state.rules.where(_passes).toList();
    final on = [
      for (final r in rules)
        if (r.enabled) r,
    ];
    final off = [
      for (final r in rules)
        if (!r.enabled) r,
    ];
    return ListView(
      padding: const EdgeInsets.only(bottom: 24),
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
          child: _selecting
              ? _SelectionBar(
                  count: _selected.length,
                  allSelected:
                      rules.isNotEmpty &&
                      rules.every((r) => _selected.contains(r.id)),
                  onAll: () => setState(() {
                    if (rules.every((r) => _selected.contains(r.id))) {
                      _selected.clear();
                    } else {
                      _selected.addAll(rules.map((r) => r.id));
                    }
                  }),
                  onExport: _selected.isEmpty
                      ? null
                      : () => _export(scope: SimulationExportScope.selected),
                  onDone: () => setState(() {
                    _selecting = false;
                    _selected.clear();
                  }),
                )
              : _MasterCard(
                  state: state,
                  onChanged: (on) => _store.setPaused(!on),
                ),
        ),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
          child: Row(
            children: [
              for (final f in SimulationRuleFilter.values) ...[
                if (f != SimulationRuleFilter.values.first)
                  const SizedBox(width: 6),
                _FilterChip(
                  label: f.label,
                  selected: _filter == f,
                  onTap: () => setState(() => _filter = f),
                ),
              ],
            ],
          ),
        ),
        if (rules.isEmpty)
          _search.text.trim().isNotEmpty
              ? _Empty(
                  icon: Icons.search_rounded,
                  title: 'No simulations match “${_search.text.trim()}”',
                  body: 'Search looks at rule names, hosts and paths.',
                )
              : const _Empty(
                  icon: Icons.science_outlined,
                  title: 'Nothing here',
                  body: 'No rules fit this filter. Try All.',
                ),
        if (on.isNotEmpty) ...[
          _GroupLabel(label: 'Active', count: on.length),
          for (final r in on) _tile(r, state),
        ],
        if (off.isNotEmpty) ...[
          _GroupLabel(label: 'Off', count: off.length),
          for (final r in off) _tile(r, state),
        ],
        if (_filter == SimulationRuleFilter.all && _search.text.trim().isEmpty)
          ValueListenableBuilder<Set<String>>(
            valueListenable: _store.clientsWithoutDio,
            builder: (context, clients, _) => Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final c in clients)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                    child: SimulationNote(
                      c.isEmpty
                          ? "A client can't be simulated: pass dio to "
                                'DioLensInterceptor(dio: dio)'
                          : "Client “$c” can't be simulated: pass dio to "
                                'DioLensInterceptor(dio: dio)',
                    ),
                  ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _tile(DioLensSimulationRule rule, DioLensSimulationState state) =>
      SimulationRuleTile(
        key: ValueKey(rule.id),
        rule: rule,
        paused: state.paused,
        highlighted: _highlight.contains(rule.id),
        selected: _selecting ? _selected.contains(rule.id) : null,
        onTap: _selecting
            ? () => setState(
                () => _selected.contains(rule.id)
                    ? _selected.remove(rule.id)
                    : _selected.add(rule.id),
              )
            : () => _edit(rule),
        onExport: () =>
            _export(scope: SimulationExportScope.one, ruleId: rule.id),
        onFix: () => _edit(rule),
        onEnabled: (v) => _store.setEnabled(rule.id, v),
        onDelete: () => _delete(rule),
        onDuplicate: () => _store.duplicate(rule.id),
        onShowRequests: widget.onShowRequests == null
            ? null
            : () => widget.onShowRequests!(rule.id),
      );
}

class _MasterCard extends StatelessWidget {
  const _MasterCard({required this.state, required this.onChanged});

  final DioLensSimulationState state;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = DioLensTheme.of(context);
    final on = !state.paused;
    final count = state.activeCount;
    final title = on
        ? 'Simulation on · $count ${count == 1 ? 'rule' : 'rules'} active'
        : 'Paused';
    return Semantics(
      toggled: on,
      button: true,
      label: title,
      child: Material(
        color: on ? theme.simulationBackground : theme.surface2,
        shape: RoundedRectangleBorder(
          side: BorderSide(
            color: on ? theme.simulation.withValues(alpha: 0.5) : theme.border,
          ),
          borderRadius: BorderRadius.circular(14),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => onChanged(!on),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(
              children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: on
                        ? theme.simulation.withValues(alpha: 0.18)
                        : theme.surface3,
                    borderRadius: BorderRadius.circular(9),
                  ),
                  child: Icon(
                    Icons.science_outlined,
                    size: 18,
                    color: on ? theme.simulation : theme.textMuted,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          color: on ? theme.simulation : theme.text,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        on
                            ? 'Tap to pause every rule at once'
                            : 'Rules are kept but not applied',
                        style: TextStyle(
                          fontSize: 11.5,
                          color: theme.textFaint,
                        ),
                      ),
                    ],
                  ),
                ),
                ExcludeSemantics(
                  child: DioLensSwitch(
                    value: on,
                    activeColor: theme.simulation,
                    onChanged: onChanged,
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

class _SelectionBar extends StatelessWidget {
  const _SelectionBar({
    required this.count,
    required this.allSelected,
    required this.onAll,
    required this.onExport,
    required this.onDone,
  });

  final int count;
  final bool allSelected;
  final VoidCallback onAll;
  final VoidCallback? onExport;
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    final theme = DioLensTheme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: theme.surface2,
        border: Border.all(color: theme.border),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Expanded(
            child: Semantics(
              liveRegion: true,
              child: Text(
                '$count selected',
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  color: theme.text,
                ),
              ),
            ),
          ),
          TextButton(
            onPressed: onAll,
            child: Text(allSelected ? 'Select none' : 'Select all'),
          ),
          FilledButton.icon(
            onPressed: onExport,
            style: FilledButton.styleFrom(
              backgroundColor: theme.accent,
              foregroundColor: theme.onAccent,
              visualDensity: VisualDensity.compact,
            ),
            icon: const Icon(Icons.download_rounded, size: 16),
            label: const Text('Export'),
          ),
          TextButton(onPressed: onDone, child: const Text('Done')),
        ],
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = DioLensTheme.of(context);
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
            child: Text(
              label,
              style: TextStyle(
                color: selected ? theme.onAccent : theme.textMuted,
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _GroupLabel extends StatelessWidget {
  const _GroupLabel({required this.label, required this.count});

  final String label;
  final int count;

  @override
  Widget build(BuildContext context) {
    final theme = DioLensTheme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 6),
      child: Row(
        children: [
          Text(
            label.toUpperCase(),
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.55,
              color: theme.textFaint,
            ),
          ),
          const SizedBox(width: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
            decoration: BoxDecoration(
              color: theme.surface3,
              borderRadius: BorderRadius.circular(99),
            ),
            child: Text(
              '$count',
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w700,
                color: theme.textMuted,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty({
    required this.icon,
    required this.title,
    required this.body,
    this.action,
  });

  final IconData icon;
  final String title;
  final String body;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final theme = DioLensTheme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(32, 56, 32, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 34, color: theme.textFaint),
          const SizedBox(height: 12),
          Text(
            title,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: theme.text,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            body,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12.5,
              height: 1.45,
              color: theme.textMuted,
            ),
          ),
          if (action case final action?) ...[
            const SizedBox(height: 12),
            action,
          ],
        ],
      ),
    );
  }
}

/// One rule in the Simulations tab: its switch, name, what it does, what it
/// matches and how often it fired, with Delete, Edit, Duplicate and Show
/// requests.
class SimulationRuleTile extends StatelessWidget {
  /// Creates the row.
  const SimulationRuleTile({
    super.key,
    required this.rule,
    required this.onTap,
    required this.onEnabled,
    this.paused = false,
    this.onDelete,
    this.onDuplicate,
    this.onShowRequests,
    this.onExport,
    this.onFix,
    this.selected,
    this.highlighted = false,
  });

  /// Exports the rule.
  final VoidCallback? onExport;

  /// Opens the rule at what needs attention after an import.
  final VoidCallback? onFix;

  /// Whether the row is picked; null outside selection mode.
  final bool? selected;

  /// Briefly marks a rule just imported.
  final bool highlighted;

  /// The rule.
  final DioLensSimulationRule rule;

  /// Whether every rule is paused.
  final bool paused;

  /// Edits the rule.
  final VoidCallback onTap;

  /// Turns the rule on or off.
  final ValueChanged<bool> onEnabled;

  /// Deletes the rule.
  final VoidCallback? onDelete;

  /// Duplicates the rule.
  final VoidCallback? onDuplicate;

  /// Shows the requests the rule simulated.
  final VoidCallback? onShowRequests;

  @override
  Widget build(BuildContext context) {
    final theme = DioLensTheme.of(context);
    final method = rule.match.method;
    final dot = method == DioLensSimulationMatch.anyMethod
        ? theme.textFaint
        : methodColors(theme, method).$1;
    final selecting = selected != null;
    final attention = [
      if (rule.redactedValues case final n when n > 0)
        'Fill in $n redacted ${n == 1 ? 'value' : 'values'}',
      if (rule.missingFiles.length case final n when n > 0)
        'Choose $n missing ${n == 1 ? 'file' : 'files'}',
    ];
    return AnimatedContainer(
      duration: const Duration(milliseconds: 400),
      decoration: BoxDecoration(
        color: highlighted || (selected ?? false)
            ? theme.accent.withValues(alpha: 0.08)
            : null,
        border: Border(bottom: BorderSide(color: theme.border)),
      ),
      child: InkWell(
        onTap: onTap,
        child: Opacity(
          opacity: rule.enabled ? 1 : 0.6,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                LayoutBuilder(
                  builder: (context, constraints) => Row(
                    children: [
                      if (selecting)
                        Checkbox(
                          value: selected,
                          semanticLabel: 'Select ${rule.name}',
                          onChanged: (_) => onTap(),
                        )
                      else
                        DioLensSwitch(
                          value: rule.enabled,
                          semanticLabel: '${rule.name} enabled',
                          onChanged: onEnabled,
                        ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          rule.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w700,
                            color: theme.text,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      // Wraps instead of pushing past the edge; the name
                      // keeps at least half the row.
                      ConstrainedBox(
                        constraints: BoxConstraints(
                          maxWidth: constraints.maxWidth * 0.5,
                        ),
                        child: Wrap(
                          alignment: WrapAlignment.end,
                          runSpacing: 4,
                          children: [
                            for (final chip in simulationChips(rule).take(2))
                              Padding(
                                padding: const EdgeInsetsDirectional.only(
                                  start: 4,
                                ),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: theme.simulationBackground,
                                    borderRadius: BorderRadius.circular(5),
                                  ),
                                  child: Text(
                                    chip,
                                    style: theme.monoTextStyle.copyWith(
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w700,
                                      color: theme.simulation,
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Container(
                      width: 6,
                      height: 6,
                      decoration: BoxDecoration(
                        color: dot,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        rule.match.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textDirection: TextDirection.ltr,
                        style: theme.monoTextStyle.copyWith(
                          fontSize: 12,
                          color: theme.textMuted,
                        ),
                      ),
                    ),
                  ],
                ),
                if (attention.isNotEmpty && !selecting)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: InkWell(
                      onTap: onFix,
                      borderRadius: BorderRadius.circular(6),
                      child: Row(
                        children: [
                          Icon(
                            Icons.warning_amber_rounded,
                            size: 15,
                            color: theme.warning,
                          ),
                          const SizedBox(width: 6),
                          Flexible(
                            child: Text(
                              attention.join(' · '),
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: theme.warning,
                              ),
                            ),
                          ),
                          Icon(
                            Icons.chevron_right_rounded,
                            size: 16,
                            color: theme.warning,
                          ),
                        ],
                      ),
                    ),
                  ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        ruleMetaLine(rule),
                        style: TextStyle(
                          fontSize: 11.5,
                          color: theme.textFaint,
                        ),
                      ),
                    ),
                    if (!selecting) ...[
                      if (onDelete case final onDelete?)
                        _RowButton(
                          icon: Icons.delete_outline_rounded,
                          tooltip: 'Delete ${rule.name}',
                          onTap: onDelete,
                          danger: true,
                        ),
                      _RowButton(
                        icon: Icons.edit_outlined,
                        tooltip: 'Edit ${rule.name}',
                        onTap: onTap,
                      ),
                      if (onDuplicate case final onDuplicate?)
                        _RowButton(
                          icon: Icons.copy_rounded,
                          tooltip: 'Duplicate ${rule.name}',
                          onTap: onDuplicate,
                        ),
                      if (onShowRequests case final onShowRequests?)
                        _RowButton(
                          icon: Icons.list_rounded,
                          tooltip: 'Show requests simulated by ${rule.name}',
                          onTap: onShowRequests,
                        ),
                      if (onExport case final onExport?)
                        _RowButton(
                          icon: Icons.download_rounded,
                          tooltip: 'Export ${rule.name}',
                          onTap: onExport,
                        ),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _RowButton extends StatelessWidget {
  const _RowButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
    this.danger = false,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final theme = DioLensTheme.of(context);
    return Padding(
      padding: const EdgeInsetsDirectional.only(start: 6),
      child: Tooltip(
        message: tooltip,
        child: Material(
          color: danger ? theme.dangerBackground : theme.surface2,
          shape: RoundedRectangleBorder(
            side: BorderSide(
              color: danger
                  ? theme.danger.withValues(alpha: 0.35)
                  : theme.border,
            ),
            borderRadius: BorderRadius.circular(8),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: SizedBox(
              width: 32,
              height: 32,
              child: Icon(
                icon,
                size: 16,
                color: danger ? theme.danger : theme.textMuted,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
