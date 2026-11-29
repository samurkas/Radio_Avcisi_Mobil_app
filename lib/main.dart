import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:firebase_core/firebase_core.dart';
import 'screens/account_gate.dart';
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
  } catch (e) {
    debugPrint('Firebase başlatılamadı: ${e.runtimeType}');
  }
  runApp(RadyoAvcisiApp(configured: configured));
}

class RadyoAvcisiApp extends StatelessWidget {
  final bool configured;
  const RadyoAvcisiApp({super.key, this.configured = false});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Radyo Avcısı',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.buildDarkTheme(),
      home: AccountGate(configured: configured),
    );
  }
}
