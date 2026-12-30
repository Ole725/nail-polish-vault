import 'dart:convert';

import 'package:http/http.dart' as http;

class OpenBeautyProduct {
  const OpenBeautyProduct({
    this.name,
    this.brand,
  });

  final String? name;
  final String? brand;

  bool get hasAnyData =>
      (name != null && name!.isNotEmpty) ||
      (brand != null && brand!.isNotEmpty);
}

class OpenBeautyFactsService {
  OpenBeautyFactsService({http.Client? client})
    : _client = client ?? http.Client();

  final http.Client _client;

  /// Optional, completely free EAN lookup against Open Beauty Facts.
  /// Returns null gracefully when offline, timed out, or product is unknown.
  Future<OpenBeautyProduct?> lookupBarcode(String barcode) async {
    final cleaned = barcode.trim();
    if (cleaned.isEmpty) return null;

    final uri = Uri.https(
      'world.openbeautyfacts.org',
      '/api/v2/product/$cleaned.json',
      {'fields': 'product_name,product_name_de,brands,generic_name'},
    );

    try {
      final response = await _client
          .get(
            uri,
            headers: const {
              'User-Agent':
                  'NailPolishVault/1.0 (Android; +https://github.com/Ole725/nail-polish-vault)',
              'Accept': 'application/json',
            },
          )
          .timeout(const Duration(seconds: 5));

      if (response.statusCode != 200) return null;

      final decoded = jsonDecode(response.body);
      if (decoded is! Map<String, dynamic>) return null;
      if (decoded['status'] != 1) return null;

      final product = decoded['product'];
      if (product is! Map<String, dynamic>) return null;

      final nameDe = (product['product_name_de'] as String?)?.trim();
      final nameDefault = (product['product_name'] as String?)?.trim();
      final generic = (product['generic_name'] as String?)?.trim();
      final rawBrands = (product['brands'] as String?)?.trim();

      final bestName = (nameDe != null && nameDe.isNotEmpty)
          ? nameDe
          : (nameDefault != null && nameDefault.isNotEmpty)
          ? nameDefault
          : (generic != null && generic.isNotEmpty)
          ? generic
          : null;

      final bestBrand = (rawBrands != null && rawBrands.isNotEmpty)
          ? rawBrands.split(',').first.trim()
          : null;

      final result = OpenBeautyProduct(name: bestName, brand: bestBrand);
      return result.hasAnyData ? result : null;
    } catch (_) {
      // Offline or API unreachable: fail silently so manual entry works seamlessly.
      return null;
    }
  }
}
