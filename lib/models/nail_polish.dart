import 'dart:convert';
import 'package:material_ui/material_ui.dart';

enum ProductType {
  colorPolish('Farblack', Icons.palette_outlined),
  baseCoat('Unterlack', Icons.layers_outlined),
  topCoat('Überlack', Icons.shield_outlined),
  topper('Topper', Icons.auto_awesome_outlined),
  stickers('Sticker / Wraps', Icons.sticky_note_2_outlined),
  powder('Puder / Pigment', Icons.blur_on_rounded),
  pearlsAndGems('Perlen & Strass', Icons.diamond_outlined),
  care('Pflege / Öl', Icons.spa_outlined);

  const ProductType(this.label, this.icon);

  final String label;
  final IconData icon;

  bool get isAccessory =>
      this == ProductType.stickers ||
      this == ProductType.powder ||
      this == ProductType.pearlsAndGems;

  static ProductType fromKey(String? key) {
    return ProductType.values.firstWhere(
      (e) => e.name == key,
      orElse: () => ProductType.colorPolish,
    );
  }
}

enum ColorFamily {
  red('Rot', Color(0xFFD32F2F)),
  pink('Rosa / Pink', Color(0xFFE91E63)),
  nude('Nude / Beige', Color(0xFFD7B19D)),
  coral('Koralle / Orange', Color(0xFFFF7043)),
  yellow('Gelb / Gold', Color(0xFFFFCA28)),
  green('Grün', Color(0xFF2E7D32)),
  blue('Blau / Türkis', Color(0xFF0288D1)),
  purple('Lila / Violett', Color(0xFF7B1FA2)),
  brown('Braun', Color(0xFF6D4C41)),
  grey('Grau / Silber', Color(0xFF9E9E9E)),
  black('Schwarz', Color(0xFF212121)),
  white('Weiß', Color(0xFFF5F5F5)),
  transparent('Transparent / Effekt', Color(0xFFB0BEC5));

  const ColorFamily(this.label, this.previewColor);

  final String label;
  final Color previewColor;

  static ColorFamily fromKey(String? key) {
    return ColorFamily.values.firstWhere(
      (e) => e.name == key,
      orElse: () => ColorFamily.red,
    );
  }
}

enum PolishFinish {
  creme('Crème'),
  glitter('Glitzer'),
  holo('Holo'),
  metallic('Metallic'),
  matte('Matt'),
  shimmer('Schimmer'),
  jelly('Jelly / Sheer'),
  chrome('Chrom / Spiegel'),
  magnetic('Magnetic / Cat Eye'),
  topCoat('Top Coat'),
  baseCoat('Base Coat'),
  care('Pflege / Öl');

  const PolishFinish(this.label);

  final String label;

  static PolishFinish fromKey(String? key) {
    return PolishFinish.values.firstWhere(
      (e) => e.name == key,
      orElse: () => PolishFinish.creme,
    );
  }
}

enum FillLevel {
  full('Voll', 1.0),
  half('Halbvoll', 0.55),
  almostEmpty('Fast leer', 0.2),
  empty('Leer', 0.0);

  const FillLevel(this.label, this.fraction);

  final String label;
  final double fraction;

  static FillLevel fromKey(String? key) {
    return FillLevel.values.firstWhere(
      (e) => e.name == key,
      orElse: () => FillLevel.full,
    );
  }
}

enum PolishCondition {
  good('Gut'),
  driedOut('Eingetrocknet');

  const PolishCondition(this.label);

  final String label;

  static PolishCondition fromKey(String? key) {
    return PolishCondition.values.firstWhere(
      (e) => e.name == key,
      orElse: () => PolishCondition.good,
    );
  }
}

enum PhotoSlotType {
  bottle('Flasche', Icons.local_drink_outlined),
  swatch('Farbe / Swatch', Icons.palette_outlined),
  nails('Auf den Nägeln', Icons.back_hand_outlined),
  custom('Freies Foto', Icons.photo_camera_outlined);

  const PhotoSlotType(this.label, this.icon);

  final String label;
  final IconData icon;
}

class NailPolish {
  const NailPolish({
    this.id,
    required this.name,
    this.brand = '',
    this.colorNumber = '',
    this.barcode,
    this.itemType = ProductType.colorPolish,
    this.isWishlist = false,
    this.purchaseDate,
    this.price,
    this.shopLinks = const [],
    this.colorHex = '#8C142B',
    this.colorFamily = ColorFamily.red,
    this.finish = PolishFinish.creme,
    this.fillLevel = FillLevel.full,
    this.condition = PolishCondition.good,
    this.opacityCoats = 2,
    this.rating = 0,
    this.notes = '',
    this.trayId,
    this.trayRow,
    this.trayCol,
    this.photoBottle,
    this.photoSwatch,
    this.photoNails,
    this.photoCustom,
    required this.createdAt,
    required this.updatedAt,
  });

  final int? id;
  final String name;
  final String brand;
  final String colorNumber;
  final String? barcode;
  final ProductType itemType;
  final bool isWishlist;
  final DateTime? purchaseDate;
  final double? price;
  final List<String> shopLinks;
  final String colorHex;
  final ColorFamily colorFamily;
  final PolishFinish finish;
  final FillLevel fillLevel;
  final PolishCondition condition;
  final int opacityCoats;
  final int rating;
  final String notes;
  final int? trayId;
  final int? trayRow;
  final int? trayCol;
  final String? photoBottle;
  final String? photoSwatch;
  final String? photoNails;
  final String? photoCustom;
  final DateTime createdAt;
  final DateTime updatedAt;

  bool get hasTraySlot =>
      trayId != null && trayRow != null && trayCol != null;

  String get shortSlotCode {
    if (trayRow == null || trayCol == null) return '';
    return 'R${trayRow! + 1}·F${trayCol! + 1}';
  }

  String get readableSlotLabel {
    if (trayRow == null || trayCol == null) return '';
    return 'Reihe ${trayRow! + 1}, Fach ${trayCol! + 1}';
  }

  Color get color => parseHexColor(colorHex);

  String? photoForSlot(PhotoSlotType slot) {
    return switch (slot) {
      PhotoSlotType.bottle => photoBottle,
      PhotoSlotType.swatch => photoSwatch,
      PhotoSlotType.nails => photoNails,
      PhotoSlotType.custom => photoCustom,
    };
  }

  List<String> get allPhotoFilenames => [
    if (photoBottle != null && photoBottle!.isNotEmpty) photoBottle!,
    if (photoSwatch != null && photoSwatch!.isNotEmpty) photoSwatch!,
    if (photoNails != null && photoNails!.isNotEmpty) photoNails!,
    if (photoCustom != null && photoCustom!.isNotEmpty) photoCustom!,
  ];

  String? get primaryPhoto => allPhotoFilenames.isNotEmpty
      ? allPhotoFilenames.first
      : null;

  static Color parseHexColor(String hex) {
    final cleaned = hex.trim().replaceAll('#', '').toUpperCase();
    if (cleaned.length == 6) {
      final value = int.tryParse('FF$cleaned', radix: 16);
      if (value != null) return Color(value);
    } else if (cleaned.length == 8) {
      final value = int.tryParse(cleaned, radix: 16);
      if (value != null) return Color(value);
    }
    return const Color(0xFF8C142B);
  }

  static String colorToHex(Color color) {
    final r = (color.r * 255).round().clamp(0, 255);
    final g = (color.g * 255).round().clamp(0, 255);
    final b = (color.b * 255).round().clamp(0, 255);
    return '#'
        '${r.toRadixString(16).padLeft(2, '0')}'
        '${g.toRadixString(16).padLeft(2, '0')}'
        '${b.toRadixString(16).padLeft(2, '0')}'
        .toUpperCase();
  }

  NailPolish copyWith({
    int? id,
    String? name,
    String? brand,
    String? colorNumber,
    String? barcode,
    bool clearBarcode = false,
    ProductType? itemType,
    bool? isWishlist,
    DateTime? purchaseDate,
    bool clearPurchaseDate = false,
    double? price,
    bool clearPrice = false,
    List<String>? shopLinks,
    String? colorHex,
    ColorFamily? colorFamily,
    PolishFinish? finish,
    FillLevel? fillLevel,
    PolishCondition? condition,
    int? opacityCoats,
    int? rating,
    String? notes,
    int? trayId,
    int? trayRow,
    int? trayCol,
    bool clearTraySlot = false,
    String? photoBottle,
    bool clearPhotoBottle = false,
    String? photoSwatch,
    bool clearPhotoSwatch = false,
    String? photoNails,
    bool clearPhotoNails = false,
    String? photoCustom,
    bool clearPhotoCustom = false,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return NailPolish(
      id: id ?? this.id,
      name: name ?? this.name,
      brand: brand ?? this.brand,
      colorNumber: colorNumber ?? this.colorNumber,
      barcode: clearBarcode ? null : (barcode ?? this.barcode),
      itemType: itemType ?? this.itemType,
      isWishlist: isWishlist ?? this.isWishlist,
      purchaseDate:
          clearPurchaseDate ? null : (purchaseDate ?? this.purchaseDate),
      price: clearPrice ? null : (price ?? this.price),
      shopLinks: shopLinks ?? this.shopLinks,
      colorHex: colorHex ?? this.colorHex,
      colorFamily: colorFamily ?? this.colorFamily,
      finish: finish ?? this.finish,
      fillLevel: fillLevel ?? this.fillLevel,
      condition: condition ?? this.condition,
      opacityCoats: opacityCoats ?? this.opacityCoats,
      rating: rating ?? this.rating,
      notes: notes ?? this.notes,
      trayId: clearTraySlot ? null : (trayId ?? this.trayId),
      trayRow: clearTraySlot ? null : (trayRow ?? this.trayRow),
      trayCol: clearTraySlot ? null : (trayCol ?? this.trayCol),
      photoBottle: clearPhotoBottle ? null : (photoBottle ?? this.photoBottle),
      photoSwatch: clearPhotoSwatch ? null : (photoSwatch ?? this.photoSwatch),
      photoNails: clearPhotoNails ? null : (photoNails ?? this.photoNails),
      photoCustom: clearPhotoCustom ? null : (photoCustom ?? this.photoCustom),
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, Object?> toMap() {
    return {
      if (id != null) 'id': id,
      'name': name.trim(),
      'brand': brand.trim(),
      'color_number': colorNumber.trim(),
      'barcode': (barcode == null || barcode!.trim().isEmpty)
          ? null
          : barcode!.trim(),
      'item_type': itemType.name,
      'is_wishlist': isWishlist ? 1 : 0,
      'purchase_date': purchaseDate?.toIso8601String(),
      'price': price,
      'shop_links': jsonEncode(shopLinks),
      'color_hex': colorHex.toUpperCase(),
      'color_family': colorFamily.name,
      'finish': finish.name,
      'fill_level': fillLevel.name,
      'condition': condition.name,
      'opacity_coats': opacityCoats.clamp(1, 3),
      'rating': rating.clamp(0, 5),
      'notes': notes.trim(),
      'tray_id': isWishlist ? null : trayId,
      'tray_row': isWishlist ? null : trayRow,
      'tray_col': isWishlist ? null : trayCol,
      'photo_bottle': photoBottle,
      'photo_swatch': photoSwatch,
      'photo_nails': photoNails,
      'photo_custom': photoCustom,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }

  factory NailPolish.fromMap(Map<String, Object?> map) {
    List<String> decodedLinks = const [];
    final rawLinks = map['shop_links'] as String?;
    if (rawLinks != null && rawLinks.isNotEmpty) {
      try {
        final parsed = jsonDecode(rawLinks);
        if (parsed is List) {
          decodedLinks = parsed
              .map((e) => e.toString().trim())
              .where((e) => e.isNotEmpty)
              .toList();
        }
      } catch (_) {
        decodedLinks = const [];
      }
    }

    return NailPolish(
      id: map['id'] as int?,
      name: (map['name'] as String?) ?? '',
      brand: (map['brand'] as String?) ?? '',
      colorNumber: (map['color_number'] as String?) ?? '',
      barcode: map['barcode'] as String?,
      itemType: ProductType.fromKey(map['item_type'] as String?),
      isWishlist: ((map['is_wishlist'] as int?) ?? 0) == 1,
      purchaseDate: map['purchase_date'] != null
          ? DateTime.tryParse(map['purchase_date'] as String)
          : null,
      price: (map['price'] as num?)?.toDouble(),
      shopLinks: decodedLinks,
      colorHex: (map['color_hex'] as String?) ?? '#8C142B',
      colorFamily: ColorFamily.fromKey(map['color_family'] as String?),
      finish: PolishFinish.fromKey(map['finish'] as String?),
      fillLevel: FillLevel.fromKey(map['fill_level'] as String?),
      condition: PolishCondition.fromKey(map['condition'] as String?),
      opacityCoats: ((map['opacity_coats'] as int?) ?? 2).clamp(1, 3),
      rating: ((map['rating'] as int?) ?? 0).clamp(0, 5),
      notes: (map['notes'] as String?) ?? '',
      trayId: map['tray_id'] as int?,
      trayRow: map['tray_row'] as int?,
      trayCol: map['tray_col'] as int?,
      photoBottle: map['photo_bottle'] as String?,
      photoSwatch: map['photo_swatch'] as String?,
      photoNails: map['photo_nails'] as String?,
      photoCustom: map['photo_custom'] as String?,
      createdAt:
          DateTime.tryParse((map['created_at'] as String?) ?? '') ??
          DateTime.now(),
      updatedAt:
          DateTime.tryParse((map['updated_at'] as String?) ?? '') ??
          DateTime.now(),
    );
  }
}
