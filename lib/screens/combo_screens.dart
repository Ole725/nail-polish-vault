import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../data/vault_controller.dart';
import '../models/nail_combo.dart';
import '../models/nail_polish.dart';
import '../theme/app_theme.dart';
import '../widgets/color_swatch_dot.dart';
import 'polish_detail_screen.dart';

class ComboDetailScreen extends StatelessWidget {
  const ComboDetailScreen({
    super.key,
    required this.controller,
    required this.comboId,
  });

  final VaultController controller;
  final int comboId;

  Future<void> _confirmDelete(BuildContext context, NailCombo combo) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Kombination löschen?'),
        content: Text(
          '„${combo.name}“ wird gelöscht. Alle verknüpften Lacke & Zubehör-Artikel bleiben natürlich in deiner Sammlung erhalten.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Abbrechen'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppTheme.danger),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Löschen'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await controller.deleteCombo(combo);
      if (context.mounted) {
        Navigator.of(context).pop();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final combo = controller.comboById(comboId);
        if (combo == null) {
          return Scaffold(
            appBar: AppBar(),
            body: const Center(child: Text('Kombination nicht gefunden.')),
          );
        }

        final photoFile = controller.resolvePhotoFile(combo.photoFilename);
        final hasPhoto = photoFile != null && photoFile.existsSync();

        return Scaffold(
          appBar: AppBar(
            title: const Text('Kombination / Look'),
            actions: [
              IconButton(
                tooltip: 'Bearbeiten',
                icon: const Icon(Icons.edit_outlined),
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => ComboFormScreen(
                        controller: controller,
                        existingCombo: combo,
                      ),
                    ),
                  );
                },
              ),
              IconButton(
                tooltip: 'Löschen',
                icon: const Icon(Icons.delete_outline, color: AppTheme.danger),
                onPressed: () => _confirmDelete(context, combo),
              ),
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 36),
            children: [
              if (hasPhoto) ...[
                ClipRRect(
                  borderRadius: BorderRadius.circular(20),
                  child: AspectRatio(
                    aspectRatio: 1.35,
                    child: Image.file(photoFile, fit: BoxFit.cover),
                  ),
                ),
                const SizedBox(height: 16),
              ],
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        combo.name,
                        style: const TextStyle(
                          fontSize: 21,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          if (combo.occasion.isNotEmpty)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: Theme.of(
                                  context,
                                ).colorScheme.primaryContainer,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                combo.occasion,
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          if (combo.rating > 0)
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: List.generate(
                                5,
                                (i) => Icon(
                                  i < combo.rating
                                      ? Icons.star_rounded
                                      : Icons.star_outline_rounded,
                                  size: 18,
                                  color: i < combo.rating
                                      ? AppTheme.jewelGold
                                      : AppTheme.borderDark,
                                ),
                              ),
                            ),
                        ],
                      ),
                      if (combo.notes.isNotEmpty) ...[
                        const SizedBox(height: 12),
                        Text(
                          combo.notes,
                          style: const TextStyle(
                            color: AppTheme.textSecondary,
                            height: 1.45,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Text(
                'SCHICHTEN & VERKNÜPFTE PRODUKTE (${combo.items.length})',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.0,
                  color: AppTheme.textSecondary,
                ),
              ),
              const SizedBox(height: 10),
              if (combo.items.isEmpty)
                const Card(
                  child: Padding(
                    padding: EdgeInsets.all(16),
                    child: Text(
                      'Noch keine Lacke oder Extras verknüpft.',
                      style: TextStyle(color: AppTheme.textSecondary),
                    ),
                  ),
                )
              else
                ...combo.items.asMap().entries.map((entry) {
                  final stepNum = entry.key + 1;
                  final item = entry.value;
                  final polish = controller.polishById(item.polishId);
                  if (polish == null) return const SizedBox.shrink();
                  final loc = controller.trayLocationLabelForPolish(polish);

                  return Card(
                    margin: const EdgeInsets.only(bottom: 10),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                      side: BorderSide(
                        color: item.role.badgeColor.withValues(alpha: 0.45),
                      ),
                    ),
                    child: ListTile(
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 6,
                      ),
                      leading: ColorSwatchDot(
                        color: polish.color,
                        finish: polish.finish,
                        size: 46,
                        borderRadius: 12,
                      ),
                      title: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '$stepNum. ${item.role.label.toUpperCase()}',
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.8,
                              color: item.role.badgeColor,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            polish.brand.isNotEmpty
                                ? '${polish.brand} – ${polish.name}'
                                : polish.name,
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                        ],
                      ),
                      subtitle: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (item.layerNote.isNotEmpty)
                            Padding(
                              padding: const EdgeInsets.only(top: 3),
                              child: Text(
                                item.layerNote,
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: AppTheme.textPrimary,
                                ),
                              ),
                            ),
                          if (loc != null)
                            Padding(
                              padding: const EdgeInsets.only(top: 3),
                              child: Text(
                                loc,
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  color: AppTheme.textSecondary,
                                ),
                              ),
                            ),
                        ],
                      ),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () {
                        if (polish.id == null) return;
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => PolishDetailScreen(
                              controller: controller,
                              polishId: polish.id!,
                            ),
                          ),
                        );
                      },
                    ),
                  );
                }),
            ],
          ),
        );
      },
    );
  }
}

class ComboFormScreen extends StatefulWidget {
  const ComboFormScreen({
    super.key,
    required this.controller,
    this.existingCombo,
    this.initialPolish,
  });

  final VaultController controller;
  final NailCombo? existingCombo;
  final NailPolish? initialPolish;

  @override
  State<ComboFormScreen> createState() => _ComboFormScreenState();
}

class _ComboFormScreenState extends State<ComboFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameCtrl;
  late final TextEditingController _occasionCtrl;
  late final TextEditingController _notesCtrl;

  late int _rating;
  String? _photoFilename;
  late List<NailComboItem> _items;
  final List<String> _createdPhotos = [];
  bool _saved = false;
  bool _isSaving = false;

  static const _quickOccasions = [
    'Turnier',
    'Abend / Gala',
    'Alltag',
    'Training',
    'Festlich',
  ];

  @override
  void initState() {
    super.initState();
    final ex = widget.existingCombo;
    _nameCtrl = TextEditingController(text: ex?.name ?? '');
    _occasionCtrl = TextEditingController(text: ex?.occasion ?? '');
    _notesCtrl = TextEditingController(text: ex?.notes ?? '');
    _rating = ex?.rating ?? 0;
    _photoFilename = ex?.photoFilename;
    _items = List<NailComboItem>.from(ex?.items ?? const []);

    if (ex == null && widget.initialPolish?.id != null) {
      final p = widget.initialPolish!;
      final autoRole = switch (p.itemType) {
        ProductType.baseCoat => ComboRole.baseCoat,
        ProductType.topCoat => ComboRole.topCoat,
        ProductType.topper => ComboRole.topper,
        ProductType.stickers ||
        ProductType.powder ||
        ProductType.pearlsAndGems => ComboRole.extra,
        _ => ComboRole.mainColor,
      };
      _items.add(
        NailComboItem(polishId: p.id!, role: autoRole, sortOrder: 0),
      );
    }
  }

  @override
  void dispose() {
    if (!_saved) {
      for (final f in _createdPhotos) {
        widget.controller.photoStorage.deletePhoto(f);
      }
    }
    _nameCtrl.dispose();
    _occasionCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto(ImageSource source) async {
    final filename = await widget.controller.photoStorage.pickAndSavePhoto(
      source,
    );
    if (filename != null && mounted) {
      _createdPhotos.add(filename);
      setState(() => _photoFilename = filename);
    }
  }

  Future<void> _addLinkedProduct() async {
    final picked = await showModalBottomSheet<NailComboItem>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => _PickComboItemSheet(controller: widget.controller),
    );
    if (picked != null && mounted) {
      setState(() {
        _items.add(picked.copyWith(sortOrder: _items.length));
      });
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate() || _isSaving) return;
    if (_items.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Bitte verknüpfe mindestens einen Lack oder ein Extra.'),
        ),
      );
      return;
    }

    setState(() => _isSaving = true);
    try {
      final now = DateTime.now();
      final combo = NailCombo(
        id: widget.existingCombo?.id,
        name: _nameCtrl.text.trim(),
        occasion: _occasionCtrl.text.trim(),
        notes: _notesCtrl.text.trim(),
        rating: _rating,
        photoFilename: _photoFilename,
        items: _items,
        createdAt: widget.existingCombo?.createdAt ?? now,
        updatedAt: now,
      );
      await widget.controller.saveCombo(
        combo,
        previous: widget.existingCombo,
      );
      _saved = true;
      for (final f in _createdPhotos) {
        if (f != _photoFilename) {
          await widget.controller.photoStorage.deletePhoto(f);
        }
      }
      if (mounted) {
        Navigator.of(context).pop(true);
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final photoFile = widget.controller.resolvePhotoFile(_photoFilename);
    final hasPhoto = photoFile != null && photoFile.existsSync();

    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.existingCombo == null
              ? 'Neue Kombination'
              : 'Kombination bearbeiten',
        ),
        actions: [
          TextButton.icon(
            onPressed: _isSaving ? null : _save,
            icon: const Icon(Icons.check_rounded),
            label: const Text('Speichern'),
          ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 40),
          children: [
            TextFormField(
              controller: _nameCtrl,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Name der Kombination *',
                hintText: 'z. B. Turnier-Bordeaux + Gold-Topper',
              ),
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'Bitte Name eingeben' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _occasionCtrl,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Anlass / Stil (optional)',
                hintText: 'z. B. Standard-Turnier, Abend, Alltag',
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: _quickOccasions.map((tag) {
                return ActionChip(
                  label: Text(tag),
                  onPressed: () => setState(() => _occasionCtrl.text = tag),
                );
              }).toList(),
            ),
            const SizedBox(height: 20),

            // Linked items section
            Row(
              children: [
                const Text(
                  'VERKNÜPFTE LACKE & ZUBEHÖR',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.0,
                    color: AppTheme.textSecondary,
                  ),
                ),
                const Spacer(),
                FilledButton.icon(
                  onPressed: _addLinkedProduct,
                  icon: const Icon(Icons.add_rounded, size: 18),
                  label: const Text('Hinzufügen'),
                  style: FilledButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            if (_items.isEmpty)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    children: [
                      const Text(
                        'Kombiniere z. B. Unterlack + Farblack + Effekt-Topper + Sticker/Puder/Perlen + Überlack.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: AppTheme.textSecondary,
                          fontSize: 13,
                        ),
                      ),
                      const SizedBox(height: 12),
                      OutlinedButton.icon(
                        onPressed: _addLinkedProduct,
                        icon: const Icon(Icons.link_rounded),
                        label: const Text('Erstes Produkt verknüpfen'),
                      ),
                    ],
                  ),
                ),
              )
            else
              ..._items.asMap().entries.map((entry) {
                final idx = entry.key;
                final item = entry.value;
                final polish = widget.controller.polishById(item.polishId);
                if (polish == null) return const SizedBox.shrink();

                return Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  child: ListTile(
                    leading: ColorSwatchDot(
                      color: polish.color,
                      finish: polish.finish,
                      size: 40,
                      borderRadius: 10,
                    ),
                    title: Text(
                      '${idx + 1}. ${polish.brand.isNotEmpty ? "${polish.brand} – " : ""}${polish.name}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    subtitle: Text(
                      [
                        item.role.label,
                        if (item.layerNote.isNotEmpty) item.layerNote,
                      ].join(' · '),
                      style: TextStyle(
                        fontSize: 12,
                        color: item.role.badgeColor,
                      ),
                    ),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (idx > 0)
                          IconButton(
                            tooltip: 'Nach oben',
                            icon: const Icon(Icons.arrow_upward_rounded, size: 18),
                            onPressed: () {
                              setState(() {
                                final moved = _items.removeAt(idx);
                                _items.insert(idx - 1, moved);
                              });
                            },
                          ),
                        IconButton(
                          tooltip: 'Entfernen',
                          icon: const Icon(
                            Icons.close_rounded,
                            size: 18,
                            color: AppTheme.danger,
                          ),
                          onPressed: () => setState(() => _items.removeAt(idx)),
                        ),
                      ],
                    ),
                  ),
                );
              }),

            const SizedBox(height: 18),
            const Text(
              'BEWERTUNG',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.0,
                color: AppTheme.textSecondary,
              ),
            ),
            const SizedBox(height: 4),
            Row(
              children: List.generate(5, (i) {
                final v = i + 1;
                final active = v <= _rating;
                return IconButton(
                  onPressed: () => setState(() => _rating = _rating == v ? 0 : v),
                  icon: Icon(
                    active ? Icons.star_rounded : Icons.star_outline_rounded,
                    size: 32,
                    color: active ? AppTheme.jewelGold : AppTheme.textSecondary,
                  ),
                );
              }),
            ),
            const SizedBox(height: 10),
            TextFormField(
              controller: _notesCtrl,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'Notizen / Schichtenfolge',
                hintText:
                    'z. B. 1× Unterlack, 2× Bordeaux, Gold-Topper nur auf Ringfinger…',
              ),
            ),
            const SizedBox(height: 18),
            const Text(
              'LOOK-FOTO (OPTIONAL)',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.0,
                color: AppTheme.textSecondary,
              ),
            ),
            const SizedBox(height: 8),
            Card(
              clipBehavior: Clip.antiAlias,
              child: hasPhoto
                  ? Stack(
                      children: [
                        AspectRatio(
                          aspectRatio: 1.5,
                          child: Image.file(photoFile, fit: BoxFit.cover),
                        ),
                        Positioned(
                          top: 8,
                          right: 8,
                          child: IconButton.filled(
                            style: IconButton.styleFrom(
                              backgroundColor: Colors.black.withValues(alpha: 0.7),
                            ),
                            icon: const Icon(Icons.delete_outline, color: Colors.white),
                            onPressed: () => setState(() => _photoFilename = null),
                          ),
                        ),
                      ],
                    )
                  : Padding(
                      padding: const EdgeInsets.all(14),
                      child: Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: () => _pickPhoto(ImageSource.camera),
                              icon: const Icon(Icons.photo_camera_outlined),
                              label: const Text('Kamera'),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: () => _pickPhoto(ImageSource.gallery),
                              icon: const Icon(Icons.photo_library_outlined),
                              label: const Text('Galerie'),
                            ),
                          ),
                        ],
                      ),
                    ),
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: _isSaving ? null : _save,
              style: FilledButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 15),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              icon: const Icon(Icons.save_outlined),
              label: const Text(
                'Kombination speichern',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PickComboItemSheet extends StatefulWidget {
  const _PickComboItemSheet({required this.controller});

  final VaultController controller;

  @override
  State<_PickComboItemSheet> createState() => _PickComboItemSheetState();
}

class _PickComboItemSheetState extends State<_PickComboItemSheet> {
  ComboRole _selectedRole = ComboRole.mainColor;
  final TextEditingController _searchCtrl = TextEditingController();
  final TextEditingController _noteCtrl = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final all = widget.controller.collectionPolishes;
    final filtered = all.where((p) {
      if (_query.trim().isEmpty) return true;
      final hay = '${p.name} ${p.brand} ${p.itemType.label} ${p.finish.label}'
          .toLowerCase();
      return hay.contains(_query.trim().toLowerCase());
    }).toList();

    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.82,
      maxChildSize: 0.94,
      minChildSize: 0.5,
      builder: (_, scrollCtrl) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(bottom: 12),
                decoration: BoxDecoration(
                  color: AppTheme.borderDark,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const Text(
              'Produkt verknüpfen',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 10),
            const Text(
              'Rolle in der Kombination:',
              style: TextStyle(fontSize: 12, color: AppTheme.textSecondary),
            ),
            const SizedBox(height: 6),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: ComboRole.values.map((role) {
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(role.label),
                      selected: _selectedRole == role,
                      onSelected: (_) => setState(() => _selectedRole = role),
                    ),
                  );
                }).toList(),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _noteCtrl,
              decoration: const InputDecoration(
                labelText: 'Schicht-Notiz (optional)',
                hintText: 'z. B. 2 Schichten, nur Ringfinger',
                isDense: true,
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _searchCtrl,
              onChanged: (v) => setState(() => _query = v),
              decoration: const InputDecoration(
                hintText: 'Aus Sammlung suchen…',
                prefixIcon: Icon(Icons.search_rounded),
                isDense: true,
              ),
            ),
            const SizedBox(height: 10),
            Expanded(
              child: filtered.isEmpty
                  ? const Center(
                      child: Text(
                        'Keine Produkte in der Sammlung gefunden.',
                        style: TextStyle(color: AppTheme.textSecondary),
                      ),
                    )
                  : ListView.separated(
                      controller: scrollCtrl,
                      itemCount: filtered.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 6),
                      itemBuilder: (_, index) {
                        final polish = filtered[index];
                        return Card(
                          child: ListTile(
                            leading: ColorSwatchDot(
                              color: polish.color,
                              finish: polish.finish,
                              size: 40,
                            ),
                            title: Text(
                              polish.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            subtitle: Text(
                              [
                                if (polish.brand.isNotEmpty) polish.brand,
                                polish.itemType.label,
                                polish.finish.label,
                              ].join(' · '),
                              style: const TextStyle(fontSize: 12),
                            ),
                            onTap: () {
                              if (polish.id == null) return;
                              Navigator.of(context).pop(
                                NailComboItem(
                                  polishId: polish.id!,
                                  role: _selectedRole,
                                  layerNote: _noteCtrl.text.trim(),
                                ),
                              );
                            },
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
