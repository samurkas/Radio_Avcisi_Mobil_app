import '../utils/solar_terminator.dart';
import 'fallback_stations.dart';
import '../models/station_item.dart';

class CuratedPick {
  final String titleTr;
  final String titleEn;
  final String moodTr;
  final String moodEn;
  final String descriptionTr;
  final String descriptionEn;
  final double lat;
  final double lng;
  final StationItem station;

  const CuratedPick({
    required this.titleTr,
    required this.titleEn,
    required this.moodTr,
    required this.moodEn,
    required this.descriptionTr,
    required this.descriptionEn,
    required this.lat,
    required this.lng,
    required this.station,
  });

  String get title => titleTr;
  String get moodLabel => moodTr;
  String get description => descriptionTr;

  String titleFor(bool isEn) => isEn ? titleEn : titleTr;
  String moodFor(bool isEn) => isEn ? moodEn : moodTr;
  String descriptionFor(bool isEn) => isEn ? descriptionEn : descriptionTr;

  SolarBand solarBand(DateTime utcNow) => classifySolarBand(lng, utcNow);
  String localTime(DateTime utcNow) => formatApproxLocalTime(lng, utcNow);
}

List<CuratedPick> buildSunFollowingPicks({
  DateTime? utcNow,
  SolarBand? filter,
}) {
  final now = (utcNow ?? DateTime.now()).toUtc();
  StationItem byUuid(String uuid, String fallbackName) {
    final found =
        kFallbackStations.where((s) => s.stationUuid == uuid).firstOrNull;
    if (found != null) return StationItem.fromVerified(found);
    return StationItem(
      stationUuid: uuid,
      name: fallbackName,
      streamUrl: kFallbackStations.first.streamUrl,
    );
  }

  final all = [
    CuratedPick(
      titleTr: 'Tokyo Gece & City Pop',
      titleEn: 'Tokyo Night & City Pop',
      moodTr: 'GECE',
      moodEn: 'NIGHT',
      descriptionTr: 'Neon ışıklar altında lo-fi, city pop ve Japon ezgileri.',
      descriptionEn: 'City pop, lo-fi beats, and warm Japanese grooves.',
      lat: 35.6762,
      lng: 139.6503,
      station: byUuid('fallback-jp-retroko', 'Retroko Tokyo'),
    ),
    CuratedPick(
      titleTr: 'Seul Bağımsız Sahne',
      titleEn: 'Seoul Indie Live',
      moodTr: 'KEŞİF',
      moodEn: 'INDIE',
      descriptionTr: 'Güney Kore’den taze bağımsız ve güncel canlı yayın.',
      descriptionEn: 'Fresh Korean indie selections and live studio vibes.',
      lat: 37.5665,
      lng: 126.9780,
      station: byUuid('fallback-kr-seoul', 'Seoul Indie Live'),
    ),
    CuratedPick(
      titleTr: 'Sidney Gündoğumu Haberleri',
      titleEn: 'Sydney Daylight News',
      moodTr: 'GÜNCEL',
      moodEn: 'NEWS',
      descriptionTr: 'Pasifik saat diliminden canlı İngilizce haber akışı.',
      descriptionEn: 'Live English news and commentary from the Pacific.',
      lat: -33.8688,
      lng: 151.2093,
      station: byUuid('fallback-au-nova', 'Sky News Radio AU'),
    ),
    CuratedPick(
      titleTr: 'Paris Kültür & Caz',
      titleEn: 'Paris Culture & Jazz',
      moodTr: 'KEYİF',
      moodEn: 'CHILL',
      descriptionTr: 'Eklektik seçkiler, caz ve Fransız kültür esintisi.',
      descriptionEn: 'Eclectic selections, jazz, and Parisian cultural flair.',
      lat: 48.8566,
      lng: 2.3522,
      station: byUuid('fallback-fr-fip', 'FIP — Radio France'),
    ),
    CuratedPick(
      titleTr: 'Londra Dünya Haberleri',
      titleEn: 'London World Service',
      moodTr: 'GÜNCEL',
      moodEn: 'WORLD',
      descriptionTr: 'Anlaşılır İngilizce haber, analiz ve canlı yayın.',
      descriptionEn: 'Clear English news, global stories, and live reports.',
      lat: 51.5072,
      lng: -0.1276,
      station: byUuid('fallback-gb-bbcws', 'BBC World Service'),
    ),
    CuratedPick(
      titleTr: 'Berlin Konuşma & Kültür',
      titleEn: 'Berlin Talk & Culture',
      moodTr: 'DİL PRATİĞİ',
      moodEn: 'LANGUAGE',
      descriptionTr: 'Net telaffuzlu Almanca tartışma ve kültür programları.',
      descriptionEn: 'Crisp spoken German debates and cultural radio.',
      lat: 50.9375,
      lng: 6.9603,
      station: byUuid('fallback-de-dlf', 'Deutschlandfunk'),
    ),
    CuratedPick(
      titleTr: 'Roma Haber & Sohbet',
      titleEn: 'Rome News & Talk',
      moodTr: 'KÜLTÜR',
      moodEn: 'CULTURE',
      descriptionTr: 'İtalya’dan gündem, spor ve İtalyanca sohbet akışı.',
      descriptionEn: 'Italian daily news, culture, and live talk radio.',
      lat: 41.9028,
      lng: 12.4964,
      station: byUuid('fallback-it-rai1', 'Rai Radio 1'),
    ),
    CuratedPick(
      titleTr: 'Atina Soul & Caz',
      titleEn: 'Athens Soul & Jazz',
      moodTr: 'ATMOSFER',
      moodEn: 'GROOVE',
      descriptionTr: 'Ege akşamlarına yakışan soul, caz ve alternatif tınılar.',
      descriptionEn: 'Warm soul, jazz, and alternative cuts from Athens.',
      lat: 37.9838,
      lng: 23.7275,
      station: byUuid('fallback-gr-pepper', 'Pepper 96.6 Athens'),
    ),
    CuratedPick(
      titleTr: 'İstanbul Türkçe Pop',
      titleEn: 'Istanbul Turkish Pop',
      moodTr: 'YEREL',
      moodEn: 'LOCAL',
      descriptionTr: 'Türkiye’den kesintisiz güncel Türkçe müzik yayını.',
      descriptionEn: 'Nonstop contemporary Turkish pop hits from Istanbul.',
      lat: 41.0082,
      lng: 28.9784,
      station: byUuid('fallback-tr-powerturk', 'PowerTürk FM'),
    ),
    CuratedPick(
      titleTr: 'Stockholm Canlı Ritim',
      titleEn: 'Stockholm Live Pulse',
      moodTr: 'ENERJİ',
      moodEn: 'ENERGY',
      descriptionTr: 'Kuzey Avrupa’dan güncel pop ve canlı sunumlar.',
      descriptionEn: 'Nordic pop selections and upbeat live broadcasts.',
      lat: 59.3293,
      lng: 18.0686,
      station: byUuid('fallback-se-srp3', 'Sveriges Radio P3'),
    ),
    CuratedPick(
      titleTr: 'Viyana Alternatif',
      titleEn: 'Vienna Alternative',
      moodTr: 'KEŞİF',
      moodEn: 'ALT',
      descriptionTr: 'Bağımsız müzik, elektronik ve iki dilli yayın.',
      descriptionEn: 'Indie rock, electronics, and bilingual Austrian radio.',
      lat: 48.2082,
      lng: 16.3738,
      station: byUuid('fallback-at-fm4', 'ORF FM4'),
    ),
    CuratedPick(
      titleTr: 'São Paulo Ritimleri',
      titleEn: 'São Paulo Grooves',
      moodTr: 'ENERJİ',
      moodEn: 'RHYTHM',
      descriptionTr: 'Brezilya’dan canlı MPB, samba ve sıcak Latin melodileri.',
      descriptionEn: 'Warm Brazilian MPB, samba, and lively rhythms.',
      lat: -23.5505,
      lng: -46.6333,
      station: byUuid('fallback-br-zeno', 'Rádio Brasil Live'),
    ),
    CuratedPick(
      titleTr: 'Buenos Aires Canlı',
      titleEn: 'Buenos Aires On Air',
      moodTr: 'GÜNCEL',
      moodEn: 'LIVE',
      descriptionTr: 'Arjantin’den İspanyolca pop, rock ve canlı sohbet.',
      descriptionEn: 'Argentine pop, rock, and Spanish live radio.',
      lat: -34.6037,
      lng: -58.3816,
      station: byUuid('fallback-ar-fm999', 'FM 99.9 La 100'),
    ),
    CuratedPick(
      titleTr: 'Meksiko Şehir Sesi',
      titleEn: 'Mexico City Live',
      moodTr: 'DİL PRATİĞİ',
      moodEn: 'SPANISH',
      descriptionTr: 'Latin Amerika İspanyolcası için akıcı müzik ve haber.',
      descriptionEn: 'Lively Spanish hits and news from Mexico City.',
      lat: 19.4326,
      lng: -99.1332,
      station: byUuid('fallback-mx-acir', 'ACIR México Live'),
    ),
    CuratedPick(
      titleTr: 'San Francisco Odaklan',
      titleEn: 'San Francisco Focus',
      moodTr: 'ODAK',
      moodEn: 'FOCUS',
      descriptionTr: 'Çalışırken veya dinlenirken sakin ambient tınılar.',
      descriptionEn: 'Calm ambient textures for deep focus or winding down.',
      lat: 37.7749,
      lng: -122.4194,
      station: byUuid('fallback-us-somafm', 'SomaFM Groove Salad'),
    ),
  ];

  final filtered = filter == null
      ? all
      : all.where((p) => p.solarBand(now) == filter).toList();

  // Altın saat ve sabah yayınlarını önceleyerek yaşayan dünya hissi ver.
  int bandWeight(SolarBand band) => switch (band) {
    SolarBand.golden => 0,
    SolarBand.morning => 1,
    SolarBand.daytime => 2,
    SolarBand.night => 3,
  };

  final sorted = [...filtered];
  sorted.sort((a, b) {
    final wa = bandWeight(a.solarBand(now));
    final wb = bandWeight(b.solarBand(now));
    if (wa != wb) return wa.compareTo(wb);
    return approxLocalHour(a.lng, now).compareTo(approxLocalHour(b.lng, now));
  });
  return sorted;
}

List<CuratedPick> buildCuratedPicks() => buildSunFollowingPicks();
