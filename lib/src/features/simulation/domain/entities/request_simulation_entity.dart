import 'package:flutter/foundation.dart';

/// How a captured request was simulated: the rule and what it did. Stored
/// with the request, so it survives the rule being changed or deleted.
@immutable
class RequestSimulationEntity {
  /// Creates the record.
  const RequestSimulationEntity({
    required this.ruleId,
    required this.ruleName,
    required this.behavior,
    this.effect = '',
    this.headerChanges = const [],
  });

  /// Reads a record written by [toJson].
  factory RequestSimulationEntity.fromJson(Map<String, dynamic> json) =>
      RequestSimulationEntity(
        ruleId: json['rule_id'] as String? ?? '',
        ruleName: json['rule_name'] as String? ?? '',
        behavior: json['behavior'] as String? ?? '',
        effect: json['effect'] as String? ?? '',
        headerChanges: [
          for (final c in json['header_changes'] as List? ?? const [])
            c.toString(),
        ],
      );

  /// Id of the rule that fired.
  final String ruleId;

  /// Name of the rule when it fired.
  final String ruleName;

  /// `DioLensSimulationBehavior.name` of the rule when it fired.
  final String behavior;

  /// Short summary of what the rule did, e.g. `503`, `+4 s`, `Timeout`.
  final String effect;

  /// Response header changes, e.g. `+ Retry-After: 30`, `− Cache-Control`.
  final List<String> headerChanges;

  /// JSON for storage.
  Map<String, dynamic> toJson() => {
    'rule_id': ruleId,
    'rule_name': ruleName,
    'behavior': behavior,
    if (effect.isNotEmpty) 'effect': effect,
    if (headerChanges.isNotEmpty) 'header_changes': headerChanges,
  };

  @override
  bool operator ==(Object other) =>
      other is RequestSimulationEntity &&
      other.ruleId == ruleId &&
      other.ruleName == ruleName &&
      other.behavior == behavior &&
      other.effect == effect &&
      listEquals(other.headerChanges, headerChanges);

  @override
  int get hashCode => Object.hash(
    ruleId,
    ruleName,
    behavior,
    effect,
    Object.hashAll(headerChanges),
  );
}
