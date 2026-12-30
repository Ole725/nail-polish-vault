import 'package:material_ui/material_ui.dart';

import '../data/vault_controller.dart';
import '../models/nail_polish.dart';
import '../theme/app_theme.dart';
import '../widgets/polish_card.dart';
import '../widgets/tray_slot_picker_sheet.dart';
import 'polish_detail_screen.dart';
import 'polish_form_screen.dart';

class WishlistScreen extends StatefulWidget {
  const WishlistScreen({
    super.key,
    required this.controller,
  });

  final VaultController controller;

  @override
  State<WishlistScreen> createState() => _WishlistScreenState();
}

class _WishlistScreenState extends State<WishlistScreen> {
  final TextEditingController _searchCtrl = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _moveToCollection(NailPolish polish) async {
    if (polish.id == null) return;

    final selection = await TraySlotPickerSheet.show(
      context,
      controller: widget.controller,
      title: 'Gekauft! Direkt einräumen?',
      subtitle:
          'Wähle optional ein freies 3×5-Tray-Fach für „${polish.name}“',
      allowOccupied: false,
    );

    await widget.controller.moveWishlistToCollection(
      polishId: polish.id!,
      purchaseDate: DateTime.now(),
      trayId: selection?.trayId,
      row: selection?.row,
      col: selection?.col,
    );

    if (!mounted) return;
    final trayName = selection != null
        ? widget.controller.trayById(selection.trayId)?.name
        : null;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          selection != null && trayName != null
              ? '„${polish.name}“ ist jetzt in der Sammlung ($trayName · R${selection.row + 1}·F${selection.col + 1}).'
              : '„${polish.name}“ wurde in deine Sammlung verschoben.',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final wishlist = widget.controller.wishlistPolishes;
        final q = _query.trim().toLowerCase();
        final filtered = wishlist.where((p) {
          if (q.isEmpty) return true;
          final hay =
              '${p.name} ${p.brand} ${p.colorNumber} ${p.barcode ?? ""} ${p.notes}'
                  .toLowerCase();
          return hay.contains(q);
        }).toList();

        return Scaffold(
          appBar: AppBar(
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Wunschliste'),
                Text(
                  '${wishlist.length} ${wishlist.length == 1 ? "Wunsch" : "Wünsche"}',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w400,
                    color: AppTheme.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          body: wishlist.isEmpty
              ? Center(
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
                                color: Theme.of(context)
                                    .colorScheme
                                    .primaryContainer,
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                Icons.favorite_border_rounded,
                                size: 38,
                                color: Theme.of(context).colorScheme.primary,
                              ),
                            ),
                            const SizedBox(height: 18),
                            const Text(
                              'Deine Wunschliste',
                              style: TextStyle(
                                fontSize: 19,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 8),
                            const Text(
                              'Sammle Farben, Fotos und Shop-Links separat von deiner Sammlung. '
                              'Sobald du einen Lack kaufst, verschiebst du ihn mit einem Tippen ins Tray.',
                              style: TextStyle(
                                color: AppTheme.textSecondary,
                                height: 1.4,
                              ),
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 20),
                            FilledButton.icon(
                              onPressed: () => Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) => PolishFormScreen(
                                    controller: widget.controller,
                                    initialIsWishlist: true,
                                  ),
                                ),
                              ),
                              icon: const Icon(Icons.add_rounded),
                              label: const Text('Ersten Wunsch speichern'),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                )
              : Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                      child: TextField(
                        controller: _searchCtrl,
                        onChanged: (v) => setState(() => _query = v),
                        decoration: InputDecoration(
                          hintText: 'Wunschliste durchsuchen…',
                          prefixIcon: const Icon(Icons.search_rounded),
                          suffixIcon: _query.isNotEmpty
                              ? IconButton(
                                  icon: const Icon(
                                    Icons.close_rounded,
                                    size: 18,
                                  ),
                                  onPressed: () {
                                    _searchCtrl.clear();
                                    setState(() => _query = '');
                                  },
                                )
                              : null,
                        ),
                      ),
                    ),
                    Expanded(
                      child: filtered.isEmpty
                          ? const Center(
                              child: Text(
                                'Kein passender Wunsch gefunden.',
                                style: TextStyle(color: AppTheme.textSecondary),
                              ),
                            )
                          : ListView.separated(
                              padding: const EdgeInsets.fromLTRB(16, 0, 16, 96),
                              itemCount: filtered.length,
                              separatorBuilder: (_, _) =>
                                  const SizedBox(height: 10),
                              itemBuilder: (_, index) {
                                final polish = filtered[index];
                                return PolishCard(
                                  polish: polish,
                                  photosDirPath:
                                      widget.controller.photosDirPath,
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
                                  onMoveToCollection: () =>
                                      _moveToCollection(polish),
                                );
                              },
                            ),
                    ),
                  ],
                ),
          floatingActionButton: FloatingActionButton.extended(
            heroTag: 'fab_wishlist',
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => PolishFormScreen(
                    controller: widget.controller,
                    initialIsWishlist: true,
                  ),
                ),
              );
            },
            icon: const Icon(Icons.favorite_outline_rounded),
            label: const Text('Wunsch hinzufügen'),
          ),
        );
      },
    );
  }
}
