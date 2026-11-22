import 'package:flutter/material.dart';

import 'screens/home_screen.dart';
import 'theme/app_theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const RadyoAvcisiApp());
}

class RadyoAvcisiApp extends StatelessWidget {
  const RadyoAvcisiApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Radyo Avcısı',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.buildDarkTheme(),
      home: const HomeScreen(),
    );
  }
}
