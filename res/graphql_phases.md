# GraphQL support: implementation phases

The design is `res/design.html`. dio_lens does not depend on dio_graphql. It reads only plain values from `RequestOptions.extra` (`gql.operationName`, `gql.operationType`, `gql.hasUploads`, `gql.keyNames`, `gql.retries`) and the shape of the request.

Each phase ends with passing tests and can be merged on its own. Phases 1 and 2 are the minimum worth releasing. Phases 3 to 5 can be done in any order after Phase 2.

---

## Phase 1: Capture and model (no UI)

The goal is that every GraphQL request is recognised and stored with its GraphQL info.

- **`GraphQLInfo` entity** (freezed/json) with these fields:
  - `type`: query or mutation.
  - `name`: may be null.
  - `source`: dioGraphql or shape.
  - `retries`.
  - `hasUploads`.
  - `keys`: a `Map<String, String>`, defaults merged with `gql.keyNames`.
- **Detector** (`graphql_detector.dart`):
  - First it reads `extra`.
  - If `extra` has nothing, it checks the request shape: a JSON map with `query`, a JSON string body, multipart `operations` + `map`, or, with no body, a `query` URL parameter. The method is never checked: GraphQL over HTTP requires only POST, and dio_graphql 1.6.0 sends any method with the operation in the URL or the body (`inUrl`).
  - When `extra` doesn't give the operation type and name, it reads them from the document.
  - It runs at pending time in `RequestCapture`, because `extra` is not stored.
- **Result parser** (`graphql_result.dart`):
  - Status is one of `success`, `partial`, `error`, `none` or `invalid` (the body isn't a JSON object).
  - Each error carries message, locations, path and code. The code is read from `extensions[errorCode]`, then the error's own key, then `extensions.code`.
- **Where the info is stored:**
  - A nullable `graphql` field on `RequestDetailEntity` and `RequestListItemEntity`.
  - The list-item mapper.
  - `stored_requests_parser.dart` (older saved requests have no field and load as null).
- **Replay:** `RequestReplayer._copyOf` drops `gql.retries`, so a replay counts as a fresh call.
- **Tests:**
  - Detector: every shape, custom keys, the anonymous operation, and the `text/plain` and form-encoded string bodies.
  - Parser: every status, Apollo-style 4xx responses and an HTML body.
  - Storage round-trip.
  - Replay.

## Phase 2: Inspector UI

The goal is for GraphQL requests to read as operations everywhere in the inspector.

- **Setting:** `graphqlErrorsAreFailures` (default true) in `DioLensSettings`, with a GraphQL section in settings that includes the subscriptions note.
- **List tile:**
  - The operation replaces the path, and the host line shows host and path.
  - The upload and `retry #n` bits.
  - The GQL / PARTIAL / GQL ERROR ×n / NOT GQL tag.
- **Detail header:** the same operation and tag.
- **Overview tab:**
  - A GraphQL box with operation, result, error codes, uploads, attempt, custom key names and how it was detected.
  - The status line adds the GraphQL error count.
- **Request tab:**
  - The document, re-indented with a hand-written formatter and highlighted (no parser dependency).
  - Variables.
  - The uploads map.
  - The raw body, collapsed.
- **Response tab:**
  - The status line, the errors box (code, path, locations) and the data and extensions trees.
  - A "Not a GraphQL response" state.
- **Filters:**
  - A "GQL errors" chip.
  - Operation type in the filter popover.
  - Search also matches `graphql` and the operation text (`RequestFilterParams.matches`).
- **Notification banner:** shows the operation, and its colours follow the GraphQL status.
- **Tests:** widget tests for the tile, the detail tabs and the filters.

## Phase 3: Privacy and outputs

The goal is that anything that leaves the inspector is correct for GraphQL and masks secrets.

- **Variable redaction:**
  - A `redactVariablesList` setting.
  - `RequestRedactor` masks those keys at any depth: in the JSON body, a JSON string body, multipart `operations` and the `variables` URL parameter of any method.
  - It works for every target: UI, clipboard, console and external.
- **cURL:** multipart is sent as `-F` parts.
- **Console logger:** a line like `POST /graphql · mutation AddTags → 200 PARTIAL (1 error: BAD_USER_INPUT at addTags)`, with the log level taken from the GraphQL status.
- **Exports:**
  - JSON export includes `graphql`.
  - HAR export adds a custom `_graphql` field (operation and errors).
- **Share report:** adds the operation and the error list.
- **Tests:** the redactor, the console format, and HAR and share output.

## Phase 4: Stats

- **Panel:** a "GraphQL operations" panel, computed in `request_stats_calculator.dart` and grouped by operation type and name, not by `/graphql`. Each operation shows its count, a bar split into succeeded and failed requests, average latency, failures and partial results. It shows the top five; tapping it opens the full list. It is hidden when no GraphQL request was captured.
- **Failure counts:** an operation's request fails when the HTTP request failed or the GraphQL status counts as failed, which follows the `graphqlErrorsAreFailures` setting. `invalid` always counts as a failure. The stats are recomputed when the setting changes. The overall cards stay HTTP-level.
- **Endpoint rankings:** the slowest, most-failing, largest and most-called lists rank a named GraphQL request under its operation (`query Users`, `mutation DeletePost`, keyed by type and name like the panel), not under one `/graphql` row, and show it with the GQL tag. An anonymous operation keeps the path. Failures there stay HTTP-level; GraphQL errors show in the panel. HTTP requests are unchanged.
- **Tests:** the calculator, the setting, the JSON round trip and the list widget, and endpoint rankings with several GraphQL operations on one path.

## Phase 5: Simulation

The goal is to mock GraphQL answers and rewrite GraphQL requests.

- **Rule model:**
  - `kind` (http or graphql).
  - The match gains `graphqlOnly`, `operationType` and `operationName`.
  - GraphQL outcomes: errors (message, code, path), `partial` with data, and the HTTP status.
  - The request rewrite gains `variables` edits and `sendAs`: any method (GET, POST, PUT, PATCH, DELETE, QUERY, HEAD, OPTIONS) plus URL or body, for queries and mutations alike, as dio_graphql 1.6.0 allows.
- **Matching:**
  - Operation fields are read from the stored GraphQL info.
  - Specificity order: name, then type, then GraphQL-only, then query.
  - The overlap check covers the new fields.
- **Adapter:**
  - Builds the response body with the endpoint's key names (data is null on a 200 that isn't partial).
  - Re-encodes the request for "Send as". In the URL (the default for GET and HEAD) moves query, operationName and variables into the query string and adds `Apollo-Require-Preflight`; in the body (the default for the rest) sends JSON, multipart when there are files. Files cannot go in the URL.
- **Editor:**
  - A rule type selector.
  - The GraphQL match section with operation suggestions.
  - The errors editor with code chips, the partial switch, and the status selector.
  - A live preview.
  - The Variables and "Send as" rows.
- **Presets** and "Simulate from request" for GraphQL requests.
- **`simulation_transfer.dart`:**
  - Import and export the new fields.
  - Rules from 4.0.0 files load as `http`.
- **Tests:** matching, the adapter's body and re-encoding, and transfer back-compat.

## Phase 6: Release

- **Example app:** a "Simulate GraphQL request" button (any method, URL or body, multipart, and the error, partial and 401 outcomes).
- **Docs:** a README section on dio_graphql compatibility, which `extra` keys are read, and that subscriptions don't appear.
- **CHANGELOG** and version **4.1.0** (minor: all additions are optional and nullable).
- **Checks:** `dart analyze`, the full test suite and `dart pub publish --dry-run`.
