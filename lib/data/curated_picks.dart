import '../data/fallback_stations.dart';
import '../models/station_item.dart';

class CuratedPick {
  final String title;
  final String moodLabel;
  final String description;
  final StationItem station;

  const CuratedPick({
    required this.title,
    required this.moodLabel,
    required this.description,
    required this.station,
  });
}

List<CuratedPick> buildCuratedPicks() {
  StationItem byUuid(String uuid, String fallbackName) {
    final found = kFallbackStations.where((s) => s.stationUuid == uuid).firstOrNull;
    if (found != null) return StationItem.fromVerified(found);
    return StationItem(
      stationUuid: uuid,
      name: fallbackName,
      streamUrl: kFallbackStations.first.streamUrl,
    );
  }

  return [
    CuratedPick(
      title: 'Paris Kültür & Caz',
      moodLabel: 'KEYİF',
      description: 'Eklektik seçkiler, caz ve Fransız kültür esintisi.',
      station: byUuid('fallback-fr-fip', 'FIP — Radio France'),
    ),
    CuratedPick(
      title: 'Londra Dünya Haberleri',
      moodLabel: 'GÜNCEL',
      description: 'Anlaşılır İngilizce haber, analiz ve canlı yayın.',
      station: byUuid('fallback-gb-bbcws', 'BBC World Service'),
    ),
    CuratedPick(
      title: 'Berlin Konuşma & Kültür',
      moodLabel: 'DİL PRATİĞİ',
      description: 'Net telaffuzlu Almanca tartışma ve kültür programları.',
      station: byUuid('fallback-de-dlf', 'Deutschlandfunk'),
    ),
    CuratedPick(
      title: 'San Francisco Odaklan',
      moodLabel: 'ODAK',
      description: 'Çalışırken veya dinlenirken sakin ambient tınılar.',
      station: byUuid('fallback-us-somafm', 'SomaFM Groove Salad'),
    ),
    CuratedPick(
      title: 'Stockholm Canlı Ritim',
      moodLabel: 'ENERJİ',
      description: 'Kuzey Avrupa’dan güncel pop ve canlı sunumlar.',
      station: byUuid('fallback-se-srp3', 'Sveriges Radio P3'),
    ),
    CuratedPick(
      title: 'Viyana Alternatif',
      moodLabel: 'KEŞİF',
      description: 'Bağımsız müzik, elektronik ve iki dilli yayın.',
      station: byUuid('fallback-at-fm4', 'ORF FM4'),
    ),
    CuratedPick(
      title: 'İstanbul Türkçe Pop',
      moodLabel: 'YEREL',
      description: 'Türkiye’den kesintisiz güncel Türkçe müzik yayını.',
      station: byUuid('fallback-tr-powerturk', 'PowerTürk FM'),
    ),
  ];
}
