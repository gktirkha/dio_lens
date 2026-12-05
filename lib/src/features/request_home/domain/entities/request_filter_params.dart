import 'package:freezed_annotation/freezed_annotation.dart';

import 'request_list_item_entity.dart';
import 'request_status_filter.dart';

part 'request_filter_params.freezed.dart';

/// Filter of the home list: status, methods and search text.
@freezed
abstract class RequestFilterParams with _$RequestFilterParams {
  const RequestFilterParams._();

  /// Creates a filter.
  const factory RequestFilterParams({
    /// Status filter.
    @Default(RequestStatusFilter.all) RequestStatusFilter status,

    /// Upper-case methods to show; empty shows every method.
    @Default(<String>{}) Set<String> methods,

    /// Text matched against method, host, path and query; empty matches
    /// everything.
    @Default('') String search,

    /// Shows only simulated requests.
    @Default(false) bool simulatedOnly,

    /// Shows only requests simulated by the rule with this id.
    String? simulationRuleId,
  }) = _RequestFilterParams;

  /// No filter: every request matches.
  static const RequestFilterParams none = RequestFilterParams();

  /// Whether nothing is filtered.
  bool get isEmpty =>
      status == RequestStatusFilter.all &&
      methods.isEmpty &&
      search.isEmpty &&
      !simulatedOnly &&
      simulationRuleId == null;

  /// Whether [request] passes this filter.
  bool matches(RequestListItemEntity request) {
    if (!status.matches(request.statusClass)) return false;
    final simulation = request.simulation;
    if (simulatedOnly && simulation == null) return false;
    if (simulationRuleId case final id? when simulation?.ruleId != id) {
      return false;
    }
    if (methods.isNotEmpty && !methods.contains(request.method.toUpperCase())) {
      return false;
    }
    final query = search.trim().toLowerCase();
    if (query.isEmpty) return true;
    final haystack =
        '${request.method} ${request.host} ${request.path} '
                '${request.query ?? ''}'
            .toLowerCase();
    return haystack.contains(query);
  }
}
