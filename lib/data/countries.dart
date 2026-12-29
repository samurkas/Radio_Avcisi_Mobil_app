import '../models/game_models.dart';

const List<CountryMeta> kCuratedCountries = [
  // Avrupa (18)
  CountryMeta(code: 'TR', nameTr: 'Türkiye', nameEn: 'Turkey', continent: Continent.europe, flag: '🇹🇷', lat: 39.93, lng: 32.85),
  CountryMeta(code: 'DE', nameTr: 'Almanya', nameEn: 'Germany', continent: Continent.europe, flag: '🇩🇪', lat: 51.16, lng: 10.45),
  CountryMeta(code: 'FR', nameTr: 'Fransa', nameEn: 'France', continent: Continent.europe, flag: '🇫🇷', lat: 46.22, lng: 2.21),
  CountryMeta(code: 'IT', nameTr: 'İtalya', nameEn: 'Italy', continent: Continent.europe, flag: '🇮🇹', lat: 41.87, lng: 12.56),
  CountryMeta(code: 'ES', nameTr: 'İspanya', nameEn: 'Spain', continent: Continent.europe, flag: '🇪🇸', lat: 40.46, lng: -3.74),
  CountryMeta(code: 'PT', nameTr: 'Portekiz', nameEn: 'Portugal', continent: Continent.europe, flag: '🇵🇹', lat: 39.39, lng: -8.22),
  CountryMeta(code: 'GB', nameTr: 'Birleşik Krallık', nameEn: 'United Kingdom', continent: Continent.europe, flag: '🇬🇧', lat: 55.37, lng: -3.43),
  CountryMeta(code: 'IE', nameTr: 'İrlanda', nameEn: 'Ireland', continent: Continent.europe, flag: '🇮🇪', lat: 53.14, lng: -7.69),
  CountryMeta(code: 'NL', nameTr: 'Hollanda', nameEn: 'Netherlands', continent: Continent.europe, flag: '🇳🇱', lat: 52.13, lng: 5.29),
  CountryMeta(code: 'CH', nameTr: 'İsviçre', nameEn: 'Switzerland', continent: Continent.europe, flag: '🇨🇭', lat: 46.81, lng: 8.22),
  CountryMeta(code: 'AT', nameTr: 'Avusturya', nameEn: 'Austria', continent: Continent.europe, flag: '🇦🇹', lat: 47.51, lng: 14.55),
  CountryMeta(code: 'SE', nameTr: 'İsveç', nameEn: 'Sweden', continent: Continent.europe, flag: '🇸🇪', lat: 60.12, lng: 18.64),
  CountryMeta(code: 'NO', nameTr: 'Norveç', nameEn: 'Norway', continent: Continent.europe, flag: '🇳🇴', lat: 60.47, lng: 8.46),
  CountryMeta(code: 'PL', nameTr: 'Polonya', nameEn: 'Poland', continent: Continent.europe, flag: '🇵🇱', lat: 51.91, lng: 19.14),
  CountryMeta(code: 'GR', nameTr: 'Yunanistan', nameEn: 'Greece', continent: Continent.europe, flag: '🇬🇷', lat: 39.07, lng: 21.82),
  CountryMeta(code: 'RO', nameTr: 'Romanya', nameEn: 'Romania', continent: Continent.europe, flag: '🇷🇴', lat: 45.94, lng: 24.96),
  CountryMeta(code: 'HU', nameTr: 'Macaristan', nameEn: 'Hungary', continent: Continent.europe, flag: '🇭🇺', lat: 47.16, lng: 19.50),
  CountryMeta(code: 'RS', nameTr: 'Sırbistan', nameEn: 'Serbia', continent: Continent.europe, flag: '🇷🇸', lat: 44.01, lng: 21.00),
  CountryMeta(code: 'FI', nameTr: 'Finlandiya', nameEn: 'Finland', continent: Continent.europe, flag: '🇫🇮', lat: 61.92, lng: 25.74),

  // Asya (14)
  CountryMeta(code: 'JP', nameTr: 'Japonya', nameEn: 'Japan', continent: Continent.asia, flag: '🇯🇵', lat: 36.20, lng: 138.25),
  CountryMeta(code: 'KR', nameTr: 'Güney Kore', nameEn: 'South Korea', continent: Continent.asia, flag: '🇰🇷', lat: 35.90, lng: 127.76),
  CountryMeta(code: 'IN', nameTr: 'Hindistan', nameEn: 'India', continent: Continent.asia, flag: '🇮🇳', lat: 20.59, lng: 78.96),
  CountryMeta(code: 'ID', nameTr: 'Endonezya', nameEn: 'Indonesia', continent: Continent.asia, flag: '🇮🇩', lat: -0.78, lng: 113.92),
  CountryMeta(code: 'TH', nameTr: 'Tayland', nameEn: 'Thailand', continent: Continent.asia, flag: '🇹🇭', lat: 15.87, lng: 100.99),
  CountryMeta(code: 'VN', nameTr: 'Vietnam', nameEn: 'Vietnam', continent: Continent.asia, flag: '🇻🇳', lat: 14.05, lng: 108.27),
  CountryMeta(code: 'PH', nameTr: 'Filipinler', nameEn: 'Philippines', continent: Continent.asia, flag: '🇵🇭', lat: 12.87, lng: 121.77),
  CountryMeta(code: 'MY', nameTr: 'Malezya', nameEn: 'Malaysia', continent: Continent.asia, flag: '🇲🇾', lat: 4.21, lng: 101.97),
  CountryMeta(code: 'TW', nameTr: 'Tayvan', nameEn: 'Taiwan', continent: Continent.asia, flag: '🇹🇼', lat: 23.69, lng: 120.96),
  CountryMeta(code: 'KZ', nameTr: 'Kazakistan', nameEn: 'Kazakhstan', continent: Continent.asia, flag: '🇰🇿', lat: 48.01, lng: 66.92),
  CountryMeta(code: 'AZ', nameTr: 'Azerbaycan', nameEn: 'Azerbaijan', continent: Continent.asia, flag: '🇦🇿', lat: 40.14, lng: 47.57),
  CountryMeta(code: 'IL', nameTr: 'İsrail', nameEn: 'Israel', continent: Continent.asia, flag: '🇮🇱', lat: 31.04, lng: 34.85),
  CountryMeta(code: 'LB', nameTr: 'Lübnan', nameEn: 'Lebanon', continent: Continent.asia, flag: '🇱🇧', lat: 33.85, lng: 35.86),
  CountryMeta(code: 'AE', nameTr: 'B.A.E.', nameEn: 'United Arab Emirates', continent: Continent.asia, flag: '🇦🇪', lat: 23.42, lng: 53.84),

  // Afrika (10)
  CountryMeta(code: 'EG', nameTr: 'Mısır', nameEn: 'Egypt', continent: Continent.africa, flag: '🇪🇬', lat: 26.82, lng: 30.80),
  CountryMeta(code: 'MA', nameTr: 'Fas', nameEn: 'Morocco', continent: Continent.africa, flag: '🇲🇦', lat: 31.79, lng: -7.09),
  CountryMeta(code: 'TN', nameTr: 'Tunus', nameEn: 'Tunisia', continent: Continent.africa, flag: '🇹🇳', lat: 33.88, lng: 9.53),
  CountryMeta(code: 'DZ', nameTr: 'Cezayir', nameEn: 'Algeria', continent: Continent.africa, flag: '🇩🇿', lat: 28.03, lng: 1.65),
  CountryMeta(code: 'NG', nameTr: 'Nijerya', nameEn: 'Nigeria', continent: Continent.africa, flag: '🇳🇬', lat: 9.08, lng: 8.67),
  CountryMeta(code: 'ZA', nameTr: 'Güney Afrika', nameEn: 'South Africa', continent: Continent.africa, flag: '🇿🇦', lat: -30.55, lng: 22.93),
  CountryMeta(code: 'KE', nameTr: 'Kenya', nameEn: 'Kenya', continent: Continent.africa, flag: '🇰🇪', lat: -0.02, lng: 37.90),
  CountryMeta(code: 'GH', nameTr: 'Gana', nameEn: 'Ghana', continent: Continent.africa, flag: '🇬🇭', lat: 7.94, lng: -1.02),
  CountryMeta(code: 'SN', nameTr: 'Senegal', nameEn: 'Senegal', continent: Continent.africa, flag: '🇸🇳', lat: 14.49, lng: -14.45),
  CountryMeta(code: 'UG', nameTr: 'Uganda', nameEn: 'Uganda', continent: Continent.africa, flag: '🇺🇬', lat: 1.37, lng: 32.29),

  // Kuzey Amerika (7)
  CountryMeta(code: 'US', nameTr: 'ABD', nameEn: 'United States', continent: Continent.northAmerica, flag: '🇺🇸', lat: 37.09, lng: -95.71),
  CountryMeta(code: 'CA', nameTr: 'Kanada', nameEn: 'Canada', continent: Continent.northAmerica, flag: '🇨🇦', lat: 56.13, lng: -106.34),
  CountryMeta(code: 'MX', nameTr: 'Meksika', nameEn: 'Mexico', continent: Continent.northAmerica, flag: '🇲🇽', lat: 23.63, lng: -102.55),
  CountryMeta(code: 'CU', nameTr: 'Küba', nameEn: 'Cuba', continent: Continent.northAmerica, flag: '🇨🇺', lat: 21.52, lng: -77.78),
  CountryMeta(code: 'JM', nameTr: 'Jamaika', nameEn: 'Jamaica', continent: Continent.northAmerica, flag: '🇯🇲', lat: 18.10, lng: -77.29),
  CountryMeta(code: 'DO', nameTr: 'Dominik Cum.', nameEn: 'Dominican Republic', continent: Continent.northAmerica, flag: '🇩🇴', lat: 18.73, lng: -70.16),
  CountryMeta(code: 'CR', nameTr: 'Kosta Rika', nameEn: 'Costa Rica', continent: Continent.northAmerica, flag: '🇨🇷', lat: 9.74, lng: -83.75),

  // Güney Amerika (8)
  CountryMeta(code: 'BR', nameTr: 'Brezilya', nameEn: 'Brazil', continent: Continent.southAmerica, flag: '🇧🇷', lat: -14.23, lng: -51.92),
  CountryMeta(code: 'AR', nameTr: 'Arjantin', nameEn: 'Argentina', continent: Continent.southAmerica, flag: '🇦🇷', lat: -38.41, lng: -63.61),
  CountryMeta(code: 'CO', nameTr: 'Kolombiya', nameEn: 'Colombia', continent: Continent.southAmerica, flag: '🇨🇴', lat: 4.57, lng: -74.29),
  CountryMeta(code: 'CL', nameTr: 'Şili', nameEn: 'Chile', continent: Continent.southAmerica, flag: '🇨🇱', lat: -35.67, lng: -71.54),
  CountryMeta(code: 'PE', nameTr: 'Peru', nameEn: 'Peru', continent: Continent.southAmerica, flag: '🇵🇪', lat: -9.19, lng: -75.01),
  CountryMeta(code: 'EC', nameTr: 'Ekvador', nameEn: 'Ecuador', continent: Continent.southAmerica, flag: '🇪🇨', lat: -1.83, lng: -78.18),
  CountryMeta(code: 'UY', nameTr: 'Uruguay', nameEn: 'Uruguay', continent: Continent.southAmerica, flag: '🇺🇾', lat: -32.52, lng: -55.76),
  CountryMeta(code: 'VE', nameTr: 'Venezuela', nameEn: 'Venezuela', continent: Continent.southAmerica, flag: '🇻🇪', lat: 6.42, lng: -66.58),

  // Okyanusya (3)
  CountryMeta(code: 'AU', nameTr: 'Avustralya', nameEn: 'Australia', continent: Continent.oceania, flag: '🇦🇺', lat: -25.27, lng: 133.77),
  CountryMeta(code: 'NZ', nameTr: 'Yeni Zelanda', nameEn: 'New Zealand', continent: Continent.oceania, flag: '🇳🇿', lat: -40.90, lng: 174.88),
  CountryMeta(code: 'FJ', nameTr: 'Fiji', nameEn: 'Fiji', continent: Continent.oceania, flag: '🇫🇯', lat: -17.71, lng: 178.06),
];

CountryMeta? findCountryByCode(String isoCode) {
  final normalized = isoCode.trim().toUpperCase();
  for (final country in kCuratedCountries) {
    if (country.code == normalized) return country;
  }
  return null;
}
