import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../../core/env_config.dart';

/// Supported Midtrans payment channels in the Snap-style sheet.
enum MidtransChannel {
  qris('QRIS / GoPay', 'qris', 'Bayar instan dengan QRIS atau GoPay'),
  bcaVa('BCA Virtual Account', 'bca_va', 'Transfer via BCA Virtual Account'),
  briVa('BRI Virtual Account', 'bri_va', 'Transfer via BRI Virtual Account'),
  mandiriBill('Mandiri Bill Payment', 'echannel', 'Bayar melalui Mandiri VA'),
  bniVa('BNI Virtual Account', 'bni_va', 'Transfer via BNI Virtual Account');

  const MidtransChannel(this.label, this.code, this.subtitle);

  final String label;
  final String code;
  final String subtitle;
}

/// Result returned when a Midtrans payment flow is confirmed.
class MidtransPaymentResult {
  const MidtransPaymentResult({
    required this.orderId,
    required this.amount,
    required this.channel,
    required this.transactionStatus,
    this.snapToken,
    this.redirectUrl,
  });

  final String orderId;
  final int amount;
  final MidtransChannel channel;
  final String transactionStatus;
  final String? snapToken;
  final String? redirectUrl;

  String get displayMethod => 'Midtrans (${channel.label})';
}

/// Result returned by Midtrans Sandbox Charge API (or local fallback).
class MidtransChargeResult {
  const MidtransChargeResult({
    required this.orderId,
    required this.isSandboxLive,
    this.paymentCode,
    this.billerCode,
    this.transactionStatus,
    this.errorMessage,
  });

  final String orderId;
  final bool isSandboxLive;
  final String? paymentCode;
  final String? billerCode;
  final String? transactionStatus;
  final String? errorMessage;
}

/// Service handling Midtrans configuration, Sandbox Charge API & Snap endpoint.
class MidtransPaymentService {
  MidtransPaymentService({http.Client? httpClient})
      : _httpClient = httpClient ?? http.Client();

  static const _sandboxBaseUrl = 'https://api.sandbox.midtrans.com/v2';

  final http.Client _httpClient;

  bool get isConfigured => EnvConfig.isMidtransConfigured;

  bool get isSandboxServerConfigured => EnvConfig.isMidtransServerConfigured;

  String get maskedClientKey {
    final key = EnvConfig.midtransClientKey;
    if (key.length <= 10) return key.isEmpty ? 'Belum dikonfigurasi' : '***';
    return '${key.substring(0, 10)}...${key.substring(key.length - 4)}';
  }

  /// Generates a unique Midtrans-compatible order ID.
  String generateOrderId(String prefix) {
    final ts = DateTime.now().millisecondsSinceEpoch;
    return '$prefix-$ts';
  }

  /// Requests a Snap token/redirect URL if `MIDTRANS_SNAP_ENDPOINT` is configured.
  /// Returns `null` if no backend Snap endpoint is set so the in-app Midtrans sheet
  /// handles the client-side confirmation flow.
  Future<({String? token, String? redirectUrl})> requestSnapTransaction({
    required String orderId,
    required int grossAmount,
    required String customerName,
    required String customerEmail,
  }) async {
    final endpoint = EnvConfig.midtransSnapEndpoint.trim();
    if (endpoint.isEmpty) {
      return (token: null, redirectUrl: null);
    }

    try {
      final response = await _httpClient
          .post(
            Uri.parse(endpoint),
            headers: {
              'Content-Type': 'application/json',
              'Accept': 'application/json',
            },
            body: jsonEncode({
              'order_id': orderId,
              'gross_amount': grossAmount,
              'customer_details': {
                'first_name': customerName,
                'email': customerEmail,
              },
            }),
          )
          .timeout(const Duration(seconds: 12));

      if (response.statusCode >= 200 && response.statusCode < 300) {
        final decoded = jsonDecode(response.body);
        if (decoded is Map<String, dynamic>) {
          return (
            token: decoded['token'] as String?,
            redirectUrl: decoded['redirect_url'] as String?,
          );
        }
      }
    } catch (_) {
      // Fallback to in-app Midtrans Snap confirmation sheet.
    }
    return (token: null, redirectUrl: null);
  }

  Map<String, String> _sandboxHeaders() {
    final auth = base64Encode(utf8.encode('${EnvConfig.midtransServerKey}:'));
    return {
      'Accept': 'application/json',
      'Content-Type': 'application/json',
      'Authorization': 'Basic $auth',
    };
  }

  /// Creates a real Midtrans Sandbox transaction via `/v2/charge` when
  /// `MIDTRANS_SERVER_KEY` is provided via `--dart-define`.
  Future<MidtransChargeResult> createSandboxCharge({
    required String orderId,
    required int grossAmount,
    required MidtransChannel channel,
  }) async {
    if (EnvConfig.midtransServerKey.trim().isEmpty) {
      return MidtransChargeResult(
        orderId: orderId,
        isSandboxLive: false,
      );
    }

    final payload = <String, dynamic>{
      'transaction_details': {
        'order_id': orderId,
        'gross_amount': grossAmount,
      },
    };

    switch (channel) {
      case MidtransChannel.bcaVa:
        payload['payment_type'] = 'bank_transfer';
        payload['bank_transfer'] = {'bank': 'bca'};
      case MidtransChannel.briVa:
        payload['payment_type'] = 'bank_transfer';
        payload['bank_transfer'] = {'bank': 'bri'};
      case MidtransChannel.bniVa:
        payload['payment_type'] = 'bank_transfer';
        payload['bank_transfer'] = {'bank': 'bni'};
      case MidtransChannel.mandiriBill:
        payload['payment_type'] = 'echannel';
        payload['echannel'] = {
          'bill_info1': 'Pembayaran:',
          'bill_info2': 'Prelove.id',
        };
      case MidtransChannel.qris:
        payload['payment_type'] = 'qris';
    }

    try {
      final response = await _httpClient
          .post(
            Uri.parse('$_sandboxBaseUrl/charge'),
            headers: _sandboxHeaders(),
            body: jsonEncode(payload),
          )
          .timeout(const Duration(seconds: 15));

      final decoded = jsonDecode(response.body);
      if (decoded is! Map<String, dynamic>) {
        return MidtransChargeResult(
          orderId: orderId,
          isSandboxLive: false,
          errorMessage: 'Respons Midtrans tidak valid.',
        );
      }

      final statusCode = decoded['status_code']?.toString() ?? '';
      if (statusCode != '201' && statusCode != '200') {
        final msg = decoded['status_message']?.toString() ??
            'Gagal membuat transaksi Midtrans ($statusCode).';
        return MidtransChargeResult(
          orderId: orderId,
          isSandboxLive: false,
          errorMessage: msg,
        );
      }

      String? paymentCode;
      String? billerCode;

      if (channel == MidtransChannel.mandiriBill) {
        paymentCode = decoded['bill_key']?.toString();
        billerCode = decoded['biller_code']?.toString();
      } else if (channel == MidtransChannel.qris) {
        paymentCode = decoded['qr_string']?.toString();
        if (paymentCode == null || paymentCode.isEmpty) {
          final actions = decoded['actions'];
          if (actions is List) {
            for (final item in actions) {
              if (item is Map && item['name'] == 'generate-qr-code') {
                paymentCode = item['url']?.toString();
                break;
              }
            }
          }
        }
      } else {
        final vaNumbers = decoded['va_numbers'];
        if (vaNumbers is List && vaNumbers.isNotEmpty) {
          final first = vaNumbers.first;
          if (first is Map) {
            paymentCode = first['va_number']?.toString();
          }
        }
      }

      return MidtransChargeResult(
        orderId: orderId,
        isSandboxLive: true,
        paymentCode: paymentCode,
        billerCode: billerCode,
        transactionStatus: decoded['transaction_status']?.toString(),
      );
    } catch (_) {
      return MidtransChargeResult(
        orderId: orderId,
        isSandboxLive: false,
        errorMessage: 'Gagal terhubung ke Midtrans Sandbox API.',
      );
    }
  }

  /// Checks live transaction status on Midtrans Sandbox (`/v2/{orderId}/status`).
  Future<String?> checkSandboxTransactionStatus(String orderId) async {
    if (EnvConfig.midtransServerKey.trim().isEmpty) return null;

    try {
      final response = await _httpClient
          .get(
            Uri.parse('$_sandboxBaseUrl/$orderId/status'),
            headers: _sandboxHeaders(),
          )
          .timeout(const Duration(seconds: 12));

      if (response.statusCode >= 200 && response.statusCode < 300) {
        final decoded = jsonDecode(response.body);
        if (decoded is Map<String, dynamic>) {
          return decoded['transaction_status']?.toString();
        }
      }
    } catch (_) {
      return null;
    }
    return null;
  }
}
