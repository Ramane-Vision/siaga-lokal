/// Bentuk respons `/api/bmkg/quakes` dan `/api/weather`. Nilai ditampilkan apa adanya.
class BmkgQuake {
  const BmkgQuake({this.waktu, this.tanggal, this.jam, this.magnitude, this.kedalaman, this.wilayah, this.potensi, this.dirasakan});

  final String? waktu;
  final String? tanggal;
  final String? jam;
  final String? magnitude;
  final String? kedalaman;
  final String? wilayah;
  final String? potensi;
  final String? dirasakan;

  factory BmkgQuake.fromJson(Map<String, dynamic> j) => BmkgQuake(
        waktu: j['waktu'] as String?,
        tanggal: j['tanggal'] as String?,
        jam: j['jam'] as String?,
        magnitude: j['magnitude'] as String?,
        kedalaman: j['kedalaman'] as String?,
        wilayah: j['wilayah'] as String?,
        potensi: j['potensi'] as String?,
        dirasakan: j['dirasakan'] as String?,
      );
}

class BmkgQuakes {
  const BmkgQuakes({this.terbaru, this.dirasakan = const []});

  final BmkgQuake? terbaru;
  final List<BmkgQuake> dirasakan;

  factory BmkgQuakes.fromJson(Map<String, dynamic> j) => BmkgQuakes(
        terbaru: j['terbaru'] is Map ? BmkgQuake.fromJson(Map<String, dynamic>.from(j['terbaru'] as Map)) : null,
        dirasakan: [
          for (final e in j['dirasakan'] as List? ?? const []) BmkgQuake.fromJson(Map<String, dynamic>.from(e as Map)),
        ],
      );
}

class WeatherHour {
  const WeatherHour({required this.waktuLokal, this.hujanMm, this.peluangPersen, this.anginKmh, this.arahDerajat, this.kodeCuaca, this.siang});

  final String waktuLokal;
  final num? hujanMm;
  final num? peluangPersen;
  final num? anginKmh;
  final num? arahDerajat;

  /// Kode cuaca WMO dari model.
  final int? kodeCuaca;
  final bool? siang;

  factory WeatherHour.fromJson(Map<String, dynamic> j) => WeatherHour(
        waktuLokal: j['waktu_lokal'] as String,
        hujanMm: j['hujan_mm'] as num?,
        peluangPersen: j['peluang_hujan_persen'] as num?,
        anginKmh: j['angin_kmh'] as num?,
        arahDerajat: j['arah_angin_derajat'] as num?,
        kodeCuaca: (j['kode_cuaca'] as num?)?.toInt(),
        siang: j['siang'] as bool?,
      );
}

class Weather {
  const Weather({this.zonaWaktu, this.jam = const []});

  final String? zonaWaktu;
  final List<WeatherHour> jam;

  factory Weather.fromJson(Map<String, dynamic> j) => Weather(
        zonaWaktu: j['zona_waktu'] as String?,
        jam: [for (final e in j['jam'] as List? ?? const []) WeatherHour.fromJson(Map<String, dynamic>.from(e as Map))],
      );
}
