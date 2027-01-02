import 'package:flutter/material.dart';

import '../data/countries.dart';
import '../data/language_labels.dart';
import '../models/game_models.dart';
import '../models/language_station.dart';
import '../services/global_audio_service.dart';
import '../services/league_service.dart';
import '../services/locale_controller.dart';
import '../utils/solar_terminator.dart';
import '../widgets/studio.dart';

/// Uygulamanın sıfır bağımlılıklı TR / EN yerelleştirme katmanı.
class AppStrings {
  final bool isEn;

  const AppStrings(this.isEn);

  static const AppStrings tr = AppStrings(false);
  static const AppStrings en = AppStrings(true);

  String t(String trText, String enText) => isEn ? enText : trText;

  String tabLabel(StudioTab tab) => switch (tab) {
    StudioTab.discover => t('Keşfet', 'Discover'),
    StudioTab.atlas => t('Atlas', 'Atlas'),
    StudioTab.language => t('Diller', 'Languages'),
    StudioTab.challenge => t('Yarışma', 'Challenge'),
  };

  String formatPercent(int value) => isEn ? '$value%' : '%$value';

  String pointsShort(int points) => isEn ? '$points pts' : '$points P';

  String pointsLabel(int points) => isEn ? '$points pts' : '$points puan';

  String audioErrorMessage(AudioErrorCode code) => switch (code) {
    AudioErrorCode.dropped => t(
      'Yayın bağlantısı kesildi.',
      'Stream connection was interrupted.',
    ),
    AudioErrorCode.ended => t(
      'Canlı yayın sona erdi.',
      'Live broadcast has ended.',
    ),
    AudioErrorCode.timeout => t(
      'Yayın zaman aşımına uğradı.',
      'Stream timed out.',
    ),
    AudioErrorCode.unavailable => t(
      'Bu kanal şu anda çalmıyor. Başka bir kanal seçebilirsin.',
      'This station is unavailable right now. Try another station.',
    ),
    AudioErrorCode.resumeFailed => t(
      'Yayın yeniden başlatılamadı.',
      'Could not resume playback.',
    ),
  };

  String localizeLanguage(String rawLanguage) {
    final trimmed = rawLanguage.trim();
    if (trimmed.isEmpty) return '';
    if (!isEn) return localizeLanguageTr(trimmed);
    // Bazı eski yerel kayıtlar Türkçe dil adını (StudyLanguage.label) saklamış olabilir.
    for (final lang in StudyLanguage.values) {
      if (trimmed.toLowerCase() == lang.label.toLowerCase()) {
        return studyLanguageLabel(lang);
      }
    }
    return trimmed
        .split(',')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .take(2)
        .map((part) {
          if (part.length == 1) return part.toUpperCase();
          return '${part[0].toUpperCase()}${part.substring(1)}';
        })
        .join(', ');
  }

  String countryName(CountryMeta country) =>
      isEn ? country.nameEn : country.nameTr;

  String countryNameByCode(String code, {String fallback = ''}) {
    final normalized = code.trim().toUpperCase();
    final found = findCountryByCode(normalized);
    if (found != null) return countryName(found);
    if (fallback.trim().isNotEmpty) return fallback.trim();
    return normalized;
  }

  String continentLabel(Continent continent) => switch (continent) {
    Continent.europe => t('Avrupa', 'Europe'),
    Continent.asia => t('Asya', 'Asia'),
    Continent.africa => t('Afrika', 'Africa'),
    Continent.northAmerica => t('Kuzey Amerika', 'North America'),
    Continent.southAmerica => t('Güney Amerika', 'South America'),
    Continent.oceania => t('Okyanusya', 'Oceania'),
  };

  String studyLanguageLabel(StudyLanguage lang) => switch (lang) {
    StudyLanguage.en => t('İngilizce', 'English'),
    StudyLanguage.de => t('Almanca', 'German'),
    StudyLanguage.fr => t('Fransızca', 'French'),
    StudyLanguage.es => t('İspanyolca', 'Spanish'),
    StudyLanguage.it => t('İtalyanca', 'Italian'),
    StudyLanguage.pt => t('Portekizce', 'Portuguese'),
    StudyLanguage.ja => t('Japonca', 'Japanese'),
    StudyLanguage.ko => t('Korece', 'Korean'),
    StudyLanguage.ar => t('Arapça', 'Arabic'),
    StudyLanguage.tr => t('Türkçe', 'Turkish'),
  };

  String solarBandLabel(SolarBand band) => switch (band) {
    SolarBand.morning => t('Sabah', 'Morning'),
    SolarBand.daytime => t('Gündüz', 'Daytime'),
    SolarBand.golden => t('Altın Saat', 'Golden Hour'),
    SolarBand.night => t('Gece', 'Night'),
  };

  String solarBandIcon(SolarBand band) => switch (band) {
    SolarBand.morning => '🌅',
    SolarBand.daytime => '☀️',
    SolarBand.golden => '🌇',
    SolarBand.night => '🌙',
  };

  String gameModeLabel(GameMode mode) => switch (mode) {
    GameMode.daily => t('Günlük Av', 'Daily Hunt'),
    GameMode.classic => t('Klasik Mod', 'Classic Mode'),
    GameMode.map => t('Harita Modu', 'Map Mode'),
    GameMode.endless => t('Sonsuz Mod', 'Endless Mode'),
  };

  String gameModeSubtitle(GameMode mode) => switch (mode) {
    GameMode.daily => t(
      'Her gün tüm dünyada aynı 5 ülke',
      'The same 5 countries worldwide every day',
    ),
    GameMode.classic => t(
      '5 turluk hızlı 4 şıklı yarışma',
      'Fast 5-round multiple-choice session',
    ),
    GameMode.map => t(
      'Dünya haritasında konum tahmin et',
      'Pin the broadcast on the world map',
    ),
    GameMode.endless => t(
      '3 can ile en uzun seriyi kur',
      'Build the longest streak with 3 lives',
    ),
  };

  String boardPeriodLabel(BoardPeriod period) => switch (period) {
    BoardPeriod.day => t('Günlük', 'Daily'),
    BoardPeriod.week => t('Haftalık', 'Weekly'),
    BoardPeriod.month => t('Aylık', 'Monthly'),
  };

  String formatDate(int timestampMs) {
    if (timestampMs <= 0) return '';
    final d = DateTime.fromMillisecondsSinceEpoch(timestampMs);
    if (isEn) {
      const months = [
        'Jan',
        'Feb',
        'Mar',
        'Apr',
        'May',
        'Jun',
        'Jul',
        'Aug',
        'Sep',
        'Oct',
        'Nov',
        'Dec',
      ];
      return '${months[d.month - 1]} ${d.day}, ${d.year}';
    }
    final dd = d.day.toString().padLeft(2, '0');
    final mm = d.month.toString().padLeft(2, '0');
    return '$dd.$mm.${d.year}';
  }

  String formatDayKey(String day) {
    final d = DateTime.tryParse(day);
    if (d == null) return day;
    if (isEn) {
      const months = [
        'January',
        'February',
        'March',
        'April',
        'May',
        'June',
        'July',
        'August',
        'September',
        'October',
        'November',
        'December',
      ];
      const days = [
        'Monday',
        'Tuesday',
        'Wednesday',
        'Thursday',
        'Friday',
        'Saturday',
        'Sunday',
      ];
      return '${months[d.month - 1]} ${d.day} · ${days[d.weekday - 1]}';
    }
    return trDate(day);
  }
}

class ZonaraLocaleScope extends InheritedWidget {
  final AppStrings strings;
  final LocaleController? controller;

  const ZonaraLocaleScope({
    super.key,
    required this.strings,
    this.controller,
    required super.child,
  });

  static AppStrings of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<ZonaraLocaleScope>()?.strings ??
      AppStrings.tr;

  static LocaleController? controllerOf(BuildContext context) => context
      .dependOnInheritedWidgetOfExactType<ZonaraLocaleScope>()
      ?.controller;

  @override
  bool updateShouldNotify(ZonaraLocaleScope oldWidget) =>
      strings.isEn != oldWidget.strings.isEn ||
      controller != oldWidget.controller;
}

extension ZonaraLocaleContext on BuildContext {
  AppStrings get l10n => ZonaraLocaleScope.of(this);
}
