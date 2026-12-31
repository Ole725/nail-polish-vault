import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../models/nail_combo.dart';
import '../models/nail_polish.dart';
import '../models/polish_tray.dart';
import '../models/saved_link.dart';

class DuplicateCheckResult {
  const DuplicateCheckResult({
    required this.polish,
    this.trayName,
  });

  final NailPolish polish;
  final String? trayName;

  String get locationSummary {
    if (polish.isWishlist) {
      return 'Auf deiner Wunschliste';
    }
    if (polish.hasTraySlot && trayName != null) {
      return '$trayName · ${polish.readableSlotLabel}';
    }
    return 'In deiner Sammlung (noch keinem Tray zugewiesen)';
  }
}

class DatabaseHelper {
  DatabaseHelper({this.customDbPath});

  static const String databaseFileName = 'nail_polish_vault.db';
  static const int _databaseVersion = 4;

  final String? customDbPath;
  Database? _database;

  Future<String> getDatabasePath() async {
    if (customDbPath != null) return customDbPath!;
    final dbDir = await getDatabasesPath();
    return p.join(dbDir, databaseFileName);
  }

  Future<Database> get database async {
    if (_database != null && _database!.isOpen) {
      return _database!;
    }
    final dbPath = await getDatabasePath();
    _database = await openDatabase(
      dbPath,
      version: _databaseVersion,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
    return _database!;
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await db.execute('''
        CREATE TABLE IF NOT EXISTS app_settings (
          key TEXT PRIMARY KEY,
          value TEXT NOT NULL
        )
      ''');
    }
    if (oldVersion < 3) {
      await _createSavedLinksTable(db);
    }
    if (oldVersion < 4) {
      final cols = await db.rawQuery('PRAGMA table_info(polishes)');
      final hasItemType = cols.any((c) => c['name'] == 'item_type');
      if (!hasItemType) {
        await db.execute(
          "ALTER TABLE polishes ADD COLUMN item_type TEXT NOT NULL DEFAULT 'colorPolish'",
        );
      }
      await _createCombosTables(db);
    }
  }

  Future<void> _createCombosTables(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS nail_combos (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        occasion TEXT NOT NULL DEFAULT '',
        notes TEXT NOT NULL DEFAULT '',
        rating INTEGER NOT NULL DEFAULT 0,
        photo_filename TEXT,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS nail_combo_items (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        combo_id INTEGER NOT NULL REFERENCES nail_combos(id) ON DELETE CASCADE,
        polish_id INTEGER NOT NULL REFERENCES polishes(id) ON DELETE CASCADE,
        role TEXT NOT NULL DEFAULT 'mainColor',
        sort_order INTEGER NOT NULL DEFAULT 0,
        layer_note TEXT NOT NULL DEFAULT ''
      )
    ''');

    await db.execute('''
      CREATE INDEX IF NOT EXISTS idx_combo_items_combo
      ON nail_combo_items(combo_id)
    ''');

    await db.execute('''
      CREATE INDEX IF NOT EXISTS idx_combo_items_polish
      ON nail_combo_items(polish_id)
    ''');
  }

  Future<void> _createSavedLinksTable(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS saved_links (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        title TEXT NOT NULL,
        url TEXT NOT NULL,
        category TEXT NOT NULL DEFAULT 'shop',
        description TEXT NOT NULL DEFAULT '',
        created_at TEXT NOT NULL
      )
    ''');

    final existing = await db.rawQuery('SELECT COUNT(*) AS cnt FROM saved_links');
    final count = (existing.first['cnt'] as int?) ?? 0;
    if (count == 0) {
      for (final link in SavedLink.defaultStarterLinks()) {
        await db.insert('saved_links', link.toMap());
      }
    }
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE trays (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        description TEXT NOT NULL DEFAULT '',
        sort_order INTEGER NOT NULL DEFAULT 0,
        created_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE polishes (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        brand TEXT NOT NULL DEFAULT '',
        color_number TEXT NOT NULL DEFAULT '',
        barcode TEXT,
        item_type TEXT NOT NULL DEFAULT 'colorPolish',
        is_wishlist INTEGER NOT NULL DEFAULT 0,
        purchase_date TEXT,
        price REAL,
        shop_links TEXT NOT NULL DEFAULT '[]',
        color_hex TEXT NOT NULL DEFAULT '#8C142B',
        color_family TEXT NOT NULL DEFAULT 'red',
        finish TEXT NOT NULL DEFAULT 'creme',
        fill_level TEXT NOT NULL DEFAULT 'full',
        condition TEXT NOT NULL DEFAULT 'good',
        opacity_coats INTEGER NOT NULL DEFAULT 2,
        rating INTEGER NOT NULL DEFAULT 0,
        notes TEXT NOT NULL DEFAULT '',
        tray_id INTEGER REFERENCES trays(id) ON DELETE SET NULL,
        tray_row INTEGER,
        tray_col INTEGER,
        photo_bottle TEXT,
        photo_swatch TEXT,
        photo_nails TEXT,
        photo_custom TEXT,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE UNIQUE INDEX idx_polishes_tray_slot
      ON polishes(tray_id, tray_row, tray_col)
      WHERE tray_id IS NOT NULL AND tray_row IS NOT NULL AND tray_col IS NOT NULL
    ''');

    await db.execute('''
      CREATE INDEX idx_polishes_barcode
      ON polishes(barcode)
      WHERE barcode IS NOT NULL
    ''');

    await db.execute('''
      CREATE INDEX idx_polishes_wishlist
      ON polishes(is_wishlist)
    ''');

    await db.execute('''
      CREATE TABLE app_settings (
        key TEXT PRIMARY KEY,
        value TEXT NOT NULL
      )
    ''');

    await _createSavedLinksTable(db);
    await _createCombosTables(db);
  }

  // --- NAIL COMBOS / LOOKS ---

  Future<List<NailCombo>> getAllCombos() async {
    final db = await database;
    final comboRows = await db.query(
      'nail_combos',
      orderBy: 'updated_at DESC, id DESC',
    );
    if (comboRows.isEmpty) return const [];

    final itemRows = await db.query(
      'nail_combo_items',
      orderBy: 'sort_order ASC, id ASC',
    );
    final itemsByCombo = <int, List<NailComboItem>>{};
    for (final row in itemRows) {
      final item = NailComboItem.fromMap(row);
      final cid = item.comboId;
      if (cid != null) {
        itemsByCombo.putIfAbsent(cid, () => []).add(item);
      }
    }

    return comboRows.map((row) {
      final id = row['id'] as int;
      return NailCombo.fromMap(row, items: itemsByCombo[id] ?? const []);
    }).toList();
  }

  Future<int> saveCombo(NailCombo combo) async {
    final db = await database;
    return db.transaction((txn) async {
      final int comboId;
      if (combo.id == null) {
        comboId = await txn.insert('nail_combos', combo.toMap());
      } else {
        comboId = combo.id!;
        await txn.update(
          'nail_combos',
          combo.toMap(),
          where: 'id = ?',
          whereArgs: [comboId],
        );
        await txn.delete(
          'nail_combo_items',
          where: 'combo_id = ?',
          whereArgs: [comboId],
        );
      }

      for (int i = 0; i < combo.items.length; i++) {
        final item = combo.items[i].copyWith(
          id: null,
          comboId: comboId,
          sortOrder: i,
        );
        await txn.insert(
          'nail_combo_items',
          item.toMap(overrideComboId: comboId),
        );
      }
      return comboId;
    });
  }

  Future<void> deleteCombo(int comboId) async {
    final db = await database;
    await db.delete('nail_combos', where: 'id = ?', whereArgs: [comboId]);
  }

  // --- SAVED LINKS & KNOWLEDGE ---

  Future<List<SavedLink>> getAllSavedLinks() async {
    final db = await database;
    final rows = await db.query(
      'saved_links',
      orderBy:
          "CASE category WHEN 'shop' THEN 0 WHEN 'indie' THEN 1 WHEN 'knowledge' THEN 2 ELSE 3 END ASC, title COLLATE NOCASE ASC, id ASC",
    );
    return rows.map(SavedLink.fromMap).toList();
  }

  Future<int> insertSavedLink(SavedLink link) async {
    final db = await database;
    return db.insert('saved_links', link.toMap());
  }

  Future<void> updateSavedLink(SavedLink link) async {
    final db = await database;
    await db.update(
      'saved_links',
      link.toMap(),
      where: 'id = ?',
      whereArgs: [link.id],
    );
  }

  Future<void> deleteSavedLink(int linkId) async {
    final db = await database;
    await db.delete('saved_links', where: 'id = ?', whereArgs: [linkId]);
  }

  Future<String?> getSetting(String key) async {
    final db = await database;
    final rows = await db.query(
      'app_settings',
      where: 'key = ?',
      whereArgs: [key],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return rows.first['value'] as String?;
  }

  Future<void> setSetting(String key, String value) async {
    final db = await database;
    await db.insert(
      'app_settings',
      {'key': key, 'value': value},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> close() async {
    if (_database != null && _database!.isOpen) {
      await _database!.close();
    }
    _database = null;
  }

  // --- TRAYS ---

  Future<List<PolishTray>> getAllTrays() async {
    final db = await database;
    final rows = await db.query(
      'trays',
      orderBy: 'sort_order ASC, id ASC',
    );
    return rows.map(PolishTray.fromMap).toList();
  }

  Future<int> insertTray(PolishTray tray) async {
    final db = await database;
    return db.insert('trays', tray.toMap());
  }

  Future<void> updateTray(PolishTray tray) async {
    final db = await database;
    await db.update(
      'trays',
      tray.toMap(),
      where: 'id = ?',
      whereArgs: [tray.id],
    );
  }

  Future<void> deleteTray(int trayId) async {
    final db = await database;
    await db.transaction((txn) async {
      await txn.update(
        'polishes',
        {
          'tray_id': null,
          'tray_row': null,
          'tray_col': null,
          'updated_at': DateTime.now().toIso8601String(),
        },
        where: 'tray_id = ?',
        whereArgs: [trayId],
      );
      await txn.delete('trays', where: 'id = ?', whereArgs: [trayId]);
    });
  }

  // --- POLISHES ---

  Future<List<NailPolish>> getAllPolishes() async {
    final db = await database;
    final rows = await db.query(
      'polishes',
      orderBy: 'updated_at DESC, id DESC',
    );
    return rows.map(NailPolish.fromMap).toList();
  }

  Future<int> insertPolish(NailPolish polish) async {
    final db = await database;
    return db.transaction((txn) async {
      if (!polish.isWishlist && polish.hasTraySlot) {
        await txn.update(
          'polishes',
          {
            'tray_id': null,
            'tray_row': null,
            'tray_col': null,
            'updated_at': DateTime.now().toIso8601String(),
          },
          where: 'tray_id = ? AND tray_row = ? AND tray_col = ?',
          whereArgs: [polish.trayId, polish.trayRow, polish.trayCol],
        );
      }
      return txn.insert('polishes', polish.toMap());
    });
  }

  Future<void> updatePolish(NailPolish polish) async {
    final db = await database;
    await db.transaction((txn) async {
      if (!polish.isWishlist && polish.hasTraySlot) {
        await txn.update(
          'polishes',
          {
            'tray_id': null,
            'tray_row': null,
            'tray_col': null,
            'updated_at': DateTime.now().toIso8601String(),
          },
          where: 'tray_id = ? AND tray_row = ? AND tray_col = ? AND id != ?',
          whereArgs: [polish.trayId, polish.trayRow, polish.trayCol, polish.id],
        );
      }
      await txn.update(
        'polishes',
        polish.toMap(),
        where: 'id = ?',
        whereArgs: [polish.id],
      );
    });
  }

  Future<void> deletePolish(int polishId) async {
    final db = await database;
    await db.delete('polishes', where: 'id = ?', whereArgs: [polishId]);
  }

  Future<List<DuplicateCheckResult>> findDuplicatesByBarcode(
    String barcode, {
    int? excludePolishId,
  }) async {
    final normalized = barcode.trim();
    if (normalized.isEmpty) return const [];

    final db = await database;
    final whereParts = ['barcode = ?'];
    final whereArgs = <Object?>[normalized];
    if (excludePolishId != null) {
      whereParts.add('p.id != ?');
      whereArgs.add(excludePolishId);
    }

    final rows = await db.rawQuery('''
      SELECT p.*, t.name AS tray_name
      FROM polishes p
      LEFT JOIN trays t ON p.tray_id = t.id
      WHERE ${whereParts.join(' AND ')}
      ORDER BY p.is_wishlist ASC, p.updated_at DESC
    ''', whereArgs);

    return rows.map((row) {
      return DuplicateCheckResult(
        polish: NailPolish.fromMap(row),
        trayName: row['tray_name'] as String?,
      );
    }).toList();
  }

  /// Atomically places [polishId] into ([targetTrayId], [targetRow], [targetCol]).
  /// If another polish occupies the target slot and [polishId] came from another slot,
  /// both polishes swap positions. Otherwise the displaced polish becomes unassigned.
  Future<void> moveOrSwapPolishToSlot({
    required int polishId,
    required int targetTrayId,
    required int targetRow,
    required int targetCol,
  }) async {
    final db = await database;
    final now = DateTime.now().toIso8601String();

    await db.transaction((txn) async {
      final sourceRows = await txn.query(
        'polishes',
        where: 'id = ?',
        whereArgs: [polishId],
        limit: 1,
      );
      if (sourceRows.isEmpty) return;
      final source = NailPolish.fromMap(sourceRows.first);
      if (source.isWishlist) return;

      if (source.trayId == targetTrayId &&
          source.trayRow == targetRow &&
          source.trayCol == targetCol) {
        return;
      }

      final targetRows = await txn.query(
        'polishes',
        where: 'tray_id = ? AND tray_row = ? AND tray_col = ?',
        whereArgs: [targetTrayId, targetRow, targetCol],
        limit: 1,
      );
      final target = targetRows.isNotEmpty
          ? NailPolish.fromMap(targetRows.first)
          : null;

      // Temporarily clear both slots to avoid UNIQUE index collision during swap.
      await txn.update(
        'polishes',
        {
          'tray_id': null,
          'tray_row': null,
          'tray_col': null,
          'updated_at': now,
        },
        where: 'id = ?',
        whereArgs: [polishId],
      );

      if (target != null) {
        await txn.update(
          'polishes',
          {
            'tray_id': null,
            'tray_row': null,
            'tray_col': null,
            'updated_at': now,
          },
          where: 'id = ?',
          whereArgs: [target.id],
        );
      }

      // Place source in target slot.
      await txn.update(
        'polishes',
        {
          'tray_id': targetTrayId,
          'tray_row': targetRow,
          'tray_col': targetCol,
          'updated_at': now,
        },
        where: 'id = ?',
        whereArgs: [polishId],
      );

      // If source previously occupied a slot and target was occupied, swap target into source's old slot.
      if (target != null && source.hasTraySlot) {
        await txn.update(
          'polishes',
          {
            'tray_id': source.trayId,
            'tray_row': source.trayRow,
            'tray_col': source.trayCol,
            'updated_at': now,
          },
          where: 'id = ?',
          whereArgs: [target.id],
        );
      }
    });
  }

  Future<void> clearPolishSlot(int polishId) async {
    final db = await database;
    await db.update(
      'polishes',
      {
        'tray_id': null,
        'tray_row': null,
        'tray_col': null,
        'updated_at': DateTime.now().toIso8601String(),
      },
      where: 'id = ?',
      whereArgs: [polishId],
    );
  }

  Future<void> moveWishlistToCollection({
    required int polishId,
    DateTime? purchaseDate,
    int? trayId,
    int? row,
    int? col,
  }) async {
    final db = await database;
    final now = DateTime.now();
    await db.transaction((txn) async {
      if (trayId != null && row != null && col != null) {
        await txn.update(
          'polishes',
          {
            'tray_id': null,
            'tray_row': null,
            'tray_col': null,
            'updated_at': now.toIso8601String(),
          },
          where: 'tray_id = ? AND tray_row = ? AND tray_col = ?',
          whereArgs: [trayId, row, col],
        );
      }
      await txn.update(
        'polishes',
        {
          'is_wishlist': 0,
          'purchase_date': (purchaseDate ?? now).toIso8601String(),
          'tray_id': trayId,
          'tray_row': row,
          'tray_col': col,
          'updated_at': now.toIso8601String(),
        },
        where: 'id = ?',
        whereArgs: [polishId],
      );
    });
  }
}
