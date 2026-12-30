import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/countries.dart';
import '../models/station_item.dart';
import 'league_service.dart';

/// Yerel favori istasyonlar, dinleme geçmişi, Dünya Ses Pasaportu damgaları ve
/// yakalanan canlı ICY şarkı defteri.
///
/// Anahtarlar [StorageService.resetStats] kapsamı dışındadır; pratik rekorları
/// sıfırlansa bile kullanıcının kütüphanesi korunur.
class LibraryService extends ChangeNotifier {
  static const _kFavoritesKey = 'zonara_favorites_v1';
  static const _kHistoryKey = 'zonara_history_v1';
  static const _kPassportKey = 'zonara_passport_v1';
  static const _kTracksKey = 'zonara_tracks_v1';
  static const int maxHistory = 40;
  static const int maxTracks = 200;

  final List<StationItem> _favorites = [];
  final List<StationItem> _history = [];
  final Map<String, PassportStamp> _stamps = {};
  final List<SavedTrack> _savedTracks = [];
  bool _loaded = false;

  List<StationItem> get favorites => List.unmodifiable(_favorites);
  List<StationItem> get history => List.unmodifiable(_history);
  Map<String, PassportStamp> get stamps => Map.unmodifiable(_stamps);
  List<SavedTrack> get savedTracks => List.unmodifiable(_savedTracks);
  int get discoveredCount => _stamps.length;
  bool get loaded => _loaded;

  bool isFavorite(String streamUrl) {
    final target = streamUrl.trim();
    return _favorites.any((s) => s.streamUrl == target);
  }

  bool isCountryDiscovered(String code) =>
      _stamps.containsKey(code.trim().toUpperCase());

  bool isTrackSaved(String title, [String stationName = '']) {
    final cleanTitle = title.trim();
    if (cleanTitle.isEmpty) return false;
    final id = SavedTrack.deriveTrackId(cleanTitle, stationName);
    return _savedTracks.any((t) => t.trackId == id);
  }

  Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _favorites
        ..clear()
        ..addAll(_decodeList(prefs.getString(_kFavoritesKey)));
      _history
        ..clear()
        ..addAll(_decodeList(prefs.getString(_kHistoryKey)));
      _stamps.clear();
      final rawPassport = prefs.getString(_kPassportKey);
      if (rawPassport != null && rawPassport.isNotEmpty) {
        final decoded = jsonDecode(rawPassport);
        if (decoded is Map) {
          for (final entry in decoded.entries) {
            if (entry.value is Map) {
              final stamp = PassportStamp.fromJson(
                Map<String, dynamic>.from(entry.value as Map),
              );
              if (stamp.countryCode.isNotEmpty) {
                _stamps[stamp.countryCode] = stamp;
              }
            }
          }
        }
      }
      _savedTracks
        ..clear()
        ..addAll(_decodeTracks(prefs.getString(_kTracksKey)));
    } catch (_) {
      // Bozuk yerel kayıt uygulamanın açılışını engellememeli.
    } finally {
      _loaded = true;
      notifyListeners();
    }
  }

  Future<bool> toggleFavorite(
    StationItem item, {
    LeagueService? league,
    bool signedIn = false,
  }) async {
    final existingIdx = _favorites.indexWhere(
      (s) => s.streamUrl == item.streamUrl,
    );
    final bool nowFavorite;
    String uuidForRemoval = item.stationUuid;
    if (existingIdx >= 0) {
      uuidForRemoval = _favorites[existingIdx].stationUuid;
      _favorites.removeAt(existingIdx);
      nowFavorite = false;
    } else {
      _favorites.insert(
        0,
        StationItem(
          stationUuid: item.stationUuid,
          name: item.name,
          streamUrl: item.streamUrl,
          countryCode: item.countryCode,
          countryName: item.countryName,
          state: item.state,
          language: item.language,
          tags: item.tags,
          isSpoken: item.isSpoken,
          timestampMs: DateTime.now().millisecondsSinceEpoch,
        ),
      );
      nowFavorite = true;
    }
    notifyListeners();
    await _saveFavorites();

    if (signedIn && league != null) {
      if (nowFavorite) {
        unawaited(
          league.addFavorite(item.toCloudPayload()).catchError((Object _) {}),
        );
      } else {
        unawaited(
          league.removeFavorite(uuidForRemoval).catchError((Object _) {}),
        );
      }
    }
    return nowFavorite;
  }

  Future<void> syncFavoritesWithCloud(LeagueService league) async {
    try {
      final cloudRows = await league.listFavorites();
      final cloudUrls = <String>{};
      final merged = <StationItem>[..._favorites];
      final localUrls = _favorites.map((e) => e.streamUrl).toSet();

      for (final row in cloudRows) {
        final item = StationItem.fromJson(row);
        if (item.streamUrl.isEmpty) continue;
        cloudUrls.add(item.streamUrl);
        if (!localUrls.contains(item.streamUrl)) {
          merged.add(item);
          localUrls.add(item.streamUrl);
        }
      }

      for (final local in _favorites) {
        if (!cloudUrls.contains(local.streamUrl)) {
          unawaited(
            league.addFavorite(local.toCloudPayload()).catchError((Object _) {}),
          );
        }
      }

      merged.sort((a, b) => b.timestampMs.compareTo(a.timestampMs));
      _favorites
        ..clear()
        ..addAll(merged);
      notifyListeners();
      await _saveFavorites();
    } catch (_) {
      // Ağ hatasında yerel favorilerle devam et.
    }
  }

  Future<bool> toggleSavedTrack(
    SavedTrack track, {
    LeagueService? league,
    bool signedIn = false,
  }) async {
    if (track.title.trim().isEmpty) return false;
    final existingIdx = _savedTracks.indexWhere(
      (t) => t.trackId == track.trackId,
    );
    final bool nowSaved;
    if (existingIdx >= 0) {
      _savedTracks.removeAt(existingIdx);
      nowSaved = false;
    } else {
      _savedTracks.insert(0, track);
      if (_savedTracks.length > maxTracks) {
        _savedTracks.removeRange(maxTracks, _savedTracks.length);
      }
      nowSaved = true;
    }
    notifyListeners();
    await _saveTracks();

    if (signedIn && league != null) {
      if (nowSaved) {
        unawaited(
          league.addSavedTrack(track.toCloudPayload()).catchError((Object _) {}),
        );
      } else {
        unawaited(
          league.removeSavedTrack(track.trackId).catchError((Object _) {}),
        );
      }
    }
    return nowSaved;
  }

  Future<void> removeSavedTrack(
    String trackId, {
    LeagueService? league,
    bool signedIn = false,
  }) async {
    final before = _savedTracks.length;
    _savedTracks.removeWhere((t) => t.trackId == trackId);
    if (_savedTracks.length == before) return;
    notifyListeners();
    await _saveTracks();
    if (signedIn && league != null) {
      unawaited(league.removeSavedTrack(trackId).catchError((Object _) {}));
    }
  }

  Future<void> syncTracksWithCloud(LeagueService league) async {
    try {
      final cloudRows = await league.listSavedTracks();
      final cloudIds = <String>{};
      final merged = <SavedTrack>[..._savedTracks];
      final localIds = _savedTracks.map((t) => t.trackId).toSet();

      for (final row in cloudRows) {
        final track = SavedTrack.fromJson(row);
        if (track.title.isEmpty) continue;
        cloudIds.add(track.trackId);
        if (!localIds.contains(track.trackId)) {
          merged.add(track);
          localIds.add(track.trackId);
        }
      }

      final toPush = _savedTracks
          .where((local) => !cloudIds.contains(local.trackId))
          .toList();

      merged.sort((a, b) => b.capturedAt.compareTo(a.capturedAt));
      if (merged.length > maxTracks) {
        merged.removeRange(maxTracks, merged.length);
      }
      _savedTracks
        ..clear()
        ..addAll(merged);
      notifyListeners();
      await _saveTracks();

      if (toPush.isNotEmpty) {
        await Future.wait([
          for (final local in toPush)
            league
                .addSavedTrack(local.toCloudPayload())
                .catchError((Object _) {}),
        ]);
      }
    } catch (_) {
      // Ağ hatasında yerel şarkı defteriyle devam et.
    }
  }

  Future<void> syncPassportWithCloud(LeagueService league) async {
    try {
      final cloudRows = await league.listPassportStamps();
      final cloudByCode = <String, PassportStamp>{};
      for (final row in cloudRows) {
        final stamp = PassportStamp.fromJson(row);
        if (stamp.countryCode.isNotEmpty) {
          cloudByCode[stamp.countryCode] = stamp;
        }
      }

      final toPush = <Map<String, dynamic>>[];

      for (final entry in cloudByCode.entries) {
        final code = entry.key;
        final cloud = entry.value;
        final local = _stamps[code];
        if (local == null) {
          _stamps[code] = cloud;
        } else {
          final mergedFirst =
              (local.firstDiscoveredMs > 0 && cloud.firstDiscoveredMs > 0)
                  ? (local.firstDiscoveredMs < cloud.firstDiscoveredMs
                      ? local.firstDiscoveredMs
                      : cloud.firstDiscoveredMs)
                  : (local.firstDiscoveredMs > 0
                      ? local.firstDiscoveredMs
                      : cloud.firstDiscoveredMs);
          final mergedCount = local.discoverCount >= cloud.discoverCount
              ? local.discoverCount
              : cloud.discoverCount;
          final mergedSource =
              (local.source == 'challenge' || cloud.source == 'challenge')
                  ? 'challenge'
                  : local.source;
          final mergedStation = local.stationName.isNotEmpty
              ? local.stationName
              : cloud.stationName;
          final merged = PassportStamp(
            countryCode: code,
            firstDiscoveredMs: mergedFirst,
            source: mergedSource,
            stationName: mergedStation,
            discoverCount: mergedCount,
          );
          _stamps[code] = merged;

          final localBetter =
              local.discoverCount > cloud.discoverCount ||
              (local.firstDiscoveredMs > 0 &&
                  cloud.firstDiscoveredMs > 0 &&
                  local.firstDiscoveredMs < cloud.firstDiscoveredMs) ||
              (local.source == 'challenge' && cloud.source != 'challenge') ||
              (local.stationName.isNotEmpty && cloud.stationName.isEmpty);
          if (localBetter) {
            toPush.add(merged.toCloudPayload());
          }
        }
      }

      for (final entry in _stamps.entries) {
        if (!cloudByCode.containsKey(entry.key)) {
          toPush.add(entry.value.toCloudPayload());
        }
      }

      notifyListeners();
      await _savePassport();

      if (toPush.isNotEmpty) {
        // Worker tek istekte en fazla 100 damga kabul eder.
        for (var i = 0; i < toPush.length; i += 100) {
          final chunk = toPush.sublist(
            i,
            i + 100 > toPush.length ? toPush.length : i + 100,
          );
          await league
              .upsertPassportStamps(chunk)
              .catchError((Object _) {});
        }
      }
    } catch (_) {
      // Ağ hatasında yerel pasaportla devam et.
    }
  }

  Future<void> recordListening(
    StationItem item, {
    LeagueService? league,
    bool signedIn = false,
  }) async {
    if (item.streamUrl.trim().isEmpty) return;
    _history.removeWhere((s) => s.streamUrl == item.streamUrl);
    _history.insert(
      0,
      StationItem(
        stationUuid: item.stationUuid,
        name: item.name,
        streamUrl: item.streamUrl,
        countryCode: item.countryCode,
        countryName: item.countryName,
        state: item.state,
        language: item.language,
        tags: item.tags,
        isSpoken: item.isSpoken,
        timestampMs: DateTime.now().millisecondsSinceEpoch,
      ),
    );
    if (_history.length > maxHistory) {
      _history.removeRange(maxHistory, _history.length);
    }
    final stampedCode = _stampInternal(
      item.countryCode,
      source: 'listen',
      stationName: item.name,
    );
    notifyListeners();
    await _saveHistory();
    await _savePassport();
    if (stampedCode != null && signedIn && league != null) {
      final stamp = _stamps[stampedCode];
      if (stamp != null) {
        unawaited(
          league
              .upsertPassportStamps([stamp.toCloudPayload()])
              .catchError((Object _) {}),
        );
      }
    }
  }

  Future<void> recordChallengeDiscovery(
    String countryCode, {
    String stationName = '',
    LeagueService? league,
    bool signedIn = false,
  }) async {
    final stampedCode = _stampInternal(
      countryCode,
      source: 'challenge',
      stationName: stationName,
    );
    if (stampedCode == null) return;
    notifyListeners();
    await _savePassport();
    if (signedIn && league != null) {
      final stamp = _stamps[stampedCode];
      if (stamp != null) {
        unawaited(
          league
              .upsertPassportStamps([stamp.toCloudPayload()])
              .catchError((Object _) {}),
        );
      }
    }
  }

  String? _stampInternal(
    String rawCode, {
    required String source,
    required String stationName,
  }) {
    final code = rawCode.trim().toUpperCase();
    if (code.isEmpty || findCountryByCode(code) == null) return null;
    final existing = _stamps[code];
    if (existing == null) {
      _stamps[code] = PassportStamp(
        countryCode: code,
        firstDiscoveredMs: DateTime.now().millisecondsSinceEpoch,
        source: source,
        stationName: stationName,
        discoverCount: 1,
      );
    } else {
      _stamps[code] = PassportStamp(
        countryCode: code,
        firstDiscoveredMs: existing.firstDiscoveredMs,
        source:
            (existing.source == 'challenge' || source == 'challenge')
                ? 'challenge'
                : existing.source,
        stationName: stationName.isNotEmpty ? stationName : existing.stationName,
        discoverCount: existing.discoverCount + 1,
      );
    }
    return code;
  }

  Future<void> clearAllLocal() async {
    _favorites.clear();
    _history.clear();
    _stamps.clear();
    _savedTracks.clear();
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_kFavoritesKey);
    await prefs.remove(_kHistoryKey);
    await prefs.remove(_kPassportKey);
    await prefs.remove(_kTracksKey);
  }

  List<StationItem> _decodeList(String? raw) {
    if (raw == null || raw.isEmpty) return const [];
    final decoded = jsonDecode(raw);
    if (decoded is! List) return const [];
    return decoded
        .whereType<Map>()
        .map((m) => StationItem.fromJson(Map<String, dynamic>.from(m)))
        .where((s) => s.streamUrl.isNotEmpty)
        .toList();
  }

  List<SavedTrack> _decodeTracks(String? raw) {
    if (raw == null || raw.isEmpty) return const [];
    final decoded = jsonDecode(raw);
    if (decoded is! List) return const [];
    return decoded
        .whereType<Map>()
        .map((m) => SavedTrack.fromJson(Map<String, dynamic>.from(m)))
        .where((t) => t.title.isNotEmpty)
        .toList();
  }

  Future<void> _saveFavorites() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _kFavoritesKey,
      jsonEncode(_favorites.map((s) => s.toJson()).toList()),
    );
  }

  Future<void> _saveHistory() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _kHistoryKey,
      jsonEncode(_history.map((s) => s.toJson()).toList()),
    );
  }

  Future<void> _savePassport() async {
    final prefs = await SharedPreferences.getInstance();
    final map = {for (final e in _stamps.entries) e.key: e.value.toJson()};
    await prefs.setString(_kPassportKey, jsonEncode(map));
  }

  Future<void> _saveTracks() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _kTracksKey,
      jsonEncode(_savedTracks.map((t) => t.toJson()).toList()),
    );
  }
}
