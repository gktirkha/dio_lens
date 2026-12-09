import 'package:freezed_annotation/freezed_annotation.dart';

import '../../../settings/domain/enums/dio_lens_request_kind.dart';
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

    /// All, plain HTTP, or GraphQL requests.
    @Default(DioLensRequestKind.all) DioLensRequestKind kind,

    /// Upper-case methods to show; empty shows every method.
    @Default(<String>{}) Set<String> methods,

    /// Text matched against method, host, path and query; empty matches
    /// everything.
    @Default('') String search,

    /// Shows only simulated requests.
    @Default(false) bool simulatedOnly,

    /// Shows only requests simulated by the rule with this id.
    String? simulationRuleId,

    /// Shows only GraphQL requests whose answer has errors, partial data, or
    /// is not GraphQL at all.
    @Default(false) bool graphqlErrorsOnly,

    /// GraphQL operation types to show (`query`, `mutation`); empty shows
    /// every request.
    @Default(<String>{}) Set<String> graphqlTypes,
  }) = _RequestFilterParams;

  /// No filter: every request matches.
  static const RequestFilterParams none = RequestFilterParams();

  /// Whether nothing is filtered.
  bool get isEmpty =>
      status == RequestStatusFilter.all &&
      kind == DioLensRequestKind.all &&
      methods.isEmpty &&
      search.isEmpty &&
      !simulatedOnly &&
      simulationRuleId == null &&
      !graphqlErrorsOnly &&
      graphqlTypes.isEmpty;

  /// Whether [request] passes this filter.
  bool matches(RequestListItemEntity request) {
    if (!status.matches(request.statusClass)) return false;
    if (!kind.matches(isGraphql: request.graphql != null)) return false;
    final simulation = request.simulation;
    if (simulatedOnly && simulation == null) return false;
    if (simulationRuleId case final id? when simulation?.ruleId != id) {
      return false;
    }
    if (methods.isNotEmpty && !methods.contains(request.method.toUpperCase())) {
      return false;
    }
    final graphql = request.graphql;
    if (graphqlErrorsOnly && !(request.graphqlStatus?.hasProblems ?? false)) {
      return false;
    }
    if (graphqlTypes.isNotEmpty &&
        (graphql == null || !graphqlTypes.contains(graphql.type))) {
      return false;
    }
    final query = search.trim().toLowerCase();
    if (query.isEmpty) return true;
    final haystack =
        '${request.method} ${request.host} ${request.path} '
                '${request.query ?? ''}'
                '${graphql == null ? '' : ' graphql ${graphql.label}'}'
            .toLowerCase();
    return haystack.contains(query);
  }
}
