/// The home list's split between plain HTTP and GraphQL requests.
enum RequestKindFilter {
  /// Every request.
  all('All'),

  /// Requests that are not GraphQL.
  http('HTTP'),

  /// GraphQL requests.
  graphql('GQL');

  const RequestKindFilter(this.label);

  /// Segment label.
  final String label;

  /// Whether a request passes, given whether it [isGraphql].
  bool matches({required bool isGraphql}) => switch (this) {
    RequestKindFilter.all => true,
    RequestKindFilter.http => !isGraphql,
    RequestKindFilter.graphql => isGraphql,
  };
}
