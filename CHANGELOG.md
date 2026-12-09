## 5.1.0

- **GraphQL subscriptions.** Subscriptions run over a WebSocket, not through
  Dio, so they never appeared. Pass `DioLens.webSocketChannel()` where the
  client opens its socket (dio_graphql: `WebSocketTransport(channelFactory:
  …)`) and each subscription becomes an entry under GQL, with a `WS` method:
  - `LIVE` while it runs, then Completed, Cancelled, Error, Connection lost
    or App closed;
  - an Events tab with every frame, newest first, with Data, Errors and
    Connection filters and each payload;
  - the document and variables on the Request tab, and the protocol, close
    code and counts on the Overview tab.
  Both graphql-transport-ws and subscriptions-transport-ws are understood. A
  subscription started again after a reconnect stays one entry. The last 200
  events are kept per subscription. Redacted variables and `connection_init`
  values named in `redactedHeaders` (such as `Authorization`) are masked.
  Stats leave subscriptions out; HAR exports write them as Chrome does.
- New dependencies: `stream_channel` and `web_socket_channel`.

## 5.0.2

- **Smaller package.** The published package drops from about 1.45 MB to
  644 KB: tests, tooling and the example's platform folders are left out,
  and the pub.dev screenshots are lossless WebP instead of PNG. No code
  changes.

## 5.0.1

- **Fix: render overflows on narrow phones and large text.** Every screen
  was checked at 320 pt wide with text scales up to 2.0. These now wrap,
  shrink or shorten instead of overflowing:
  - the tags of list rows, the detail header and the banner;
  - long rule names in the Simulation box and the Simulations list, and
    their tags;
  - the editor's Delete / Duplicate / Save bar (icons only when narrow), its
    request rows, "Original headers / variables" and section titles;
  - the body Copy toolbar, the GraphQL document header and long GraphQL
    error codes;
  - pills in the settings sheet.
- **Editor rows.** The open / close arrows of "Change the request" rows
  (Redirect to, Path, Body…) sit at the right edge again, whatever the
  title's length.
- **Fix: replays of simulated requests.** Replaying a request a rule had
  changed no longer marks the replay "Simulated" when the rule is off; a
  replay is marked only when a rule fires on it.
- **Simulated responses are marked on the Response tab.** A banner at the
  top says whether the response was made up or came from the server
  through a rule, names the rule (tap to open it) and lists the response
  header changes.
- **Detail header.** The operation (or path) and URL now start at the same
  left edge as the duration and size, not after the back button.
- **Example.** An HTTP (simulated) section shows a mock response with a
  delay and a 503 error with `Retry-After`.
- A widget test opens every screen on a narrow phone at three text scales
  and fails on any overflow.

## 5.0.0

- **Breaking:** `themeMode` now defaults to `ThemeMode.system`; it was
  dark. Pass `themeMode: ThemeMode.dark` to keep the old look.
- **Breaking:** a GraphQL answer with errors now counts as failed in badges,
  filters, stats and the banner, even with a 2xx status. Turn off
  `graphqlErrorsAreFailures` to count only HTTP failures.
- **GraphQL support.** Works with `dio_graphql` and with plain Dio.
  - **Detection.** GraphQL requests are recognised from `dio_graphql`'s
    `gql.*` extras, or else from the request itself: a JSON, form or
    multipart (uploads) body, or the URL, over any HTTP method (GET, POST,
    PUT, PATCH, DELETE, QUERY, HEAD, OPTIONS). The operation type and name
    are read from the document when there are no extras.
  - **List.** GraphQL requests get a GQL badge and show their operation
    (`query Users`) instead of the path. A new All / HTTP / GQL switch picks
    which requests are listed; `DioLensSettings.requestKinds` (code only)
    chooses its tabs and their order, and a single kind hides the switch.
  - **Detail.** Collapsible Document, Variables, Data and Extensions boxes, a
    result summary (success, partial, error, no GraphQL body or invalid) and
    an errors box with code, path and locations. The banner shows the
    operation.
  - **Retries.** When `dio_graphql` retries a request, the earlier attempt is
    marked "retried" instead of staying pending. Replay counts as a fresh
    call.
  - **Failures.** New `graphqlErrorsAreFailures` setting, on by default (see
    above).
  - **Privacy.** New `redactedVariables` setting (`password`, `token` and
    `secret` by default) masks GraphQL variables by name, at any depth and
    in any case, wherever headers and query parameters are masked.
  - **Console logs** print the operation, its retry number, masked variables,
    uploads and the document, and list GraphQL errors before the body.
  - **Stats.** A GraphQL operations panel shows count, average latency,
    failures and partial results. The endpoint lists rank each named
    operation on its own row.
- **GraphQL simulation.** Rules can match GraphQL requests by operation type
  and name, and answer with GraphQL errors (message, code, path), partial
  data and any HTTP status. They can also change the variables, and change
  how the request is sent: the method, with the query in the URL (with
  `Apollo-Require-Preflight`) or in the body; uploads stay multipart. The
  editor has GraphQL presets, operation suggestions and an errors editor
  with code chips. "Sent as" shows the URL decoded. Rules saved before this
  version stay HTTP rules.
- **Docs and example.** A README GraphQL section covers the `dio_graphql`
  extras Dio Lens reads, how other requests are recognised, and that
  subscriptions don't appear; another covers GraphQL rules. The example app
  has a GraphQL section, answered by simulation rules, with success, URL,
  partial, upload, 401, error and redacted-variable requests.
- **Detail improvements.**
  - The raw view shows `\n` inside strings as real line breaks. Tap Copy for
    the exact JSON, or long-press it for the version with line breaks.
  - Raw sections start open.
  - Opened sections, folds and the Pretty/Raw choice no longer reset when
    they scroll or tab out of view.
  - cURL uses `-I` for HEAD requests.
- **Fix.** Code and JSON fields in the simulation editor turn off iOS smart
  quotes and dashes, which broke typed JSON (`"u2"` became `“u2”`).
- New API: `DioLensRequestKind`; `DioLensSettings.requestKinds`,
  `.redactedVariables` and `.graphqlErrorsAreFailures`;
  `DioLensSimulationKind`; `DioLensSimulationRule.graphql`, `.kind`,
  `.graphqlErrors` and `.graphqlPartial`; `DioLensSimulationMatch.graphqlOnly`,
  `.operationType` and `.operationName`; `DioLensGraphQLError`,
  `DioLensGraphQLSendAs`, `DioLensGraphQLTransport` and
  `DioLensGraphQLOperation`; `DioLensRequestRewrite.variables` and `.sendAs`.

## 4.0.0

- **Breaking:** `DioLensSimulatedBodyType` gains `urlEncoded`, `multipart`
  and `file`, so an exhaustive `switch` over it needs the new cases.
- **Breaking:** a real-response rule with status 204 or 304 now drops the
  real body (those statuses have none); it used to be kept.
- **Form and file bodies.** Mock responses can return a URL-encoded or
  multipart form, edited as Postman-style rows (enable, key, Text or File,
  value, description, reorder, duplicate, bulk edit), or a raw file with an
  image preview and an editable `Content-Type`. One key can hold several
  files, sent as separate parts; repeated file rows can be merged.
- **Change the request.** A rule that calls the server can redirect it to
  another scheme, host and port, rewrite its path (a prefix, or the whole
  path with `$1` captures), set, add or remove query parameters and request
  headers, replace the body (any body type) or change the method. The editor
  shows the original and the sent URL side by side.
  - The captured request stays as the app made it; a "Sent as" block in the
    Overview tab and an Original/Sent switch on the Request tab show what
    went out. Exports and shares mask it like the original.
  - Console logs name the host of a redirect:
    `[simulated: Use staging → staging.example.com]`.
- **Import and export of rules.**
  - Export one rule (from its row), the selected rules (new selection mode)
    or all of them: Save file through `onExport`, Copy JSON, or Share through
    `onShare`, with or without file contents. Redacted header and query
    values are written as `[REDACTED]`.
  - Import by pasting JSON or choosing a file, then preview every rule (new,
    replaces, same, invalid with a reason), pick what to import, choose
    Replace, Keep both or Skip for existing rules, and replace hosts.
    Imported rules arrive off unless turned on.
  - Rules with redacted values or missing files are marked "needs
    attention", stay off, and open at the problem from the Simulations tab.
- **Files come from the app.** New `DioLens.init(onPickFile:)` callback
  (`DioLensFilePicker`, `DioLensFilePickRequest`, `DioLensPickedFile`); Dio
  Lens adds no picker dependency. Without it, picking is disabled with a
  note. `maxSimulationFileBytes` (5 MB by default) limits each file; larger
  ones are refused and listed.
- New API: `DioLens.exportSimulations`, `DioLens.importSimulations`
  (`DioLensImportConflict`, `DioLensImportResult`),
  `DioLensSimulationRule.listFromJson` and `.rewrite`,
  `DioLensRequestRewrite`, `DioLensPathRewrite`, `DioLensSimulatedBody`,
  `DioLensFormField`, `DioLensFormFile`. `DioLensSimulatedBodyType` gains
  `urlEncoded`, `multipart` and `file`. `DioLensExportFile` gains `kind` and
  `ruleCount`.
- **Editor improvements.**
  - The body editor numbers its lines, marks the line of a JSON error, says
    where it is ("Unexpected token at line 3, column 3") and has Validate
    next to Format.
  - Response headers open in place, like request headers, instead of on
    their own screen.
  - "Original headers" (and the original query) list what the server or app
    sent, with Remove and Edit; the automatic Content-Type and
    Content-Length rows can be tapped to override them.
  - Warnings for a Content-Type that doesn't match the body, a wrong
    Content-Length, and a Location without a 3xx or 201 status.
  - The text editor opens full screen (Expand).
  - A 204 or 304 status says the body is not sent; on a real response the
    real body is now dropped, as those statuses have none.
  - Only HTTP error bodies start from a ready-made template; a mock body
    starts empty.
- **Match one client.** An optional Client name under Advanced matches
  `DioLensInterceptor(name:)` (`DioLensSimulationMatch.client`). The
  Simulations tab notes clients added without their Dio, which can't be
  simulated.
- New settings `suggestedResponseHeaders` and `suggestedRequestHeaders`,
  also in a new Simulation section of the settings sheet: the header names
  the editor suggests. Headers tied to the status (`Retry-After` for 503…)
  still come first.
- The JSON body editor no longer offers "Use captured response".
- Saving a rule drops data its settings don't use: body parts of another
  body type, and the values of Remove edits.

## 3.1.0

- **API simulation.** Fake what an API returns, without touching the
  backend: open a request and tap **Simulate**, or add a rule in the new
  **Simulations** tab. A rule applies to every matching request until it is
  turned off.
  - **Matching:** this exact request, this endpoint (the default), this path
    with any method, or the whole host. `*` matches one path segment, and
    "Treat IDs as wildcards" turns numbers and UUIDs into `*`.
  - **Behaviors:**
    - real response, with a changed status, headers or delay;
    - HTTP error, with any status and an optional JSON, text or HTML body;
    - network failure: a timeout (waiting for the request's own timeout or
      failing at once), no connection, a bad certificate or a cancel;
    - malformed body: invalid JSON, truncated, empty, or HTML instead of
      JSON, made up or corrupting the real response;
    - mock response.
  - Response headers can be set, added or removed. Each rule also takes a
    fixed or random delay, and applies always, to the next N requests, or
    to a percentage of them.
  - Simulated calls go through Dio's real pipeline: your interceptors run, the
    transformer parses the body and `validateStatus` decides success. It
    needs `DioLensInterceptor(dio: dio)`.
- Simulated requests are marked:
  - a stripe, a SIM tag and the rule's effect on list rows;
  - a Simulated tag on the detail page and the request-finished banner;
  - a Simulation box in the Overview tab, with "Turn off this rule";
  - a Simulated filter chip, and a filter for the requests of one rule;
  - a `[simulated: <rule name>]` prefix in console logs.
- Stats leave simulated requests out unless "Include simulated" is on.
- The Simulations tab has a master pause switch, filters, search, and Delete,
  Edit, Duplicate and Show requests on each rule.
- New `allowSimulation` setting, a code-only `DioLensMode` (default `debug`).
  Outside its build modes no rule applies and the Simulations tab is hidden.
- New API:
  - `DioLens.init(simulations: [...])` adds starting rules, once each by id;
  - `DioLens.simulations`, `addSimulation`, `setSimulationEnabled`,
    `removeSimulation` and `pauseSimulations`;
  - `DioLensSimulationRule` and its related types.
- `DioLensStorage` gains `readSimulations` and `writeSimulations`. They keep
  rules in memory by default, so existing custom storages still compile;
  override them to keep rules across launches. The default storage
  persists them.

## 3.0.1

- The Requests and Stats tabs have a back button at the start of their
  header that closes Dio Lens, like Minimize in the menu.
- README: new screenshots and a demo GIF in both dark and light themes.

## 3.0.0

- **Breaking:** `DioLensMode.none` is now `DioLensMode.disabled`, and
  `DioLensMode.all` is now `DioLensMode.enabled`. The other modes are
  unchanged.

  | Before             | After                  |
  | ------------------ | ---------------------- |
  | `DioLensMode.none` | `DioLensMode.disabled` |
  | `DioLensMode.all`  | `DioLensMode.enabled`  |

- New `deleteConfirmation` setting, a `Set<DioLensDeleteConfirmation>`:
  `single` asks before deleting one request (from its row or detail page),
  `all` asks before Clear all. It defaults to `{all}`, so nothing changes
  until it is set. The settings sheet's Capture section has a toggle for
  each.
- Clear all from the Stats tab now asks first too, like the Requests tab.
- New `allowDelete`, a code-only `DioLensMode` (default `enabled`): outside
  its build modes the Delete and Clear all buttons are hidden, and the
  settings sheet hides the confirmation toggles. It is never stored, and
  `DioLens.updateSettings` can't change it.

## 2.0.0

- **Breaking:** `DioLensSettings.redactionMode` and the `DioLensRedactionMode`
  enum are replaced by `redactionTargets`, a `Set<DioLensRedactionTarget>`
  (`ui`, `clipboard`, `console`, `external`). It defaults to all four; an
  empty set turns redaction off. Migrate:

  | Before                                   | After                                                  |
  | ---------------------------------------- | ------------------------------------------------------ |
  | `redactionMode: DioLensRedactionMode.all`  | `redactionTargets: DioLensSettings.allRedactionTargets` (the default) |
  | `redactionMode: DioLensRedactionMode.none` | `redactionTargets: {}`                                 |
  | `redactionMode: DioLensRedactionMode.uiConsole` | `redactionTargets: {DioLensRedactionTarget.ui, DioLensRedactionTarget.console}` |

- The settings sheet's redaction dropdown is now four toggles, one per
  target.
- Settings saved by earlier versions keep their redaction: a stored
  `redaction_mode` is read as the matching targets.

## 1.4.0

- Delete buttons replace swipe to delete, so deleting works the same with a
  mouse, a trackpad or touch: the leftmost button on each list row, and a
  button next to the theme button in the request detail page, which then
  goes back to the list. Neither asks for confirmation.

## 1.3.0

- Share works like export: without `onShare`, the Share buttons (on list
  rows and in the request detail header) are hidden. Dio Lens no longer
  copies the report to the clipboard instead.
- Shared reports always follow the `external` redaction target.

## 1.2.0

- New `external` redaction target: exports and reports handed to `onShare`.
  It was part of the UI target; `DioLensRedactionMode` now has every
  combination of the UI, clipboard, console and external targets (16
  modes), and `all` masks all four.
- Modes without `external` (`ui`, `uiClipboard`, `uiConsole` and so on) no
  longer mask exports and shared reports; add `External` (e.g. `uiExternal`)
  to keep masking them.

## 1.1.1

- Updated docs.

## 1.1.0

- Uses the `material_ui` and `cupertino_ui` packages instead of Flutter's
  `material` and `cupertino` libraries, which Flutter 3.50 deprecates. Adds
  `material_ui` (^1.11.0) and `cupertino_ui` (^1.1.6) as dependencies; still
  supports Flutter 3.47 and later.
- The floating bubble starts in its configured corner (bottom end by
  default). On Android it could start at the top start instead, when the
  first frame was laid out before the screen size was known.
- README screenshots in both the dark and light themes.

## 1.0.2

- Success and failure in Stats (Success rate, Error count and Top failing
  endpoints) follow the Dio's `validateStatus`, the app's own or Dio's
  default, before falling back to the status code. Requests captured before
  this update still count 2xx as success and 4xx and 5xx as failures.
- The request list's Errors filter shows only requests with no status code
  (no response); 5xx responses are under the 5xx filter alone.

## 1.0.1

- Stats show the top failing endpoints: failed calls (4xx, 5xx, or no
  response) per endpoint, most first.

## 1.0.0

- First stable release.
- The empty Stats page ("No stats yet") is centered horizontally.

## 0.0.4

- Works in a `CupertinoApp` as well as a `MaterialApp`.

## 0.0.3

- Removed the License section from the README; the license is shown on
  pub.dev.

## 0.0.2

- README images now load on pub.dev.

## 0.0.1

Initial release.

### Capture
- `DioLensInterceptor` records every request made through a Dio: method,
  URL, headers, bodies, status, timing, sizes, and errors with stack traces.
- Captures never change or delay requests, and capture failures never reach
  the app.
- Body processing (JSON, text, form data, images) runs in background
  isolates; on the web, which has no isolates, on the main thread.
- Supports Android, iOS, macOS, Windows, Linux and web.
- `uiMode` and `consoleMode` pick the build modes for recording and the UI,
  and for console logs (both debug only by default).

### Console logging
- `DioLensInterceptor` prints every request, response and error to the
  console, with `[REQUEST]`, `[RESPONSE]` or `[ERROR]` in each header.
- `DioLensConsoleSettings` chooses what is printed; `logPrint` where.
- `consoleMode` sets the build modes console logs print in, separately from
  `uiMode`, which covers recording and the UI.

### Inspector
- Request list with search, method and status filters, grouping by time,
  Share, cURL and Replay
  buttons on each row, swipe to delete and pull to refresh.
- Stats: totals, success rate, average and p95 latency, status distribution,
  and slowest, largest, most-called endpoints and top hosts.
- Request detail with Overview, Request and Response tabs: JSON tree,
  Pretty/Raw views, form and text bodies, image previews, error card and
  stack trace, copyable fields and cURL.
- Floating bubble to open Dio Lens; drag it anywhere and it settles at the
  nearest side edge.
- Request-finished banner at the top, center or bottom of the screen.
- Light, dark and system themes, applied to Dio Lens only.
- Right-to-left layouts supported.

### Actions
- Replay re-sends a request through the app's Dio, exactly as originally
  sent for requests from the current run.
- Export every request as HAR 1.2 or JSON; the app receives the file
  through `onExport`.
- Share a request as a text report through `onShare`, or copy it to the
  clipboard.

### Settings
- Settings sheet: max stored requests, retention, max body size,
  notification and bubble options, header and query redaction, export and
  reset.
- Settings persist; values passed to `DioLens.init` are the starting point.
- Sensitive headers and query parameters are masked as the redaction mode
  says: any combination of the UI (what is shown), the clipboard (what is
  copied) and console logs.

### Storage
- Requests and settings persist with `shared_preferences` by default, or
  with a custom `DioLensStorage`.
- Only request summaries are kept in memory; full requests load on demand.
- Oldest requests are removed past the limit or the retention period.
