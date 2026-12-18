import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../../core/env_config.dart';
import '../models/order_models.dart';

/// Result of calculating domestic shipping rates via RajaOngkir (Komerce).
class ShippingRateResult {
  const ShippingRateResult({
    required this.couriers,
    required this.isLiveRate,
    this.statusMessage,
  });

  final List<CourierOption> couriers;
  final bool isLiveRate;
  final String? statusMessage;
}

/// Service integrating RajaOngkir V2 inside the Komerce ecosystem.
class RajaOngkirShippingService {
  RajaOngkirShippingService({
    http.Client? httpClient,
    this.apiKeyOverride,
  }) : _httpClient = httpClient ?? http.Client();

  static const String _baseUrl = 'https://rajaongkir.komerce.id/api/v1';
  static const Duration _timeout = Duration(seconds: 12);

  final http.Client _httpClient;
  final String? apiKeyOverride;

  String get _apiKey => apiKeyOverride ?? EnvConfig.rajaOngkirApiKey;

  /// Calculates shipping options between [originCity] and [destinationCity].
  /// Falls back to [CourierOption.defaults] when API key is absent or lookup fails.
  Future<ShippingRateResult> calculateShippingRates({
    required String originCity,
    required String destinationCity,
    int weightGrams = 1000,
    String couriers = 'jne:jnt:sicepat',
  }) async {
    if (_apiKey.trim().isEmpty) {
      return const ShippingRateResult(
        couriers: CourierOption.defaults,
        isLiveRate: false,
        statusMessage:
            'Menggunakan tarif estimasi (RAJAONGKIR_API_KEY belum dikonfigurasi).',
      );
    }

    final cleanOrigin = originCity.trim();
    final cleanDest = destinationCity.trim();
    if (cleanOrigin.isEmpty || cleanDest.isEmpty) {
      return const ShippingRateResult(
        couriers: CourierOption.defaults,
        isLiveRate: false,
        statusMessage: 'Kota asal atau tujuan kosong; memakai tarif estimasi.',
      );
    }

    try {
      final results = await Future.wait([
        _lookupDestinationId(cleanOrigin),
        _lookupDestinationId(cleanDest),
      ]);

      final originId = results[0];
      final destId = results[1];
      if (originId == null || destId == null) {
        return const ShippingRateResult(
          couriers: CourierOption.defaults,
          isLiveRate: false,
          statusMessage:
              'Kota tidak ditemukan di RajaOngkir Komerce; memakai tarif estimasi.',
        );
      }

      final response = await _httpClient
          .post(
            Uri.parse('$_baseUrl/calculate/domestic-cost'),
            headers: {
              'key': _apiKey,
              'Content-Type': 'application/x-www-form-urlencoded',
              'Accept': 'application/json',
            },
            body: {
              'origin': originId.toString(),
              'destination': destId.toString(),
              'weight': weightGrams.clamp(100, 30000).toString(),
              'courier': couriers,
              'price': 'lowest',
            },
          )
          .timeout(_timeout);

      if (response.statusCode < 200 || response.statusCode >= 300) {
        return const ShippingRateResult(
          couriers: CourierOption.defaults,
          isLiveRate: false,
          statusMessage:
              'Gagal mengambil tarif RajaOngkir Komerce; memakai tarif estimasi.',
        );
      }

      final decoded = jsonDecode(response.body);
      final dataList = (decoded is Map<String, dynamic>)
          ? (decoded['data'] as List<dynamic>?)
          : null;

      if (dataList == null || dataList.isEmpty) {
        return const ShippingRateResult(
          couriers: CourierOption.defaults,
          isLiveRate: false,
          statusMessage:
              'Layanan kurir RajaOngkir tidak tersedia untuk rute ini; memakai tarif estimasi.',
        );
      }

      final parsedOptions = _parseCourierOptions(dataList);
      if (parsedOptions.isEmpty) {
        return const ShippingRateResult(
          couriers: CourierOption.defaults,
          isLiveRate: false,
          statusMessage:
              'Tarif kurir RajaOngkir kosong; memakai tarif estimasi.',
        );
      }

      return ShippingRateResult(
        couriers: parsedOptions,
        isLiveRate: true,
        statusMessage:
            'Tarif ongkir real-time RajaOngkir Komerce ($cleanOrigin -> $cleanDest).',
      );
    } catch (_) {
      return const ShippingRateResult(
        couriers: CourierOption.defaults,
        isLiveRate: false,
        statusMessage:
            'Koneksi ke RajaOngkir Komerce terganggu; memakai tarif estimasi.',
      );
    }
  }

  Future<int?> _lookupDestinationId(String cityQuery) async {
    final uri = Uri.parse('$_baseUrl/destination/domestic-destination').replace(
      queryParameters: {
        'search': cityQuery,
        'limit': '1',
        'offset': '0',
      },
    );

    final response = await _httpClient.get(
      uri,
      headers: {
        'key': _apiKey,
        'Accept': 'application/json',
      },
    ).timeout(_timeout);

    if (response.statusCode < 200 || response.statusCode >= 300) {
      return null;
    }

    final decoded = jsonDecode(response.body);
    if (decoded is! Map<String, dynamic>) return null;
    final data = decoded['data'];
    if (data is! List || data.isEmpty) return null;

    final first = data.first;
    if (first is! Map<String, dynamic>) return null;
    final idRaw = first['id'];
    if (idRaw is int) return idRaw;
    if (idRaw is num) return idRaw.toInt();
    return int.tryParse(idRaw?.toString() ?? '');
  }

  List<CourierOption> _parseCourierOptions(List<dynamic> dataList) {
    final options = <CourierOption>[];
    final seenCodes = <String>{};

    for (final raw in dataList) {
      if (raw is! Map<String, dynamic>) continue;
      final code = (raw['code'] as String? ?? '').trim().toUpperCase();
      final name = (raw['name'] as String? ?? code).trim();
      final service = (raw['service'] as String? ?? 'REG').trim();
      final etdRaw = (raw['etd'] as String? ?? '').trim();
      final costRaw = raw['cost'];
      final cost = costRaw is num
          ? costRaw.toInt()
          : int.tryParse(costRaw?.toString() ?? '') ?? 0;

      if (code.isEmpty || cost <= 0) continue;

      final uniqueKey = '$code-$service';
      if (!seenCodes.add(uniqueKey)) continue;

      final estimatedDays = etdRaw.isEmpty
          ? 'Estimasi 2-3 hari'
          : (etdRaw.toLowerCase().contains('hari') ||
                  etdRaw.toLowerCase().contains('day')
              ? 'Estimasi $etdRaw'
              : 'Estimasi $etdRaw hari');

      options.add(
        CourierOption(
          code: code,
          name: name,
          serviceName: service,
          estimatedDays: estimatedDays,
          cost: cost,
        ),
      );
    }

    return options;
  }
}
