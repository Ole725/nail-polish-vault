import 'dart:io';

import 'package:flutter/foundation.dart';

import '../models/nail_combo.dart';
import '../models/nail_polish.dart';
import '../models/polish_tray.dart';
import '../models/saved_link.dart';
import '../services/photo_storage_service.dart';
import '../theme/app_theme.dart';
import 'database_helper.dart';

class VaultController extends ChangeNotifier {
  VaultController({
    DatabaseHelper? databaseHelper,
    PhotoStorageService? photoStorageService,
  }) : _db = databaseHelper ?? DatabaseHelper(),
       _photoStorage = photoStorageService ?? PhotoStorageService();

  final DatabaseHelper _db;
  final PhotoStorageService _photoStorage;

  List<NailPolish> _polishes = const [];
  List<PolishTray> _trays = const [];
  List<SavedLink> _savedLinks = const [];
  List<NailCombo> _combos = const [];
  String _photosDirPath = '';
  bool _isLoading = true;
  AppAccentTheme _accentTheme = AppAccentTheme.crimson;

  DatabaseHelper get db => _db;
  PhotoStorageService get photoStorage => _photoStorage;
  bool get isLoading => _isLoading;
  String get photosDirPath => _photosDirPath;
  AppAccentTheme get accentTheme => _accentTheme;

  List<NailPolish> get allPolishes => _polishes;
  List<PolishTray> get trays => _trays;
  List<SavedLink> get savedLinks => _savedLinks;
  List<NailCombo> get combos => _combos;

  NailCombo? comboById(int? comboId) {
    if (comboId == null) return null;
    for (final c in _combos) {
      if (c.id == comboId) return c;
    }
    return null;
  }

  List<NailCombo> combosForPolish(int? polishId) {
    if (polishId == null) return const [];
    return _combos
        .where((c) => c.items.any((item) => item.polishId == polishId))
        .toList();
  }

  List<NailPolish> get collectionPolishes =>
      _polishes.where((p) => !p.isWishlist).toList();

  List<NailPolish> get wishlistPolishes =>
      _polishes.where((p) => p.isWishlist).toList();

  List<NailPolish> get unassignedCollectionPolishes =>
      _polishes.where((p) => !p.isWishlist && !p.hasTraySlot).toList();

  List<String> get distinctCollectionBrands {
    final brands = collectionPolishes
        .map((p) => p.brand.trim())
        .where((b) => b.isNotEmpty)
        .toSet()
        .toList();
    brands.sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
    return brands;
  }

  PolishTray? trayById(int? trayId) {
    if (trayId == null) return null;
    for (final tray in _trays) {
      if (tray.id == trayId) return tray;
    }
    return null;
  }

  NailPolish? polishById(int? polishId) {
    if (polishId == null) return null;
    for (final polish in _polishes) {
      if (polish.id == polishId) return polish;
    }
    return null;
  }

  NailPolish? polishAtSlot(int trayId, int row, int col) {
    for (final polish in _polishes) {
      if (!polish.isWishlist &&
          polish.trayId == trayId &&
          polish.trayRow == row &&
          polish.trayCol == col) {
        return polish;
      }
    }
    return null;
  }

  int occupiedCountForTray(int trayId) {
    return _polishes
        .where((p) => !p.isWishlist && p.trayId == trayId && p.hasTraySlot)
        .length;
  }

  String? trayLocationLabelForPolish(NailPolish polish) {
    if (!polish.hasTraySlot) return null;
    final tray = trayById(polish.trayId);
    if (tray == null) return null;
    return '${tray.name} · ${polish.shortSlotCode}';
  }

  File? resolvePhotoFile(String? filename) {
    if (_photosDirPath.isEmpty) return null;
    return _photoStorage.resolvePhotoFile(_photosDirPath, filename);
  }

  Future<void> initialize() async {
    _isLoading = true;
    notifyListeners();
    try {
      final dir = await _photoStorage.getPhotosDirectory();
      _photosDirPath = dir.path;
      await reloadAll();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> reloadAll() async {
    final results = await Future.wait([
      _db.getAllPolishes(),
      _db.getAllTrays(),
      _db.getSetting('accent_theme'),
      _db.getAllSavedLinks(),
      _db.getAllCombos(),
    ]);
    _polishes = results[0] as List<NailPolish>;
    _trays = results[1] as List<PolishTray>;
    _accentTheme = AppAccentTheme.fromKey(results[2] as String?);
    _savedLinks = results[3] as List<SavedLink>;
    _combos = results[4] as List<NailCombo>;
    notifyListeners();
  }

  Future<int> saveCombo(NailCombo combo, {NailCombo? previous}) async {
    final id = await _db.saveCombo(combo);
    if (previous != null &&
        previous.photoFilename != null &&
        previous.photoFilename != combo.photoFilename) {
      await _photoStorage.deletePhoto(previous.photoFilename);
    }
    await reloadAll();
    return id;
  }

  Future<void> deleteCombo(NailCombo combo) async {
    if (combo.id == null) return;
    await _db.deleteCombo(combo.id!);
    if (combo.photoFilename != null) {
      await _photoStorage.deletePhoto(combo.photoFilename);
    }
    await reloadAll();
  }

  Future<void> saveLink(SavedLink link) async {
    if (link.id == null) {
      await _db.insertSavedLink(link);
    } else {
      await _db.updateSavedLink(link);
    }
    await reloadAll();
  }

  Future<void> deleteLink(int linkId) async {
    await _db.deleteSavedLink(linkId);
    await reloadAll();
  }

  Future<void> setAccentTheme(AppAccentTheme theme) async {
    if (_accentTheme == theme) return;
    _accentTheme = theme;
    notifyListeners();
    await _db.setSetting('accent_theme', theme.name);
  }

  Future<int> savePolish(NailPolish polish, {NailPolish? previous}) async {
    final int savedId;
    if (polish.id == null) {
      savedId = await _db.insertPolish(polish);
    } else {
      await _db.updatePolish(polish);
      savedId = polish.id!;
    }

    if (previous != null) {
      final currentPhotos = polish.allPhotoFilenames.toSet();
      for (final oldPhoto in previous.allPhotoFilenames) {
        if (!currentPhotos.contains(oldPhoto)) {
          await _photoStorage.deletePhoto(oldPhoto);
        }
      }
    }

    await reloadAll();
    return savedId;
  }

  Future<void> deletePolish(NailPolish polish) async {
    if (polish.id == null) return;
    await _db.deletePolish(polish.id!);
    for (final file in polish.allPhotoFilenames) {
      await _photoStorage.deletePhoto(file);
    }
    await reloadAll();
  }

  Future<List<DuplicateCheckResult>> checkBarcodeDuplicates(
    String barcode, {
    int? excludePolishId,
  }) {
    return _db.findDuplicatesByBarcode(
      barcode,
      excludePolishId: excludePolishId,
    );
  }

  Future<int> addTray({required String name, String description = ''}) async {
    final tray = PolishTray(
      name: name.trim(),
      description: description.trim(),
      sortOrder: _trays.length,
      createdAt: DateTime.now(),
    );
    final id = await _db.insertTray(tray);
    await reloadAll();
    return id;
  }

  Future<void> renameTray(
    PolishTray tray, {
    required String name,
    String description = '',
  }) async {
    await _db.updateTray(
      tray.copyWith(name: name.trim(), description: description.trim()),
    );
    await reloadAll();
  }

  Future<void> deleteTray(int trayId) async {
    await _db.deleteTray(trayId);
    await reloadAll();
  }

  Future<void> assignOrSwapSlot({
    required int polishId,
    required int trayId,
    required int row,
    required int col,
  }) async {
    await _db.moveOrSwapPolishToSlot(
      polishId: polishId,
      targetTrayId: trayId,
      targetRow: row,
      targetCol: col,
    );
    await reloadAll();
  }

  Future<void> removeFromSlot(int polishId) async {
    await _db.clearPolishSlot(polishId);
    await reloadAll();
  }

  Future<void> moveWishlistToCollection({
    required int polishId,
    DateTime? purchaseDate,
    int? trayId,
    int? row,
    int? col,
  }) async {
    await _db.moveWishlistToCollection(
      polishId: polishId,
      purchaseDate: purchaseDate,
      trayId: trayId,
      row: row,
      col: col,
    );
    await reloadAll();
  }
}
