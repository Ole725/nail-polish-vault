import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:nail_polish_vault/data/database_helper.dart';
import 'package:nail_polish_vault/models/nail_polish.dart';
import 'package:nail_polish_vault/models/polish_tray.dart';
import 'package:nail_polish_vault/models/saved_link.dart';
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
}
