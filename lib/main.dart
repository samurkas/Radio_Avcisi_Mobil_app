import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'core/app_brand.dart';
import 'screens/account_gate.dart';
import 'services/global_audio_service.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      systemNavigationBarColor: AppColors.background,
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
  final audioController = await GlobalAudioController.init();
  runApp(
    RadyoAvcisiApp(
      configured: configured,
      audioController: audioController,
    ),
  );
}

class RadyoAvcisiApp extends StatelessWidget {
  final bool configured;
  final GlobalAudioController? audioController;
  const RadyoAvcisiApp({
    super.key,
    this.configured = false,
    this.audioController,
  });

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: AppBrand.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.buildDarkTheme(),
      home: AccountGate(
        configured: configured,
        audioController: audioController,
      ),
    );
  }
}
