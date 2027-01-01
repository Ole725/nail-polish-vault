import 'package:material_ui/material_ui.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';

import '../data/database_helper.dart';
import '../data/vault_controller.dart';
import '../models/nail_polish.dart';
import '../services/open_beauty_facts_service.dart';
import '../services/preview_image_generator.dart';
import '../services/product_url_importer_service.dart';
import '../theme/app_theme.dart';
import '../widgets/color_picker_sheet.dart';
import '../widgets/color_swatch_dot.dart';
import '../widgets/photo_slots_grid.dart';
import '../widgets/tray_slot_picker_sheet.dart';
import 'barcode_scanner_screen.dart';
import 'polish_detail_screen.dart';

class PolishFormScreen extends StatefulWidget {
  const PolishFormScreen({
    super.key,
    required this.controller,
    this.existingPolish,
    this.initialIsWishlist = false,
    this.initialBarcode,
    this.preselectedTrayId,
    this.preselectedRow,
    this.preselectedCol,
  });

  final VaultController controller;
  final NailPolish? existingPolish;
  final bool initialIsWishlist;
  final String? initialBarcode;
  final int? preselectedTrayId;
  final int? preselectedRow;
  final int? preselectedCol;

  @override
  State<PolishFormScreen> createState() => _PolishFormScreenState();
}

class _PolishFormScreenState extends State<PolishFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _openBeautyService = OpenBeautyFactsService();
  final _urlImporter = ProductUrlImporterService();

  late final TextEditingController _nameCtrl;
  late final TextEditingController _brandCtrl;
  late final TextEditingController _colorNumberCtrl;
  late final TextEditingController _barcodeCtrl;
  late final TextEditingController _priceCtrl;
  late final TextEditingController _notesCtrl;
  final TextEditingController _newLinkCtrl = TextEditingController();
  final TextEditingController _importUrlCtrl = TextEditingController();

  late ProductType _itemType;
  late bool _isWishlist;
  DateTime? _purchaseDate;
  late List<String> _shopLinks;
  late String _colorHex;
  late ColorFamily _colorFamily;
  late PolishFinish _finish;
  late FillLevel _fillLevel;
  late PolishCondition _condition;
  late int _opacityCoats;
  late int _rating;

  int? _trayId;
  int? _trayRow;
  int? _trayCol;

  String? _photoBottle;
  String? _photoSwatch;
  String? _photoNails;
  String? _photoCustom;

  final List<String> _newlyCreatedPhotos = [];
  List<DuplicateCheckResult> _barcodeDuplicates = const [];
  bool _isLookingUpBarcode = false;
  bool _isImportingUrl = false;
  bool _isGeneratingPreviews = false;
  bool _hasGeneratedPreviews = false;
  bool _isSaving = false;
  bool _saved = false;

  bool get _isEditing => widget.existingPolish != null;

  @override
  void initState() {
    super.initState();
    final existing = widget.existingPolish;
    _nameCtrl = TextEditingController(text: existing?.name ?? '');
    _brandCtrl = TextEditingController(text: existing?.brand ?? '');
    _colorNumberCtrl = TextEditingController(text: existing?.colorNumber ?? '');
    _barcodeCtrl = TextEditingController(
      text: existing?.barcode ?? widget.initialBarcode ?? '',
    );
    _priceCtrl = TextEditingController(
      text: existing?.price != null
          ? existing!.price!.toStringAsFixed(2).replaceAll('.', ',')
          : '',
    );
    _notesCtrl = TextEditingController(text: existing?.notes ?? '');

    _itemType = existing?.itemType ?? ProductType.colorPolish;
    _isWishlist = existing?.isWishlist ?? widget.initialIsWishlist;
    _purchaseDate = existing?.purchaseDate;
    _shopLinks = List<String>.from(existing?.shopLinks ?? const []);
    _colorHex = existing?.colorHex ?? '#8C142B';
    _colorFamily = existing?.colorFamily ?? ColorFamily.red;
    _finish = existing?.finish ?? PolishFinish.creme;
    _fillLevel = existing?.fillLevel ?? FillLevel.full;
    _condition = existing?.condition ?? PolishCondition.good;
    _opacityCoats = existing?.opacityCoats ?? 2;
    _rating = existing?.rating ?? 0;

    _trayId = existing?.trayId ?? widget.preselectedTrayId;
    _trayRow = existing?.trayRow ?? widget.preselectedRow;
    _trayCol = existing?.trayCol ?? widget.preselectedCol;

    _photoBottle = existing?.photoBottle;
    _photoSwatch = existing?.photoSwatch;
    _photoNails = existing?.photoNails;
    _photoCustom = existing?.photoCustom;

    if (existing == null &&
        widget.initialBarcode != null &&
        widget.initialBarcode!.trim().isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _runBarcodeCheckAndLookup(
            widget.initialBarcode!.trim(),
            showDialogOnDuplicate: false,
          );
        }
      });
    }
  }

  @override
  void dispose() {
    // Clean up orphaned photos if the user exited without saving.
    if (!_saved && _newlyCreatedPhotos.isNotEmpty) {
      for (final file in _newlyCreatedPhotos) {
        widget.controller.photoStorage.deletePhoto(file);
      }
    }
    _nameCtrl.dispose();
    _brandCtrl.dispose();
    _colorNumberCtrl.dispose();
    _barcodeCtrl.dispose();
    _priceCtrl.dispose();
    _notesCtrl.dispose();
    _newLinkCtrl.dispose();
    _importUrlCtrl.dispose();
    super.dispose();
  }

  Future<void> _importFromProductUrl() async {
    final raw = _importUrlCtrl.text.trim();
    if (raw.isEmpty || _isImportingUrl) return;

    setState(() => _isImportingUrl = true);
    try {
      final res = await _urlImporter.importFromUrl(
        raw,
        photoStorage: widget.controller.photoStorage,
      );
      if (!mounted) return;

      setState(() {
        if (res.name != null && res.name!.isNotEmpty) {
          _nameCtrl.text = res.name!;
        }
        if (res.brand != null && res.brand!.isNotEmpty) {
          _brandCtrl.text = res.brand!;
        }
        if (res.colorNumber != null && res.colorNumber!.isNotEmpty) {
          _colorNumberCtrl.text = res.colorNumber!;
        }
        if (res.barcode != null && res.barcode!.isNotEmpty) {
          _barcodeCtrl.text = res.barcode!;
        }
        if (res.price != null) {
          _priceCtrl.text = res.price!.toStringAsFixed(2).replaceAll('.', ',');
        }
        if (res.itemType != null) {
          _itemType = res.itemType!;
        }
        if (res.finish != null) {
          _finish = res.finish!;
        }
        if (res.colorHex != null) {
          _colorHex = res.colorHex!;
        }
        if (res.colorFamily != null) {
          _colorFamily = res.colorFamily!;
        }
        if (!_shopLinks.contains(res.sourceUrl)) {
          _shopLinks.add(res.sourceUrl);
        }
        if (res.photoBottle != null) {
          _newlyCreatedPhotos.add(res.photoBottle!);
          _photoBottle = res.photoBottle;
        }
        if (res.photoSwatch != null) {
          _newlyCreatedPhotos.add(res.photoSwatch!);
          _photoSwatch = res.photoSwatch;
        }
        if (res.photoNails != null) {
          _newlyCreatedPhotos.add(res.photoNails!);
          _photoNails = res.photoNails;
        }
        if (res.generatedPreviewNotice) {
          _hasGeneratedPreviews = true;
        }
      });

      if (res.barcode != null && res.barcode!.isNotEmpty) {
        final dups = await widget.controller.checkBarcodeDuplicates(
          res.barcode!,
          excludePolishId: widget.existingPolish?.id,
        );
        if (mounted) {
          setState(() => _barcodeDuplicates = dups);
          if (dups.isNotEmpty) {
            await _showDuplicateDialog(dups);
          }
        }
      }

      if (mounted) {
        final String msg;
        if (res.partialFallback) {
          msg =
              'Direktabruf abgebrochen – Name, Marke & Link aus der URL übernommen.';
        } else {
          final parts = <String>[
            'Produktdaten übernommen',
            if (res.currencyConversionNote != null)
              'Preis: ${res.currencyConversionNote}',
            if (res.importedPhotoCount > 0)
              '${res.importedPhotoCount} ${res.importedPhotoCount == 1 ? "Foto" : "Fotos"}',
          ];
          msg = '${parts.join(' · ')}!';
        }
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(msg)),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('URL-Import fehlgeschlagen: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isImportingUrl = false);
    }
  }

  Future<void> _generateColorAndNailPreviews() async {
    if (_isGeneratingPreviews) return;
    setState(() => _isGeneratingPreviews = true);
    try {
      final color = NailPolish.parseHexColor(_colorHex);
      final swatchBytes =
          await PreviewImageGenerator.generateSwatchPreviewBytes(
            color,
            _finish,
          );
      final nailsBytes = await PreviewImageGenerator.generateNailsPreviewBytes(
        color,
        _finish,
      );

      String? newSwatch;
      String? newNails;
      if (swatchBytes != null) {
        newSwatch = await widget.controller.photoStorage.saveBytesAsPhoto(
          swatchBytes,
          extension: '.png',
          prefix: 'preview_swatch',
        );
        _newlyCreatedPhotos.add(newSwatch);
      }
      if (nailsBytes != null) {
        newNails = await widget.controller.photoStorage.saveBytesAsPhoto(
          nailsBytes,
          extension: '.png',
          prefix: 'preview_nails',
        );
        _newlyCreatedPhotos.add(newNails);
      }

      if (mounted) {
        setState(() {
          if (newSwatch != null) _photoSwatch = newSwatch;
          if (newNails != null) _photoNails = newNails;
          _hasGeneratedPreviews = true;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Farb- & Finger-Vorschau erstellt – später einfach durch eigene Fotos ersetzen!',
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isGeneratingPreviews = false);
    }
  }

  Future<void> _scanBarcode() async {
    final scanned = await Navigator.of(context).push<String>(
      MaterialPageRoute(builder: (_) => const BarcodeScannerScreen()),
    );
    if (scanned == null || scanned.trim().isEmpty || !mounted) return;
    _barcodeCtrl.text = scanned.trim();
    await _runBarcodeCheckAndLookup(scanned.trim(), showDialogOnDuplicate: true);
  }

  Future<void> _runBarcodeCheckAndLookup(
    String barcode, {
    required bool showDialogOnDuplicate,
  }) async {
    final cleaned = barcode.trim();
    if (cleaned.isEmpty) {
      setState(() => _barcodeDuplicates = const []);
      return;
    }

    // 1. Instant local duplicate check (Sammlung + Wunschliste + Tray/Slot!)
    final duplicates = await widget.controller.checkBarcodeDuplicates(
      cleaned,
      excludePolishId: widget.existingPolish?.id,
    );
    if (!mounted) return;
    setState(() => _barcodeDuplicates = duplicates);

    if (duplicates.isNotEmpty && showDialogOnDuplicate) {
      await _showDuplicateDialog(duplicates);
    }

    // 2. Optional free Open Beauty Facts lookup (only fills empty fields)
    if (!mounted) return;
    setState(() => _isLookingUpBarcode = true);
    final product = await _openBeautyService.lookupBarcode(cleaned);
    if (!mounted) return;
    setState(() => _isLookingUpBarcode = false);

    if (product != null) {
      bool filledAny = false;
      if (_nameCtrl.text.trim().isEmpty &&
          product.name != null &&
          product.name!.isNotEmpty) {
        _nameCtrl.text = product.name!;
        filledAny = true;
      }
      if (_brandCtrl.text.trim().isEmpty &&
          product.brand != null &&
          product.brand!.isNotEmpty) {
        _brandCtrl.text = product.brand!;
        filledAny = true;
      }
      if (filledAny && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Vorschlag von Open Beauty Facts übernommen.'),
          ),
        );
      }
    }
  }

  Future<void> _showDuplicateDialog(
    List<DuplicateCheckResult> duplicates,
  ) async {
    final first = duplicates.first;
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.warning_amber_rounded, color: AppTheme.warning),
            SizedBox(width: 8),
            Expanded(child: Text('Barcode bereits vorhanden!')),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              duplicates.length == 1
                  ? 'Dieser Barcode existiert bereits in deiner App:'
                  : 'Dieser Barcode wurde ${duplicates.length}× gefunden:',
              style: const TextStyle(color: AppTheme.textSecondary),
            ),
            const SizedBox(height: 12),
            ...duplicates.map(
              (dup) => Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppTheme.surfaceDark,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppTheme.borderDark),
                ),
                child: Row(
                  children: [
                    ColorSwatchDot(
                      color: dup.polish.color,
                      finish: dup.polish.finish,
                      size: 36,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            dup.polish.brand.isNotEmpty
                                ? '${dup.polish.brand} – ${dup.polish.name}'
                                : dup.polish.name,
                            style: const TextStyle(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            dup.locationSummary,
                            style: TextStyle(
                              fontSize: 12,
                              color: Theme.of(context).colorScheme.primary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Trotzdem anlegen'),
          ),
          if (first.polish.id != null)
            FilledButton(
              onPressed: () {
                Navigator.pop(ctx);
                Navigator.of(context).pushReplacement(
                  MaterialPageRoute<void>(
                    builder: (_) => PolishDetailScreen(
                      controller: widget.controller,
                      polishId: first.polish.id!,
                    ),
                  ),
                );
              },
              child: const Text('Vorhandenen öffnen'),
            ),
        ],
      ),
    );
  }

  Future<void> _pickColor() async {
    final result = await ColorPickerSheet.show(
      context,
      initialHex: _colorHex,
      finish: _finish,
    );
    if (result != null && mounted) {
      setState(() {
        _colorHex = result.hex;
        if (result.suggestedFamily != null) {
          _colorFamily = result.suggestedFamily!;
        }
      });
    }
  }

  Future<void> _pickPurchaseDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _purchaseDate ?? DateTime.now(),
      firstDate: DateTime(2005),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked != null && mounted) {
      setState(() => _purchaseDate = picked);
    }
  }

  void _addShopLink() {
    final raw = _newLinkCtrl.text.trim();
    if (raw.isEmpty) return;
    setState(() {
      _shopLinks.add(raw);
      _newLinkCtrl.clear();
    });
  }

  Future<void> _pickTraySlot() async {
    final selection = await TraySlotPickerSheet.show(
      context,
      controller: widget.controller,
      title: 'Tray-Fach zuweisen',
      subtitle: 'Tippe auf ein freies Fach im 3×5-Raster',
      allowOccupied: true,
    );
    if (selection != null && mounted) {
      setState(() {
        _trayId = selection.trayId;
        _trayRow = selection.row;
        _trayCol = selection.col;
      });
    }
  }

  Future<void> _pickPhoto(PhotoSlotType slot, ImageSource source) async {
    try {
      final filename = await widget.controller.photoStorage.pickAndSavePhoto(
        source,
      );
      if (filename == null || !mounted) return;
      _newlyCreatedPhotos.add(filename);
      setState(() {
        switch (slot) {
          case PhotoSlotType.bottle:
            _photoBottle = filename;
          case PhotoSlotType.swatch:
            _photoSwatch = filename;
          case PhotoSlotType.nails:
            _photoNails = filename;
          case PhotoSlotType.custom:
            _photoCustom = filename;
        }
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Foto konnte nicht geladen werden: $e')),
        );
      }
    }
  }

  Future<void> _removePhoto(PhotoSlotType slot) async {
    setState(() {
      switch (slot) {
        case PhotoSlotType.bottle:
          _photoBottle = null;
        case PhotoSlotType.swatch:
          _photoSwatch = null;
        case PhotoSlotType.nails:
          _photoNails = null;
        case PhotoSlotType.custom:
          _photoCustom = null;
      }
    });
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate() || _isSaving) return;

    // Also include any pending link typed into the shop link input field.
    if (_newLinkCtrl.text.trim().isNotEmpty) {
      _shopLinks.add(_newLinkCtrl.text.trim());
      _newLinkCtrl.clear();
    }

    double? parsedPrice;
    final rawPrice = _priceCtrl.text.trim().replaceAll(',', '.');
    if (rawPrice.isNotEmpty) {
      parsedPrice = double.tryParse(rawPrice);
    }

    setState(() => _isSaving = true);
    try {
      final now = DateTime.now();
      final polish = NailPolish(
        id: widget.existingPolish?.id,
        name: _nameCtrl.text.trim(),
        brand: _brandCtrl.text.trim(),
        colorNumber: _colorNumberCtrl.text.trim(),
        barcode: _barcodeCtrl.text.trim().isEmpty
            ? null
            : _barcodeCtrl.text.trim(),
        itemType: _itemType,
        isWishlist: _isWishlist,
        purchaseDate: _purchaseDate,
        price: parsedPrice,
        shopLinks: _shopLinks,
        colorHex: _colorHex,
        colorFamily: _colorFamily,
        finish: _finish,
        fillLevel: _fillLevel,
        condition: _condition,
        opacityCoats: _opacityCoats,
        rating: _rating,
        notes: _notesCtrl.text.trim(),
        trayId: _isWishlist ? null : _trayId,
        trayRow: _isWishlist ? null : _trayRow,
        trayCol: _isWishlist ? null : _trayCol,
        photoBottle: _photoBottle,
        photoSwatch: _photoSwatch,
        photoNails: _photoNails,
        photoCustom: _photoCustom,
        createdAt: widget.existingPolish?.createdAt ?? now,
        updatedAt: now,
      );

      final savedId = await widget.controller.savePolish(
        polish,
        previous: widget.existingPolish,
      );
      _saved = true;

      // Remove any newly created photos that were later replaced before saving.
      final kept = polish.allPhotoFilenames.toSet();
      for (final created in _newlyCreatedPhotos) {
        if (!kept.contains(created)) {
          await widget.controller.photoStorage.deletePhoto(created);
        }
      }

      if (mounted) {
        Navigator.of(context).pop(savedId);
      }
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final trayName = widget.controller.trayById(_trayId)?.name;

    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? 'Lack bearbeiten' : 'Neuer Nagellack'),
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
            // --- Bereich: Sammlung vs Wunschliste ---
            SegmentedButton<bool>(
              segments: const [
                ButtonSegment(
                  value: false,
                  label: Text('Sammlung'),
                  icon: Icon(Icons.auto_awesome_mosaic_outlined),
                ),
                ButtonSegment(
                  value: true,
                  label: Text('Wunschliste'),
                  icon: Icon(Icons.favorite_border_rounded),
                ),
              ],
              selected: {_isWishlist},
              onSelectionChanged: (set) {
                setState(() {
                  _isWishlist = set.first;
                  if (_isWishlist) {
                    _trayId = null;
                    _trayRow = null;
                    _trayCol = null;
                  }
                });
              },
            ),
            const SizedBox(height: 18),

            // --- Schnell-Import aus Produkt-URL ---
            _SectionHeader(
              title: 'Aus Produkt-URL importieren',
              trailing: _isImportingUrl
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : null,
            ),
            const SizedBox(height: 8),
            Card(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: BorderSide(
                  color: AppTheme.jewelEmerald.withValues(alpha: 0.45),
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _importUrlCtrl,
                            keyboardType: TextInputType.url,
                            decoration: const InputDecoration(
                              hintText: 'Shop-Link einfügen (dm, Douglas, ILNP…)',
                              prefixIcon: Icon(Icons.language_rounded),
                              isDense: true,
                            ),
                            onSubmitted: (_) => _importFromProductUrl(),
                          ),
                        ),
                        const SizedBox(width: 8),
                        FilledButton(
                          onPressed: _isImportingUrl
                              ? null
                              : _importFromProductUrl,
                          style: FilledButton.styleFrom(
                            backgroundColor: AppTheme.jewelEmerald,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 14,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          child: const Text('Laden'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Liest Name, Marke, Preis (inkl. USD→€ Umrechnung), Produktfotos & Farbe aus der URL (z. B. Holo Taco, dm, Douglas) und erstellt fehlende Vorschaubilder.',
                      style: TextStyle(
                        fontSize: 11.5,
                        color: AppTheme.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 18),

            // --- Produkttyp ---
            const _SectionHeader(title: 'Produkttyp'),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: ProductType.values.map((t) {
                return ChoiceChip(
                  avatar: Icon(
                    t.icon,
                    size: 15,
                    color: _itemType == t
                        ? Colors.white
                        : AppTheme.textSecondary,
                  ),
                  label: Text(t.label),
                  selected: _itemType == t,
                  onSelected: (_) {
                    setState(() {
                      _itemType = t;
                      if (t == ProductType.baseCoat) {
                        _finish = PolishFinish.baseCoat;
                      } else if (t == ProductType.topCoat) {
                        _finish = PolishFinish.topCoat;
                      } else if (t == ProductType.care) {
                        _finish = PolishFinish.care;
                      }
                    });
                  },
                );
              }).toList(),
            ),
            const SizedBox(height: 20),

            // --- Barcode + Duplikat-Check ---
            _SectionHeader(
              title: 'Barcode & Duplikat-Check',
              trailing: _isLookingUpBarcode
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : null,
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _barcodeCtrl,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: 'EAN / Barcode',
                      hintText: 'Scannen oder eintippen',
                      prefixIcon: const Icon(Icons.qr_code_2_rounded),
                      suffixIcon: IconButton(
                        tooltip: 'Duplikate & Open Beauty Facts prüfen',
                        icon: const Icon(Icons.search_rounded),
                        onPressed: () => _runBarcodeCheckAndLookup(
                          _barcodeCtrl.text,
                          showDialogOnDuplicate: true,
                        ),
                      ),
                    ),
                    onFieldSubmitted: (v) => _runBarcodeCheckAndLookup(
                      v,
                      showDialogOnDuplicate: true,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                FilledButton.icon(
                  onPressed: _scanBarcode,
                  style: FilledButton.styleFrom(
                    backgroundColor: Theme.of(context).colorScheme.primary,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 15,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  icon: const Icon(Icons.qr_code_scanner_rounded),
                  label: const Text('Scan'),
                ),
              ],
            ),
            if (_barcodeDuplicates.isNotEmpty) ...[
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppTheme.warning.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: AppTheme.warning.withValues(alpha: 0.5),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        Icon(
                          Icons.warning_amber_rounded,
                          size: 18,
                          color: AppTheme.warning,
                        ),
                        SizedBox(width: 8),
                        Text(
                          'Duplikat erkannt!',
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            color: AppTheme.warning,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    ..._barcodeDuplicates.map(
                      (dup) => Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: Text(
                          '• ${dup.polish.brand.isNotEmpty ? "${dup.polish.brand} – " : ""}${dup.polish.name} (${dup.locationSummary})',
                          style: const TextStyle(fontSize: 13),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 20),

            // --- Basisdaten ---
            const _SectionHeader(title: 'Basisdaten'),
            const SizedBox(height: 8),
            TextFormField(
              controller: _nameCtrl,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(
                labelText: 'Name *',
                hintText: 'z. B. Ballet Slippers, Bordeaux',
              ),
              validator: (v) => (v == null || v.trim().isEmpty)
                  ? 'Bitte gib einen Namen ein'
                  : null,
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  flex: 3,
                  child: TextFormField(
                    controller: _brandCtrl,
                    textCapitalization: TextCapitalization.words,
                    decoration: const InputDecoration(
                      labelText: 'Marke',
                      hintText: 'z. B. essie, OPI, Catrice',
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  flex: 2,
                  child: TextFormField(
                    controller: _colorNumberCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Farbnr.',
                      hintText: 'z. B. 06',
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: _pickPurchaseDate,
                    child: InputDecorator(
                      decoration: InputDecoration(
                        labelText: 'Kaufdatum',
                        suffixIcon: _purchaseDate != null
                            ? IconButton(
                                icon: const Icon(Icons.close, size: 18),
                                onPressed: () =>
                                    setState(() => _purchaseDate = null),
                              )
                            : const Icon(Icons.calendar_today_outlined, size: 18),
                      ),
                      child: Text(
                        _purchaseDate != null
                            ? DateFormat('dd.MM.yyyy').format(_purchaseDate!)
                            : 'Optional',
                        style: TextStyle(
                          color: _purchaseDate != null
                              ? AppTheme.textPrimary
                              : AppTheme.textSecondary,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextFormField(
                    controller: _priceCtrl,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: const InputDecoration(
                      labelText: 'Preis (optional)',
                      hintText: '7,95',
                      suffixText: '€',
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 22),

            // --- Optik ---
            const _SectionHeader(title: 'Farbe & Finish'),
            const SizedBox(height: 8),
            Card(
              child: InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap: _pickColor,
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    children: [
                      ColorSwatchDot(
                        color: NailPolish.parseHexColor(_colorHex),
                        finish: _finish,
                        size: 52,
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Lackfarbe auswählen',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '$_colorHex · ${_colorFamily.label}',
                              style: const TextStyle(
                                fontSize: 13,
                                color: AppTheme.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Icon(
                        Icons.colorize_rounded,
                        color: Theme.of(context).colorScheme.primary,
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<ColorFamily>(
                    initialValue: _colorFamily,
                    isExpanded: true,
                    dropdownColor: AppTheme.cardDark,
                    decoration: const InputDecoration(labelText: 'Farbfamilie'),
                    items: ColorFamily.values
                        .map(
                          (f) => DropdownMenuItem(
                            value: f,
                            child: Row(
                              children: [
                                Container(
                                  width: 12,
                                  height: 12,
                                  decoration: BoxDecoration(
                                    color: f.previewColor,
                                    shape: BoxShape.circle,
                                    border: Border.all(color: Colors.white24),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Flexible(
                                  child: Text(
                                    f.label,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        )
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setState(() => _colorFamily = v);
                    },
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: DropdownButtonFormField<PolishFinish>(
                    initialValue: _finish,
                    isExpanded: true,
                    dropdownColor: AppTheme.cardDark,
                    decoration: const InputDecoration(labelText: 'Finish'),
                    items: PolishFinish.values
                        .map(
                          (f) => DropdownMenuItem(
                            value: f,
                            child: Text(
                              f.label,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        )
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setState(() => _finish = v);
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 22),

            // --- Status & Bewertung ---
            const _SectionHeader(title: 'Status, Deckkraft & Bewertung'),
            const SizedBox(height: 10),
            const Text(
              'Füllstand',
              style: TextStyle(fontSize: 12, color: AppTheme.textSecondary),
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: FillLevel.values.map((level) {
                return ChoiceChip(
                  label: Text(level.label),
                  selected: _fillLevel == level,
                  onSelected: (_) => setState(() => _fillLevel = level),
                );
              }).toList(),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Zustand',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppTheme.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 8,
                        children: PolishCondition.values.map((cond) {
                          return ChoiceChip(
                            label: Text(cond.label),
                            selected: _condition == cond,
                            onSelected: (_) =>
                                setState(() => _condition = cond),
                          );
                        }).toList(),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            const Text(
              'Deckkraft (Schichten)',
              style: TextStyle(fontSize: 12, color: AppTheme.textSecondary),
            ),
            const SizedBox(height: 6),
            SegmentedButton<int>(
              segments: const [
                ButtonSegment(value: 1, label: Text('1 Schicht')),
                ButtonSegment(value: 2, label: Text('2 Schichten')),
                ButtonSegment(value: 3, label: Text('3 Schichten')),
              ],
              selected: {_opacityCoats},
              onSelectionChanged: (s) =>
                  setState(() => _opacityCoats = s.first),
            ),
            const SizedBox(height: 14),
            const Text(
              'Bewertung',
              style: TextStyle(fontSize: 12, color: AppTheme.textSecondary),
            ),
            const SizedBox(height: 4),
            Row(
              children: List.generate(5, (i) {
                final starValue = i + 1;
                final active = starValue <= _rating;
                return IconButton(
                  onPressed: () {
                    setState(() {
                      _rating = (_rating == starValue) ? 0 : starValue;
                    });
                  },
                  icon: Icon(
                    active ? Icons.star_rounded : Icons.star_outline_rounded,
                    size: 32,
                    color: active
                        ? const Color(0xFFFFD54F)
                        : AppTheme.textSecondary,
                  ),
                );
              }),
            ),
            const SizedBox(height: 10),
            TextFormField(
              controller: _notesCtrl,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'Notizen',
                hintText: 'z. B. Trocknet super schnell, perfekt für Latein-Turnier…',
              ),
            ),
            const SizedBox(height: 22),

            // --- Tray-Zuweisung (nur für Sammlung) ---
            if (!_isWishlist) ...[
              const _SectionHeader(title: 'Tray-Zuweisung (3×5 Raster)'),
              const SizedBox(height: 8),
              Card(
                child: ListTile(
                  leading: Icon(
                    Icons.grid_view_rounded,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                  title: Text(
                    (_trayId != null && _trayRow != null && _trayCol != null)
                        ? '${trayName ?? "Tray"} · Reihe ${_trayRow! + 1}, Fach ${_trayCol! + 1}'
                        : 'Keinem Tray-Fach zugewiesen',
                  ),
                  subtitle: const Text(
                    'Tippen, um ein Fach im 3×5-Tray auszuwählen',
                    style: TextStyle(fontSize: 12),
                  ),
                  trailing: (_trayId != null)
                      ? IconButton(
                          tooltip: 'Zuweisung entfernen',
                          icon: const Icon(Icons.close),
                          onPressed: () => setState(() {
                            _trayId = null;
                            _trayRow = null;
                            _trayCol = null;
                          }),
                        )
                      : const Icon(Icons.chevron_right_rounded),
                  onTap: _pickTraySlot,
                ),
              ),
              const SizedBox(height: 22),
            ],

            // --- Shop-Links ---
            const _SectionHeader(title: 'Online-Shop-Links'),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _newLinkCtrl,
                    keyboardType: TextInputType.url,
                    decoration: const InputDecoration(
                      labelText: 'Shop-URL hinzufügen',
                      hintText: 'https://www.dm.de/...',
                    ),
                    onSubmitted: (_) => _addShopLink(),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filledTonal(
                  onPressed: _addShopLink,
                  icon: const Icon(Icons.add_link_rounded),
                  tooltip: 'Link hinzufügen',
                ),
              ],
            ),
            if (_shopLinks.isNotEmpty) ...[
              const SizedBox(height: 8),
              ..._shopLinks.asMap().entries.map((entry) {
                return Card(
                  margin: const EdgeInsets.only(bottom: 6),
                  child: ListTile(
                    dense: true,
                    leading: Icon(
                      Icons.link_rounded,
                      size: 18,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                    title: Text(
                      entry.value,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 13),
                    ),
                    trailing: IconButton(
                      icon: const Icon(Icons.delete_outline, size: 18),
                      onPressed: () {
                        setState(() => _shopLinks.removeAt(entry.key));
                      },
                    ),
                  ),
                );
              }),
            ],
            const SizedBox(height: 22),

            // --- 4 Foto-Slots ---
            _SectionHeader(
              title: 'Fotos (4 feste Slots)',
              trailing: TextButton.icon(
                onPressed: _isGeneratingPreviews
                    ? null
                    : _generateColorAndNailPreviews,
                icon: _isGeneratingPreviews
                    ? const SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(
                        Icons.auto_fix_high_rounded,
                        size: 16,
                        color: AppTheme.jewelGold,
                      ),
                label: const Text(
                  'Vorschau aus Farbe',
                  style: TextStyle(fontSize: 12),
                ),
              ),
            ),
            if (_hasGeneratedPreviews)
              const Padding(
                padding: EdgeInsets.only(bottom: 8),
                child: Text(
                  'Vorschaubilder generiert – tippe auf ein Bild, um es nach dem Ausprobieren durch dein eigenes Foto zu ersetzen.',
                  style: TextStyle(
                    fontSize: 11.5,
                    color: AppTheme.jewelGold,
                  ),
                ),
              ),
            const SizedBox(height: 6),
            PhotoSlotsGrid(
              photosDirPath: widget.controller.photosDirPath,
              photoBottle: _photoBottle,
              photoSwatch: _photoSwatch,
              photoNails: _photoNails,
              photoCustom: _photoCustom,
              editable: true,
              onPickPhoto: _pickPhoto,
              onRemovePhoto: _removePhoto,
            ),
            const SizedBox(height: 26),

            FilledButton.icon(
              onPressed: _isSaving ? null : _save,
              style: FilledButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 15),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              icon: _isSaving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.black,
                      ),
                    )
                  : const Icon(Icons.save_outlined),
              label: Text(
                _isEditing ? 'Änderungen speichern' : 'Lack speichern',
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title, this.trailing});

  final String title;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(
          title.toUpperCase(),
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            letterSpacing: 1.0,
            color: AppTheme.textSecondary,
          ),
        ),
        const Spacer(),
        ?trailing,
      ],
    );
  }
}
