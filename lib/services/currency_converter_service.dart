import 'dart:convert';

import 'package:http/http.dart' as http;

class CurrencyConversionResult {
  const CurrencyConversionResult({
    required this.originalAmount,
    required this.originalCurrency,
    required this.eurAmount,
    required this.rate,
    required this.isLiveRate,
  });

  final double originalAmount;
  final String originalCurrency;
  final double eurAmount;
  final double rate;
  final bool isLiveRate;

  bool get wasConverted => originalCurrency.toUpperCase() != 'EUR';

  String get shortGermanSummary {
    if (!wasConverted) {
      return '${eurAmount.toStringAsFixed(2).replaceAll('.', ',')} €';
    }
    final origFormatted =
        originalAmount.toStringAsFixed(2).replaceAll('.', ',');
    final eurFormatted = eurAmount.toStringAsFixed(2).replaceAll('.', ',');
    final symbol = switch (originalCurrency.toUpperCase()) {
      'USD' => '\$',
      'GBP' => '£',
      'CHF' => 'CHF',
      'CAD' => 'CA\$',
      'AUD' => 'A\$',
      _ => originalCurrency.toUpperCase(),
    };
    return '$origFormatted $symbol → $eurFormatted €';
  }
}

/// Converts foreign shop prices (e.g. USD from Holo Taco / ILNP / Mooncat) into EUR.
/// Uses the free, keyless European Central Bank API (frankfurter.dev) with automatic
/// in-memory caching and offline fallback reference rates.
class CurrencyConverterService {
  CurrencyConverterService({http.Client? client})
    : _client = client ?? http.Client();

  final http.Client _client;

  static final Map<String, ({double rate, DateTime fetchedAt})> _rateCache = {};

  /// Approximate offline fallback rates to EUR if device is offline or API is slow.
  static const Map<String, double> fallbackRatesToEur = {
    'EUR': 1.0,
    'USD': 0.94,
    'GBP': 1.18,
    'CHF': 1.06,
    'CAD': 0.66,
    'AUD': 0.59,
    'NZD': 0.54,
    'PLN': 0.23,
    'SEK': 0.088,
    'DKK': 0.134,
    'NOK': 0.085,
    'CZK': 0.040,
    'HUF': 0.0025,
    'JPY': 0.0061,
  };

  /// Normalizes currency symbols/strings like "$", "US$", "usd", "€" into ISO-4217 codes.
  static String? normalizeCurrencyCode(String? raw) {
    if (raw == null) return null;
    final trimmed = raw.trim().toUpperCase();
    if (trimmed.isEmpty) return null;
    if (trimmed == '€' || trimmed == 'EUR' || trimmed.contains('EURO')) {
      return 'EUR';
    }
    if (trimmed == '\$' ||
        trimmed == 'US\$' ||
        trimmed == 'USD' ||
        trimmed.contains('USD')) {
      return 'USD';
    }
    if (trimmed == '£' || trimmed == 'GBP') return 'GBP';
    if (trimmed == 'CHF' || trimmed == 'FR.' || trimmed == 'SFR') return 'CHF';
    if (trimmed == 'CA\$' || trimmed == 'CAD') return 'CAD';
    if (trimmed == 'A\$' || trimmed == 'AUD') return 'AUD';
    if (trimmed == 'HUF' || trimmed == 'FT') return 'HUF';
    if (RegExp(r'^[A-Z]{3}$').hasMatch(trimmed)) return trimmed;
    return null;
  }

  /// Infers default currency for well-known nail polish store domains when a shop
  /// page omits an explicit currency code.
  static String? inferCurrencyFromHost(String host) {
    final low = host.toLowerCase();
    if (low.contains('holotaco.com') ||
        low.contains('ilnp.com') ||
        low.contains('mooncat.com') ||
        low.contains('cirquecolors.com') ||
        low.contains('kbshimmer.com') ||
        low.contains('starrily.com') ||
        low.contains('orlybeauty.com') ||
        low.contains('chinaglaze.com')) {
      return 'USD';
    }
    if (low.endsWith('.co.uk') || low.contains('rainbow-connection.co.uk')) {
      return 'GBP';
    }
    if (low.endsWith('.ch')) return 'CHF';
    if (low.endsWith('.de') ||
        low.endsWith('.at') ||
        low.endsWith('.fr') ||
        low.endsWith('.nl') ||
        low.contains('hypnoticpolish.com') ||
        low.contains('nailland.hu')) {
      return 'EUR';
    }
    return null;
  }

  Future<CurrencyConversionResult> convertToEur({
    required double amount,
    required String fromCurrency,
  }) async {
    final code = normalizeCurrencyCode(fromCurrency) ?? 'EUR';
    if (code == 'EUR') {
      final rounded = double.parse(amount.toStringAsFixed(2));
      return CurrencyConversionResult(
        originalAmount: amount,
        originalCurrency: 'EUR',
        eurAmount: rounded,
        rate: 1.0,
        isLiveRate: true,
      );
    }

    // 1. Check session cache (valid for 12 hours)
    final cached = _rateCache[code];
    if (cached != null &&
        DateTime.now().difference(cached.fetchedAt) <
            const Duration(hours: 12)) {
      final eur = double.parse((amount * cached.rate).toStringAsFixed(2));
      return CurrencyConversionResult(
        originalAmount: amount,
        originalCurrency: code,
        eurAmount: eur,
        rate: cached.rate,
        isLiveRate: true,
      );
    }

    // 2. Try free ECB Frankfurter API
    try {
      final uri = Uri.parse(
        'https://api.frankfurter.dev/v1/latest?base=$code&symbols=EUR',
      );
      final resp = await _client.get(uri).timeout(const Duration(seconds: 4));
      if (resp.statusCode == 200) {
        final decoded = jsonDecode(utf8.decode(resp.bodyBytes));
        if (decoded is Map<String, dynamic>) {
          final rates = decoded['rates'];
          if (rates is Map && rates['EUR'] is num) {
            final rate = (rates['EUR'] as num).toDouble();
            if (rate > 0) {
              _rateCache[code] = (rate: rate, fetchedAt: DateTime.now());
              final eur = double.parse((amount * rate).toStringAsFixed(2));
              return CurrencyConversionResult(
                originalAmount: amount,
                originalCurrency: code,
                eurAmount: eur,
                rate: rate,
                isLiveRate: true,
              );
            }
          }
        }
      }
    } catch (_) {
      // Fall through to offline reference rate
    }

    // 3. Offline fallback reference rate
    final fallbackRate = fallbackRatesToEur[code] ?? 1.0;
    final eur = double.parse((amount * fallbackRate).toStringAsFixed(2));
    return CurrencyConversionResult(
      originalAmount: amount,
      originalCurrency: code,
      eurAmount: eur,
      rate: fallbackRate,
      isLiveRate: false,
    );
  }
}
