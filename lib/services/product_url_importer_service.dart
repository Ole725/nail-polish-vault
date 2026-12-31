import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import '../models/nail_polish.dart';
import 'open_beauty_facts_service.dart';
import 'photo_storage_service.dart';
import 'preview_image_generator.dart';

class ProductUrlImportResult {
  const ProductUrlImportResult({
    required this.sourceUrl,
    this.name,
    this.brand,
    this.colorNumber,
    this.barcode,
    this.price,
    this.description,
    this.itemType,
    this.finish,
    this.colorHex,
    this.colorFamily,
    this.photoBottle,
    this.photoSwatch,
    this.photoNails,
    this.generatedPreviewNotice = false,
    this.partialFallback = false,
  });

  final String sourceUrl;
  final String? name;
  final String? brand;
  final String? colorNumber;
  final String? barcode;
  final double? price;
  final String? description;
  final ProductType? itemType;
  final PolishFinish? finish;
  final String? colorHex;
  final ColorFamily? colorFamily;
  final String? photoBottle;
  final String? photoSwatch;
  final String? photoNails;
  final bool generatedPreviewNotice;
  final bool partialFallback;
}

class ProductUrlImporterService {
  ProductUrlImporterService({
    http.Client? client,
    OpenBeautyFactsService? openBeautyFacts,
  }) : _client = client ?? http.Client(),
       _openBeautyFacts = openBeautyFacts ?? OpenBeautyFactsService();

  final http.Client _client;
  final OpenBeautyFactsService _openBeautyFacts;

  static const Map<String, String> _browserHeaders = {
    'User-Agent':
        'Mozilla/5.0 (Linux; Android 14; Pixel 8) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/126.0.0.0 Mobile Safari/537.36',
    'Accept':
        'text/html,application/xhtml+xml,application/xml;q=0.9,image/webp,*/*;q=0.8',
    'Accept-Language': 'de-DE,de;q=0.9,en;q=0.8',
  };

  /// Imports product metadata & photos locally from a shop URL.
  /// Also extracts dominant color and generates local Swatch & Nails preview images
  /// when the product page does not provide separate swatch/nail photos.
  Future<ProductUrlImportResult> importFromUrl(
    String rawUrl, {
    required PhotoStorageService photoStorage,
  }) async {
    final normalizedUrl = normalizeUrl(rawUrl);
    final uri = Uri.tryParse(normalizedUrl);
    if (uri == null || !uri.hasAuthority) {
      throw const FormatException('Bitte eine gültige Produkt-URL eingeben.');
    }

    // 1. Parse hints directly from the URL slug (always works, even if shop blocks scraping)
    final slugParsed = parseHintsFromUrl(uri);
    String? name = slugParsed.name;
    String? brand = slugParsed.brand;
    String? colorNumber = slugParsed.colorNumber;
    String? barcode = slugParsed.barcode;
    double? price;
    String? description;
    final extraKeywords = <String>[];
    final candidateImages = <String>[];
    bool fetchedRemote = false;

    // 2a. Shopify fast-path (Holo Taco, Mooncat, Cirque Colors, KBShimmer, etc.)
    // Shopify exposes clean product JSON with full gallery (bottle, hand/nails, swatch) & tags.
    if (uri.path.contains('/products/')) {
      final shopifyUri = _buildShopifyJsonUri(uri);
      if (shopifyUri != null) {
        try {
          final resp = await _client
              .get(shopifyUri, headers: _browserHeaders)
              .timeout(const Duration(seconds: 8));
          if (resp.statusCode == 200) {
            final parsed = parseShopifyProductJson(
              utf8.decode(resp.bodyBytes, allowMalformed: true),
            );
            if (parsed != null) {
              fetchedRemote = true;
              if (parsed.name != null && parsed.name!.isNotEmpty) {
                name = parsed.name;
              }
              if (parsed.brand != null && parsed.brand!.isNotEmpty) {
                brand = parsed.brand;
              }
              if (parsed.barcode != null && parsed.barcode!.isNotEmpty) {
                barcode = parsed.barcode;
              }
              if (parsed.price != null) price = parsed.price;
              if (parsed.description != null && parsed.description!.isNotEmpty) {
                description = parsed.description;
              }
              extraKeywords.addAll(parsed.tags);
              if (parsed.productType != null) {
                extraKeywords.add(parsed.productType!);
              }
              for (final img in parsed.imageUrls) {
                if (!candidateImages.contains(img)) candidateImages.add(img);
              }
            }
          }
        } catch (_) {
          // Continue to standard HTML parser below
        }
      }
    }

    // 2b. Fetch webpage HTML and parse JSON-LD + OpenGraph + product gallery
    if (!fetchedRemote || candidateImages.isEmpty) {
      try {
        final response = await _client
            .get(uri, headers: _browserHeaders)
            .timeout(const Duration(seconds: 10));
        if (response.statusCode >= 200 && response.statusCode < 400) {
          fetchedRemote = true;
          final html = utf8.decode(response.bodyBytes, allowMalformed: true);
          final parsed = parseHtmlMetadata(html, baseUri: uri);
          if (parsed.name != null &&
              parsed.name!.isNotEmpty &&
              (name == null || name.isEmpty || name == slugParsed.name)) {
            name = parsed.name;
          }
          if (parsed.brand != null && parsed.brand!.isNotEmpty) {
            brand ??= parsed.brand;
          }
          if (parsed.barcode != null && parsed.barcode!.isNotEmpty) {
            barcode ??= parsed.barcode;
          }
          if (parsed.colorNumber != null && parsed.colorNumber!.isNotEmpty) {
            colorNumber ??= parsed.colorNumber;
          }
          price ??= parsed.price;
          description ??= parsed.description;
          for (final img in parsed.imageUrls) {
            if (!candidateImages.contains(img)) candidateImages.add(img);
          }
        }
      } catch (_) {
        // Fall back gracefully to URL slug + Open Beauty Facts
      }
    }

    // 3. Optional free Open Beauty Facts enrichment if an EAN was discovered
    if (barcode != null &&
        barcode.isNotEmpty &&
        (name == null || brand == null)) {
      final obf = await _openBeautyFacts.lookupBarcode(barcode);
      if (obf != null) {
        if ((name == null || name.isEmpty) && obf.name != null) {
          name = obf.name;
        }
        if ((brand == null || brand.isEmpty) && obf.brand != null) {
          brand = obf.brand;
        }
      }
    }

    final combinedText = [
      name ?? '',
      brand ?? '',
      description ?? '',
      ...extraKeywords,
      uri.path,
    ].join(' ');

    final inferredType = inferProductType(combinedText);
    final inferredFinish = inferFinish(combinedText, itemType: inferredType);
    colorNumber ??= extractColorNumber(name ?? '');

    // 4. Select the best bottle, hand/nails, and swatch URLs BEFORE downloading
    String? photoBottle;
    String? photoSwatch;
    String? photoNails;
    Uint8List? primaryImageBytes;
    bool generatedPreviewNotice = false;

    final rankedUrls = selectBestGalleryUrls(candidateImages);
    final downloaded = <({String url, Uint8List bytes})>[];
    for (final imgUrl in rankedUrls) {
      if (downloaded.length >= 3) break;
      final bytes = await _downloadImageBytes(imgUrl);
      if (bytes != null) {
        downloaded.add((url: imgUrl, bytes: bytes));
      }
    }

    if (downloaded.isNotEmpty) {
      // Pick best nail/hand image and swatch image if multiple exist
      ({String url, Uint8List bytes})? nailCandidate;
      ({String url, Uint8List bytes})? swatchCandidate;
      ({String url, Uint8List bytes})? bottleCandidate;

      for (final item in downloaded) {
        final low = item.url.toLowerCase();
        if (nailCandidate == null &&
            (low.contains('nail') ||
                low.contains('hand') ||
                low.contains('finger') ||
                low.contains('model') ||
                low.contains('look') ||
                low.contains('swatch_on'))) {
          nailCandidate = item;
        } else if (swatchCandidate == null &&
            (low.contains('swatch') ||
                low.contains('shade') ||
                low.contains('texture') ||
                low.contains('color') ||
                low.contains('farbe'))) {
          swatchCandidate = item;
        } else {
          bottleCandidate ??= item;
        }
      }

      bottleCandidate ??= downloaded.first;
      primaryImageBytes = bottleCandidate.bytes;
      photoBottle = await photoStorage.saveBytesAsPhoto(
        bottleCandidate.bytes,
        extension: _inferImageExt(bottleCandidate.url),
        prefix: 'url_bottle',
      );

      if (nailCandidate != null && nailCandidate != bottleCandidate) {
        photoNails = await photoStorage.saveBytesAsPhoto(
          nailCandidate.bytes,
          extension: _inferImageExt(nailCandidate.url),
          prefix: 'url_nails',
        );
      } else if (downloaded.length >= 2) {
        // Most nail polish shops show bottle first and manicured hand second!
        final second = downloaded.firstWhere((e) => e != bottleCandidate);
        photoNails = await photoStorage.saveBytesAsPhoto(
          second.bytes,
          extension: _inferImageExt(second.url),
          prefix: 'url_nails',
        );
      }

      if (swatchCandidate != null &&
          swatchCandidate != bottleCandidate &&
          swatchCandidate != nailCandidate) {
        photoSwatch = await photoStorage.saveBytesAsPhoto(
          swatchCandidate.bytes,
          extension: _inferImageExt(swatchCandidate.url),
          prefix: 'url_swatch',
        );
      }
    }

    // 5. Extract dominant polish color on-device and generate missing Swatch / Finger previews
    String? colorHex;
    ColorFamily? colorFamily;
    if (primaryImageBytes != null) {
      final extracted = await PreviewImageGenerator.extractDominantColor(
        primaryImageBytes,
      );
      if (extracted != null) {
        colorHex = extracted.hex;
        colorFamily = extracted.family;

        if (photoSwatch == null) {
          final swatchBytes =
              await PreviewImageGenerator.generateSwatchPreviewBytes(
                extracted.color,
                inferredFinish,
              );
          if (swatchBytes != null) {
            photoSwatch = await photoStorage.saveBytesAsPhoto(
              swatchBytes,
              extension: '.png',
              prefix: 'preview_swatch',
            );
            generatedPreviewNotice = true;
          }
        }

        if (photoNails == null && !inferredType.isAccessory) {
          final nailsBytes =
              await PreviewImageGenerator.generateNailsPreviewBytes(
                extracted.color,
                inferredFinish,
              );
          if (nailsBytes != null) {
            photoNails = await photoStorage.saveBytesAsPhoto(
              nailsBytes,
              extension: '.png',
              prefix: 'preview_nails',
            );
            generatedPreviewNotice = true;
          }
        }
      }
    }

    return ProductUrlImportResult(
      sourceUrl: normalizedUrl,
      name: name,
      brand: brand,
      colorNumber: colorNumber,
      barcode: barcode,
      price: price,
      description: description,
      itemType: inferredType,
      finish: inferredFinish,
      colorHex: colorHex,
      colorFamily: colorFamily,
      photoBottle: photoBottle,
      photoSwatch: photoSwatch,
      photoNails: photoNails,
      generatedPreviewNotice: generatedPreviewNotice,
      partialFallback: !fetchedRemote,
    );
  }

  static Uri? _buildShopifyJsonUri(Uri uri) {
    final cleanPath = uri.path.replaceAll(RegExp(r'/+$'), '');
    if (!cleanPath.contains('/products/') || cleanPath.endsWith('.json')) {
      return null;
    }
    return uri.replace(path: '$cleanPath.json', query: '');
  }

  /// Picks the best Bottle, Hand/Nails, and Swatch candidate URLs from a full gallery
  /// so shops like Holo Taco (with 7+ images) always download all 3 distinct angles.
  static List<String> selectBestGalleryUrls(List<String> urls) {
    if (urls.length <= 3) return urls;
    String? bottleUrl;
    String? nailUrl;
    String? swatchUrl;

    for (final u in urls) {
      final low = u.toLowerCase();
      if (bottleUrl == null && low.contains('bottle') && !low.contains('hand')) {
        bottleUrl = u;
      } else if (nailUrl == null &&
          (low.contains('hand') ||
              low.contains('nail') ||
              low.contains('finger') ||
              low.contains('model') ||
              low.contains('look'))) {
        nailUrl = u;
      } else if (swatchUrl == null &&
          (low.contains('swatch') ||
              low.contains('macro') ||
              low.contains('shade') ||
              low.contains('texture') ||
              low.contains('brush'))) {
        swatchUrl = u;
      }
    }

    final selected = <String>[];
    void addUnique(String? u) {
      if (u != null && !selected.contains(u)) selected.add(u);
    }

    addUnique(bottleUrl ?? urls.first);
    addUnique(nailUrl);
    addUnique(swatchUrl);
    for (final u in urls) {
      if (selected.length >= 4) break;
      addUnique(u);
    }
    return selected;
  }

  /// Parses Shopify `/products/<handle>.json` (used by Holo Taco, Mooncat, Cirque, etc.).
  static ({
    String? name,
    String? brand,
    String? barcode,
    double? price,
    String? description,
    String? productType,
    List<String> tags,
    List<String> imageUrls,
  })? parseShopifyProductJson(String rawJson) {
    try {
      final decoded = jsonDecode(rawJson);
      if (decoded is! Map<String, dynamic>) return null;
      final prod = decoded['product'];
      if (prod is! Map<String, dynamic>) return null;

      final name = _cleanText(prod['title']?.toString());
      final brand = _cleanText(prod['vendor']?.toString());
      final productType = _cleanText(prod['product_type']?.toString());
      final description = _cleanText(prod['body_html']?.toString());

      final tags = <String>[];
      final rawTags = prod['tags'];
      if (rawTags is String) {
        tags.addAll(
          rawTags.split(',').map((t) => t.trim()).where((t) => t.isNotEmpty),
        );
      } else if (rawTags is List) {
        tags.addAll(rawTags.map((t) => t.toString().trim()));
      }

      double? price;
      String? barcode;
      final variants = prod['variants'];
      if (variants is List && variants.isNotEmpty && variants.first is Map) {
        final v = variants.first as Map;
        final pRaw = v['price']?.toString();
        if (pRaw != null) price = double.tryParse(pRaw.replaceAll(',', '.'));
        final bRaw = v['barcode']?.toString().trim();
        if (bRaw != null && RegExp(r'^\d{8,14}$').hasMatch(bRaw)) {
          barcode = bRaw;
        }
      }

      final imageUrls = <String>[];
      final images = prod['images'];
      if (images is List) {
        for (final item in images) {
          if (item is Map && item['src'] is String) {
            final src = (item['src'] as String).trim();
            if (src.isNotEmpty && !imageUrls.contains(src)) {
              imageUrls.add(src);
            }
          }
        }
      }

      return (
        name: name,
        brand: brand,
        barcode: barcode,
        price: price,
        description: description,
        productType: productType,
        tags: tags,
        imageUrls: imageUrls,
      );
    } catch (_) {
      return null;
    }
  }

  static String normalizeUrl(String raw) {
    final trimmed = raw.trim();
    if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
      return trimmed;
    }
    return 'https://$trimmed';
  }

  /// Parses brand, name, color number and EAN barcode hints directly from a shop URL slug.
  static ({
    String? name,
    String? brand,
    String? colorNumber,
    String? barcode,
  }) parseHintsFromUrl(Uri uri) {
    final path = Uri.decodeComponent(uri.path);

    // Detect 13-digit (or 8-digit) EAN often embedded in German shop URLs like dm.de/...-p3600531591953.html
    String? barcode;
    final ean13 = RegExp(r'(?:^|[^0-9])(\d{13})(?:[^0-9]|$)').firstMatch(path);
    if (ean13 != null) {
      barcode = ean13.group(1);
    }

    // Grab the most descriptive slug segment
    final segments = path
        .split('/')
        .map((s) => s.trim())
        .where(
          (s) =>
              s.isNotEmpty &&
              s != 'de' &&
              s != 'en' &&
              s != 'p' &&
              s != 'product' &&
              s != 'products',
        )
        .toList();
    if (segments.isEmpty) {
      return (name: null, brand: null, colorNumber: null, barcode: barcode);
    }

    var slug = segments.last
        .replaceAll(RegExp(r'\.(html?|php|aspx)$', caseSensitive: false), '')
        .replaceAll(RegExp(r'-p\d{8,14}$', caseSensitive: false), '')
        .replaceAll(RegExp(r'[_-]+'), ' ')
        .trim();

    if (slug.isEmpty) {
      return (name: null, brand: null, colorNumber: null, barcode: barcode);
    }

    const knownBrands = [
      'essie',
      'opi',
      'catrice',
      'essence',
      'sally hansen',
      'manhattan',
      'trend it up',
      'artdeco',
      'holo taco',
      'ilnp',
      'mooncat',
      'cirque colors',
      'kbshimmer',
      'orly',
      'china glaze',
      'alessandro',
      'neonail',
      'anika',
      'dior',
      'chanel',
      'maybelline',
      'rival me',
      'rival loves me',
    ];

    String? detectedBrand;
    final lowSlug = slug.toLowerCase();
    for (final b in knownBrands) {
      if (lowSlug.contains(b)) {
        detectedBrand = _titleCase(b);
        break;
      }
    }

    final colorNum = extractColorNumber(slug);
    final readableName = _titleCase(slug);
    return (
      name: readableName,
      brand: detectedBrand,
      colorNumber: colorNum,
      barcode: barcode,
    );
  }

  /// Parses JSON-LD (`@type: Product`), OpenGraph, meta tags, and product gallery image URLs.
  static ({
    String? name,
    String? brand,
    String? barcode,
    String? colorNumber,
    double? price,
    String? description,
    List<String> imageUrls,
  }) parseHtmlMetadata(String html, {required Uri baseUri}) {
    String? name;
    String? brand;
    String? barcode;
    String? colorNumber;
    double? price;
    String? description;
    final images = <String>[];

    void addImage(String? raw) {
      if (raw == null) return;
      final cleaned = _unescapeHtml(raw.trim());
      if (cleaned.isEmpty ||
          cleaned.startsWith('data:') ||
          cleaned.toLowerCase().endsWith('.svg')) {
        return;
      }
      final resolved = baseUri.resolve(cleaned).toString();
      if (!images.contains(resolved)) {
        images.add(resolved);
      }
    }

    // 1. JSON-LD blocks
    final jsonLdPattern = RegExp(
      r'<script[^>]*type=["\x27]application/ld\+json["\x27][^>]*>([\s\S]*?)</script>',
      caseSensitive: false,
    );
    for (final match in jsonLdPattern.allMatches(html)) {
      final rawJson = match.group(1)?.trim();
      if (rawJson == null || rawJson.isEmpty) continue;
      try {
        final decoded = jsonDecode(rawJson);
        final nodes = _flattenJsonLdProducts(decoded);
        for (final prod in nodes) {
          name ??= _cleanText(prod['name']?.toString());
          description ??= _cleanText(prod['description']?.toString());

          final b = prod['brand'];
          if (brand == null) {
            if (b is Map && b['name'] != null) {
              brand = _cleanText(b['name'].toString());
            } else if (b is String) {
              brand = _cleanText(b);
            }
          }

          for (final key in const [
            'gtin13',
            'gtin',
            'gtin12',
            'gtin14',
            'gtin8',
            'ean',
          ]) {
            final v = prod[key]?.toString().trim();
            if (barcode == null &&
                v != null &&
                RegExp(r'^\d{8,14}$').hasMatch(v)) {
              barcode = v;
            }
          }

          final img = prod['image'];
          if (img is String) {
            addImage(img);
          } else if (img is List) {
            for (final item in img) {
              if (item is String) {
                addImage(item);
              } else if (item is Map && item['url'] != null) {
                addImage(item['url'].toString());
              }
            }
          } else if (img is Map && img['url'] != null) {
            addImage(img['url'].toString());
          }

          if (price == null) {
            final offers = prod['offers'];
            price = _extractPriceFromOffers(offers);
          }
        }
      } catch (_) {}
    }

    // 2. Meta tags (OpenGraph, product:*, twitter:*)
    String? metaContent(String key) {
      final p1 = RegExp(
        '<meta[^>]+(?:property|name)=["\x27]$key["\x27][^>]+content=["\x27]([^"\x27]+)["\x27]',
        caseSensitive: false,
      );
      final p2 = RegExp(
        '<meta[^>]+content=["\x27]([^"\x27]+)["\x27][^>]+(?:property|name)=["\x27]$key["\x27]',
        caseSensitive: false,
      );
      return _cleanText(
        p1.firstMatch(html)?.group(1) ?? p2.firstMatch(html)?.group(1),
      );
    }

    name ??= metaContent('og:title');
    name ??= metaContent('twitter:title');
    brand ??= metaContent('product:brand');
    description ??= metaContent('og:description');
    description ??= metaContent('description');
    addImage(metaContent('og:image:secure_url'));
    addImage(metaContent('og:image'));
    addImage(metaContent('twitter:image'));

    if (price == null) {
      final pRaw =
          metaContent('product:price:amount') ??
          metaContent('og:price:amount');
      if (pRaw != null) {
        price = double.tryParse(pRaw.replaceAll(',', '.'));
      }
    }

    // 3. Fallback <title>
    if (name == null) {
      final titleMatch = RegExp(
        r'<title[^>]*>([\s\S]*?)</title>',
        caseSensitive: false,
      ).firstMatch(html);
      final rawTitle = _cleanText(titleMatch?.group(1));
      if (rawTitle != null) {
        // Strip common shop suffixes like " | dm.de", " - Douglas"
        name = rawTitle.split(RegExp(r'\s[\|\-–—]\s')).first.trim();
      }
    }

    // 4. Additional product gallery images from <img> tags
    final imgPattern = RegExp(
      r'<img[^>]+(?:data-src|src)=["\x27]([^"\x27]+)["\x27][^>]*>',
      caseSensitive: false,
    );
    for (final match in imgPattern.allMatches(html)) {
      if (images.length >= 6) break;
      final tag = match.group(0)!.toLowerCase();
      final src = match.group(1)!;
      final lowSrc = src.toLowerCase();
      if (lowSrc.contains('logo') ||
          lowSrc.contains('icon') ||
          lowSrc.contains('sprite') ||
          lowSrc.contains('pixel') ||
          lowSrc.contains('flag') ||
          lowSrc.contains('badge') ||
          lowSrc.contains('avatar')) {
        continue;
      }
      if (lowSrc.contains('product') ||
          lowSrc.contains('media') ||
          lowSrc.contains('cdn') ||
          lowSrc.contains('swatch') ||
          lowSrc.contains('nail') ||
          tag.contains('product')) {
        addImage(src);
      }
    }

    colorNumber = extractColorNumber(name ?? '');
    return (
      name: name,
      brand: brand,
      barcode: barcode,
      colorNumber: colorNumber,
      price: price,
      description: description,
      imageUrls: images,
    );
  }

  static List<Map<String, dynamic>> _flattenJsonLdProducts(dynamic node) {
    final result = <Map<String, dynamic>>[];
    if (node is List) {
      for (final item in node) {
        result.addAll(_flattenJsonLdProducts(item));
      }
    } else if (node is Map<String, dynamic>) {
      final type = node['@type'];
      final isProduct =
          type == 'Product' ||
          (type is List && type.contains('Product')) ||
          (type is String && type.toLowerCase().contains('product'));
      if (isProduct) {
        result.add(node);
      }
      if (node['@graph'] != null) {
        result.addAll(_flattenJsonLdProducts(node['@graph']));
      }
    }
    return result;
  }

  static double? _extractPriceFromOffers(dynamic offers) {
    if (offers is Map) {
      final raw = offers['price'] ?? offers['lowPrice'];
      if (raw is num) return raw.toDouble();
      if (raw is String) {
        return double.tryParse(raw.replaceAll(',', '.').trim());
      }
    } else if (offers is List) {
      for (final item in offers) {
        final p = _extractPriceFromOffers(item);
        if (p != null) return p;
      }
    }
    return null;
  }

  static ProductType inferProductType(String text) {
    final low = text.toLowerCase();
    if (low.contains('sticker') ||
        low.contains('nagelfolie') ||
        low.contains('wraps') ||
        low.contains('decal') ||
        low.contains('tattoo')) {
      return ProductType.stickers;
    }
    if (low.contains('puder') ||
        low.contains('powder') ||
        low.contains('pigment') ||
        low.contains('chrome dust')) {
      return ProductType.powder;
    }
    if (low.contains('perlen') ||
        low.contains('pearl') ||
        low.contains('strass') ||
        low.contains('rhinestone') ||
        low.contains('steinchen') ||
        low.contains('charm') ||
        low.contains('gems')) {
      return ProductType.pearlsAndGems;
    }
    if (low.contains('unterlack') ||
        low.contains('base coat') ||
        low.contains('basecoat') ||
        low.contains('rillenfüller') ||
        low.contains('ridge filler')) {
      return ProductType.baseCoat;
    }
    if (low.contains('überlack') ||
        low.contains('top coat') ||
        low.contains('topcoat') ||
        low.contains('gel setter') ||
        low.contains('schnelltrockner')) {
      return ProductType.topCoat;
    }
    if (low.contains('topper') || low.contains('effektlack')) {
      return ProductType.topper;
    }
    if (low.contains('nagelöl') ||
        low.contains('cuticle oil') ||
        low.contains('nagelhärter') ||
        low.contains('hardener') ||
        low.contains('serum') ||
        low.contains('pflege')) {
      return ProductType.care;
    }
    return ProductType.colorPolish;
  }

  static PolishFinish inferFinish(
    String text, {
    ProductType itemType = ProductType.colorPolish,
  }) {
    if (itemType == ProductType.baseCoat) return PolishFinish.baseCoat;
    if (itemType == ProductType.topCoat) return PolishFinish.topCoat;
    if (itemType == ProductType.care) return PolishFinish.care;

    final low = text.toLowerCase();
    if (low.contains('holo')) return PolishFinish.holo;
    if (low.contains('magnetic') || low.contains('cat eye')) {
      return PolishFinish.magnetic;
    }
    if (low.contains('chrome') ||
        low.contains('chrom') ||
        low.contains('spiegel') ||
        low.contains('multichrome')) {
      return PolishFinish.chrome;
    }
    if (low.contains('glitter') ||
        low.contains('glitzer') ||
        low.contains('flakie') ||
        low.contains('sparkle')) {
      return PolishFinish.glitter;
    }
    if (low.contains('metallic') || low.contains('foil')) {
      return PolishFinish.metallic;
    }
    if (low.contains('matt') || low.contains('matte') || low.contains('velvet')) {
      return PolishFinish.matte;
    }
    if (low.contains('shimmer') ||
        low.contains('schimmer') ||
        low.contains('pearl') ||
        low.contains('glaze')) {
      return PolishFinish.shimmer;
    }
    if (low.contains('jelly') || low.contains('sheer')) {
      return PolishFinish.jelly;
    }
    return PolishFinish.creme;
  }

  static String? extractColorNumber(String text) {
    final m = RegExp(
      r'(?:nr\.?|no\.?|#)\s*([a-z0-9]{1,6})|\b(\d{2,4})\b',
      caseSensitive: false,
    ).firstMatch(text);
    if (m == null) return null;
    final found = m.group(1) ?? m.group(2);
    if (found == null) return null;
    // Avoid mistaking years or ml volumes like 2026
    if (found == '2024' || found == '2025' || found == '2026' || found == '100') {
      return null;
    }
    return found.toUpperCase();
  }

  Future<Uint8List?> _downloadImageBytes(String url) async {
    try {
      final uri = Uri.tryParse(url);
      if (uri == null) return null;
      final resp = await _client
          .get(uri, headers: _browserHeaders)
          .timeout(const Duration(seconds: 8));
      if (resp.statusCode != 200) return null;
      final contentType = (resp.headers['content-type'] ?? '').toLowerCase();
      if (!contentType.contains('image') &&
          !url.toLowerCase().endsWith('.jpg') &&
          !url.toLowerCase().endsWith('.jpeg') &&
          !url.toLowerCase().endsWith('.png') &&
          !url.toLowerCase().endsWith('.webp')) {
        return null;
      }
      // Reject tiny tracking pixels (< 2 KB) or huge images (> 8 MB)
      if (resp.bodyBytes.length < 2048 ||
          resp.bodyBytes.length > 8 * 1024 * 1024) {
        return null;
      }
      return resp.bodyBytes;
    } catch (_) {
      return null;
    }
  }

  static String _inferImageExt(String url) {
    final low = url.toLowerCase().split('?').first;
    if (low.endsWith('.png')) return '.png';
    if (low.endsWith('.webp')) return '.webp';
    return '.jpg';
  }

  static String? _cleanText(String? input) {
    if (input == null) return null;
    final unescaped = _unescapeHtml(
      input.replaceAll(RegExp(r'<[^>]+>'), ' '),
    ).replaceAll(RegExp(r'\s+'), ' ').trim();
    return unescaped.isEmpty ? null : unescaped;
  }

  static String _unescapeHtml(String s) {
    return s
        .replaceAll('&amp;', '&')
        .replaceAll('&quot;', '"')
        .replaceAll('&#39;', "'")
        .replaceAll('&apos;', "'")
        .replaceAll('&lt;', '<')
        .replaceAll('&gt;', '>')
        .replaceAll('&nbsp;', ' ');
  }

  static String _titleCase(String s) {
    return s
        .split(' ')
        .where((w) => w.isNotEmpty)
        .map((w) => w[0].toUpperCase() + w.substring(1))
        .join(' ');
  }
}
