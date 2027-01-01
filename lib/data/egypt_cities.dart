class EgyptCity {
  const EgyptCity({
    required this.id,
    required this.nameAr,
    required this.nameEn,
    required this.latitude,
    required this.longitude,
  });

  final String id;
  final String nameAr;
  final String nameEn;
  final double latitude;
  final double longitude;

  String name(bool isAr) => isAr ? nameAr : nameEn;
}

/// Major Egyptian cities shared by the header Weather chip and offline Prayer-Time reminders.
const List<EgyptCity> kEgyptCities = [
  EgyptCity(id: 'cairo', nameAr: 'القاهرة', nameEn: 'Cairo', latitude: 30.0444, longitude: 31.2357),
  EgyptCity(id: 'giza', nameAr: 'الجيزة', nameEn: 'Giza', latitude: 30.0131, longitude: 31.2089),
  EgyptCity(id: 'alexandria', nameAr: 'الإسكندرية', nameEn: 'Alexandria', latitude: 31.2001, longitude: 29.9187),
  EgyptCity(id: 'mansoura', nameAr: 'المنصورة', nameEn: 'Mansoura', latitude: 31.0409, longitude: 31.3785),
  EgyptCity(id: 'tanta', nameAr: 'طنطا', nameEn: 'Tanta', latitude: 30.7865, longitude: 31.0004),
  EgyptCity(id: 'zagazig', nameAr: 'الزقازيق', nameEn: 'Zagazig', latitude: 30.5877, longitude: 31.5020),
  EgyptCity(id: 'damanhur', nameAr: 'دمنهور', nameEn: 'Damanhur', latitude: 31.0409, longitude: 30.4700),
  EgyptCity(id: 'portsaid', nameAr: 'بورسعيد', nameEn: 'Port Said', latitude: 31.2653, longitude: 32.3019),
  EgyptCity(id: 'ismailia', nameAr: 'الإسماعيلية', nameEn: 'Ismailia', latitude: 30.5965, longitude: 32.2715),
  EgyptCity(id: 'suez', nameAr: 'السويس', nameEn: 'Suez', latitude: 29.9668, longitude: 32.5498),
  EgyptCity(id: 'fayoum', nameAr: 'الفيوم', nameEn: 'Fayoum', latitude: 29.3084, longitude: 30.8428),
  EgyptCity(id: 'benisuef', nameAr: 'بني سويف', nameEn: 'Beni Suef', latitude: 29.0661, longitude: 31.0994),
  EgyptCity(id: 'minya', nameAr: 'المنيا', nameEn: 'Minya', latitude: 28.0871, longitude: 30.7618),
  EgyptCity(id: 'asyut', nameAr: 'أسيوط', nameEn: 'Asyut', latitude: 27.1783, longitude: 31.1859),
  EgyptCity(id: 'sohag', nameAr: 'سوهاج', nameEn: 'Sohag', latitude: 26.5569, longitude: 31.6948),
  EgyptCity(id: 'luxor', nameAr: 'الأقصر', nameEn: 'Luxor', latitude: 25.6872, longitude: 32.6396),
  EgyptCity(id: 'aswan', nameAr: 'أسوان', nameEn: 'Aswan', latitude: 24.0889, longitude: 32.8998),
  EgyptCity(id: 'hurghada', nameAr: 'الغردقة', nameEn: 'Hurghada', latitude: 27.2579, longitude: 33.8116),
  EgyptCity(id: 'sharm', nameAr: 'شرم الشيخ', nameEn: 'Sharm El Sheikh', latitude: 27.9158, longitude: 34.3300),
];

EgyptCity egyptCityById(String id) {
  return kEgyptCities.firstWhere(
    (c) => c.id == id,
    orElse: () => kEgyptCities.first,
  );
}
