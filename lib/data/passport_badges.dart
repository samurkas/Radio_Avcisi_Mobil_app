import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../models/game_models.dart';
import '../services/library_service.dart';
import 'countries.dart';

class ExplorerRank {
  final String title;
  final int minCountries;
  final int? nextThreshold;

  const ExplorerRank({
    required this.title,
    required this.minCountries,
    this.nextThreshold,
  });

  int? remainingToNext(int discoveredCount) {
    final next = nextThreshold;
    if (next == null) return null;
    return math.max(0, next - discoveredCount);
  }
}

ExplorerRank resolveExplorerRank(int discoveredCount) {
  if (discoveredCount >= 50) {
    return const ExplorerRank(title: 'Dünya Elçisi', minCountries: 50);
  }
  if (discoveredCount >= 35) {
    return const ExplorerRank(
      title: 'Zonara Ustası',
      minCountries: 35,
      nextThreshold: 50,
    );
  }
  if (discoveredCount >= 20) {
    return const ExplorerRank(
      title: 'Küresel Dinleyici',
      minCountries: 20,
      nextThreshold: 35,
    );
  }
  if (discoveredCount >= 10) {
    return const ExplorerRank(
      title: 'Kıta Kaşifi',
      minCountries: 10,
      nextThreshold: 20,
    );
  }
  if (discoveredCount >= 3) {
    return const ExplorerRank(
      title: 'Kısa Dalga Gezgini',
      minCountries: 3,
      nextThreshold: 10,
    );
  }
  return const ExplorerRank(
    title: 'Frekans Çırağı',
    minCountries: 0,
    nextThreshold: 3,
  );
}

class PassportBadge {
  final String id;
  final String title;
  final String description;
  final IconData icon;
  final bool unlocked;
  final String progressLabel;

  const PassportBadge({
    required this.id,
    required this.title,
    required this.description,
    required this.icon,
    required this.unlocked,
    required this.progressLabel,
  });
}

List<PassportBadge> evaluatePassportBadges(LibraryService library) {
  final discoveredCodes = library.stamps.keys.toSet();
  final discoveredCount = discoveredCodes.length;
  final favCount = library.favorites.length;

  int countByContinents(Set<Continent> targets) => kCuratedCountries
      .where(
        (c) => targets.contains(c.continent) && discoveredCodes.contains(c.code),
      )
      .length;

  final continentsFound = kCuratedCountries
      .where((c) => discoveredCodes.contains(c.code))
      .map((c) => c.continent)
      .toSet()
      .length;

  final europeCount = countByContinents({Continent.europe});
  final asiaPacificCount = countByContinents({
    Continent.asia,
    Continent.oceania,
  });
  final americasCount = countByContinents({
    Continent.northAmerica,
    Continent.southAmerica,
  });

  final firstUnlocked = discoveredCount >= 1 || library.history.isNotEmpty;

  return [
    PassportBadge(
      id: 'first_wave',
      title: 'İlk Frekans',
      description: 'İlk canlı istasyonunu dinle veya keşfet.',
      icon: Icons.sensors_rounded,
      unlocked: firstUnlocked,
      progressLabel: firstUnlocked ? 'Tamam' : '0/1',
    ),
    PassportBadge(
      id: 'collector',
      title: 'Koleksiyoncu',
      description: '3 farklı istasyonu favorilerine ekle.',
      icon: Icons.favorite_rounded,
      unlocked: favCount >= 3,
      progressLabel: '${math.min(favCount, 3)}/3',
    ),
    PassportBadge(
      id: 'europe_tour',
      title: 'Avrupa Turu',
      description: 'Avrupa’dan 5 farklı ülke keşfet.',
      icon: Icons.euro_rounded,
      unlocked: europeCount >= 5,
      progressLabel: '${math.min(europeCount, 5)}/5',
    ),
    PassportBadge(
      id: 'asia_pacific',
      title: 'Asya & Pasifik',
      description: 'Asya veya Okyanusya’dan 3 ülke keşfet.',
      icon: Icons.travel_explore_rounded,
      unlocked: asiaPacificCount >= 3,
      progressLabel: '${math.min(asiaPacificCount, 3)}/3',
    ),
    PassportBadge(
      id: 'americas',
      title: 'Atlantik Ötesi',
      description: 'Kuzey veya Güney Amerika’dan 3 ülke keşfet.',
      icon: Icons.flight_takeoff_rounded,
      unlocked: americasCount >= 3,
      progressLabel: '${math.min(americasCount, 3)}/3',
    ),
    PassportBadge(
      id: 'four_continents',
      title: 'Dünya Vatandaşı',
      description: '4 farklı kıtadan canlı yayın dinle.',
      icon: Icons.public_rounded,
      unlocked: continentsFound >= 4,
      progressLabel: '${math.min(continentsFound, 4)}/4',
    ),
    PassportBadge(
      id: 'sharp_ear',
      title: 'Keskin Kulak',
      description: 'Toplam 10 farklı ülke damgası topla.',
      icon: Icons.hearing_rounded,
      unlocked: discoveredCount >= 10,
      progressLabel: '${math.min(discoveredCount, 10)}/10',
    ),
    PassportBadge(
      id: 'six_continents',
      title: 'Altı Kıta',
      description: 'Altı kıtanın tamamından ses keşfet.',
      icon: Icons.workspace_premium_rounded,
      unlocked: continentsFound >= 6,
      progressLabel: '${math.min(continentsFound, 6)}/6',
    ),
  ];
}
