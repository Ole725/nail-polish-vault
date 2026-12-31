import 'package:material_ui/material_ui.dart';

import '../data/vault_controller.dart';
import '../models/nail_combo.dart';
import '../models/nail_polish.dart';
import '../theme/app_theme.dart';
import '../widgets/color_swatch_dot.dart';
import '../widgets/polish_card.dart';
import 'barcode_scanner_screen.dart';
import 'collection_wrapped_screen.dart';
import 'combo_screens.dart';
import 'polish_detail_screen.dart';
import 'polish_form_screen.dart';

class CollectionScreen extends StatefulWidget {
  const CollectionScreen({
    super.key,
    required this.controller,
  });

  final VaultController controller;

  @override
  State<CollectionScreen> createState() => _CollectionScreenState();
}

class _CollectionScreenState extends State<CollectionScreen> {
  final TextEditingController _searchCtrl = TextEditingController();
  bool _showCombos = false;
  String _query = '';
  ProductType? _selectedType;
  ColorFamily? _selectedFamily;
  PolishFinish? _selectedFinish;
  String? _selectedBrand;
  PolishCondition? _selectedCondition;

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  bool get _hasActiveFilters =>
      _selectedType != null ||
      _selectedFamily != null ||
      _selectedFinish != null ||
      _selectedBrand != null ||
      _selectedCondition != null;

  void _clearFilters() {
    setState(() {
      _selectedType = null;
      _selectedFamily = null;
      _selectedFinish = null;
      _selectedBrand = null;
      _selectedCondition = null;
    });
  }

  List<NailPolish> _filtered(List<NailPolish> items) {
    final q = _query.trim().toLowerCase();
    return items.where((p) {
      if (_selectedType != null && p.itemType != _selectedType) {
        return false;
      }
      if (_selectedFamily != null && p.colorFamily != _selectedFamily) {
        return false;
      }
      if (_selectedFinish != null && p.finish != _selectedFinish) {
        return false;
      }
      if (_selectedBrand != null && p.brand.trim() != _selectedBrand) {
        return false;
      }
      if (_selectedCondition != null && p.condition != _selectedCondition) {
        return false;
      }
      if (q.isNotEmpty) {
        final haystack =
            '${p.name} ${p.brand} ${p.colorNumber} ${p.barcode ?? ""} ${p.notes} ${p.itemType.label} ${p.colorFamily.label} ${p.finish.label}'
                .toLowerCase();
        if (!haystack.contains(q)) return false;
      }
      return true;
    }).toList();
  }

  Future<void> _quickBarcodeLookup() async {
    final scanned = await Navigator.of(context).push<String>(
      MaterialPageRoute(builder: (_) => const BarcodeScannerScreen()),
    );
    if (scanned == null || scanned.trim().isEmpty || !mounted) return;

    final duplicates = await widget.controller.checkBarcodeDuplicates(
      scanned.trim(),
    );
    if (!mounted) return;

    if (duplicates.isNotEmpty) {
      final match = duplicates.first;
      await showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Row(
            children: [
              Icon(
                Icons.check_circle_outline,
                color: Theme.of(context).colorScheme.primary,
              ),
              const SizedBox(width: 8),
              const Expanded(child: Text('Lack gefunden!')),
            ],
          ),
          content: Row(
            children: [
              ColorSwatchDot(
                color: match.polish.color,
                finish: match.polish.finish,
                size: 46,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      match.polish.brand.isNotEmpty
                          ? '${match.polish.brand} – ${match.polish.name}'
                          : match.polish.name,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      match.locationSummary,
                      style: TextStyle(
                        fontSize: 13,
                        color: Theme.of(context).colorScheme.primary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Schließen'),
            ),
            if (match.polish.id != null)
              FilledButton(
                onPressed: () {
                  Navigator.pop(ctx);
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => PolishDetailScreen(
                        controller: widget.controller,
                        polishId: match.polish.id!,
                      ),
                    ),
                  );
                },
                child: const Text('Details öffnen'),
              ),
          ],
        ),
      );
    } else {
      final addNew = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Noch nicht in der Sammlung'),
          content: Text(
            'Barcode $scanned wurde noch nicht gespeichert. '
            'Möchtest du diesen Artikel jetzt anlegen?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Abbrechen'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Neu anlegen'),
            ),
          ],
        ),
      );
      if (addNew == true && mounted) {
        await Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => PolishFormScreen(
              controller: widget.controller,
              initialIsWishlist: false,
              initialBarcode: scanned.trim(),
            ),
          ),
        );
      }
    }
  }

  Future<void> _pickTypeFilter() async {
    final chosen = await showModalBottomSheet<ProductType?>(
      context: context,
      builder: (ctx) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 20),
          children: [
            const Text(
              'Nach Produkttyp filtern',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 10),
            ListTile(
              title: const Text('Alle Typen'),
              trailing: _selectedType == null
                  ? const Icon(Icons.check, color: Colors.white)
                  : null,
              onTap: () => Navigator.pop(ctx, null),
            ),
            ...ProductType.values.map(
              (t) => ListTile(
                leading: Icon(t.icon, size: 20, color: AppTheme.jewelEmerald),
                title: Text(t.label),
                trailing: _selectedType == t
                    ? const Icon(Icons.check, color: Colors.white)
                    : null,
                onTap: () => Navigator.pop(ctx, t),
              ),
            ),
          ],
        ),
      ),
    );
    if (mounted) {
      setState(() => _selectedType = chosen);
    }
  }

  Future<void> _pickColorFilter() async {
    final chosen = await showModalBottomSheet<ColorFamily?>(
      context: context,
      builder: (ctx) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 20),
          children: [
            const Text(
              'Nach Farbfamilie filtern',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 10),
            ListTile(
              title: const Text('Alle Farben'),
              trailing: _selectedFamily == null
                  ? const Icon(Icons.check, color: Colors.white)
                  : null,
              onTap: () => Navigator.pop(ctx, null),
            ),
            ...ColorFamily.values.map(
              (f) => ListTile(
                leading: Container(
                  width: 20,
                  height: 20,
                  decoration: BoxDecoration(
                    color: f.previewColor,
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white24),
                  ),
                ),
                title: Text(f.label),
                trailing: _selectedFamily == f
                    ? const Icon(Icons.check, color: Colors.white)
                    : null,
                onTap: () => Navigator.pop(ctx, f),
              ),
            ),
          ],
        ),
      ),
    );
    if (mounted) {
      setState(() => _selectedFamily = chosen);
    }
  }

  Future<void> _pickFinishFilter() async {
    final chosen = await showModalBottomSheet<PolishFinish?>(
      context: context,
      builder: (ctx) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 20),
          children: [
            const Text(
              'Nach Finish filtern',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 10),
            ListTile(
              title: const Text('Alle Finishes'),
              trailing: _selectedFinish == null
                  ? const Icon(Icons.check, color: Colors.white)
                  : null,
              onTap: () => Navigator.pop(ctx, null),
            ),
            ...PolishFinish.values.map(
              (f) => ListTile(
                title: Text(f.label),
                trailing: _selectedFinish == f
                    ? const Icon(Icons.check, color: Colors.white)
                    : null,
                onTap: () => Navigator.pop(ctx, f),
              ),
            ),
          ],
        ),
      ),
    );
    if (mounted) {
      setState(() => _selectedFinish = chosen);
    }
  }

  Future<void> _pickBrandFilter(List<String> brands) async {
    final chosen = await showModalBottomSheet<String?>(
      context: context,
      builder: (ctx) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 20),
          children: [
            const Text(
              'Nach Marke filtern',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 10),
            ListTile(
              title: const Text('Alle Marken'),
              trailing: _selectedBrand == null
                  ? const Icon(Icons.check, color: Colors.white)
                  : null,
              onTap: () => Navigator.pop(ctx, null),
            ),
            ...brands.map(
              (b) => ListTile(
                title: Text(b),
                trailing: _selectedBrand == b
                    ? const Icon(Icons.check, color: Colors.white)
                    : null,
                onTap: () => Navigator.pop(ctx, b),
              ),
            ),
          ],
        ),
      ),
    );
    if (mounted) {
      setState(() => _selectedBrand = chosen);
    }
  }

  Future<void> _pickConditionFilter() async {
    final chosen = await showModalBottomSheet<PolishCondition?>(
      context: context,
      builder: (ctx) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 20),
          children: [
            const Text(
              'Nach Zustand filtern',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 10),
            ListTile(
              title: const Text('Alle Zustände'),
              trailing: _selectedCondition == null
                  ? const Icon(Icons.check, color: Colors.white)
                  : null,
              onTap: () => Navigator.pop(ctx, null),
            ),
            ...PolishCondition.values.map(
              (c) => ListTile(
                title: Text(c.label),
                trailing: _selectedCondition == c
                    ? const Icon(Icons.check, color: Colors.white)
                    : null,
                onTap: () => Navigator.pop(ctx, c),
              ),
            ),
          ],
        ),
      ),
    );
    if (mounted) {
      setState(() => _selectedCondition = chosen);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final allOwned = widget.controller.collectionPolishes;
        final combos = widget.controller.combos;
        final brands = widget.controller.distinctCollectionBrands;
        if (_selectedBrand != null && !brands.contains(_selectedBrand)) {
          _selectedBrand = null;
        }
        final filtered = _filtered(allOwned);

        return Scaffold(
          appBar: AppBar(
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Sammlung'),
                Text(
                  '${allOwned.length} Artikel · ${combos.length} ${combos.length == 1 ? "Kombi" : "Kombis"}',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w400,
                    color: AppTheme.textSecondary,
                  ),
                ),
              ],
            ),
            actions: [
              IconButton(
                tooltip: 'Sammlungs-Rückblick & Teilen',
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => CollectionWrappedScreen(
                        controller: widget.controller,
                      ),
                    ),
                  );
                },
                icon: const Icon(
                  Icons.auto_awesome_rounded,
                  color: AppTheme.jewelGold,
                ),
              ),
              IconButton(
                tooltip: 'Barcode scannen & suchen',
                onPressed: _quickBarcodeLookup,
                icon: const Icon(Icons.qr_code_scanner_rounded),
              ),
            ],
          ),
          body: Column(
            children: [
              // View Switcher: Lacke & Zubehör vs Kombinationen
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
                child: SizedBox(
                  width: double.infinity,
                  child: SegmentedButton<bool>(
                    segments: const [
                      ButtonSegment(
                        value: false,
                        label: Text('Lacke & Zubehör'),
                        icon: Icon(Icons.palette_outlined, size: 17),
                      ),
                      ButtonSegment(
                        value: true,
                        label: Text('Kombinationen'),
                        icon: Icon(Icons.layers_outlined, size: 17),
                      ),
                    ],
                    selected: {_showCombos},
                    onSelectionChanged: (s) =>
                        setState(() => _showCombos = s.first),
                  ),
                ),
              ),
              if (_showCombos)
                Expanded(
                  child: _CombosListView(
                    controller: widget.controller,
                    combos: combos,
                    onCreateCombo: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) =>
                            ComboFormScreen(controller: widget.controller),
                      ),
                    ),
                  ),
                )
              else ...[
                // Search bar
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                  child: TextField(
                    controller: _searchCtrl,
                    onChanged: (v) => setState(() => _query = v),
                    decoration: InputDecoration(
                      hintText: 'Suchen nach Name, Marke, Typ, Sticker, EAN…',
                      prefixIcon: const Icon(Icons.search_rounded),
                      suffixIcon: _query.isNotEmpty
                          ? IconButton(
                              icon: const Icon(Icons.close_rounded, size: 18),
                              onPressed: () {
                                _searchCtrl.clear();
                                setState(() => _query = '');
                              },
                            )
                          : null,
                    ),
                  ),
                ),
                // Filter bar
                SizedBox(
                  height: 40,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    children: [
                      FilterChip(
                        label: Text(_selectedType?.label ?? 'Typ'),
                        selected: _selectedType != null,
                        onSelected: (_) => _pickTypeFilter(),
                      ),
                      const SizedBox(width: 8),
                      FilterChip(
                        label: Text(_selectedFamily?.label ?? 'Farbe'),
                        selected: _selectedFamily != null,
                        onSelected: (_) => _pickColorFilter(),
                      ),
                      const SizedBox(width: 8),
                      FilterChip(
                        label: Text(_selectedFinish?.label ?? 'Finish'),
                        selected: _selectedFinish != null,
                        onSelected: (_) => _pickFinishFilter(),
                      ),
                      const SizedBox(width: 8),
                      FilterChip(
                        label: Text(_selectedBrand ?? 'Marke'),
                        selected: _selectedBrand != null,
                        onSelected: brands.isEmpty
                            ? null
                            : (_) => _pickBrandFilter(brands),
                      ),
                      const SizedBox(width: 8),
                      FilterChip(
                        label: Text(_selectedCondition?.label ?? 'Zustand'),
                        selected: _selectedCondition != null,
                        onSelected: (_) => _pickConditionFilter(),
                      ),
                      if (_hasActiveFilters) ...[
                        const SizedBox(width: 8),
                        ActionChip(
                          avatar: const Icon(Icons.close_rounded, size: 16),
                          label: const Text('Zurücksetzen'),
                          onPressed: _clearFilters,
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                // List
                Expanded(
                  child: allOwned.isEmpty
                      ? _EmptyCollectionView(
                          onAdd: () => Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => PolishFormScreen(
                                controller: widget.controller,
                                initialIsWishlist: false,
                              ),
                            ),
                          ),
                        )
                      : filtered.isEmpty
                      ? Center(
                          child: Padding(
                            padding: const EdgeInsets.all(24),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.filter_list_off_rounded,
                                  size: 42,
                                  color: AppTheme.textSecondary,
                                ),
                                const SizedBox(height: 12),
                                const Text(
                                  'Keine Artikel passen zum Filter.',
                                  style: TextStyle(
                                    color: AppTheme.textSecondary,
                                  ),
                                ),
                                if (_hasActiveFilters || _query.isNotEmpty) ...[
                                  const SizedBox(height: 12),
                                  TextButton(
                                    onPressed: () {
                                      _searchCtrl.clear();
                                      _query = '';
                                      _clearFilters();
                                    },
                                    child: const Text('Filter zurücksetzen'),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        )
                      : ListView.separated(
                          padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
                          itemCount: filtered.length,
                          separatorBuilder: (_, _) =>
                              const SizedBox(height: 10),
                          itemBuilder: (_, index) {
                            final polish = filtered[index];
                            return PolishCard(
                              polish: polish,
                              photosDirPath: widget.controller.photosDirPath,
                              trayLocationLabel: widget.controller
                                  .trayLocationLabelForPolish(polish),
                              onTap: () {
                                if (polish.id == null) return;
                                Navigator.of(context).push(
                                  MaterialPageRoute<void>(
                                    builder: (_) => PolishDetailScreen(
                                      controller: widget.controller,
                                      polishId: polish.id!,
                                    ),
                                  ),
                                );
                              },
                            );
                          },
                        ),
                ),
              ],
            ],
          ),
          floatingActionButton: FloatingActionButton.extended(
            heroTag: 'fab_collection',
            onPressed: () {
              if (_showCombos) {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) =>
                        ComboFormScreen(controller: widget.controller),
                  ),
                );
              } else {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => PolishFormScreen(
                      controller: widget.controller,
                      initialIsWishlist: false,
                    ),
                  ),
                );
              }
            },
            icon: Icon(_showCombos ? Icons.layers_outlined : Icons.add_rounded),
            label: Text(_showCombos ? 'Neue Kombi' : 'Neuer Lack'),
          ),
        );
      },
    );
  }
}

class _CombosListView extends StatelessWidget {
  const _CombosListView({
    required this.controller,
    required this.combos,
    required this.onCreateCombo,
  });

  final VaultController controller;
  final List<NailCombo> combos;
  final VoidCallback onCreateCombo;

  @override
  Widget build(BuildContext context) {
    if (combos.isEmpty) {
      return Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppTheme.jewelEmerald.withValues(alpha: 0.16),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.layers_outlined,
                      size: 38,
                      color: AppTheme.jewelEmerald,
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Deine Kombinationen & Looks',
                    style: TextStyle(fontSize: 19, fontWeight: FontWeight.w600),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Verknüpfe Unterlack, Hauptfarbe, Topper, Sticker, Puder, Perlen und Überlack zu fertigen Maniküre-Looks, die du jederzeit nachlackieren kannst.',
                    style: TextStyle(
                      color: AppTheme.textSecondary,
                      height: 1.4,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 18),
                  FilledButton.icon(
                    onPressed: onCreateCombo,
                    icon: const Icon(Icons.add_rounded),
                    label: const Text('Erste Kombination erstellen'),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
      itemCount: combos.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (_, index) {
        final combo = combos[index];
        final linkedPolishes = combo.items
            .map((i) => controller.polishById(i.polishId))
            .whereType<NailPolish>()
            .toList();
        final photoFile = controller.resolvePhotoFile(combo.photoFilename);
        final hasPhoto = photoFile != null && photoFile.existsSync();

        return Card(
          clipBehavior: Clip.antiAlias,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(
              color: linkedPolishes.isNotEmpty
                  ? linkedPolishes.first.color.withValues(alpha: 0.45)
                  : AppTheme.borderDark,
            ),
          ),
          child: InkWell(
            onTap: () {
              if (combo.id == null) return;
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => ComboDetailScreen(
                    controller: controller,
                    comboId: combo.id!,
                  ),
                ),
              );
            },
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (hasPhoto) ...[
                        ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: Image.file(
                            photoFile,
                            width: 56,
                            height: 56,
                            fit: BoxFit.cover,
                          ),
                        ),
                        const SizedBox(width: 12),
                      ],
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              combo.name,
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Wrap(
                              spacing: 6,
                              runSpacing: 6,
                              children: [
                                if (combo.occasion.isNotEmpty)
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Theme.of(
                                        context,
                                      ).colorScheme.primaryContainer,
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: Text(
                                      combo.occasion,
                                      style: const TextStyle(
                                        fontSize: 11,
                                        color: Colors.white,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                Text(
                                  '${combo.items.length} Schichten / Produkte',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: AppTheme.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      if (combo.rating > 0)
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.star_rounded,
                              size: 16,
                              color: AppTheme.jewelGold,
                            ),
                            const SizedBox(width: 2),
                            Text(
                              '${combo.rating}',
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                    ],
                  ),
                  if (linkedPolishes.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: combo.items.map((item) {
                          final p = controller.polishById(item.polishId);
                          if (p == null) return const SizedBox.shrink();
                          return Container(
                            margin: const EdgeInsets.only(right: 8),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: AppTheme.cardDark,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: p.color.withValues(alpha: 0.4),
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                ColorSwatchDot(
                                  color: p.color,
                                  finish: p.finish,
                                  size: 20,
                                  borderRadius: 6,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  p.name,
                                  style: const TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ],
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _EmptyCollectionView extends StatelessWidget {
  const _EmptyCollectionView({required this.onAdd});

  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.primaryContainer,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.palette_outlined,
                    size: 38,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 18),
                const Text(
                  'Deine Nagellack-Sammlung',
                  style: TextStyle(fontSize: 19, fontWeight: FontWeight.w600),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                const Text(
                  'Speichere Lacke, Unter-/Überlacke, Topper, Sticker, Puder & Perlen 100 % lokal – per Produkt-URL, Barcode-Scan oder manuell.',
                  style: TextStyle(
                    color: AppTheme.textSecondary,
                    height: 1.4,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 20),
                FilledButton.icon(
                  onPressed: onAdd,
                  icon: const Icon(Icons.add_rounded),
                  label: const Text('Ersten Artikel anlegen'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
