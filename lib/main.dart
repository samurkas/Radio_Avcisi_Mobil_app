import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'core/app_brand.dart';
import 'core/app_strings.dart';
import 'screens/account_gate.dart';
import 'services/global_audio_service.dart';
import 'services/library_service.dart';
import 'services/locale_controller.dart';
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
  if (!kIsWeb) {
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
  }
  final themeController = ThemeController();
  final localeController = LocaleController();
  final libraryService = LibraryService();
  await Future.wait([
    themeController.load(),
    localeController.load(),
    libraryService.load(),
  ]);
  final audioController = await GlobalAudioController.init();
  runApp(
    RadyoAvcisiApp(
      configured: configured,
      audioController: audioController,
      themeController: themeController,
      localeController: localeController,
      libraryService: libraryService,
    ),
  );
}

class RadyoAvcisiApp extends StatefulWidget {
  final bool configured;
  final GlobalAudioController? audioController;
  final ThemeController? themeController;
  final LocaleController? localeController;
  final LibraryService? libraryService;
  const RadyoAvcisiApp({
    super.key,
    this.configured = false,
    this.audioController,
    this.themeController,
    this.localeController,
    this.libraryService,
  });

  @override
  State<RadyoAvcisiApp> createState() => _RadyoAvcisiAppState();
}

class _RadyoAvcisiAppState extends State<RadyoAvcisiApp>
    with WidgetsBindingObserver {
  late final bool _ownsTheme = widget.themeController == null;
  late final ThemeController _theme =
      widget.themeController ?? ThemeController();
  late final bool _ownsLocale = widget.localeController == null;
  late final LocaleController _locale =
      widget.localeController ?? LocaleController();
  late final bool _ownsLibrary = widget.libraryService == null;
  late final LibraryService _library =
      widget.libraryService ?? LibraryService();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    if (_ownsTheme) _theme.load();
    if (_ownsLocale) _locale.load();
    if (_ownsLibrary) _library.load();
  }

  @override
  void didChangeLocales(List<Locale>? locales) {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    if (_ownsTheme) _theme.dispose();
    if (_ownsLocale) _locale.dispose();
    if (_ownsLibrary) _library.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([_theme, _locale]),
      builder: (context, _) {
        return MaterialApp(
          title: AppBrand.appName,
          debugShowCheckedModeBanner: false,
          theme: AppTheme.buildLightTheme(),
          darkTheme: AppTheme.buildDarkTheme(),
          themeMode: _theme.mode,
          builder: (ctx, child) {
            final platformLocale = View.of(ctx).platformDispatcher.locale;
            final isEn = _locale.isEnglishFor(platformLocale);
            return ZonaraLocaleScope(
              strings: isEn ? AppStrings.en : AppStrings.tr,
              controller: _locale,
              child: child ?? const SizedBox.shrink(),
            );
          },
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
                  localeController: _locale,
                  libraryService: _library,
                ),
              );
            },
          ),
        );
      },
    );
  }
}
