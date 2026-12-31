import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nail_polish_vault/data/database_helper.dart';
import 'package:nail_polish_vault/data/vault_controller.dart';
import 'package:nail_polish_vault/main.dart';
import 'package:nail_polish_vault/services/photo_storage_service.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

class _TestPhotoStorageService extends PhotoStorageService {
  _TestPhotoStorageService(this._dir);
  final Directory _dir;

  @override
  Future<Directory> getPhotosDirectory() async => _dir;

  @override
  Future<PhotoStorageStats> getStorageStats() async =>
      const PhotoStorageStats(fileCount: 0, totalBytes: 0);
}

void main() {
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;

  testWidgets('App renders OLED dark 5-tab navigation shell, links, and wrapped', (
    WidgetTester tester,
  ) async {
    late Directory tempDir;
    late DatabaseHelper db;
    late VaultController controller;

    await tester.runAsync(() async {
      tempDir = await Directory.systemTemp.createTemp('vault_widget_test_');
      db = DatabaseHelper(
        customDbPath: p.join(tempDir.path, 'test.db'),
      );
      controller = VaultController(
        databaseHelper: db,
        photoStorageService: _TestPhotoStorageService(tempDir),
      );
      await controller.initialize();
    });

    addTearDown(() async {
      await tester.runAsync(() async {
        await db.close();
        controller.dispose();
        if (await tempDir.exists()) {
          await tempDir.delete(recursive: true);
        }
      });
    });

    await tester.pumpWidget(NailPolishVaultApp(controller: controller));
    await tester.pump();

    expect(find.text('Sammlung'), findsAtLeastNWidgets(1));
    expect(find.text('Trays'), findsOneWidget);
    expect(find.text('Wünsche'), findsOneWidget);
    expect(find.text('Links'), findsOneWidget);
    expect(find.text('Backup'), findsOneWidget);

    // Switch to Kombinationen view inside Sammlung
    await tester.tap(find.text('Kombinationen'));
    await tester.pumpAndSettle();
    expect(find.text('Deine Kombinationen & Looks'), findsOneWidget);
    expect(find.text('Neue Kombi'), findsOneWidget);

    // Switch back to Lacke & Zubehör
    await tester.tap(find.text('Lacke & Zubehör'));
    await tester.pumpAndSettle();
    expect(find.text('Typ'), findsOneWidget);

    // Open Neuer Lack form and verify URL import card is rendered
    await tester.tap(find.text('Neuer Lack'));
    await tester.pumpAndSettle();
    expect(find.text('AUS PRODUKT-URL IMPORTIEREN'), findsOneWidget);
    expect(find.text('Laden'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();

    // Open Collection Wrapped from Sammlung AppBar
    await tester.tap(find.byTooltip('Sammlungs-Rückblick & Teilen'));
    await tester.pumpAndSettle();
    expect(find.text('Sammlungs-Rückblick'), findsOneWidget);
    expect(find.text('Diese Karte als Bild teilen'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();

    // Trays tab + dialog lifecycle + 3x5 grid
    await tester.tap(find.text('Trays'));
    await tester.pumpAndSettle();
    expect(find.text('Trays (3×5 Raster)'), findsOneWidget);

    await tester.tap(find.text('Erstes Tray anlegen'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Abbrechen'));
    await tester.pumpAndSettle();

    await tester.runAsync(() => controller.addTray(name: 'Tray 1 – Rottöne'));
    await tester.pumpAndSettle();
    expect(find.text('Tray 1 – Rottöne'), findsOneWidget);
    expect(find.text('R1·F1'), findsOneWidget);
    expect(find.text('R3·F5'), findsOneWidget);

    // Wishlist tab
    await tester.tap(find.text('Wünsche'));
    await tester.pumpAndSettle();
    expect(find.text('Deine Wunschliste'), findsOneWidget);

    // Links & Knowledge tab (starter links seeded automatically!)
    await tester.tap(find.text('Links'));
    await tester.pumpAndSettle();
    expect(find.text('Links & Wissen'), findsOneWidget);
    expect(find.text('dm – Nagellack'), findsOneWidget);

    // Backup / Settings tab
    await tester.tap(find.text('Backup'));
    await tester.pumpAndSettle();
    expect(find.text('Einstellungen & Backup'), findsOneWidget);
    expect(find.text('Sammlungs-Rückblick ansehen & teilen'), findsOneWidget);
    await tester.scrollUntilVisible(find.byIcon(Icons.archive_outlined), 200);
    expect(find.byIcon(Icons.archive_outlined), findsOneWidget);
  });
}
