class PolishTray {
  const PolishTray({
    this.id,
    required this.name,
    this.description = '',
    this.sortOrder = 0,
    required this.createdAt,
  });

  static const int rows = 3;
  static const int cols = 5;
  static const int capacity = rows * cols;

  final int? id;
  final String name;
  final String description;
  final int sortOrder;
  final DateTime createdAt;

  PolishTray copyWith({
    int? id,
    String? name,
    String? description,
    int? sortOrder,
    DateTime? createdAt,
  }) {
    return PolishTray(
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
      sortOrder: sortOrder ?? this.sortOrder,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, Object?> toMap() {
    return {
      if (id != null) 'id': id,
      'name': name.trim(),
      'description': description.trim(),
      'sort_order': sortOrder,
      'created_at': createdAt.toIso8601String(),
    };
  }

  factory PolishTray.fromMap(Map<String, Object?> map) {
    return PolishTray(
      id: map['id'] as int?,
      name: (map['name'] as String?) ?? 'Tray',
      description: (map['description'] as String?) ?? '',
      sortOrder: (map['sort_order'] as int?) ?? 0,
      createdAt:
          DateTime.tryParse((map['created_at'] as String?) ?? '') ??
          DateTime.now(),
    );
  }
}
