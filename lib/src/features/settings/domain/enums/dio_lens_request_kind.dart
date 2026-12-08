/// A tab of the request list's All / HTTP / GQL switch: which requests it
/// shows. Pick the tabs and their order with `DioLensSettings.requestKinds`.
enum DioLensRequestKind {
  /// Every request.
  all('All'),

  /// Requests that are not GraphQL.
  http('HTTP'),

  /// GraphQL requests.
  graphql('GQL');

  const DioLensRequestKind(this.label);

  /// Segment label.
  final String label;

  /// Whether a request passes, given whether it [isGraphql].
  bool matches({required bool isGraphql}) => switch (this) {
    DioLensRequestKind.all => true,
    DioLensRequestKind.http => !isGraphql,
    DioLensRequestKind.graphql => isGraphql,
  };
}
