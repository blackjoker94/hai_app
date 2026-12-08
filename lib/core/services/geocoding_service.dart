import 'package:dio/dio.dart';
import 'package:hai_app/core/network/networkservice.dart';

class GeocodingService {
  final NetworkService _networkService;

  GeocodingService(this._networkService);

  Future<String> reverseGeocodeDistrict({
    required double lat,
    required double lng,
    String fallback = 'القاهرة',
  }) async {
    try {
      final response = await _networkService.dio.get(
        'https://nominatim.openstreetmap.org/reverse',
        queryParameters: {
          'format': 'json',
          'lat': lat,
          'lon': lng,
          'accept-language': 'ar',
        },
        options: Options(
          headers: const {'User-Agent': 'HaiSmartCityApp/1.0'},
          sendTimeout: const Duration(seconds: 8),
          receiveTimeout: const Duration(seconds: 8),
        ),
      );

      final data = response.data;
      if (data is Map) {
        final address = data['address'];
        if (address is Map) {
          final candidate = address['suburb'] ??
              address['city_district'] ??
              address['neighbourhood'] ??
              address['town'] ??
              address['city'] ??
              address['state'];
          if (candidate is String && candidate.trim().isNotEmpty) {
            return candidate.trim();
          }
        }
      }
      return fallback;
    } catch (_) {
      return fallback;
    }
  }
}
