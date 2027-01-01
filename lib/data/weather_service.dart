import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'egypt_cities.dart';

class WeatherSnapshot {
  const WeatherSnapshot({
    required this.temperatureC,
    required this.weatherCode,
    required this.isDay,
    required this.cityId,
    required this.fetchedAtIso,
  });

  final double temperatureC;
  final int weatherCode;
  final bool isDay;
  final String cityId;
  final String fetchedAtIso;

  DateTime? get fetchedAt => DateTime.tryParse(fetchedAtIso);

  bool isFreshFor(String currentCityId, {Duration maxAge = const Duration(minutes: 45)}) {
    if (cityId != currentCityId) return false;
    final dt = fetchedAt;
    if (dt == null) return false;
    return DateTime.now().toUtc().difference(dt.toUtc()) < maxAge;
  }

  IconData get icon {
    if (weatherCode == 0) {
      return isDay ? Icons.wb_sunny_rounded : Icons.nightlight_round;
    }
    if (weatherCode <= 2) {
      return isDay ? Icons.wb_cloudy_rounded : Icons.nights_stay_rounded;
    }
    if (weatherCode == 3) return Icons.cloud_rounded;
    if (weatherCode == 45 || weatherCode == 48) return Icons.foggy;
    if (weatherCode >= 51 && weatherCode <= 67) return Icons.water_drop_rounded;
    if (weatherCode >= 71 && weatherCode <= 77) return Icons.ac_unit_rounded;
    if (weatherCode >= 80 && weatherCode <= 82) return Icons.umbrella_rounded;
    if (weatherCode >= 95) return Icons.thunderstorm_rounded;
    return Icons.cloud_outlined;
  }

  String label(bool isAr) {
    if (weatherCode == 0) return isAr ? 'صافي' : 'Clear';
    if (weatherCode <= 2) return isAr ? 'غائم جزئياً' : 'Partly cloudy';
    if (weatherCode == 3) return isAr ? 'غائم' : 'Cloudy';
    if (weatherCode == 45 || weatherCode == 48) return isAr ? 'ضباب' : 'Fog';
    if (weatherCode >= 51 && weatherCode <= 67) return isAr ? 'مطر خفيف' : 'Rain';
    if (weatherCode >= 71 && weatherCode <= 77) return isAr ? 'بارد جداً' : 'Snow';
    if (weatherCode >= 80 && weatherCode <= 82) return isAr ? 'أمطار' : 'Showers';
    if (weatherCode >= 95) return isAr ? 'عاصفة' : 'Storm';
    return isAr ? 'معتدل' : 'Mild';
  }

  Map<String, dynamic> toJson() => {
        'temperatureC': temperatureC,
        'weatherCode': weatherCode,
        'isDay': isDay,
        'cityId': cityId,
        'fetchedAtIso': fetchedAtIso,
      };

  static WeatherSnapshot? fromJson(Map<String, dynamic>? json) {
    if (json == null) return null;
    final temp = (json['temperatureC'] as num?)?.toDouble();
    final cityId = json['cityId'] as String?;
    final fetched = json['fetchedAtIso'] as String?;
    if (temp == null || cityId == null || fetched == null) return null;
    return WeatherSnapshot(
      temperatureC: temp,
      weatherCode: (json['weatherCode'] as num?)?.toInt() ?? 0,
      isDay: json['isDay'] as bool? ?? true,
      cityId: cityId,
      fetchedAtIso: fetched,
    );
  }
}

/// Lightweight no-key weather fetcher powered by Open-Meteo (zero extra packages).
class WeatherService {
  WeatherService._();

  static Future<WeatherSnapshot?> fetchCurrent(EgyptCity city) async {
    if (kIsWeb) return null;
    HttpClient? client;
    try {
      final uri = Uri.https('api.open-meteo.com', '/v1/forecast', {
        'latitude': city.latitude.toStringAsFixed(4),
        'longitude': city.longitude.toStringAsFixed(4),
        'current': 'temperature_2m,weather_code,is_day',
        'timezone': 'auto',
      });
      client = HttpClient()..connectionTimeout = const Duration(seconds: 6);
      final req = await client.getUrl(uri).timeout(const Duration(seconds: 6));
      final resp = await req.close().timeout(const Duration(seconds: 6));
      if (resp.statusCode != 200) return null;
      final body = await resp.transform(utf8.decoder).join();
      final decoded = jsonDecode(body) as Map<String, dynamic>;
      final current = decoded['current'] as Map<String, dynamic>?;
      if (current == null) return null;
      final temp = (current['temperature_2m'] as num?)?.toDouble();
      if (temp == null) return null;
      return WeatherSnapshot(
        temperatureC: temp,
        weatherCode: (current['weather_code'] as num?)?.toInt() ?? 0,
        isDay: ((current['is_day'] as num?)?.toInt() ?? 1) == 1,
        cityId: city.id,
        fetchedAtIso: DateTime.now().toUtc().toIso8601String(),
      );
    } catch (_) {
      return null;
    } finally {
      client?.close(force: true);
    }
  }
}
