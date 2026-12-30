import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum AppLanguage { system, tr, en }

class LocaleController extends ChangeNotifier {
  static const _kLanguageKey = 'zonara_app_language';

  AppLanguage _language = AppLanguage.system;

  AppLanguage get language => _language;

  bool isEnglishFor(Locale? platformLocale) {
    return switch (_language) {
      AppLanguage.tr => false,
      AppLanguage.en => true,
      AppLanguage.system => platformLocale?.languageCode.toLowerCase() != 'tr',
    };
  }

  Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_kLanguageKey);
      _language = switch (raw) {
        'tr' => AppLanguage.tr,
        'en' => AppLanguage.en,
        _ => AppLanguage.system,
      };
    } catch (_) {
      _language = AppLanguage.system;
    }
    notifyListeners();
  }

  Future<void> setLanguage(AppLanguage next) async {
    if (_language == next) return;
    _language = next;
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_kLanguageKey, next.name);
    } catch (_) {
      // Kalıcı yazılamasa da oturum içi dil değişimi uygulanır.
    }
  }
}
