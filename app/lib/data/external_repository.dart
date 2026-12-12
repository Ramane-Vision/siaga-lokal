import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/envelope.dart';
import '../models/external.dart';
import '../models/geofence.dart';
import 'repository.dart';

/// Data pelengkap di luar MAGMA (gempa BMKG, cuaca Open-Meteo), selalu lewat backend.
abstract class ExternalRepository {
  Future<Envelope<BmkgQuakes>> fetchQuakes();
  Future<Envelope<Weather>> fetchWeather(double lat, double lng);
  Future<Envelope<List<VolcanoZone>>> fetchZones(double lat, double lng);
}

class HttpExternalRepository implements ExternalRepository {
  HttpExternalRepository(this.baseUrl, {http.Client? client}) : _client = client ?? http.Client();

  final String baseUrl;
  final http.Client _client;

  @override
  Future<Envelope<BmkgQuakes>> fetchQuakes() => _get(Uri.parse('$baseUrl/api/bmkg/quakes'), BmkgQuakes.fromJson);

  @override
  Future<Envelope<Weather>> fetchWeather(double lat, double lng) => _get(
        Uri.parse('$baseUrl/api/weather').replace(queryParameters: {
          'lat': lat.toStringAsFixed(2),
          'lng': lng.toStringAsFixed(2),
        }),
        Weather.fromJson,
      );

  @override
  Future<Envelope<List<VolcanoZone>>> fetchZones(double lat, double lng) => _get(
        Uri.parse('$baseUrl/api/geofence').replace(queryParameters: {
          'lat': lat.toStringAsFixed(3),
          'lng': lng.toStringAsFixed(3),
        }),
        VolcanoZone.listFromJson,
      );

  Future<Envelope<T>> _get<T>(Uri uri, T Function(Map<String, dynamic>) parse) async {
    final res = await _client.get(uri).timeout(const Duration(seconds: 15));
    if (res.statusCode != 200) throw RepositoryException('Server menjawab ${res.statusCode}');
    final json = jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
    return Envelope(
      data: parse(Map<String, dynamic>.from(json['data'] as Map)),
      meta: Meta.fromJson(Map<String, dynamic>.from(json['meta'] as Map)),
    );
  }
}
