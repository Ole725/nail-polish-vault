import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:nail_polish_vault/data/database_helper.dart';
import 'package:nail_polish_vault/models/nail_combo.dart';
import 'package:nail_polish_vault/models/nail_polish.dart';
import 'package:nail_polish_vault/models/polish_tray.dart';
import 'package:nail_polish_vault/models/saved_link.dart';
import 'package:nail_polish_vault/services/currency_converter_service.dart';
import 'package:nail_polish_vault/services/product_url_importer_service.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;

  late Directory tempDir;
  late DatabaseHelper dbHelper;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('nail_polish_vault_test_');
    dbHelper = DatabaseHelper(
      customDbPath: p.join(tempDir.path, DatabaseHelper.databaseFileName),
    );
  });

  tearDown(() async {
    await dbHelper.close();
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  });

  test('stores full NailPolish with 4 photo slots & shop links', () async {
    final now = DateTime.now();
    final id = await dbHelper.insertPolish(
      NailPolish(
        name: 'Bordeaux',
        brand: 'essie',
        colorNumber: '50',
        barcode: '3600531591953',
        isWishlist: false,
        purchaseDate: DateTime(2026, 5, 12),
        price: 8.95,
        shopLinks: const ['https://www.dm.de/essie-bordeaux'],
        colorHex: '#6E1423',
        colorFamily: ColorFamily.red,
        finish: PolishFinish.creme,
        fillLevel: FillLevel.full,
        condition: PolishCondition.good,
        opacityCoats: 2,
        rating: 5,
        notes: 'Perfektes tiefes Rot',
        photoBottle: 'bottle.jpg',
        photoSwatch: 'swatch.jpg',
        photoNails: 'nails.jpg',
        photoCustom: 'custom.jpg',
        createdAt: now,
        updatedAt: now,
      ),
    );

    final all = await dbHelper.getAllPolishes();
    expect(all.length, 1);
    final loaded = all.first;
    expect(loaded.id, id);
    expect(loaded.name, 'Bordeaux');
    expect(loaded.brand, 'essie');
    expect(loaded.shopLinks, ['https://www.dm.de/essie-bordeaux']);
    expect(loaded.allPhotoFilenames.length, 4);
    expect(loaded.opacityCoats, 2);
    expect(loaded.rating, 5);
  });

  test('barcode duplicate check reports exact tray and slot', () async {
    final now = DateTime.now();
    final trayId = await dbHelper.insertTray(
      PolishTray(name: 'Tray 1 – Rottöne', createdAt: now),
    );

    await dbHelper.insertPolish(
      NailPolish(
        name: 'Really Red',
        brand: 'essie',
        barcode: '4000000000012',
        trayId: trayId,
        trayRow: 1,
        trayCol: 3,
        createdAt: now,
        updatedAt: now,
      ),
    );

    final dups = await dbHelper.findDuplicatesByBarcode('4000000000012');
    expect(dups.length, 1);
    expect(dups.first.trayName, 'Tray 1 – Rottöne');
    expect(dups.first.locationSummary, 'Tray 1 – Rottöne · Reihe 2, Fach 4');
  });

  test('atomic tray slot swap and tray deletion preserves polishes', () async {
    final now = DateTime.now();
    final trayId = await dbHelper.insertTray(
      PolishTray(name: 'Tray A', createdAt: now),
    );

    final idA = await dbHelper.insertPolish(
      NailPolish(
        name: 'Lack A',
        trayId: trayId,
        trayRow: 0,
        trayCol: 0,
        createdAt: now,
        updatedAt: now,
      ),
    );
    final idB = await dbHelper.insertPolish(
      NailPolish(
        name: 'Lack B',
        trayId: trayId,
        trayRow: 2,
        trayCol: 4,
        createdAt: now,
        updatedAt: now,
      ),
    );

    // Swap A (0,0) onto B's slot (2,4)
    await dbHelper.moveOrSwapPolishToSlot(
      polishId: idA,
      targetTrayId: trayId,
      targetRow: 2,
      targetCol: 4,
    );

    final afterSwap = await dbHelper.getAllPolishes();
    final a = afterSwap.firstWhere((p) => p.id == idA);
    final b = afterSwap.firstWhere((p) => p.id == idB);
    expect(a.trayRow, 2);
    expect(a.trayCol, 4);
    expect(b.trayRow, 0);
    expect(b.trayCol, 0);

    // Delete tray -> polishes remain in collection with null tray slot
    await dbHelper.deleteTray(trayId);
    final afterDelete = await dbHelper.getAllPolishes();
    expect(afterDelete.length, 2);
    expect(afterDelete.every((p) => !p.hasTraySlot), isTrue);
  });

  test('moveWishlistToCollection transfers polish and assigns tray slot', () async {
    final now = DateTime.now();
    final trayId = await dbHelper.insertTray(
      PolishTray(name: 'Tray Holo', createdAt: now),
    );
    final wishId = await dbHelper.insertPolish(
      NailPolish(
        name: 'Holo Taco Linear',
        brand: 'Holo Taco',
        isWishlist: true,
        finish: PolishFinish.holo,
        createdAt: now,
        updatedAt: now,
      ),
    );

    await dbHelper.moveWishlistToCollection(
      polishId: wishId,
      trayId: trayId,
      row: 1,
      col: 2,
    );

    final polishes = await dbHelper.getAllPolishes();
    final moved = polishes.single;
    expect(moved.isWishlist, isFalse);
    expect(moved.purchaseDate, isNotNull);
    expect(moved.trayId, trayId);
    expect(moved.trayRow, 1);
    expect(moved.trayCol, 2);
  });

  test('seeds starter links and supports CRUD for saved_links', () async {
    final initial = await dbHelper.getAllSavedLinks();
    expect(initial.length, greaterThanOrEqualTo(10));

    final customId = await dbHelper.insertSavedLink(
      SavedLink(
        title: 'Mein Lieblingsshop',
        url: 'https://example.com/nagellack',
        category: LinkCategory.shop,
        description: 'Tolle Auswahl',
        createdAt: DateTime.now(),
      ),
    );

    final afterInsert = await dbHelper.getAllSavedLinks();
    final inserted = afterInsert.firstWhere((l) => l.id == customId);
    expect(inserted.title, 'Mein Lieblingsshop');

    await dbHelper.updateSavedLink(inserted.copyWith(title: 'Shop Update'));
    final afterUpdate = await dbHelper.getAllSavedLinks();
    expect(
      afterUpdate.firstWhere((l) => l.id == customId).title,
      'Shop Update',
    );

    await dbHelper.deleteSavedLink(customId);
    final afterDelete = await dbHelper.getAllSavedLinks();
    expect(afterDelete.any((l) => l.id == customId), isFalse);
  });

  test('persists ProductType and NailCombo links with cascade delete', () async {
    final now = DateTime.now();
    final baseId = await dbHelper.insertPolish(
      NailPolish(
        name: 'Strong Start',
        brand: 'essie',
        itemType: ProductType.baseCoat,
        finish: PolishFinish.baseCoat,
        createdAt: now,
        updatedAt: now,
      ),
    );
    final colorId = await dbHelper.insertPolish(
      NailPolish(
        name: 'Bordeaux',
        brand: 'essie',
        itemType: ProductType.colorPolish,
        colorHex: '#6E1423',
        createdAt: now,
        updatedAt: now,
      ),
    );
    final pearlsId = await dbHelper.insertPolish(
      NailPolish(
        name: 'Halbperlen Gold',
        brand: 'Nail-Art',
        itemType: ProductType.pearlsAndGems,
        finish: PolishFinish.shimmer,
        createdAt: now,
        updatedAt: now,
      ),
    );

    final loaded = await dbHelper.getAllPolishes();
    expect(
      loaded.firstWhere((p) => p.id == baseId).itemType,
      ProductType.baseCoat,
    );
    expect(
      loaded.firstWhere((p) => p.id == pearlsId).itemType,
      ProductType.pearlsAndGems,
    );

    final comboId = await dbHelper.saveCombo(
      NailCombo(
        name: 'Turnier-Bordeaux mit Perlen',
        occasion: 'Standard-Turnier',
        notes: 'Ringfinger mit Gold-Halbperlen',
        rating: 5,
        items: [
          NailComboItem(polishId: baseId, role: ComboRole.baseCoat, sortOrder: 0),
          NailComboItem(
            polishId: colorId,
            role: ComboRole.mainColor,
            sortOrder: 1,
            layerNote: '2 Schichten',
          ),
          NailComboItem(
            polishId: pearlsId,
            role: ComboRole.extra,
            sortOrder: 2,
            layerNote: 'Ringfinger',
          ),
        ],
        createdAt: now,
        updatedAt: now,
      ),
    );

    final combos = await dbHelper.getAllCombos();
    expect(combos.length, 1);
    expect(combos.first.id, comboId);
    expect(combos.first.items.length, 3);
    expect(combos.first.items[1].layerNote, '2 Schichten');

    // Deleting one linked product removes only that combo item via ON DELETE CASCADE
    await dbHelper.deletePolish(pearlsId);
    final combosAfterDelete = await dbHelper.getAllCombos();
    expect(combosAfterDelete.single.items.length, 2);

    await dbHelper.deleteCombo(comboId);
    expect(await dbHelper.getAllCombos(), isEmpty);
  });

  test('ProductUrlImporterService parses URL hints, JSON-LD and product types', () {
    final uri = Uri.parse(
      'https://www.dm.de/essie-nagellack-50-bordeaux-p3600531591953.html',
    );
    final hints = ProductUrlImporterService.parseHintsFromUrl(uri);
    expect(hints.brand, 'Essie');
    expect(hints.barcode, '3600531591953');
    expect(hints.colorNumber, '50');

    const sampleHtml = '''
      <html>
        <head>
          <meta property="og:image" content="/img/bordeaux-hand.jpg" />
          <script type="application/ld+json">
          {
            "@context": "https://schema.org",
            "@type": "Product",
            "name": "essie Nagellack 50 Bordeaux",
            "brand": {"@type": "Brand", "name": "essie"},
            "gtin13": "3600531591953",
            "image": ["https://cdn.example.com/bottle.jpg", "https://cdn.example.com/nails.jpg"],
            "offers": {"@type": "Offer", "price": "8.95"}
          }
          </script>
        </head>
      </html>
    ''';
    final parsed = ProductUrlImporterService.parseHtmlMetadata(
      sampleHtml,
      baseUri: uri,
    );
    expect(parsed.name, 'essie Nagellack 50 Bordeaux');
    expect(parsed.brand, 'essie');
    expect(parsed.barcode, '3600531591953');
    expect(parsed.price, 8.95);
    expect(parsed.imageUrls.length, 3);

    expect(
      ProductUrlImporterService.inferProductType('essie Strong Start Unterlack Base Coat'),
      ProductType.baseCoat,
    );
    expect(
      ProductUrlImporterService.inferProductType('3D Gold Nagelsticker & Wraps'),
      ProductType.stickers,
    );
    expect(
      ProductUrlImporterService.inferProductType('Mirror Chrome Puder Pigment'),
      ProductType.powder,
    );
    expect(
      ProductUrlImporterService.inferProductType('Nail-Art Strass & Halbperlen'),
      ProductType.pearlsAndGems,
    );
    expect(
      ProductUrlImporterService.inferFinish('Holo Taco Linear Holo Glitter'),
      PolishFinish.holo,
    );

    // Shopify JSON parser (Holo Taco, Mooncat, Cirque Colors, etc.)
    const shopifySample = '''
      {
        "product": {
          "title": "One-Coat Black",
          "vendor": "Holo Taco",
          "product_type": "Nail Polish",
          "tags": "color:black, finish:creme, nail-polish",
          "variants": [{"price": "13.50", "barcode": ""}],
          "images": [
            {"src": "https://cdn.shopify.com/HT-Bottle-One-CoatBlack.jpg"},
            {"src": "https://cdn.shopify.com/alt01.png"},
            {"src": "https://cdn.shopify.com/alt02.png"},
            {"src": "https://cdn.shopify.com/holotaco-hand-w-bottle-zoom.jpg"},
            {"src": "https://cdn.shopify.com/holotaco-swatch-one-coat-black.jpg"}
          ]
        }
      }
    ''';
    final shopify = ProductUrlImporterService.parseShopifyProductJson(
      shopifySample,
    );
    expect(shopify, isNotNull);
    expect(shopify!.name, 'One-Coat Black');
    expect(shopify.brand, 'Holo Taco');
    expect(shopify.price, 13.50);
    final picked = ProductUrlImporterService.selectBestGalleryUrls(
      shopify.imageUrls,
    );
    expect(picked[0], contains('Bottle'));
    expect(picked[1], contains('hand'));
    expect(picked[2], contains('swatch'));

    // Host-based brand detection for Holo Taco URLs
    final htUri = Uri.parse('https://www.holotaco.com/products/one-coat-black');
    final htHints = ProductUrlImporterService.parseHintsFromUrl(htUri);
    expect(htHints.brand, 'Holo Taco');
    expect(htHints.name, 'One Coat Black');

    // WebView extraction payload + USD currency parsing
    const webPayload = r'''
      {
        "url": "https://www.holotaco.com/products/one-coat-black",
        "title": "One-Coat Black | Holo Taco",
        "currency": "USD",
        "visiblePrice": "$13.50",
        "jsonLd": [],
        "meta": {"og:site_name": "Holo Taco"},
        "images": ["https://cdn.shopify.com/HT-Bottle-One-CoatBlack.jpg"],
        "shopifyJson": "{\"product\":{\"title\":\"One-Coat Black\",\"vendor\":\"Holo Taco\",\"product_type\":\"Nail Polish\",\"tags\":\"finish:creme\",\"variants\":[{\"price\":\"13.50\"}],\"images\":[{\"src\":\"https://cdn.shopify.com/HT-Bottle-One-CoatBlack.jpg\"}]}}"
      }
    ''';
    final webParsed = ProductUrlImporterService.parseWebViewExtractionPayload(
      webPayload,
      baseUri: htUri,
    );
    expect(webParsed, isNotNull);
    expect(webParsed!.currency, 'USD');
    expect(webParsed.price, 13.50);
    expect(webParsed.shopifyJson, isNotNull);

    // Holo Taco creme finish should NOT be misclassified as holo because of brand name
    expect(
      ProductUrlImporterService.inferFinish('Holo Taco One-Coat Black finish:creme'),
      PolishFinish.creme,
    );
    expect(
      ProductUrlImporterService.inferFinish('Holo Taco Fifty Shades of Greige Linear Holo'),
      PolishFinish.holo,
    );

    // Ensure "Teal No Lies" is not misread as color number "LIES"
    expect(
      ProductUrlImporterService.extractColorNumber('Teal No Lies (Birthday Gift)'),
      isNull,
    );
    expect(
      ProductUrlImporterService.extractColorNumber('essie No. 50 Bordeaux'),
      '50',
    );
    // Ensure Shopify _1080x and base bottle URLs deduplicate cleanly
    final deduped = ProductUrlImporterService.selectBestGalleryUrls([
      'https://www.holotaco.com/cdn/shop/files/HT-Bottle-TealNoLies-Black_65d952a1_1080x.jpg?v=1',
      'https://www.holotaco.com/cdn/shop/files/HT-Bottle-TealNoLies-Black_65d952a1.jpg?v=1',
      'https://cdn.shopify.com/s/files/1/files/HT-RoyaltyCustom-PDPs-TealNoLies-hand2.jpg?v=1',
    ]);
    expect(deduped.length, 2);
  });

  test('CurrencyConverterService normalizes currencies and infers Holo Taco USD', () {
    expect(CurrencyConverterService.normalizeCurrencyCode('\$'), 'USD');
    expect(CurrencyConverterService.normalizeCurrencyCode('€'), 'EUR');
    expect(CurrencyConverterService.normalizeCurrencyCode('£'), 'GBP');
    expect(
      CurrencyConverterService.inferCurrencyFromHost('www.holotaco.com'),
      'USD',
    );
    expect(
      CurrencyConverterService.inferCurrencyFromHost('www.dm.de'),
      'EUR',
    );

    const sample = CurrencyConversionResult(
      originalAmount: 13.50,
      originalCurrency: 'USD',
      eurAmount: 12.75,
      rate: 0.9447,
      isLiveRate: true,
    );
    expect(sample.wasConverted, isTrue);
    expect(sample.shortGermanSummary, '13,50 \$ → 12,75 €');
  });
}
