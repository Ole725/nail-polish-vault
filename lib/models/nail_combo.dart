import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

enum ComboRole {
  baseCoat('Unterlack / Base', Icons.layers_outlined, AppTheme.jewelSapphire),
  mainColor('Hauptfarbe', Icons.palette_outlined, AppTheme.jewelCrimson),
  accentColor('Akzentfarbe', Icons.brush_outlined, AppTheme.jewelPurple),
  topper('Effekt-Topper', Icons.auto_awesome_outlined, AppTheme.jewelGold),
  extra('Sticker / Puder / Perlen', Icons.diamond_outlined, AppTheme.jewelEmerald),
  topCoat('Überlack / Top Coat', Icons.shield_outlined, Color(0xFFB0BEC5));

  const ComboRole(this.label, this.icon, this.badgeColor);

  final String label;
  final IconData icon;
  final Color badgeColor;

  static ComboRole fromKey(String? key) {
    return ComboRole.values.firstWhere(
      (e) => e.name == key,
      orElse: () => ComboRole.mainColor,
    );
  }
}

class NailComboItem {
  const NailComboItem({
    this.id,
    this.comboId,
    required this.polishId,
    required this.role,
    this.sortOrder = 0,
    this.layerNote = '',
  });

  final int? id;
  final int? comboId;
  final int polishId;
  final ComboRole role;
  final int sortOrder;
  final String layerNote;

  NailComboItem copyWith({
    int? id,
    int? comboId,
    int? polishId,
    ComboRole? role,
    int? sortOrder,
    String? layerNote,
  }) {
    return NailComboItem(
      id: id ?? this.id,
      comboId: comboId ?? this.comboId,
      polishId: polishId ?? this.polishId,
      role: role ?? this.role,
      sortOrder: sortOrder ?? this.sortOrder,
      layerNote: layerNote ?? this.layerNote,
    );
  }

  Map<String, Object?> toMap({int? overrideComboId}) {
    return {
      if (id != null) 'id': id,
      'combo_id': overrideComboId ?? comboId,
      'polish_id': polishId,
      'role': role.name,
      'sort_order': sortOrder,
      'layer_note': layerNote.trim(),
    };
  }

  factory NailComboItem.fromMap(Map<String, Object?> map) {
    return NailComboItem(
      id: map['id'] as int?,
      comboId: map['combo_id'] as int?,
      polishId: map['polish_id'] as int,
      role: ComboRole.fromKey(map['role'] as String?),
      sortOrder: (map['sort_order'] as int?) ?? 0,
      layerNote: (map['layer_note'] as String?) ?? '',
    );
  }
}

class NailCombo {
  const NailCombo({
    this.id,
    required this.name,
    this.occasion = '',
    this.notes = '',
    this.rating = 0,
    this.photoFilename,
    this.items = const [],
    required this.createdAt,
    required this.updatedAt,
  });

  final int? id;
  final String name;
  final String occasion;
  final String notes;
  final int rating;
  final String? photoFilename;
  final List<NailComboItem> items;
  final DateTime createdAt;
  final DateTime updatedAt;

  NailCombo copyWith({
    int? id,
    String? name,
    String? occasion,
    String? notes,
    int? rating,
    String? photoFilename,
    bool clearPhoto = false,
    List<NailComboItem>? items,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return NailCombo(
      id: id ?? this.id,
      name: name ?? this.name,
      occasion: occasion ?? this.occasion,
      notes: notes ?? this.notes,
      rating: rating ?? this.rating,
      photoFilename: clearPhoto ? null : (photoFilename ?? this.photoFilename),
      items: items ?? this.items,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, Object?> toMap() {
    return {
      if (id != null) 'id': id,
      'name': name.trim(),
      'occasion': occasion.trim(),
      'notes': notes.trim(),
      'rating': rating.clamp(0, 5),
      'photo_filename': photoFilename,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }

  factory NailCombo.fromMap(
    Map<String, Object?> map, {
    List<NailComboItem> items = const [],
  }) {
    return NailCombo(
      id: map['id'] as int?,
      name: (map['name'] as String?) ?? '',
      occasion: (map['occasion'] as String?) ?? '',
      notes: (map['notes'] as String?) ?? '',
      rating: ((map['rating'] as int?) ?? 0).clamp(0, 5),
      photoFilename: map['photo_filename'] as String?,
      items: items,
      createdAt:
          DateTime.tryParse((map['created_at'] as String?) ?? '') ??
          DateTime.now(),
      updatedAt:
          DateTime.tryParse((map['updated_at'] as String?) ?? '') ??
          DateTime.now(),
    );
  }
}
