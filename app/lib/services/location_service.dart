import 'package:geolocator/geolocator.dart';

enum LocationFailure { serviceOff, denied, deniedForever, timeout, unknown }

class LocationResult {
  const LocationResult.ok(this.lat, this.lng) : failure = null;
  const LocationResult.fail(this.failure)
      : lat = null,
        lng = null;

  final double? lat;
  final double? lng;
  final LocationFailure? failure;

  bool get isOk => failure == null;
}

abstract class LocationService {
  Future<LocationResult> current();
}

class GeolocatorService implements LocationService {
  @override
  Future<LocationResult> current() async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        return const LocationResult.fail(LocationFailure.serviceOff);
      }
      var perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) {
        perm = await Geolocator.requestPermission();
      }
      if (perm == LocationPermission.denied) {
        return const LocationResult.fail(LocationFailure.denied);
      }
      if (perm == LocationPermission.deniedForever) {
        return const LocationResult.fail(LocationFailure.deniedForever);
      }
      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(accuracy: LocationAccuracy.medium),
      ).timeout(const Duration(seconds: 15));
      return LocationResult.ok(pos.latitude, pos.longitude);
    } on Exception catch (e) {
      return LocationResult.fail(e.toString().contains('Timeout') ? LocationFailure.timeout : LocationFailure.unknown);
    }
  }
}

String describeFailure(LocationFailure f) => switch (f) {
      LocationFailure.serviceOff => 'Layanan lokasi mati. Nyalakan GPS atau pilih lokasi manual.',
      LocationFailure.denied => 'Izin lokasi ditolak. Pilih lokasi secara manual.',
      LocationFailure.deniedForever => 'Izin lokasi diblokir. Ubah di pengaturan, atau pilih lokasi manual.',
      LocationFailure.timeout => 'Lokasi tidak ditemukan tepat waktu. Coba lagi atau pilih manual.',
      LocationFailure.unknown => 'Lokasi tidak dapat dibaca. Pilih lokasi secara manual.',
    };
