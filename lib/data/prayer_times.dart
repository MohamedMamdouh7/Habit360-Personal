import 'dart:math' as math;
import 'egypt_cities.dart';

enum PrayerKey { fajr, dhuhr, asr, maghrib, isha }

extension PrayerKeyLabel on PrayerKey {
  String label(bool isAr) => switch (this) {
        PrayerKey.fajr => isAr ? 'الفجر' : 'Fajr',
        PrayerKey.dhuhr => isAr ? 'الظهر' : 'Dhuhr',
        PrayerKey.asr => isAr ? 'العصر' : 'Asr',
        PrayerKey.maghrib => isAr ? 'المغرب' : 'Maghrib',
        PrayerKey.isha => isAr ? 'العشاء' : 'Isha',
      };
}

class PrayerSchedule {
  const PrayerSchedule({
    required this.fajr,
    required this.dhuhr,
    required this.asr,
    required this.maghrib,
    required this.isha,
  });

  final (int, int) fajr;
  final (int, int) dhuhr;
  final (int, int) asr;
  final (int, int) maghrib;
  final (int, int) isha;

  (int, int) timeFor(PrayerKey key) => switch (key) {
        PrayerKey.fajr => fajr,
        PrayerKey.dhuhr => dhuhr,
        PrayerKey.asr => asr,
        PrayerKey.maghrib => maghrib,
        PrayerKey.isha => isha,
      };

  /// Returns `(hour, minute)` shifted by [offsetMinutes] (negative = before, positive = after).
  (int, int) shiftedTime(PrayerKey key, int offsetMinutes) {
    final (h, m) = timeFor(key);
    final total = (h * 60 + m + offsetMinutes) % 1440;
    final wrapped = total < 0 ? total + 1440 : total;
    return (wrapped ~/ 60, wrapped % 60);
  }
}

/// Pure offline astronomical prayer-time calculator using the Egyptian General Authority
/// of Survey method (Fajr 19.5°, Isha 17.5°, Shafi Asr shadow factor 1).
class PrayerTimesCalculator {
  PrayerTimesCalculator._();

  static double _degToRad(double d) => d * math.pi / 180.0;
  static double _radToDeg(double r) => r * 180.0 / math.pi;

  static double _fixAngle(double a) {
    var v = a - 360.0 * (a / 360.0).floorToDouble();
    return v < 0 ? v + 360.0 : v;
  }

  static double _fixHour(double a) {
    var v = a - 24.0 * (a / 24.0).floorToDouble();
    return v < 0 ? v + 24.0 : v;
  }

  static double _julianDay(int year, int month, int day) {
    var y = year;
    var m = month;
    if (m <= 2) {
      y -= 1;
      m += 12;
    }
    final a = (y / 100).floor();
    final b = 2 - a + (a / 4).floor();
    return (365.25 * (y + 4716)).floorToDouble() +
        (30.6001 * (m + 1)).floorToDouble() +
        day +
        b -
        1524.5;
  }

  /// Sun declination (radians) and equation of time (hours).
  static (double, double) _sunPosition(double jd) {
    final d = jd - 2451545.0;
    final g = _fixAngle(357.529 + 0.98560028 * d);
    final q = _fixAngle(280.459 + 0.98564736 * d);
    final l = _fixAngle(
      q + 1.915 * math.sin(_degToRad(g)) + 0.020 * math.sin(_degToRad(2 * g)),
    );
    final e = 23.439 - 0.00000036 * d;
    final ra = _radToDeg(
          math.atan2(
            math.cos(_degToRad(e)) * math.sin(_degToRad(l)),
            math.cos(_degToRad(l)),
          ),
        ) /
        15.0;
    final decl = math.asin(math.sin(_degToRad(e)) * math.sin(_degToRad(l)));
    final eqt = q / 15.0 - _fixHour(ra);
    return (decl, eqt);
  }

  static double _hourAngle(double latDeg, double declRad, double angleDeg) {
    final lat = _degToRad(latDeg);
    final num =
        -math.sin(_degToRad(angleDeg)) - math.sin(lat) * math.sin(declRad);
    final den = math.cos(lat) * math.cos(declRad);
    final cosH = (num / den).clamp(-1.0, 1.0);
    return _radToDeg(math.acos(cosH)) / 15.0;
  }

  static (int, int) _toHourMinute(double hours) {
    final wrapped = _fixHour(hours);
    var totalMins = (wrapped * 60.0).round() % 1440;
    if (totalMins < 0) totalMins += 1440;
    return (totalMins ~/ 60, totalMins % 60);
  }

  static PrayerSchedule calculate({
    required DateTime date,
    required EgyptCity city,
    double? tzOffsetHours,
  }) {
    final tz = tzOffsetHours ?? (date.timeZoneOffset.inMinutes / 60.0);
    final jd = _julianDay(date.year, date.month, date.day) -
        city.longitude / (15.0 * 24.0);
    final (decl, eqt) = _sunPosition(jd + 0.5);
    final dhuhr = _fixHour(12 + tz - city.longitude / 15.0 - eqt);

    // Egyptian General Authority of Survey angles
    final fajrDiff = _hourAngle(city.latitude, decl, 19.5);
    final maghribDiff = _hourAngle(city.latitude, decl, 0.833);
    final ishaDiff = _hourAngle(city.latitude, decl, 17.5);

    // Shafi Asr shadow angle (shadow factor = 1)
    final latRad = _degToRad(city.latitude);
    final asrAngleRad = -math.atan(1.0 / (1.0 + math.tan((latRad - decl).abs())));
    final asrDiff = _hourAngle(city.latitude, decl, _radToDeg(asrAngleRad));

    return PrayerSchedule(
      fajr: _toHourMinute(dhuhr - fajrDiff),
      dhuhr: _toHourMinute(dhuhr + 0.033), // +2 min safety
      asr: _toHourMinute(dhuhr + asrDiff),
      maghrib: _toHourMinute(dhuhr + maghribDiff),
      isha: _toHourMinute(dhuhr + ishaDiff),
    );
  }
}
