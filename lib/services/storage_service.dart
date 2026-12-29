import 'package:shared_preferences/shared_preferences.dart';

import '../models/game_models.dart';
import 'distractor_service.dart';

class StorageService {
  static const _kDailyStreak = 'daily_streak';
  static const _kBestDailyStreak = 'best_daily_streak';
  static const _kLastDailyDate = 'last_daily_date';
  static const _kLastDailyScore = 'last_daily_score';
  static const _kLastDailyOutcomes = 'last_daily_outcomes';
  static const _kBestClassic = 'best_classic_score';
  static const _kBestMap = 'best_map_score';
  static const _kBestEndless = 'best_endless_streak';
  static const _kTotalGames = 'total_games_played';
  static const _kTotalRounds = 'total_rounds_played';
  static const _kTotalCorrect = 'total_correct_guesses';
  static const _kVolume = 'audio_volume';
  static const _kHaptics = 'haptics_enabled';

  Future<PlayerStats> loadStats({DateTime? now}) async {
    final prefs = await SharedPreferences.getInstance();
    final today = now ?? DateTime.now();
    final todayKey = DistractorService.formatDateKey(today);
    final lastDate = prefs.getString(_kLastDailyDate);

    DailyCompletionRecord? todayRecord;
    if (lastDate == todayKey) {
      final rawOutcomes = prefs.getStringList(_kLastDailyOutcomes) ?? const [];
      todayRecord = DailyCompletionRecord(
        dateKey: todayKey,
        challengeNumber: DistractorService.dailyChallengeNumber(today),
        totalPoints: prefs.getInt(_kLastDailyScore) ?? 0,
        roundOutcomes: rawOutcomes.map((e) => e == '1').toList(),
      );
    }

    return PlayerStats(
      dailyStreak: prefs.getInt(_kDailyStreak) ?? 0,
      bestDailyStreak: prefs.getInt(_kBestDailyStreak) ?? 0,
      bestClassicScore: prefs.getInt(_kBestClassic) ?? 0,
      bestMapScore: prefs.getInt(_kBestMap) ?? 0,
      bestEndlessStreak: prefs.getInt(_kBestEndless) ?? 0,
      totalGamesPlayed: prefs.getInt(_kTotalGames) ?? 0,
      totalRoundsPlayed: prefs.getInt(_kTotalRounds) ?? 0,
      totalCorrectGuesses: prefs.getInt(_kTotalCorrect) ?? 0,
      volume: prefs.getDouble(_kVolume) ?? 0.85,
      hapticsEnabled: prefs.getBool(_kHaptics) ?? true,
      todayDaily: todayRecord,
    );
  }

  Future<PlayerStats> recordGameFinished({
    required GameMode mode,
    required List<RoundResult> results,
    required int totalPoints,
    DateTime? now,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final today = now ?? DateTime.now();
    final todayKey = DistractorService.formatDateKey(today);
    final yesterdayKey = DistractorService.formatDateKey(
      DateTime(today.year, today.month, today.day - 1),
    );

    if (mode == GameMode.daily && prefs.getString(_kLastDailyDate) == todayKey) {
      return loadStats(now: today);
    }
    final correctCount = results.where((r) => r.isCorrect).length;
    await prefs.setInt(_kTotalGames, (prefs.getInt(_kTotalGames) ?? 0) + 1);
    await prefs.setInt(
      _kTotalRounds,
      (prefs.getInt(_kTotalRounds) ?? 0) + results.length,
    );
    await prefs.setInt(
      _kTotalCorrect,
      (prefs.getInt(_kTotalCorrect) ?? 0) + correctCount,
    );

    switch (mode) {
      case GameMode.daily:
        final lastDate = prefs.getString(_kLastDailyDate);
        int streak = prefs.getInt(_kDailyStreak) ?? 0;
        if (lastDate != todayKey) {
          streak = (lastDate == yesterdayKey) ? streak + 1 : 1;
          await prefs.setInt(_kDailyStreak, streak);
          final bestStreak = prefs.getInt(_kBestDailyStreak) ?? 0;
          if (streak > bestStreak) {
            await prefs.setInt(_kBestDailyStreak, streak);
          }
          await prefs.setString(_kLastDailyDate, todayKey);
          await prefs.setInt(_kLastDailyScore, totalPoints);
          await prefs.setStringList(
            _kLastDailyOutcomes,
            results.map((r) => r.isCorrect ? '1' : '0').toList(),
          );
        }
        break;
      case GameMode.classic:
        final prev = prefs.getInt(_kBestClassic) ?? 0;
        if (totalPoints > prev) {
          await prefs.setInt(_kBestClassic, totalPoints);
        }
        break;
      case GameMode.map:
        final prev = prefs.getInt(_kBestMap) ?? 0;
        if (totalPoints > prev) {
          await prefs.setInt(_kBestMap, totalPoints);
        }
        break;
      case GameMode.endless:
        final prev = prefs.getInt(_kBestEndless) ?? 0;
        if (correctCount > prev) {
          await prefs.setInt(_kBestEndless, correctCount);
        }
        break;
    }

    return loadStats(now: today);
  }

  Future<void> saveVolume(double volume) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble(_kVolume, volume.clamp(0.0, 1.0));
  }

  Future<void> saveHaptics(bool enabled) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kHaptics, enabled);
  }

  Future<PlayerStats> resetStats() async {
    final prefs = await SharedPreferences.getInstance();
    for (final key in const [
      _kDailyStreak,
      _kBestDailyStreak,
      _kLastDailyDate,
      _kLastDailyScore,
      _kLastDailyOutcomes,
      _kBestClassic,
      _kBestMap,
      _kBestEndless,
      _kTotalGames,
      _kTotalRounds,
      _kTotalCorrect,
    ]) {
      await prefs.remove(key);
    }
    return loadStats();
  }
}
