import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/envelope.dart';
import '../models/latest.dart';
import '../models/risk.dart';
import '../models/volcano_status.dart';

abstract class RiskRepository {
  /// True bila data berasal dari sumber tiruan, bukan MAGMA. UI wajib menampilkannya.
  bool get isMock;
  Future<RiskEnvelope> fetchRisk(double lat, double lng);
  Future<LatestEvents> fetchLatest();
  Future<VolcanoStatusEnvelope> fetchVolcanoStatus();
}

/// Sumber laporan aktivitas harian per gunung api.
abstract class VolcanoReportSource {
  Future<Envelope<ActivityReport>> fetchVolcanoReport(String name);
}

/// Jarak garis lurus dari satu titik ke puncak semua gunung api, dihitung backend dari koordinat MAGMA.
/// Kunci peta: nama gunung huruf kecil.
abstract class VolcanoDistanceSource {
  Future<Envelope<Map<String, VolcanoDistance>>> fetchVolcanoDistances(double lat, double lng);
}

/// Jarak garis lurus ke puncak (km) dan arah mata angin dari titik pengguna.
class VolcanoDistance {
  const VolcanoDistance(this.km, this.arah, {this.nama, this.level, this.lat, this.lng});
  final double km;
  final String arah;

  /// Diisi bila server mengirim koordinat puncak; dipakai untuk menggambar garis jarak di peta.
  final String? nama;
  final int? level;
  final double? lat;
  final double? lng;
}

class HttpRiskRepository implements RiskRepository, VolcanoReportSource, VolcanoDistanceSource {
  HttpRiskRepository(this.baseUrl, {http.Client? client}) : _client = client ?? http.Client();

  final String baseUrl;
  final http.Client _client;

  @override
  bool get isMock => false;

  @override
  Future<RiskEnvelope> fetchRisk(double lat, double lng) async {
    final uri = Uri.parse('$baseUrl/api/risk').replace(queryParameters: {
      'lat': lat.toStringAsFixed(5),
      'lng': lng.toStringAsFixed(5),
    });
    final res = await _client.get(uri).timeout(const Duration(seconds: 15));
    if (res.statusCode != 200) {
      throw RepositoryException('Server menjawab ${res.statusCode}');
    }
    final json = jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
    return Envelope(
      data: RiskData.fromUpstream(Map<String, dynamic>.from(json['data'] as Map)),
      meta: Meta.fromJson(Map<String, dynamic>.from(json['meta'] as Map)),
    );
  }

  @override
  Future<LatestEvents> fetchLatest() async {
    final res = await _client.get(Uri.parse('$baseUrl/api/latest')).timeout(const Duration(seconds: 15));
    if (res.statusCode != 200) {
      throw RepositoryException('Server menjawab ${res.statusCode}');
    }
    final json = jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
    final e = LatestEvents.fromJson(json);
    if (e.isEmpty) throw RepositoryException('Tidak ada data kejadian terbaru');
    return e;
  }

  @override
  Future<Envelope<ActivityReport>> fetchVolcanoReport(String name) async {
    final uri = Uri.parse('$baseUrl/api/volcano/report').replace(queryParameters: {'nama': name});
    final res = await _client.get(uri).timeout(const Duration(seconds: 20));
    if (res.statusCode != 200) {
      throw RepositoryException('Server menjawab ${res.statusCode}');
    }
    final json = jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
    return Envelope(
      data: ActivityReport.fromJson(Map<String, dynamic>.from(json['data'] as Map)),
      meta: Meta.fromJson(Map<String, dynamic>.from(json['meta'] as Map)),
    );
  }

  @override
  Future<Envelope<Map<String, VolcanoDistance>>> fetchVolcanoDistances(double lat, double lng) async {
    final uri = Uri.parse('$baseUrl/api/volcano/distances').replace(queryParameters: {
      'lat': lat.toStringAsFixed(5),
      'lng': lng.toStringAsFixed(5),
    });
    final res = await _client.get(uri).timeout(const Duration(seconds: 20));
    if (res.statusCode != 200) {
      throw RepositoryException('Server menjawab ${res.statusCode}');
    }
    final json = jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
    final rows = (json['data'] as Map)['gunung'] as List;
    return Envelope(
      data: {
        for (final r in rows)
          if ((r as Map)['nama'] is String && r['jarak_km'] is num)
            (r['nama'] as String).toLowerCase(): VolcanoDistance(
              (r['jarak_km'] as num).toDouble(),
              r['arah'] is String ? r['arah'] as String : '',
              nama: r['nama'] as String,
              level: r['level'] is num ? (r['level'] as num).toInt() : null,
              lat: r['lat'] is num ? (r['lat'] as num).toDouble() : null,
              lng: r['lng'] is num ? (r['lng'] as num).toDouble() : null,
            ),
      },
      meta: Meta.fromJson(Map<String, dynamic>.from(json['meta'] as Map)),
    );
  }

  @override
  Future<VolcanoStatusEnvelope> fetchVolcanoStatus() async {
    final res = await _client.get(Uri.parse('$baseUrl/api/volcano/status')).timeout(const Duration(seconds: 15));
    if (res.statusCode != 200) {
      throw RepositoryException('Server menjawab ${res.statusCode}');
    }
    final json = jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
    final data = VolcanoStatusData.fromJson(Map<String, dynamic>.from(json['data'] as Map));
    if (data.isEmpty) throw RepositoryException('Status gunung api kosong');
    return Envelope(data: data, meta: Meta.fromJson(Map<String, dynamic>.from(json['meta'] as Map)));
  }
}

class RepositoryException implements Exception {
  RepositoryException(this.message);
  final String message;
  @override
  String toString() => message;
}
