// How an app integrates Dio Lens. Every button makes a real request to
// https://httpbingo.org, which echoes back whatever it receives and accepts
// any HTTP method. The demo requests and screen are in lib/src/.

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:dio/dio.dart';
import 'package:dio_lens/dio_lens.dart';
import 'package:material_ui/material_ui.dart';

import 'src/demo_file_picker.dart';
import 'src/demo_graphql.dart';
import 'src/demo_http_simulations.dart';
import 'src/demo_page.dart';
import 'src/platform/platform.dart';

/// The key given to [MaterialApp]; Dio Lens shows its pages through it.
final navigatorKey = GlobalKey<NavigatorState>();

/// The app's own Dio.
final dio = Dio(
  BaseOptions(
    baseUrl: 'https://httpbingo.org',
    connectTimeout: const Duration(seconds: 10),
    receiveTimeout: const Duration(seconds: 10),
    headers: {'Authorization': 'Bearer example-token'},
  ),
);

/// A second Dio whose requests fail the certificate check.
final pinnedDio = createPinnedDio('https://httpbingo.org');

/// Dio Lens only hands the file over; this app chooses to save it (in the
/// temp folder, or as a browser download on the web) and say where.
Future<void> saveExport(DioLensExportFile export) async {
  final savedTo = await saveExportFile(export);
  debugPrint('Dio Lens export saved: $savedTo');
  final context = navigatorKey.currentContext;
  if (context == null || !context.mounted) return;
  ScaffoldMessenger.maybeOf(context)?.showSnackBar(
    SnackBar(
      content: Text('Saved ${export.fileName} (${export.bytes.length} bytes)'),
    ),
  );
}

void main() {
  DioLens.init(
    navigatorKey: navigatorKey,
    // Starting values; testers can change them in the settings sheet.
    settings: const DioLensSettings(
      retention: .sevenDays,
      maxBodyBytes: 10240,
      themeMode: .system,
      lockRedaction: .disabled,
      allowSimulation: .debugProfile,
      redactionTargets: {...DioLensRedactionTarget.values},
    ),
    // Recording, the UI and console logs in debug and profile builds (for
    // testers). Never release builds.
    uiMode: .debugProfile,
    consoleMode: .debugProfile,
    onExport: saveExport,
    // Dio Lens has no file picker of its own: the app shows its own for form
    // file fields, File bodies and importing rules. This one is a demo.
    onPickFile: demoFilePicker(navigatorKey),
    // Rules for the simulated buttons; httpbingo is not a GraphQL server.
    // They are added once, by id, then managed in the Simulations tab.
    simulations: [...httpSimulations(), ...graphqlSimulations()],
  );

  // Add Dio Lens last, and pass the Dio so Replay can re-send through it.
  dio.interceptors.add(
    DioLensInterceptor(
      dio: dio,
      consoleSettings: const DioLensConsoleSettings(maxWidth: 110),
    ),
  );
  // The name tells Dios with the same base URL apart.
  pinnedDio.interceptors.add(
    DioLensInterceptor(dio: pinnedDio, name: 'pinned'),
  );

  runApp(
    useCupertino ? const ExampleCupertinoApp() : const ExampleMaterialApp(),
  );
}

/// Whether the example runs as a [CupertinoApp] instead of a [MaterialApp];
/// Dio Lens works in both.
const bool useCupertino = true;

/// The example as a [MaterialApp].
class ExampleMaterialApp extends StatelessWidget {
  /// Creates the app.
  const ExampleMaterialApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: navigatorKey,
      title: 'Dio Lens Example',
      debugShowCheckedModeBanner: false,
      // Light or dark, following the system.
      themeMode: ThemeMode.system,
      theme: demoTheme(Brightness.light),
      darkTheme: demoTheme(Brightness.dark),
      home: DemoPage(dio: dio, pinnedDio: pinnedDio),
    );
  }
}

/// The example as a [CupertinoApp].
class ExampleCupertinoApp extends StatelessWidget {
  /// Creates the app.
  const ExampleCupertinoApp({super.key});

  @override
  Widget build(BuildContext context) {
    return CupertinoApp(
      navigatorKey: navigatorKey,
      title: 'Dio Lens Example',
      debugShowCheckedModeBanner: false,
      theme: const CupertinoThemeData(
        primaryColor: CupertinoColors.systemIndigo,
      ),
      home: DemoPage(dio: dio, pinnedDio: pinnedDio),
    );
  }
}
