import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'core/app_brand.dart';
import 'screens/account_gate.dart';
import 'services/global_audio_service.dart';
import 'services/library_service.dart';
import 'services/theme_controller.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(
    SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      systemNavigationBarColor: ZonaraPalette.dark.background,
      systemNavigationBarIconBrightness: Brightness.light,
    ),
  );
  bool configured = false;
  try {
    await Firebase.initializeApp();
    configured = true;
    FlutterError.onError = (details) {
      FirebaseCrashlytics.instance.recordFlutterFatalError(details);
    };
    PlatformDispatcher.instance.onError = (error, stack) {
      FirebaseCrashlytics.instance.recordError(error, stack, fatal: true);
      return true;
    };
  } catch (e) {
    debugPrint('Firebase başlatılamadı: ${e.runtimeType}');
  }
  final themeController = ThemeController();
  final libraryService = LibraryService();
  await Future.wait([themeController.load(), libraryService.load()]);
  final audioController = await GlobalAudioController.init();
  runApp(
    RadyoAvcisiApp(
      configured: configured,
      audioController: audioController,
      themeController: themeController,
      libraryService: libraryService,
    ),
  );
}

class RadyoAvcisiApp extends StatefulWidget {
  final bool configured;
  final GlobalAudioController? audioController;
  final ThemeController? themeController;
  final LibraryService? libraryService;
  const RadyoAvcisiApp({
    super.key,
    this.configured = false,
    this.audioController,
    this.themeController,
    this.libraryService,
  });

  @override
  State<RadyoAvcisiApp> createState() => _RadyoAvcisiAppState();
}

class _RadyoAvcisiAppState extends State<RadyoAvcisiApp> {
  late final bool _ownsTheme = widget.themeController == null;
  late final ThemeController _theme =
      widget.themeController ?? ThemeController();
  late final bool _ownsLibrary = widget.libraryService == null;
  late final LibraryService _library =
      widget.libraryService ?? LibraryService();

  @override
  void initState() {
    super.initState();
    if (_ownsTheme) _theme.load();
    if (_ownsLibrary) _library.load();
  }

  @override
  void dispose() {
    if (_ownsTheme) _theme.dispose();
    if (_ownsLibrary) _library.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _theme,
      builder: (context, _) => MaterialApp(
        title: AppBrand.appName,
        debugShowCheckedModeBanner: false,
        theme: AppTheme.buildLightTheme(),
        darkTheme: AppTheme.buildDarkTheme(),
        themeMode: _theme.mode,
        home: Builder(
          builder: (context) {
            final z = context.zonara;
            final iconBrightness =
                z.isDark ? Brightness.light : Brightness.dark;
            return AnnotatedRegion<SystemUiOverlayStyle>(
              value: SystemUiOverlayStyle(
                statusBarColor: Colors.transparent,
                statusBarIconBrightness: iconBrightness,
                statusBarBrightness:
                    z.isDark ? Brightness.dark : Brightness.light,
                systemNavigationBarColor: z.background,
                systemNavigationBarIconBrightness: iconBrightness,
              ),
              child: AccountGate(
                configured: widget.configured,
                audioController: widget.audioController,
                themeController: _theme,
                libraryService: _library,
              ),
            );
          },
        ),
      ),
    );
  }
}
