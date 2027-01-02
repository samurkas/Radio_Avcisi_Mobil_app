import 'dart:math' as math;

import 'package:latlong2/latlong.dart';

/// Verilen UTC zamanında gece/gündüz sınır çizgisini (-180..+180) döndürür.
List<LatLng> computeTerminatorCurve(DateTime utcNow) {
  final startOfYear = DateTime.utc(utcNow.year, 1, 1);
  final dayOfYear = utcNow.difference(startOfYear).inDays + 1;
  final hoursUtc =
      utcNow.hour + utcNow.minute / 60.0 + utcNow.second / 3600.0;

  final declDeg =
      -23.44 * math.cos(2 * math.pi * (dayOfYear + 10) / 365.0);
  final declRad = declDeg * math.pi / 180.0;
  final tanDecl = math.tan(declRad);

  double subsolarLng = (12.0 - hoursUtc) * 15.0;
  while (subsolarLng > 180.0) {
    subsolarLng -= 360.0;
  }
  while (subsolarLng < -180.0) {
    subsolarLng += 360.0;
  }

  final points = <LatLng>[];
  for (double lng = -180.0; lng <= 180.0; lng += 4.0) {
    final hourAngleRad = (lng - subsolarLng) * math.pi / 180.0;
    double latDeg;
    if (tanDecl.abs() < 1e-4) {
      latDeg = 0.0;
    } else {
      latDeg = math.atan(-math.cos(hourAngleRad) / tanDecl) * 180.0 / math.pi;
    }
    points.add(LatLng(latDeg.clamp(-85.0, 85.0), lng));
  }
  return points;
}

/// Verilen UTC zamanında Dünya üzerindeki gece yarımküresini yaklaşık poligon
/// olarak hesaplar (harici API gerekmez).
List<LatLng> computeNightPolygon(DateTime utcNow) {
  final startOfYear = DateTime.utc(utcNow.year, 1, 1);
  final dayOfYear = utcNow.difference(startOfYear).inDays + 1;
  final declDeg =
      -23.44 * math.cos(2 * math.pi * (dayOfYear + 10) / 365.0);

  final nightPoints = computeTerminatorCurve(utcNow);
  final closeLat = declDeg >= 0 ? -85.0 : 85.0;
  nightPoints.add(LatLng(closeLat, 180.0));
  nightPoints.add(LatLng(closeLat, -180.0));
  return nightPoints;
}

/// Boylamdan yaklaşık yerel saati (0..23) hesaplar.
int approxLocalHour(double lng, DateTime utcNow) {
  final offsetMinutes = (lng / 15.0 * 60.0).round();
  return utcNow.add(Duration(minutes: offsetMinutes)).hour;
}

enum SolarBand { morning, daytime, golden, night }

/// Boylama göre yerel gün dilimini belirler.
SolarBand classifySolarBand(double lng, DateTime utcNow) {
  final hour = approxLocalHour(lng, utcNow);
  if (hour >= 5 && hour < 11) return SolarBand.morning;
  if (hour >= 11 && hour < 17) return SolarBand.daytime;
  if (hour >= 17 && hour < 21) return SolarBand.golden;
  return SolarBand.night;
}

/// Boylamdan yaklaşık yerel saati (HH:mm) hesaplar.
String formatApproxLocalTime(double lng, DateTime utcNow) {
  final offsetMinutes = (lng / 15.0 * 60.0).round();
  final approx = utcNow.add(Duration(minutes: offsetMinutes));
  final hh = approx.hour.toString().padLeft(2, '0');
  final mm = approx.minute.toString().padLeft(2, '0');
  return '$hh:$mm';
}
