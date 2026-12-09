import 'dart:math';

import 'package:flutter/foundation.dart';

import '../../../core/storage/dio_lens_store.dart';
import '../domain/entities/dio_lens_simulation_rule.dart';
import 'simulation_tools.dart';
import 'simulation_transfer.dart';

/// The simulation rules and their switches.
@immutable
class DioLensSimulationState {
  /// Creates the state.
  const DioLensSimulationState({
    this.rules = const [],
    this.paused = false,
    this.includeInStats = false,
  });

  /// Every rule, newest first.
  final List<DioLensSimulationRule> rules;

  /// Whether every rule is paused at once, without changing each rule's own
  /// switch.
  final bool paused;

  /// Whether Stats counts simulated requests.
  final bool includeInStats;

  /// Rules that are switched on.
  int get activeCount => rules.where((r) => r.enabled).length;

  /// Whether any rule applies right now.
  bool get isSimulating => !paused && activeCount > 0;

  /// A copy with the given fields replaced.
  DioLensSimulationState copyWith({
    List<DioLensSimulationRule>? rules,
    bool? paused,
    bool? includeInStats,
  }) => DioLensSimulationState(
    rules: rules ?? this.rules,
    paused: paused ?? this.paused,
    includeInStats: includeInStats ?? this.includeInStats,
  );
}

/// Simulation rules in memory, written through to storage. Picks the rule for
/// a request and counts its hits.
class DioLensSimulationStore {
  /// Creates the store over [store]'s storage; [seeds] are added once each,
  /// by id. [allowed] says whether simulation is available in this build.
  DioLensSimulationStore({
    required this._store,
    required this._allowed,
    this._seeds = const [],
    this.tools = const SimulationTools(),
    Random? random,
  }) : _random = random ?? Random();

  /// The app's file picker, export and share handlers.
  final SimulationTools tools;

  final DioLensStore _store;
  final bool Function() _allowed;
  final List<DioLensSimulationRule> _seeds;
  final Random _random;
  final Set<String> _seeded = {};

  final ValueNotifier<DioLensSimulationState> _state = ValueNotifier(
    const DioLensSimulationState(),
  );

  int _sequence = 0;

  final ValueNotifier<Set<String>> _clientsWithoutDio = ValueNotifier({});

  /// Names of the clients whose `DioLensInterceptor` was added without its
  /// Dio, so no rule applies to them; '' is a client without a name.
  ValueListenable<Set<String>> get clientsWithoutDio => _clientsWithoutDio;

  /// Notes that the client named [name] can't be simulated.
  void noteClientWithoutDio(String? name) {
    final key = name ?? '';
    if (_clientsWithoutDio.value.contains(key)) return;
    _clientsWithoutDio.value = {..._clientsWithoutDio.value, key};
  }

  /// Current rules and switches; empty until [ready].
  ValueListenable<DioLensSimulationState> get state => _state;

  /// Whether simulation is available in this build.
  bool get isAllowed => _allowed();

  /// Completes once the stored rules are loaded and the seeds added.
  late final Future<void> ready = _load().whenComplete(() => _loaded = true);

  bool _loaded = false;

  /// Whether [ready] completed.
  bool get isLoaded => _loaded;

  /// A new rule id.
  String newRuleId() =>
      'rule-${DateTime.now().microsecondsSinceEpoch.toRadixString(36)}'
      '-${(_sequence++).toRadixString(36)}';

  /// The rule with [id], or null.
  DioLensSimulationRule? ruleById(String id) {
    for (final r in _state.value.rules) {
      if (r.id == id) return r;
    }
    return null;
  }

  /// The enabled rule that wins for a request with [method] and [uri]: the
  /// most specific, then the newest. [operation] is the request's GraphQL
  /// operation, null when it is not GraphQL. Null when none matches, or when
  /// paused (unless [ignorePause]).
  DioLensSimulationRule? ruleFor(
    String method,
    Uri uri, {
    bool ignorePause = false,
    String? client,
    DioLensGraphQLOperation? operation,
  }) {
    final s = _state.value;
    if (s.paused && !ignorePause) return null;
    DioLensSimulationRule? best;
    for (final rule in s.rules) {
      if (!rule.enabled ||
          !rule.match.matches(
            method,
            uri,
            client: client,
            operation: operation,
          )) {
        continue;
      }
      if (best == null || _beats(rule, best)) best = rule;
    }
    return best;
  }

  /// The other rules that can match the same requests as [rule], strongest
  /// first.
  List<DioLensSimulationRule> overlapping(DioLensSimulationRule rule) {
    final others = [
      for (final r in _state.value.rules)
        if (r.id != rule.id && r.match.overlaps(rule.match)) r,
    ]..sort((a, b) => _beats(a, b) ? -1 : 1);
    return others;
  }

  /// Whether [a] wins over [b] when both match.
  static bool _beats(DioLensSimulationRule a, DioLensSimulationRule b) {
    final diff = a.match.specificity - b.match.specificity;
    if (diff != 0) return diff > 0;
    final at = a.createdAt, bt = b.createdAt;
    if (at == null || bt == null) return false;
    return at.isAfter(bt);
  }

  /// Picks the rule that fires for a request with [method] and [uri], and
  /// counts the hit. Null when simulation is off, nothing matches, or a
  /// percentage limit skipped this request.
  DioLensSimulationRule? take(
    String method,
    Uri uri, {
    String? client,
    DioLensGraphQLOperation? operation,
  }) {
    if (!isAllowed) return null;
    final rule = ruleFor(method, uri, client: client, operation: operation);
    if (rule == null) return null;
    final limit = rule.limit;
    if (limit.mode == DioLensSimulationLimitMode.percent &&
        _random.nextInt(100) >= limit.percent) {
      return null;
    }
    var updated = rule.copyWith(
      hits: rule.hits + 1,
      lastFiredAt: DateTime.now(),
    );
    if (limit.mode == DioLensSimulationLimitMode.next) {
      final left = limit.remaining - 1;
      updated = left > 0
          ? updated.copyWith(limit: limit.copyWith(remaining: left))
          : updated.copyWith(
              enabled: false,
              limit: limit.copyWith(remaining: limit.count),
            );
    }
    _replace(updated);
    return rule;
  }

  /// Adds [rule], or replaces the rule with its id.
  void save(DioLensSimulationRule rule) {
    final rules = [..._state.value.rules];
    final i = rules.indexWhere((r) => r.id == rule.id);
    if (i < 0) {
      rules.insert(
        0,
        rule.createdAt == null
            ? rule.copyWith(createdAt: DateTime.now())
            : rule,
      );
    } else {
      rules[i] = rule;
    }
    _set(_state.value.copyWith(rules: rules));
  }

  /// Turns the rule with [id] on or off; a rule limited to the next N
  /// requests starts counting again.
  void setEnabled(String id, bool enabled) {
    final rule = ruleById(id);
    if (rule == null || rule.enabled == enabled) return;
    _replace(
      rule.copyWith(
        enabled: enabled,
        limit: enabled
            ? rule.limit.copyWith(remaining: rule.limit.count)
            : null,
      ),
    );
  }

  /// A copy of the rule with [id], added as the newest rule; returns it.
  DioLensSimulationRule? duplicate(String id) {
    final rule = ruleById(id);
    if (rule == null) return null;
    final copy = rule.copyWith(
      id: newRuleId(),
      name: '${rule.name} (copy)',
      hits: 0,
      createdAt: DateTime.now(),
    );
    final rules = [..._state.value.rules];
    rules.insert(rules.indexWhere((r) => r.id == id), copy);
    _set(_state.value.copyWith(rules: rules));
    return copy;
  }

  /// Removes the rule with [id].
  void delete(String id) => _set(
    _state.value.copyWith(
      rules: [
        for (final r in _state.value.rules)
          if (r.id != id) r,
      ],
    ),
  );

  /// Adds [rules] from an import, newest first. A rule whose id exists is
  /// handled as [conflict] says; [hosts] maps old hosts to new ones. Rules
  /// arrive off unless [enable] (or they replace a rule that was on), and
  /// always off when they need attention.
  DioLensImportResult importRules(
    List<DioLensSimulationRule> rules, {
    DioLensImportConflict conflict = DioLensImportConflict.replace,
    Map<String, String> hosts = const {},
    bool enable = false,
    int skipped = 0,
    List<String> invalid = const [],
  }) {
    final list = [..._state.value.rules];
    final fresh = <DioLensSimulationRule>[];
    final ids = <String>[];
    var added = 0, replaced = 0;
    for (final rule in rules) {
      final i = list.indexWhere((r) => r.id == rule.id);
      if (i >= 0 && conflict == DioLensImportConflict.skip) {
        skipped++;
        continue;
      }
      final keepOn =
          i >= 0 &&
          conflict == DioLensImportConflict.replace &&
          list[i].enabled;
      var r = SimulationTransfer.prepare(
        rule,
        enabled: enable || keepOn,
        hosts: hosts,
      );
      if (i >= 0 && conflict == DioLensImportConflict.replace) {
        list[i] = r;
        replaced++;
      } else {
        if (i >= 0) {
          r = r.copyWith(id: newRuleId(), name: '${r.name} (imported)');
        }
        fresh.add(r);
        added++;
      }
      ids.add(r.id);
    }
    _set(_state.value.copyWith(rules: [...fresh, ...list]));
    return DioLensImportResult(
      added: added,
      replaced: replaced,
      skipped: skipped,
      invalid: invalid,
      ids: ids,
    );
  }

  /// Removes every rule.
  void deleteAll() => _set(_state.value.copyWith(rules: const []));

  /// Turns every rule off.
  void turnAllOff() => _set(
    _state.value.copyWith(
      rules: [for (final r in _state.value.rules) r.copyWith(enabled: false)],
    ),
  );

  /// Pauses or resumes every rule at once.
  void setPaused(bool paused) => _set(_state.value.copyWith(paused: paused));

  /// Whether Stats counts simulated requests.
  void setIncludeInStats(bool include) =>
      _set(_state.value.copyWith(includeInStats: include));

  void _replace(DioLensSimulationRule rule) => _set(
    _state.value.copyWith(
      rules: [for (final r in _state.value.rules) r.id == rule.id ? rule : r],
    ),
  );

  void _set(DioLensSimulationState state) {
    _state.value = state;
    _store.writeSimulations(_toJson(state));
  }

  Map<String, dynamic> _toJson(DioLensSimulationState state) => {
    'version': 1,
    'paused': state.paused,
    'include_in_stats': state.includeInStats,
    'seeded': _seeded.toList(),
    'rules': [for (final r in state.rules) r.toJson()],
  };

  Future<void> _load() async {
    var state = const DioLensSimulationState();
    try {
      final json = await _store.readSimulations();
      if (json != null) {
        _seeded.addAll([
          for (final id in json['seeded'] as List? ?? const []) id.toString(),
        ]);
        state = DioLensSimulationState(
          paused: json['paused'] as bool? ?? false,
          includeInStats: json['include_in_stats'] as bool? ?? false,
          rules: [
            for (final r in json['rules'] as List? ?? const [])
              DioLensSimulationRule.fromJson(
                (r as Map).cast<String, dynamic>(),
              ),
          ],
        );
      }
    } catch (error, stack) {
      debugPrint('DioLens: could not read simulations: $error\n$stack');
    }
    final fresh = [
      for (final seed in _seeds)
        if (_seeded.add(seed.id) && !state.rules.any((r) => r.id == seed.id))
          seed.createdAt == null
              ? seed.copyWith(createdAt: DateTime.now())
              : seed,
    ];
    if (fresh.isNotEmpty) {
      _set(state.copyWith(rules: [...fresh, ...state.rules]));
    } else {
      _state.value = state;
    }
  }
}
