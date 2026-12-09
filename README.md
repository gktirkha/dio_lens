# Dio Lens

An in-app network inspector for [Dio](https://pub.dev/packages/dio). See every
request your app makes, from inside the app: headers, bodies, timing, errors
and stats. Replay requests, export them as HAR or JSON, and share them, with
sensitive values masked.

<p align="center">
  <img src="https://raw.githubusercontent.com/gktirkha/dio_lens/master/screenshots/demo.gif" width="260" alt="Making a request and opening it from the request-finished banner, dark theme">
  <img src="https://raw.githubusercontent.com/gktirkha/dio_lens/master/screenshots/demo_light.gif" width="260" alt="Making a request and opening it from the request-finished banner, light theme">
</p>

## Screenshots

|  | Dark | Light |
| :-- | :--: | :--: |
| **Requests** | <img src="https://raw.githubusercontent.com/gktirkha/dio_lens/master/screenshots/requests.png" width="220" alt="Request list, dark theme"> | <img src="https://raw.githubusercontent.com/gktirkha/dio_lens/master/screenshots/requests_light.png" width="220" alt="Request list, light theme"> |
| **Request detail** | <img src="https://raw.githubusercontent.com/gktirkha/dio_lens/master/screenshots/detail_request.png" width="220" alt="Request tab with a redacted Authorization header and a JSON body, dark theme"> | <img src="https://raw.githubusercontent.com/gktirkha/dio_lens/master/screenshots/detail_request_light.png" width="220" alt="Request tab with a redacted Authorization header and a JSON body, light theme"> |
| **Stats** | <img src="https://raw.githubusercontent.com/gktirkha/dio_lens/master/screenshots/stats.png" width="220" alt="Stats with totals, status distribution and slowest endpoints, dark theme"> | <img src="https://raw.githubusercontent.com/gktirkha/dio_lens/master/screenshots/stats_light.png" width="220" alt="Stats with totals, status distribution and slowest endpoints, light theme"> |
| **Settings** | <img src="https://raw.githubusercontent.com/gktirkha/dio_lens/master/screenshots/settings.png" width="220" alt="Settings sheet, dark theme"> | <img src="https://raw.githubusercontent.com/gktirkha/dio_lens/master/screenshots/settings_light.png" width="220" alt="Settings sheet, light theme"> |
| **Request-finished banner** | <img src="https://raw.githubusercontent.com/gktirkha/dio_lens/master/screenshots/banner.png" width="220" alt="Request-finished banner over the host app, dark theme"> | <img src="https://raw.githubusercontent.com/gktirkha/dio_lens/master/screenshots/banner_light.png" width="220" alt="Request-finished banner over the host app, light theme"> |

## Features

- **Request list** with search, method and status filters, grouping by time,
  Delete, Share (with `onShare`), cURL and Replay buttons on each row, and
  pull to refresh.
- **Request detail** with Delete, Share, cURL and Replay buttons, and
  Overview, Request and Response tabs: collapsible
  JSON tree, raw view, form and text bodies, image previews, error details
  with stack trace, copyable fields and a cURL command. The raw view shows
  `\n` inside strings as real line breaks; tap Copy for the exact JSON, or
  long-press it for the version with line breaks.
- **GraphQL**: requests are recognised from
  `dio_graphql` request extras, or from
  the request itself over any HTTP method, and get a GQL badge, the
  operation name in the list, an All / HTTP / GQL switch, Document, Variables,
  Data, Errors and Extensions sections, a GraphQL result summary, a GraphQL
  operations panel in Stats, masking of sensitive variables, and
  simulation rules that fake GraphQL data, errors and partial results.
- **Stats**: totals, success rate, average and p95 latency, status
  distribution, and the slowest, most-failing, largest and most-called
  endpoints and top hosts.
- **Replay** a request through your own Dio, so your interceptors (auth,
  refresh) apply.
- **API simulation**: fake an HTTP error, a network failure, a malformed body,
  a mock response (JSON, text, HTML, forms or files) or a slow answer for
  matching requests, or change the request before it is sent (redirect,
  path, query, headers, body, method), without touching the backend.
  Simulated requests are clearly marked, and rules can be exported and
  imported.
- **Export** every request as HAR 1.2 or JSON, and **share** one as a
  readable text report.
- **Redaction** of sensitive headers and query parameters on screen, on the
  clipboard, in console logs, and in exports and shares, each switchable.
- **Floating bubble** to open Dio Lens, and a **banner** when a request
  finishes.
- **Console logging** of requests, responses and errors, in a readable
  format, configurable per interceptor.
- **Settings sheet** for limits, retention, body size, notifications,
  the bubble, redaction and theme. Settings persist.
- **Light, dark and system themes**, applied to Dio Lens only, never to your
  app. Right-to-left layouts supported.
- **Lightweight**: capture never blocks requests, body processing and JSON
  work run in background isolates (on the web, which has no isolates, later in
  the event loop), and only request summaries are kept in memory.

## Getting started

Add the package:

```sh
flutter pub add dio_lens
```

Set it up before `runApp`, give the same navigator key to your
`MaterialApp` or `CupertinoApp`, and add the interceptor to your Dio:

```dart
import 'package:dio/dio.dart';
import 'package:dio_lens/dio_lens.dart';
import 'package:flutter/material.dart';

final navigatorKey = GlobalKey<NavigatorState>();
final dio = Dio();

void main() {
  DioLens.init(navigatorKey: navigatorKey);

  // Add Dio Lens last, so it records what earlier interceptors added.
  dio.interceptors.add(DioLensInterceptor(dio: dio));

  runApp(MaterialApp(navigatorKey: navigatorKey, home: const HomePage()));
}
```

That's it. Requests made through `dio` appear in Dio Lens. Open it with the
floating bubble, the **View** button of the request-finished banner, or from
code:

```dart
DioLens.open();
```

In a `CupertinoApp`, Dio Lens brings the Material localizations and snackbar
messenger its pages need, so nothing else is required.

See the [example](example/lib/main.dart) for a complete app; set
`useCupertino` there to run it as a `CupertinoApp`.

## Console logging

`DioLensInterceptor` also prints each request, response and error to the
console in a pretty, indented format, with `[REQUEST]`, `[RESPONSE]` or
`[ERROR]` in each header. It's meant for developers, alongside `flutter logs`
or your IDE's console, and is set up in code, never from the settings sheet.

Logs print in the build modes passed as `consoleMode` to `DioLens.init` (debug
only by default; see [Build modes](#build-modes)). Choose what they show with
`consoleSettings`:

```dart
dio.interceptors.add(
  DioLensInterceptor(
    dio: dio,
    consoleSettings: const DioLensConsoleSettings(
      responseBody: false,
      maxWidth: 120,
    ),
  ),
);
```

| Setting             | Default | Description                                                    |
| ------------------- | ------- | -------------------------------------------------------------- |
| `request`           | `true`  | Print the request method and URL.                              |
| `requestHeader`     | `true`  | Print query parameters, request headers, options and extras.   |
| `requestBody`       | `true`  | Print the request body.                                        |
| `responseHeader`    | `true`  | Print response headers.                                        |
| `responseBody`      | `true`  | Print the response body.                                       |
| `error`             | `true`  | Print errors.                                                  |
| `compact`           | `true`  | Print short maps and lists on one line.                        |
| `maxWidth`          | `90`    | Line width before wrapping.                                    |
| `showStateInHeader` | `true`  | Prefix section headers with `[REQUEST]`, `[RESPONSE]` or `[ERROR]`. |

Console logs mask sensitive values when `redactionTargets` includes
`console` (see [Redaction](#redaction)). To send logs somewhere else, pass `logPrint`; it
defaults to `dart:developer`'s `log` with the name `dio_lens`.

## Build modes

Dio Lens shows captured headers and bodies, tokens included, so by default it
only runs in debug builds. Two modes, passed to `DioLens.init`, decide where it
runs:

- `uiMode`: recording requests and the UI (bubble, banner, pages, settings).
  Turn it on for profile builds to let testers inspect traffic during UAT.
- `consoleMode`: console logs, for developers.

```dart
DioLens.init(
  navigatorKey: navigatorKey,
  uiMode: DioLensMode.debugProfile,
  consoleMode: DioLensMode.debug,
);
```

| Mode              | Debug | Profile | Release |
| ----------------- | :---: | :-----: | :-----: |
| `disabled`        |       |         |         |
| `debug` (default) |   ✓   |         |         |
| `profile`         |       |    ✓    |         |
| `release`         |       |         |    ✓    |
| `debugProfile`    |   ✓   |    ✓    |         |
| `debugRelease`    |   ✓   |         |    ✓    |
| `profileRelease`  |       |    ✓    |    ✓    |
| `enabled`         |   ✓   |    ✓    |    ✓    |

Outside both modes the interceptor does nothing.

## Settings

Pass starting settings to `DioLens.init`. Users can change them in the
settings sheet, and the stored values then take precedence.

```dart
DioLens.init(
  navigatorKey: navigatorKey,
  settings: const DioLensSettings(
    maxRequests: 200,
    retention: DioLensRetention.sevenDays,
    maxBodyBytes: 512 * 1024,
    notificationPosition: DioLensNotificationPosition.bottom,
  ),
);
```

| Setting                | Default                                              | Description                                                                           |
| ---------------------- | ---------------------------------------------------- | ------------------------------------------------------------------------------------- |
| `maxRequests`          | `500`                                                | Most requests kept (10 to 10,000); the oldest are removed.                            |
| `retention`            | `oneDay`                                             | How long requests are kept: `session`, `oneHour`, `oneDay`, `sevenDays` or `always`.  |
| `maxBodyBytes`         | 1 MB                                                 | Largest body kept; bigger bodies are stored truncated. `null` keeps every body whole. |
| `showNotification`     | `true`                                               | Show a banner when a request finishes.                                                |
| `notificationPosition` | `top`                                                | Banner position: `top`, `center` or `bottom`.                                         |
| `notificationDuration` | 4 s                                                  | How long the banner stays (2 to 15 seconds).                                          |
| `showBubble`           | `true`                                               | Show the floating bubble.                                                             |
| `bubblePosition`       | `bottomEnd`                                          | Corner the bubble starts in; follows the reading direction.                           |
| `redactionTargets`     | all four                                             | Where listed headers and query parameters are masked; see [Redaction](#redaction). |
| `redactedHeaders`      | `authorization`, `cookie`, `set-cookie`, `x-api-key` | Header names to mask, case-insensitive.                                               |
| `redactedQueryParams`  | `token`, `apikey`, `password`                        | Query parameter names to mask, case-insensitive.                                      |
| `redactedVariables`    | `password`, `token`, `secret`                        | GraphQL variable names to mask at any depth, case-insensitive.                        |
| `deleteConfirmation`   | `{all}`                                              | Deletes that ask first: `single` (one request), `all` (Clear all), both or neither.   |
| `themeMode`            | `system`                                             | Dio Lens theme: light, dark or system (follows the device).                           |

`requestKinds` is set in code only and is never stored. It lists the tabs of
the All / HTTP / GQL switch, in the order you give them, and the first one is
picked when the inspector opens. With a single kind the switch is hidden and
the list only ever shows that kind:

```dart
settings: const DioLensSettings(
  // GQL first, All last.
  requestKinds: {
    DioLensRequestKind.graphql,
    DioLensRequestKind.http,
    DioLensRequestKind.all,
  },
  // Or only GraphQL requests, with no switch:
  // requestKinds: {DioLensRequestKind.graphql},
),
```

Read and change settings from code:

```dart
final current = DioLens.settings.value;
await DioLens.updateSettings(current.copyWith(showBubble: false));
await DioLens.resetSettings(); // Back to the values passed to init.
```

## Redaction

Values of the headers, query parameters and GraphQL variables in
`redactedHeaders`, `redactedQueryParams` and `redactedVariables` are masked in
the places listed in `redactionTargets`, any combination of:

- **`ui`**: everything shown on screen (the request list and every detail
  tab).
- **`clipboard`**: everything copied: fields, "Copy all" and cURL commands.
- **`console`**: console logs.
- **`external`**: what leaves the app: exports and reports handed to
  `onShare`.

All four are on by default; an empty set turns redaction off.

GraphQL variables are matched by name at any depth (`input.password` too),
wherever the request carries them: a JSON body, JSON sent as text, form fields,
the `operations` part of a multipart upload, and the `variables` URL
parameter of a request sent in the URL. Any HTTP method is recognised: GET,
POST, PUT, PATCH, DELETE, QUERY, HEAD and OPTIONS, with the operation in the
URL or the body.

```dart
DioLens.init(
  navigatorKey: navigatorKey,
  settings: const DioLensSettings(
    // Show real values on screen; mask them everywhere else.
    redactionTargets: {
      DioLensRedactionTarget.clipboard,
      DioLensRedactionTarget.console,
      DioLensRedactionTarget.external,
    },
  ),
);
```

Testers can toggle each target in the settings sheet's Privacy section.

## GraphQL

Dio Lens recognises GraphQL requests on its own, with
[`dio_graphql`](https://pub.dev/packages/dio_graphql) or with plain Dio:

- **With dio_graphql**, the `gql.*` keys it puts in `RequestOptions.extra`
  are read when the request is captured:

  | Key                 | Used for                                                                    |
  | ------------------- | --------------------------------------------------------------------------- |
  | `gql.operationName` | The operation name shown in the list (`query Users`).                       |
  | `gql.operationType` | `query` or `mutation`.                                                      |
  | `gql.hasUploads`    | Marks a multipart upload.                                                   |
  | `gql.keyNames`      | Custom body keys (`query`, `variables`, `data`, `errors`, the error code…). |
  | `gql.retries`       | The retry number; the earlier attempt is marked "retried".                  |

  These keys are hidden in the detail page and in console logs. Replay drops
  `gql.retries`, so a replay counts as a fresh call.
- **Without it**, the request itself is read: a JSON body (or JSON in a
  string body), form fields, a multipart upload (`operations` and `map`), or
  `query`, `operationName` and `variables` in the URL, over any HTTP method.
  The operation type and name come from the document.

A GraphQL request gets a GQL badge and its operation in the list, an All /
HTTP / GQL switch (pick its tabs with `requestKinds`, see
[Settings](#settings)), Document, Variables, Data, Errors and Extensions
sections, and a result: success, partial (data and errors), error, no
GraphQL body, or invalid (not a JSON object). Error codes are read the way
dio_graphql reads them: `extensions[<errorCode key>]`, then the error's own
key, then `extensions.code`.

By default, an answer with GraphQL errors counts as a failed request in
badges, filters, stats and the banner, even with a 2xx status. Turn off
`graphqlErrorsAreFailures` (also in the settings sheet) to count only HTTP
failures; a body that is not GraphQL always counts as failed. Variables
named in `redactedVariables` are masked (see [Redaction](#redaction)).

### Subscriptions

Subscriptions run over a WebSocket, not through Dio, so the interceptor never
sees them. To record them, let Dio Lens open the client's socket. With
dio_graphql:

```dart
WebSocketTransport(
  Uri.parse('wss://api.example.com/graphql'),
  channelFactory: DioLens.webSocketChannel(),
);
```

`DioLens.webSocketChannel({name, connect})` works with any client that lets
you open its socket: `connect` opens the real one (by default
`WebSocketChannel.connect`, waiting until it is open), and `name` tells
clients apart. Every frame passes through unchanged. In builds where Dio
Lens does not record, the socket is returned as it is.

Both protocols are understood: graphql-transport-ws (graphql-ws, Apollo
Server 4+, Hasura) and the legacy subscriptions-transport-ws. Each
subscription is one entry, under GQL, with a `WS` method and:

- **State**: `LIVE` while it runs, then Completed, Cancelled (the app
  stopped it), Error (the server ended it with an error), Connection lost or
  App closed.
- **Overview**: the protocol, close code, and how many results, errors and
  events it had.
- **Request**: the document and variables.
- **Events**: every frame, newest first, with the time since it started and
  All / Data / Errors / Connection filters. Each opens to show its payload.
  `connection_init` and `connection_ack` are included; pings are not. The
  last 200 events are kept per subscription.

A subscription the client starts again after a reconnect continues the same
entry, with a `reconnect` event. Payloads over `maxBodyBytes` are cut like
bodies. Variables in `redactedVariables` are masked, and `connection_init`
values whose names are in `redactedHeaders`, such as `Authorization`, are
masked too. Stats leave subscriptions out: a subscription's length and size
are not a request's latency and size. HAR exports write them the way Chrome
does (`_webSocketMessages`). Replay, cURL and Simulate are not offered for
subscriptions.

## Deleting requests

Each row and detail page has a Delete button, and the menu has Clear all.
`deleteConfirmation` picks which of them ask first:

- **`single`**: deleting one request, from its row or detail page.
- **`all`**: clearing every request.

Only Clear all asks by default. Testers can toggle both in the settings
sheet's Capture section.

To keep testers from deleting anything, set `allowDelete`, a code-only
`DioLensMode`: outside its build modes the Delete and Clear all buttons are
hidden. It is never stored, and the settings sheet and
`DioLens.updateSettings` can't change it. `DioLens.clear()` and retention
still remove requests.

```dart
DioLens.init(
  navigatorKey: navigatorKey,
  settings: const DioLensSettings(
    // Testers on profile builds can't delete; developers can.
    allowDelete: DioLensMode.debug,
    deleteConfirmation: {
      DioLensDeleteConfirmation.single,
      DioLensDeleteConfirmation.all,
    },
  ),
);
```

## API simulation

Make an API fail, slow down or return made-up data, straight from the app:
open a request and tap **Simulate**, or add a rule in the **Simulations**
tab. A rule applies to every matching request until it is turned off.

- **Which requests**: this exact request, this endpoint (any query, the
  default), this path with any method, or the whole host. Under Advanced,
  edit the method, host and path; `*` matches one path segment, and "Treat
  IDs as wildcards" turns numbers and UUIDs into `*`.
- **What happens**:
  - **Real response**: the server is called, then the status and headers
    can change and a delay is added.
  - **HTTP error**: any status code, with an optional JSON, text or HTML
    body.
  - **Network failure**: connection, send or receive timeout (waiting for
    the request's own timeout, or failing at once), no connection, a bad
    certificate, or a cancel.
  - **Malformed body**: invalid JSON, a truncated or empty body, or HTML
    instead of JSON, made up or corrupting the real response.
  - **Mock response**: any status, headers and a JSON, text or HTML body, a
    URL-encoded or multipart form (Postman-style rows; one key can hold
    several files), or a raw file.
- **Change the request** (for calls that reach the server): redirect to
  another host (`staging`, `http://10.0.2.2:8080`), rewrite the path
  (`/v1/` → `/v2/`, or a whole path with `$1` for the parts matched by
  `*`), set, add or remove query parameters and request headers (after your
  interceptors ran, so you can drop `Authorization` for a real 401), replace
  the body or change the method. The detail page shows the request as the
  app made it and, in a Sent view, as it went out.
- **Response headers** can be set, added or removed in every behavior that
  has a response. The headers the editor suggests come from the
  `suggestedResponseHeaders` and `suggestedRequestHeaders` settings (also in
  the settings sheet), after those tied to the status.
- **One client**: an optional Client name matches
  `DioLensInterceptor(name:)`.
- **Delay**: fixed, or random within a range.
- **Apply**: always, the next N requests (then the rule turns off), or a
  percentage of them, for a flaky network.

The fake happens in Dio's adapter, so a simulated call goes through Dio's
real pipeline: your interceptors run, the transformer parses the body (a
malformed body fails as a real one would) and `validateStatus` decides
success. It needs the Dio passed to the interceptor:
`DioLensInterceptor(dio: dio)`.

Simulated requests get a stripe and a SIM tag in the list, a Simulated tag
on the detail page and the banner, and a Simulation box in the Overview tab.
The Simulations tab shows a dot while any rule is on, and can pause every
rule at once. Stats leaves simulated requests out unless you include them,
and console logs start with `[simulated: <rule name>]`.

Simulation is available in debug builds only by default. `allowSimulation`,
a code-only `DioLensMode` like `allowDelete`, changes that; outside its build
modes no rule applies and the Simulations tab is hidden. Rules can also be
added from code, for demos and tests:

```dart
DioLens.init(
  navigatorKey: navigatorKey,
  uiMode: DioLensMode.debugProfile,
  settings: const DioLensSettings(allowSimulation: DioLensMode.debugProfile),
  simulations: [
    DioLensSimulationRule.httpError(
      id: 'users-down',
      name: 'Users down',
      match: DioLensSimulationMatch.endpoint(
        'GET',
        'api.example.com',
        '/v1/users/*',
      ),
      statusCode: 503,
    ),
  ],
);

await DioLens.pauseSimulations(true);
```

Rules passed to `init` are added once, by id, then managed in the
Simulations tab like any other. Rules persist with the default storage; a
custom storage keeps them in memory unless it overrides `readSimulations` and
`writeSimulations`.

### GraphQL rules

A rule can be a GraphQL rule: open a GraphQL request and tap **Simulate**,
or switch a new rule to GraphQL. It matches by operation type and name
(either can be left empty; the editor suggests operations it has seen), and
can:

- answer with **data**, **errors** (message, code and path; the editor has
  chips for common codes) or **partial** data with errors, with any HTTP
  status;
- call the server after changing the **variables** (set or remove top-level
  ones; values are JSON) or how the request is **sent**: the method, and
  the query in the URL (with `Apollo-Require-Preflight`) or in the body.
  Uploads stay multipart.

From code:

```dart
DioLensSimulationRule.graphql(
  id: 'add-tags-partial',
  match: const DioLensSimulationMatch(
    host: 'api.example.com',
    path: '/graphql',
    operationType: 'mutation',
    operationName: 'AddTags',
  ),
  data: '{"addTags": [{"id": "t1"}, null]}',
  errors: const [
    DioLensGraphQLError(
      message: 'Tag names must be lowercase',
      code: 'BAD_USER_INPUT',
      path: 'addTags.1',
    ),
  ],
  partial: true,
);
```

The example app's GraphQL section is answered by rules like this one.

### Files

Dio Lens has no file picker of its own and adds no dependency for one. To
choose files for form file fields, File bodies and importing rules, pass
your app's picker; without it those buttons are disabled, with a note.

```dart
DioLens.init(
  navigatorKey: navigatorKey,
  onPickFile: (request) async {
    // Any picker: file_picker, image_picker, your own gallery.
    final files = await myPicker(multiple: request.allowMultiple);
    return [
      for (final f in files) DioLensPickedFile(name: f.name, bytes: f.bytes),
    ];
  },
  maxSimulationFileBytes: 5 * 1024 * 1024, // per file, the default
);
```

Files larger than the limit are refused and listed.

### Import and export

Share rules with a teammate or keep scenarios in the repo. In the
Simulations tab, export one rule, the selected ones or all of them as JSON
(Save file through `onExport`, Copy JSON, or Share through `onShare`), with
or without file contents. Values of redacted headers and query parameters
are written as `[REDACTED]`, following the `external` redaction target.

Import pastes JSON or opens a file through `onPickFile`, then previews every
rule (new, replaces, same, invalid) before anything changes. You choose what
happens when a rule exists (replace, keep both or skip) and can replace hosts
(`api.staging.example.com` → `api.dev.example.com`). Imported rules arrive
off unless you turn them on; rules with redacted values or missing files
always stay off until fixed.

```dart
final file = await DioLens.exportSimulations(includeFiles: false);
final result = await DioLens.importSimulations(
  json,
  onConflict: DioLensImportConflict.keepBoth,
  hosts: {'api.staging.example.com': 'api.dev.example.com'},
);

// Or seed init from a file in your assets.
DioLens.init(
  navigatorKey: navigatorKey,
  simulations: DioLensSimulationRule.listFromJson(
    await rootBundle.loadString('assets/scenarios.json'),
  ),
);
```

## Export and share

Dio Lens builds export files and share reports in memory and hands them to
your app. It never saves anything itself, so you decide whether to save,
share or upload.

```dart
DioLens.init(
  navigatorKey: navigatorKey,
  onExport: (DioLensExportFile file) async {
    // file.fileName, file.bytes, file.mimeType, file.requestCount
  },
  onShare: (DioLensShareContent content) async {
    // content.subject, content.text
  },
);
```

- Without `onExport`, the export buttons are disabled. You can also build an
  export from code with `DioLens.export(DioLensExportFormat.har)`.
- Without `onShare`, the Share buttons are hidden.

Exports and shares mask values as the redaction settings say.

## Replay

Replay sends a request again from its detail page. Pass your Dio to the
interceptor so the replay goes through it, with your interceptors, base
options and adapter:

```dart
dio.interceptors.add(DioLensInterceptor(dio: dio));
```

If your app has several Dio instances with the same base URL, give each a
`name` so requests from earlier app runs replay through the right one:

```dart
uploadDio.interceptors.add(DioLensInterceptor(dio: uploadDio, name: 'upload'));
```

- Requests from the current run are re-sent exactly as originally sent,
  file uploads included.
- Requests from earlier runs are rebuilt from what was captured. Ones whose
  file uploads or bodies weren't fully captured can't be replayed, and Dio
  Lens says so instead of sending something different.
- Without a Dio, replays go through a plain Dio, and Dio Lens prints a
  one-time hint in the console.

## Custom storage

Requests and settings persist with `shared_preferences` by default. To use
your own database or format, extend `DioLensStorage` and pass it to
`DioLens.init`.

- Records are plain JSON-encodable maps, so storage needs no Dio Lens types.
- Each request has a full record and a small summary used for lists. Store
  them separately so startup reads only summaries. If your storage can't,
  return the full records from `readSummaries`; they work as summaries too.
- Dio Lens applies the request limit and retention itself, and never calls
  two storage methods at once.

Here is a complete storage that keeps one JSON file per summary and per
request, using only `dart:io`:

````dart
import 'dart:convert';
import 'dart:io';

import 'package:dio_lens/dio_lens.dart';

/// A [DioLensStorage] that keeps each request as two JSON files, a small
/// summary and the full record, plus one file for the settings:
///
/// ```text
/// <directory>/summaries/<id>.json
/// <directory>/requests/<id>.json
/// <directory>/settings.json
/// ```
class FileDioLensStorage extends DioLensStorage {
  /// Creates a storage that writes under [directory].
  FileDioLensStorage(this.directory);

  /// Folder holding every file this storage writes.
  final Directory directory;

  Directory get _summaries => Directory('${directory.path}/summaries');
  Directory get _requests => Directory('${directory.path}/requests');
  File get _settings => File('${directory.path}/settings.json');

  File _summaryFile(String id) => File('${_summaries.path}/$id.json');
  File _requestFile(String id) => File('${_requests.path}/$id.json');

  @override
  Future<List<Map<String, dynamic>>> readSummaries() => _readAll(_summaries);

  @override
  Future<Map<String, dynamic>?> readRequest(String id) =>
      _read(_requestFile(id));

  @override
  Future<List<Map<String, dynamic>>> readRequests() => _readAll(_requests);

  @override
  Future<void> writeRequest(
    String id, {
    required Map<String, dynamic> request,
    required Map<String, dynamic> summary,
  }) async {
    await _write(_requestFile(id), request);
    await _write(_summaryFile(id), summary);
  }

  @override
  Future<void> deleteRequests(List<String> ids) async {
    for (final id in ids) {
      await _delete(_requestFile(id));
      await _delete(_summaryFile(id));
    }
  }

  @override
  Future<void> clearRequests() async {
    for (final folder in [_requests, _summaries]) {
      if (await folder.exists()) await folder.delete(recursive: true);
    }
  }

  @override
  Future<Map<String, dynamic>?> readSettings() => _read(_settings);

  @override
  Future<void> writeSettings(Map<String, dynamic> json) =>
      _write(_settings, json);

  @override
  Future<void> clearSettings() => _delete(_settings);

  /// The JSON object in [file]; null when it is missing or unreadable.
  Future<Map<String, dynamic>?> _read(File file) async {
    if (!await file.exists()) return null;
    try {
      final json = jsonDecode(await file.readAsString());
      return json is Map<String, dynamic> ? json : null;
    } on FormatException {
      return null;
    }
  }

  /// Every readable JSON object in [folder], in any order.
  Future<List<Map<String, dynamic>>> _readAll(Directory folder) async {
    if (!await folder.exists()) return [];
    final rows = <Map<String, dynamic>>[];
    await for (final entity in folder.list()) {
      if (entity is! File || !entity.path.endsWith('.json')) continue;
      if (await _read(entity) case final json?) rows.add(json);
    }
    return rows;
  }

  /// Writes [json] to a temporary file, then renames it into place, so a
  /// crash never leaves a half-written file.
  Future<void> _write(File file, Map<String, dynamic> json) async {
    await file.parent.create(recursive: true);
    final temp = File('${file.path}.tmp');
    await temp.writeAsString(jsonEncode(json), flush: true);
    await temp.rename(file.path);
  }

  Future<void> _delete(File file) async {
    if (await file.exists()) await file.delete();
  }
}
````

Use it with any folder. For example, with
[path_provider](https://pub.dev/packages/path_provider) in your app:

```dart
import 'dart:io';

import 'package:dio_lens/dio_lens.dart';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final support = await getApplicationSupportDirectory();

  DioLens.init(
    navigatorKey: navigatorKey,
    storage: FileDioLensStorage(Directory('${support.path}/dio_lens')),
  );

  runApp(const MyApp());
}
```

## API

| Member                                       | Description                                                                 |
| -------------------------------------------- | --------------------------------------------------------------------------- |
| `DioLens.init(...)`                          | Sets Dio Lens up. Call once, before the first request.                      |
| `DioLens.open()`                             | Opens the Dio Lens home.                                                    |
| `DioLens.openRequest(id)`                    | Opens the detail page of one request.                                       |
| `DioLens.settings`                           | Current settings, as a `ValueListenable`.                                   |
| `DioLens.updateSettings(settings)`           | Applies and stores settings.                                                |
| `DioLens.resetSettings()`                    | Goes back to the settings passed to `init`.                                 |
| `DioLens.export(format)`                     | Builds an export of every request.                                          |
| `DioLens.clear()`                            | Removes every captured request.                                             |
| `DioLens.webSocketChannel({name, connect})`  | Opens a GraphQL client's WebSocket and records its subscriptions.           |
| `DioLens.simulations`                        | Simulation rules and the pause switch, as a `ValueListenable`.              |
| `DioLens.addSimulation(rule)`                | Adds a simulation rule, or replaces the one with its id.                    |
| `DioLens.setSimulationEnabled(id, enabled)`  | Turns a simulation rule on or off.                                          |
| `DioLens.removeSimulation(id)`               | Removes a simulation rule.                                                  |
| `DioLens.pauseSimulations(paused)`           | Pauses or resumes every simulation rule.                                    |
| `DioLens.exportSimulations(...)`             | Exports simulation rules as a JSON `DioLensExportFile`.                     |
| `DioLens.importSimulations(json, ...)`       | Imports simulation rules from an export.                                    |
| `DioLens.isInitialized` | Whether `init` was called. |
| `DioLens.isUiEnabled`, `DioLens.isConsoleEnabled` | Whether recording and the UI, and console logs, are on in this build. |

## Platform support

Android, iOS, macOS, Windows, Linux and web. On the web, which has no
isolates, body processing and JSON work run on the main thread instead.
