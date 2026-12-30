import 'package:material_ui/material_ui.dart';

import '../data/vault_controller.dart';
import '../models/nail_polish.dart';
import '../theme/app_theme.dart';
import '../widgets/color_swatch_dot.dart';
import '../widgets/polish_card.dart';
import 'barcode_scanner_screen.dart';
import 'collection_wrapped_screen.dart';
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
  String _query = '';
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
      _selectedFamily != null ||
      _selectedFinish != null ||
      _selectedBrand != null ||
      _selectedCondition != null;

  void _clearFilters() {
    setState(() {
      _selectedFamily = null;
      _selectedFinish = null;
      _selectedBrand = null;
      _selectedCondition = null;
    });
  }

  List<NailPolish> _filtered(List<NailPolish> items) {
    final q = _query.trim().toLowerCase();
    return items.where((p) {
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
            '${p.name} ${p.brand} ${p.colorNumber} ${p.barcode ?? ""} ${p.notes} ${p.colorFamily.label} ${p.finish.label}'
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
            'Möchtest du diesen Lack jetzt anlegen?',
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
                  ? const Icon(Icons.check, color: AppTheme.accent)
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
                    ? const Icon(Icons.check, color: AppTheme.accent)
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
                  ? const Icon(Icons.check, color: AppTheme.accent)
                  : null,
              onTap: () => Navigator.pop(ctx, null),
            ),
            ...PolishFinish.values.map(
              (f) => ListTile(
                title: Text(f.label),
                trailing: _selectedFinish == f
                    ? const Icon(Icons.check, color: AppTheme.accent)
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
                  ? const Icon(Icons.check, color: AppTheme.accent)
                  : null,
              onTap: () => Navigator.pop(ctx, null),
            ),
            ...brands.map(
              (b) => ListTile(
                title: Text(b),
                trailing: _selectedBrand == b
                    ? const Icon(Icons.check, color: AppTheme.accent)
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
                  ? const Icon(Icons.check, color: AppTheme.accent)
                  : null,
              onTap: () => Navigator.pop(ctx, null),
            ),
            ...PolishCondition.values.map(
              (c) => ListTile(
                title: Text(c.label),
                trailing: _selectedCondition == c
                    ? const Icon(Icons.check, color: AppTheme.accent)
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
                  '${allOwned.length} ${allOwned.length == 1 ? "Nagellack" : "Nagellacke"}',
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
              // Search bar
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
                child: TextField(
                  controller: _searchCtrl,
                  onChanged: (v) => setState(() => _query = v),
                  decoration: InputDecoration(
                    hintText: 'Suchen nach Name, Marke, Nummer, EAN…',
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
                                'Keine Lacke passen zum Filter.',
                                style: TextStyle(color: AppTheme.textSecondary),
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
                        separatorBuilder: (_, _) => const SizedBox(height: 10),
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
          ),
          floatingActionButton: FloatingActionButton.extended(
            heroTag: 'fab_collection',
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => PolishFormScreen(
                    controller: widget.controller,
                    initialIsWishlist: false,
                  ),
                ),
              );
            },
            icon: const Icon(Icons.add_rounded),
            label: const Text('Neuer Lack'),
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
                  child: Icon(
                    Icons.palette_outlined,
                    size: 38,
                    color: Theme.of(context).colorScheme.primary,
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
                  'Speichere deine Lacke 100 % lokal – mit Farbe, Fotos, '
                  'Barcode-Scanner und exaktem 3×5-Tray-Platz.',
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
                  label: const Text('Ersten Lack anlegen'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
