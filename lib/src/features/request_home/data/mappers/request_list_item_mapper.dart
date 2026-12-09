import '../../../request_detail/domain/entities/request_detail_entity.dart';
import '../../domain/entities/request_list_item_entity.dart';

/// Maps a captured request to its list row.
extension RequestListItemMapper on RequestDetailEntity {
  /// The list-row view of this request.
  RequestListItemEntity toListItem() {
    final result = graphqlResult;
    return RequestListItemEntity(
      id: id,
      method: method,
      uri: uri,
      startedAt: startedAt,
      state: state,
      statusCode: statusCode,
      validStatus: validStatus,
      duration: duration,
      responseSize: responseSize,
      errorType: errorType,
      retriedAs: retriedAs,
      requestContentType: requestContentType,
      responseContentType: responseContentType,
      hasFileUpload: hasFileUpload,
      requestBodyIncomplete: requestBodyIncomplete,
      simulation: simulation,
      graphql: graphql,
      graphqlStatus: result?.status,
      graphqlErrorCount: result?.errors.length ?? 0,
      socketEventCount: socket?.eventCount,
      socketEnd: socket?.end,
    );
  }
}
