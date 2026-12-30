import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../data/vault_controller.dart';
import '../models/saved_link.dart';
import '../theme/app_theme.dart';

class LinksScreen extends StatefulWidget {
  const LinksScreen({
    super.key,
    required this.controller,
  });

  final VaultController controller;

  @override
  State<LinksScreen> createState() => _LinksScreenState();
}

class _LinksScreenState extends State<LinksScreen> {
  final TextEditingController _searchCtrl = TextEditingController();
  String _query = '';
  LinkCategory? _selectedCategory;

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _openUrl(String rawUrl) async {
    final normalized =
        rawUrl.startsWith('http://') || rawUrl.startsWith('https://')
        ? rawUrl
        : 'https://$rawUrl';
    final uri = Uri.tryParse(normalized);
    if (uri == null) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Ungültige URL.')),
        );
      }
      return;
    }
    final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!ok && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Link konnte nicht geöffnet werden: $normalized')),
      );
    }
  }

  Future<void> _showAddOrEditDialog({SavedLink? existing}) async {
    final result = await showDialog<SavedLink>(
      context: context,
      builder: (_) => _LinkEditDialog(existing: existing),
    );
    if (result != null) {
      await widget.controller.saveLink(result);
    }
  }

  Future<void> _confirmDelete(SavedLink link) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Link löschen?'),
        content: Text('„${link.title}“ aus deiner Linksammlung entfernen?'),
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
    if (confirmed == true && link.id != null) {
      await widget.controller.deleteLink(link.id!);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final links = widget.controller.savedLinks;
        final q = _query.trim().toLowerCase();
        final filtered = links.where((l) {
          if (_selectedCategory != null && l.category != _selectedCategory) {
            return false;
          }
          if (q.isNotEmpty) {
            final hay =
                '${l.title} ${l.url} ${l.description} ${l.category.label}'
                    .toLowerCase();
            if (!hay.contains(q)) return false;
          }
          return true;
        }).toList();

        return Scaffold(
          appBar: AppBar(
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Links & Wissen'),
                Text(
                  '${links.length} gespeicherte Seiten & Shops',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w400,
                    color: AppTheme.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          body: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
                child: TextField(
                  controller: _searchCtrl,
                  onChanged: (v) => setState(() => _query = v),
                  decoration: InputDecoration(
                    hintText: 'Shops, Marken, Tipps oder Seiten suchen…',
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
              SizedBox(
                height: 40,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  children: [
                    ChoiceChip(
                      label: const Text('Alle'),
                      selected: _selectedCategory == null,
                      onSelected: (_) =>
                          setState(() => _selectedCategory = null),
                    ),
                    const SizedBox(width: 8),
                    ...LinkCategory.values.map(
                      (cat) => Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          avatar: Icon(
                            cat.icon,
                            size: 15,
                            color: _selectedCategory == cat
                                ? Colors.white
                                : cat.accentColor,
                          ),
                          label: Text(cat.label),
                          selected: _selectedCategory == cat,
                          onSelected: (_) =>
                              setState(() => _selectedCategory = cat),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              Expanded(
                child: filtered.isEmpty
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.bookmarks_outlined,
                                size: 42,
                                color: AppTheme.textSecondary,
                              ),
                              const SizedBox(height: 12),
                              const Text(
                                'Keine passenden Links gefunden.',
                                style: TextStyle(color: AppTheme.textSecondary),
                              ),
                              const SizedBox(height: 12),
                              FilledButton.icon(
                                onPressed: () => _showAddOrEditDialog(),
                                icon: const Icon(Icons.add_link_rounded),
                                label: const Text('Neuen Link speichern'),
                              ),
                            ],
                          ),
                        ),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
                        itemCount: filtered.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 10),
                        itemBuilder: (_, index) {
                          final link = filtered[index];
                          final cat = link.category;
                          return Card(
                            clipBehavior: Clip.antiAlias,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                              side: BorderSide(
                                color: cat.accentColor.withValues(alpha: 0.35),
                                width: 1,
                              ),
                            ),
                            child: InkWell(
                              onTap: () => _openUrl(link.url),
                              child: Padding(
                                padding: const EdgeInsets.all(14),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Container(
                                      width: 42,
                                      height: 42,
                                      decoration: BoxDecoration(
                                        color: cat.accentColor.withValues(
                                          alpha: 0.16,
                                        ),
                                        borderRadius: BorderRadius.circular(12),
                                        border: Border.all(
                                          color: cat.accentColor.withValues(
                                            alpha: 0.45,
                                          ),
                                        ),
                                      ),
                                      child: Icon(
                                        cat.icon,
                                        size: 20,
                                        color: cat.accentColor,
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            cat.label.toUpperCase(),
                                            style: TextStyle(
                                              fontSize: 10,
                                              fontWeight: FontWeight.w700,
                                              letterSpacing: 0.8,
                                              color: cat.accentColor,
                                            ),
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            link.title,
                                            style: const TextStyle(
                                              fontSize: 15.5,
                                              fontWeight: FontWeight.w600,
                                              color: AppTheme.textPrimary,
                                            ),
                                          ),
                                          if (link.description.isNotEmpty) ...[
                                            const SizedBox(height: 4),
                                            Text(
                                              link.description,
                                              style: const TextStyle(
                                                fontSize: 12.5,
                                                color: AppTheme.textSecondary,
                                                height: 1.35,
                                              ),
                                            ),
                                          ],
                                          const SizedBox(height: 6),
                                          Row(
                                            children: [
                                              const Icon(
                                                Icons.open_in_new_rounded,
                                                size: 12,
                                                color: AppTheme.textSecondary,
                                              ),
                                              const SizedBox(width: 4),
                                              Expanded(
                                                child: Text(
                                                  link.url.replaceFirst(
                                                    RegExp(r'^https?://'),
                                                    '',
                                                  ),
                                                  maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: const TextStyle(
                                                    fontSize: 11.5,
                                                    color:
                                                        AppTheme.textSecondary,
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ],
                                      ),
                                    ),
                                    PopupMenuButton<String>(
                                      color: AppTheme.cardDark,
                                      icon: const Icon(
                                        Icons.more_vert_rounded,
                                        size: 20,
                                        color: AppTheme.textSecondary,
                                      ),
                                      onSelected: (v) {
                                        if (v == 'open') {
                                          _openUrl(link.url);
                                        } else if (v == 'edit') {
                                          _showAddOrEditDialog(existing: link);
                                        } else if (v == 'delete') {
                                          _confirmDelete(link);
                                        }
                                      },
                                      itemBuilder: (_) => const [
                                        PopupMenuItem(
                                          value: 'open',
                                          child: ListTile(
                                            dense: true,
                                            contentPadding: EdgeInsets.zero,
                                            leading: Icon(
                                              Icons.open_in_new_rounded,
                                            ),
                                            title: Text('Im Browser öffnen'),
                                          ),
                                        ),
                                        PopupMenuItem(
                                          value: 'edit',
                                          child: ListTile(
                                            dense: true,
                                            contentPadding: EdgeInsets.zero,
                                            leading: Icon(Icons.edit_outlined),
                                            title: Text('Bearbeiten'),
                                          ),
                                        ),
                                        PopupMenuItem(
                                          value: 'delete',
                                          child: ListTile(
                                            dense: true,
                                            contentPadding: EdgeInsets.zero,
                                            leading: Icon(
                                              Icons.delete_outline,
                                              color: AppTheme.danger,
                                            ),
                                            title: Text(
                                              'Löschen',
                                              style: TextStyle(
                                                color: AppTheme.danger,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          );
                        },
                      ),
              ),
            ],
          ),
          floatingActionButton: FloatingActionButton.extended(
            heroTag: 'fab_links',
            onPressed: () => _showAddOrEditDialog(),
            icon: const Icon(Icons.add_link_rounded),
            label: const Text('Neuer Link'),
          ),
        );
      },
    );
  }
}

class _LinkEditDialog extends StatefulWidget {
  const _LinkEditDialog({this.existing});

  final SavedLink? existing;

  @override
  State<_LinkEditDialog> createState() => _LinkEditDialogState();
}

class _LinkEditDialogState extends State<_LinkEditDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleCtrl;
  late final TextEditingController _urlCtrl;
  late final TextEditingController _descCtrl;
  late LinkCategory _category;

  @override
  void initState() {
    super.initState();
    _titleCtrl = TextEditingController(text: widget.existing?.title ?? '');
    _urlCtrl = TextEditingController(text: widget.existing?.url ?? '');
    _descCtrl = TextEditingController(text: widget.existing?.description ?? '');
    _category = widget.existing?.category ?? LinkCategory.shop;
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _urlCtrl.dispose();
    _descCtrl.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    final link = SavedLink(
      id: widget.existing?.id,
      title: _titleCtrl.text.trim(),
      url: _urlCtrl.text.trim(),
      category: _category,
      description: _descCtrl.text.trim(),
      createdAt: widget.existing?.createdAt ?? DateTime.now(),
    );
    Navigator.of(context).pop(link);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(
        widget.existing == null ? 'Link hinzufügen' : 'Link bearbeiten',
      ),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _titleCtrl,
                autofocus: true,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  labelText: 'Titel *',
                  hintText: 'z. B. Lieblingsshop oder Pflegetipp',
                ),
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Bitte Titel angeben' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _urlCtrl,
                keyboardType: TextInputType.url,
                decoration: const InputDecoration(
                  labelText: 'Webseite (URL) *',
                  hintText: 'https://...',
                ),
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Bitte URL angeben' : null,
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<LinkCategory>(
                initialValue: _category,
                isExpanded: true,
                dropdownColor: AppTheme.cardDark,
                decoration: const InputDecoration(labelText: 'Kategorie'),
                items: LinkCategory.values
                    .map(
                      (c) => DropdownMenuItem(
                        value: c,
                        child: Row(
                          children: [
                            Icon(c.icon, size: 17, color: c.accentColor),
                            const SizedBox(width: 8),
                            Flexible(
                              child: Text(
                                c.label,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                    .toList(),
                onChanged: (v) {
                  if (v != null) setState(() => _category = v);
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _descCtrl,
                maxLines: 3,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  labelText: 'Beschreibung / Notiz',
                  hintText: 'Wofür ist diese Seite hilfreich?',
                ),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Abbrechen'),
        ),
        FilledButton(
          onPressed: _submit,
          child: Text(widget.existing == null ? 'Speichern' : 'Aktualisieren'),
        ),
      ],
    );
  }
}
