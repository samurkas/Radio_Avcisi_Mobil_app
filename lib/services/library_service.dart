import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/countries.dart';
import '../models/station_item.dart';
import 'league_service.dart';

/// Yerel favori istasyonlar, dinleme geçmişi ve Dünya Ses Pasaportu damgaları.
///
/// Anahtarlar [StorageService.resetStats] kapsamı dışındadır; pratik rekorları
/// sıfırlansa bile kullanıcının kütüphanesi korunur.
class LibraryService extends ChangeNotifier {
  static const _kFavoritesKey = 'zonara_favorites_v1';
  static const _kHistoryKey = 'zonara_history_v1';
  static const _kPassportKey = 'zonara_passport_v1';
  static const int maxHistory = 40;

  final List<StationItem> _favorites = [];
  final List<StationItem> _history = [];
  final Map<String, PassportStamp> _stamps = {};
  bool _loaded = false;

  List<StationItem> get favorites => List.unmodifiable(_favorites);
  List<StationItem> get history => List.unmodifiable(_history);
  Map<String, PassportStamp> get stamps => Map.unmodifiable(_stamps);
  int get discoveredCount => _stamps.length;
  bool get loaded => _loaded;

  bool isFavorite(String streamUrl) {
    final target = streamUrl.trim();
    return _favorites.any((s) => s.streamUrl == target);
  }

  bool isCountryDiscovered(String code) =>
      _stamps.containsKey(code.trim().toUpperCase());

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

  Future<void> recordListening(StationItem item) async {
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
    _stampInternal(
      item.countryCode,
      source: 'listen',
      stationName: item.name,
    );
    notifyListeners();
    await _saveHistory();
    await _savePassport();
  }

  Future<void> recordChallengeDiscovery(
    String countryCode, {
    String stationName = '',
  }) async {
    final added = _stampInternal(
      countryCode,
      source: 'challenge',
      stationName: stationName,
    );
    if (!added) return;
    notifyListeners();
    await _savePassport();
  }

  bool _stampInternal(
    String rawCode, {
    required String source,
    required String stationName,
  }) {
    final code = rawCode.trim().toUpperCase();
    if (code.isEmpty || findCountryByCode(code) == null) return false;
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
        source: existing.source,
        stationName: stationName.isNotEmpty ? stationName : existing.stationName,
        discoverCount: existing.discoverCount + 1,
      );
    }
    return true;
  }

  Future<void> clearAllLocal() async {
    _favorites.clear();
    _history.clear();
    _stamps.clear();
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_kFavoritesKey);
    await prefs.remove(_kHistoryKey);
    await prefs.remove(_kPassportKey);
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
}
