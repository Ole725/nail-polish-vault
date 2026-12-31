import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../data/vault_controller.dart';
import '../models/nail_polish.dart';
import '../theme/app_theme.dart';
import '../widgets/color_swatch_dot.dart';

class CollectionWrappedScreen extends StatefulWidget {
  const CollectionWrappedScreen({
    super.key,
    required this.controller,
  });

  final VaultController controller;

  @override
  State<CollectionWrappedScreen> createState() =>
      _CollectionWrappedScreenState();
}

class _CollectionWrappedScreenState extends State<CollectionWrappedScreen> {
  static const MethodChannel _shareChannel = MethodChannel(
    'com.nailpolishvault/share',
  );
  static const int _cardCount = 5;

  final PageController _pageController = PageController();
  late final List<GlobalKey> _cardKeys;
  int _currentPage = 0;
  bool _isSharing = false;

  @override
  void initState() {
    super.initState();
    _cardKeys = List.generate(_cardCount, (_) => GlobalKey());
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _shareCurrentCard() async {
    if (_isSharing) return;
    setState(() => _isSharing = true);
    try {
      final boundary =
          _cardKeys[_currentPage].currentContext?.findRenderObject()
              as RenderRepaintBoundary?;
      if (boundary == null) return;

      final image = await boundary.toImage(pixelRatio: 3.0);
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      if (byteData == null) return;

      final bytes = byteData.buffer.asUint8List();
      final tempDir = await getTemporaryDirectory();
      final stamp = DateFormat('yyyy-MM-dd_HH-mm').format(DateTime.now());
      final filePath = p.join(
        tempDir.path,
        'nail_polish_vault_rueckblick_${_currentPage + 1}_$stamp.png',
      );
      await File(filePath).writeAsBytes(bytes, flush: true);

      await _shareChannel.invokeMethod<bool>('shareFile', {
        'path': filePath,
        'mimeType': 'image/png',
        'subject': 'Mein Nail Polish Vault Rückblick',
        'text': 'Meine Nagellack-Sammlung auf einen Blick!',
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Teilen fehlgeschlagen: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isSharing = false);
    }
  }

  _WrappedStats _computeStats() {
    final owned = widget.controller.collectionPolishes;
    final wishlist = widget.controller.wishlistPolishes;
    final trays = widget.controller.trays;

    // Brand counts
    final brandCounts = <String, int>{};
    for (final p in owned) {
      final b = p.brand.trim();
      if (b.isEmpty) continue;
      brandCounts[b] = (brandCounts[b] ?? 0) + 1;
    }
    final topBrands = brandCounts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    // Color family counts
    final familyCounts = <ColorFamily, int>{};
    for (final p in owned) {
      familyCounts[p.colorFamily] = (familyCounts[p.colorFamily] ?? 0) + 1;
    }
    final topFamilies = familyCounts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    // Finish counts
    final finishCounts = <PolishFinish, int>{};
    for (final p in owned) {
      finishCounts[p.finish] = (finishCounts[p.finish] ?? 0) + 1;
    }
    final topFinishes = finishCounts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    // Prices, coats, photos, health
    double totalValue = 0;
    int pricedCount = 0;
    int totalCoats = 0;
    int totalPhotos = 0;
    int fullCount = 0;
    int almostEmptyCount = 0;
    int driedCount = 0;
    int placedCount = 0;

    for (final p in owned) {
      if (p.price != null) {
        totalValue += p.price!;
        pricedCount++;
      }
      totalCoats += p.opacityCoats;
      totalPhotos += p.allPhotoFilenames.length;
      if (p.fillLevel == FillLevel.full) fullCount++;
      if (p.fillLevel == FillLevel.almostEmpty ||
          p.fillLevel == FillLevel.empty) {
        almostEmptyCount++;
      }
      if (p.condition == PolishCondition.driedOut) driedCount++;
      if (p.hasTraySlot) placedCount++;
    }

    final favorites = owned.where((p) => p.rating >= 5).toList();
    if (favorites.isEmpty) {
      favorites.addAll(
        (List<NailPolish>.from(owned)
              ..sort((a, b) => b.rating.compareTo(a.rating)))
            .take(4),
      );
    }

    // Derive fun style persona based on dominant color & finish
    final topFam = topFamilies.isNotEmpty ? topFamilies.first.key : null;
    final topFin = topFinishes.isNotEmpty ? topFinishes.first.key : null;
    final (styleTitle, styleSubtitle) = _derivePersona(
      owned.length,
      topFam,
      topFin,
    );

    return _WrappedStats(
      owned: owned,
      wishlistCount: wishlist.length,
      combosCount: widget.controller.combos.length,
      trayCount: trays.length,
      placedCount: placedCount,
      totalTrayCapacity: trays.length * 15,
      topBrands: topBrands,
      topFamilies: topFamilies,
      topFinishes: topFinishes,
      totalValue: totalValue,
      pricedCount: pricedCount,
      avgCoats: owned.isEmpty ? 0 : totalCoats / owned.length,
      totalPhotos: totalPhotos,
      fullCount: fullCount,
      almostEmptyCount: almostEmptyCount,
      driedCount: driedCount,
      favorites: favorites.take(4).toList(),
      styleTitle: styleTitle,
      styleSubtitle: styleSubtitle,
    );
  }

  (String, String) _derivePersona(
    int count,
    ColorFamily? fam,
    PolishFinish? finish,
  ) {
    if (count == 0) {
      return (
        'Bereit für den ersten Lack',
        'Füge deine ersten Farben hinzu, um dein persönliches Profil zu sehen.',
      );
    }
    if (finish == PolishFinish.holo ||
        finish == PolishFinish.glitter ||
        finish == PolishFinish.chrome ||
        finish == PolishFinish.magnetic) {
      return (
        'Glanz & Showstopper',
        'Du liebst dramatische Effekte, die im Scheinwerferlicht funkeln.',
      );
    }
    if (fam == ColorFamily.red) {
      return (
        'Zeitlose Parkett-Eleganz',
        'Tiefe Rot- und Bordeaux-Töne sind dein unverkennbares Markenzeichen.',
      );
    }
    if (fam == ColorFamily.green ||
        fam == ColorFamily.purple ||
        fam == ColorFamily.blue) {
      return (
        'Juwelen-Sammlerin',
        'Sattes Smaragd, Königs-Lila und Nachtblau prägen deine Sammlung.',
      );
    }
    if (fam == ColorFamily.nude || fam == ColorFamily.brown) {
      return (
        'Clean & Classy',
        'Harmonische Nude- und Naturtöne für jeden Anlass.',
      );
    }
    return (
      'Farbenfrohe Kuratorin',
      'Eine vielseitige Sammlung mit dem perfekten Ton für jedes Outfit.',
    );
  }

  @override
  Widget build(BuildContext context) {
    final stats = _computeStats();
    final colors = Theme.of(context).colorScheme;

    return Scaffold(
      backgroundColor: AppTheme.pitchBlack,
      appBar: AppBar(
        title: const Text('Sammlungs-Rückblick'),
        actions: [
          TextButton.icon(
            onPressed: _isSharing ? null : _shareCurrentCard,
            icon: _isSharing
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Icon(Icons.share_outlined, size: 19),
            label: const Text('Teilen'),
          ),
        ],
      ),
      body: Column(
        children: [
          // Top story progress indicator
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
            child: Row(
              children: List.generate(_cardCount, (i) {
                final active = i == _currentPage;
                final passed = i < _currentPage;
                return Expanded(
                  child: GestureDetector(
                    onTap: () => _pageController.animateToPage(
                      i,
                      duration: const Duration(milliseconds: 260),
                      curve: Curves.easeOutCubic,
                    ),
                    child: Container(
                      height: 4,
                      margin: EdgeInsets.only(
                        right: i < _cardCount - 1 ? 6 : 0,
                      ),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(2),
                        color: active
                            ? colors.primary
                            : passed
                            ? Colors.white.withValues(alpha: 0.65)
                            : AppTheme.borderDark,
                      ),
                    ),
                  ),
                );
              }),
            ),
          ),

          // Swipeable Story Cards
          Expanded(
            child: PageView(
              controller: _pageController,
              onPageChanged: (idx) => setState(() => _currentPage = idx),
              children: [
                _buildCardFrame(
                  key: _cardKeys[0],
                  accent: AppTheme.jewelCrimson,
                  child: _OverviewSlide(stats: stats),
                ),
                _buildCardFrame(
                  key: _cardKeys[1],
                  accent: AppTheme.jewelEmerald,
                  child: _ColorDnaSlide(stats: stats),
                ),
                _buildCardFrame(
                  key: _cardKeys[2],
                  accent: AppTheme.jewelPurple,
                  child: _BrandsAndFinishSlide(stats: stats),
                ),
                _buildCardFrame(
                  key: _cardKeys[3],
                  accent: AppTheme.jewelGold,
                  child: _HallOfFameSlide(stats: stats),
                ),
                _buildCardFrame(
                  key: _cardKeys[4],
                  accent: colors.primary,
                  child: _SharePosterSlide(stats: stats),
                ),
              ],
            ),
          ),

          // Bottom controls
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
              child: Row(
                children: [
                  IconButton.outlined(
                    onPressed: _currentPage > 0
                        ? () => _pageController.previousPage(
                            duration: const Duration(milliseconds: 240),
                            curve: Curves.easeOut,
                          )
                        : null,
                    icon: const Icon(Icons.chevron_left_rounded),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: _isSharing ? null : _shareCurrentCard,
                      style: FilledButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      icon: const Icon(Icons.ios_share_rounded, size: 19),
                      label: const Text(
                        'Diese Karte als Bild teilen',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  IconButton.outlined(
                    onPressed: _currentPage < _cardCount - 1
                        ? () => _pageController.nextPage(
                            duration: const Duration(milliseconds: 240),
                            curve: Curves.easeOut,
                          )
                        : null,
                    icon: const Icon(Icons.chevron_right_rounded),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCardFrame({
    required GlobalKey key,
    required Color accent,
    required Widget child,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: RepaintBoundary(
        key: key,
        child: Container(
          decoration: BoxDecoration(
            color: AppTheme.surfaceDark,
            borderRadius: BorderRadius.circular(26),
            border: Border.all(
              color: accent.withValues(alpha: 0.65),
              width: 1.5,
            ),
            gradient: RadialGradient(
              center: Alignment.topRight,
              radius: 1.35,
              colors: [
                accent.withValues(alpha: 0.22),
                AppTheme.surfaceDark,
                AppTheme.pitchBlack,
              ],
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: [
              // 4-jewel signature top bar
              Row(
                children: const [
                  Expanded(
                    child: SizedBox(
                      height: 3.5,
                      child: ColoredBox(color: AppTheme.jewelCrimson),
                    ),
                  ),
                  Expanded(
                    child: SizedBox(
                      height: 3.5,
                      child: ColoredBox(color: AppTheme.jewelEmerald),
                    ),
                  ),
                  Expanded(
                    child: SizedBox(
                      height: 3.5,
                      child: ColoredBox(color: AppTheme.jewelPurple),
                    ),
                  ),
                  Expanded(
                    child: SizedBox(
                      height: 3.5,
                      child: ColoredBox(color: AppTheme.jewelGold),
                    ),
                  ),
                ],
              ),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(22),
                  child: child,
                ),
              ),
              // Subtle branding footer on exported share image
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 12,
                ),
                decoration: const BoxDecoration(
                  border: Border(
                    top: BorderSide(color: AppTheme.borderDark),
                  ),
                ),
                child: Row(
                  children: [
                    const Text(
                      'NAIL POLISH VAULT',
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.4,
                        color: AppTheme.textSecondary,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      DateFormat('dd.MM.yyyy').format(DateTime.now()),
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppTheme.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _WrappedStats {
  const _WrappedStats({
    required this.owned,
    required this.wishlistCount,
    required this.combosCount,
    required this.trayCount,
    required this.placedCount,
    required this.totalTrayCapacity,
    required this.topBrands,
    required this.topFamilies,
    required this.topFinishes,
    required this.totalValue,
    required this.pricedCount,
    required this.avgCoats,
    required this.totalPhotos,
    required this.fullCount,
    required this.almostEmptyCount,
    required this.driedCount,
    required this.favorites,
    required this.styleTitle,
    required this.styleSubtitle,
  });

  final List<NailPolish> owned;
  final int wishlistCount;
  final int combosCount;
  final int trayCount;
  final int placedCount;
  final int totalTrayCapacity;
  final List<MapEntry<String, int>> topBrands;
  final List<MapEntry<ColorFamily, int>> topFamilies;
  final List<MapEntry<PolishFinish, int>> topFinishes;
  final double totalValue;
  final int pricedCount;
  final double avgCoats;
  final int totalPhotos;
  final int fullCount;
  final int almostEmptyCount;
  final int driedCount;
  final List<NailPolish> favorites;
  final String styleTitle;
  final String styleSubtitle;

  int get estimatedMl => owned.length * 10;
  int get estimatedManicures => owned.length * 20;
}

class _OverviewSlide extends StatelessWidget {
  const _OverviewSlide({required this.stats});
  final _WrappedStats stats;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'DEIN SAMMLUNGS-RÜCKBLICK',
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            letterSpacing: 1.4,
            color: AppTheme.jewelCrimson,
          ),
        ),
        const SizedBox(height: 10),
        Text(
          '${stats.owned.length}',
          style: const TextStyle(
            fontSize: 64,
            fontWeight: FontWeight.w800,
            height: 1.0,
            color: Colors.white,
          ),
        ),
        Text(
          stats.owned.length == 1
              ? 'Nagellack in deiner Sammlung'
              : 'Nagellacke in deiner Sammlung',
          style: const TextStyle(
            fontSize: 19,
            fontWeight: FontWeight.w600,
            color: AppTheme.textPrimary,
          ),
        ),
        const SizedBox(height: 22),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppTheme.cardDark,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppTheme.borderDark),
          ),
          child: Row(
            children: [
              const Icon(
                Icons.auto_awesome_rounded,
                color: AppTheme.jewelGold,
                size: 28,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      stats.styleTitle,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      stats.styleSubtitle,
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: AppTheme.textSecondary,
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            _MetricPill(
              label: '3×5-Trays',
              value: '${stats.trayCount} (${stats.placedCount} belegt)',
              color: AppTheme.jewelEmerald,
            ),
            const SizedBox(width: 10),
            _MetricPill(
              label: 'Wunschliste',
              value: '${stats.wishlistCount} Lacke',
              color: AppTheme.jewelPurple,
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            _MetricPill(
              label: 'Geschätzt',
              value: '~${stats.estimatedMl} ml',
              color: AppTheme.jewelGold,
            ),
            const SizedBox(width: 10),
            _MetricPill(
              label: stats.pricedCount > 0 ? 'Sammlungswert' : 'Fotos',
              value: stats.pricedCount > 0
                  ? '${stats.totalValue.toStringAsFixed(0)} €'
                  : '${stats.totalPhotos} Fotos',
              color: AppTheme.jewelCrimson,
            ),
          ],
        ),
        if (stats.owned.isNotEmpty) ...[
          const SizedBox(height: 16),
          Text(
            'Fun Fact: Deine Sammlung reicht schätzungsweise für ca. ${stats.estimatedManicures} komplette Maniküren!',
            style: const TextStyle(
              fontSize: 12.5,
              color: AppTheme.textSecondary,
              height: 1.4,
            ),
          ),
        ],
      ],
    );
  }
}

class _ColorDnaSlide extends StatelessWidget {
  const _ColorDnaSlide({required this.stats});
  final _WrappedStats stats;

  @override
  Widget build(BuildContext context) {
    final total = stats.owned.length;
    final topFam = stats.topFamilies.isNotEmpty
        ? stats.topFamilies.first
        : null;
    final topPct = (topFam != null && total > 0)
        ? ((topFam.value / total) * 100).round()
        : 0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'DEINE FARB-DNA',
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            letterSpacing: 1.4,
            color: AppTheme.jewelEmerald,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          topFam != null
              ? 'Team ${topFam.key.label} ($topPct %)'
              : 'Noch keine Farben',
          style: const TextStyle(
            fontSize: 26,
            fontWeight: FontWeight.w800,
            color: Colors.white,
          ),
        ),
        const SizedBox(height: 4),
        const Text(
          'Alle deine echten Nagellackfarben auf einen Blick:',
          style: TextStyle(fontSize: 13, color: AppTheme.textSecondary),
        ),
        const SizedBox(height: 16),
        if (stats.owned.isNotEmpty)
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: stats.owned.take(30).map((p) {
              return ColorSwatchDot(
                color: p.color,
                finish: p.finish,
                size: 32,
                borderRadius: 10,
              );
            }).toList(),
          ),
        const SizedBox(height: 20),
        const Text(
          'TOP FARBFAMILIEN',
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            letterSpacing: 1.0,
            color: AppTheme.textSecondary,
          ),
        ),
        const SizedBox(height: 10),
        ...stats.topFamilies.take(5).map((entry) {
          final frac = total > 0 ? entry.value / total : 0.0;
          return Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      entry.key.label,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      '${entry.value} (${(frac * 100).round()} %)',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppTheme.textSecondary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 5),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: frac,
                    minHeight: 7,
                    backgroundColor: AppTheme.cardDark,
                    valueColor: AlwaysStoppedAnimation(entry.key.previewColor),
                  ),
                ),
              ],
            ),
          );
        }),
      ],
    );
  }
}

class _BrandsAndFinishSlide extends StatelessWidget {
  const _BrandsAndFinishSlide({required this.stats});
  final _WrappedStats stats;

  @override
  Widget build(BuildContext context) {
    final maxBrand = stats.topBrands.isNotEmpty
        ? stats.topBrands.first.value
        : 1;
    final topFinish = stats.topFinishes.isNotEmpty
        ? stats.topFinishes.first
        : null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'MARKEN & FINISHES',
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            letterSpacing: 1.4,
            color: AppTheme.jewelPurple,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          stats.topBrands.isNotEmpty
              ? '#1 Marke: ${stats.topBrands.first.key}'
              : 'Deine Lieblingsmarken',
          style: const TextStyle(
            fontSize: 25,
            fontWeight: FontWeight.w800,
            color: Colors.white,
          ),
        ),
        const SizedBox(height: 16),
        if (stats.topBrands.isEmpty)
          const Text(
            'Trage Marken bei deinen Lacken ein, um dein Ranking zu sehen.',
            style: TextStyle(color: AppTheme.textSecondary),
          )
        else
          ...stats.topBrands.take(4).toList().asMap().entries.map((item) {
            final rank = item.key + 1;
            final brand = item.value.key;
            final count = item.value.value;
            final barColor = switch (rank) {
              1 => AppTheme.jewelCrimson,
              2 => AppTheme.jewelEmerald,
              3 => AppTheme.jewelPurple,
              _ => AppTheme.jewelGold,
            };
            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        '#$rank  $brand',
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const Spacer(),
                      Text(
                        '$count ${count == 1 ? "Lack" : "Lacke"}',
                        style: const TextStyle(
                          fontSize: 12.5,
                          color: AppTheme.textSecondary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 5),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: count / maxBrand,
                      minHeight: 8,
                      backgroundColor: AppTheme.cardDark,
                      valueColor: AlwaysStoppedAnimation(barColor),
                    ),
                  ),
                ],
              ),
            );
          }),
        const SizedBox(height: 16),
        if (topFinish != null)
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppTheme.cardDark,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: AppTheme.jewelPurple.withValues(alpha: 0.45),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'LIEBLINGS-FINISH',
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.0,
                    color: AppTheme.textSecondary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${topFinish.key.label} (${topFinish.value}×)',
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: stats.topFinishes.take(5).map((f) {
                    return Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppTheme.surfaceDark,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: AppTheme.borderDark),
                      ),
                      child: Text(
                        '${f.key.label} · ${f.value}',
                        style: const TextStyle(
                          fontSize: 11.5,
                          color: AppTheme.textPrimary,
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _HallOfFameSlide extends StatelessWidget {
  const _HallOfFameSlide({required this.stats});
  final _WrappedStats stats;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'HALL OF FAME & PFLEGE-CHECK',
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            letterSpacing: 1.4,
            color: AppTheme.jewelGold,
          ),
        ),
        const SizedBox(height: 8),
        const Text(
          'Deine absoluten Lieblinge',
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.w800,
            color: Colors.white,
          ),
        ),
        const SizedBox(height: 14),
        if (stats.favorites.isEmpty)
          const Text(
            'Bewerte deine Lacke mit 1–5 Sternen, um deine Hall of Fame zu füllen.',
            style: TextStyle(color: AppTheme.textSecondary),
          )
        else
          ...stats.favorites.map(
            (p) => Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppTheme.cardDark,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: p.color.withValues(alpha: 0.45)),
              ),
              child: Row(
                children: [
                  ColorSwatchDot(
                    color: p.color,
                    finish: p.finish,
                    size: 36,
                    borderRadius: 10,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          p.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: 14,
                          ),
                        ),
                        Text(
                          [
                            if (p.brand.isNotEmpty) p.brand,
                            p.finish.label,
                          ].join(' · '),
                          style: const TextStyle(
                            fontSize: 11.5,
                            color: AppTheme.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (p.rating > 0)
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
                          '${p.rating}',
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ],
                    ),
                ],
              ),
            ),
          ),
        const SizedBox(height: 14),
        Row(
          children: [
            _MetricPill(
              label: 'Ø Deckkraft',
              value: stats.owned.isEmpty
                  ? '–'
                  : '${stats.avgCoats.toStringAsFixed(1)} Schichten',
              color: AppTheme.jewelEmerald,
            ),
            const SizedBox(width: 10),
            _MetricPill(
              label: 'Fast leer / Leer',
              value: '${stats.almostEmptyCount}',
              color: AppTheme.warning,
            ),
          ],
        ),
        if (stats.driedCount > 0) ...[
          const SizedBox(height: 10),
          Text(
            'Pflege-Hinweis: ${stats.driedCount} ${stats.driedCount == 1 ? "Lack ist" : "Lacke sind"} aktuell als „Eingetrocknet“ markiert.',
            style: const TextStyle(fontSize: 12, color: AppTheme.warning),
          ),
        ],
      ],
    );
  }
}

class _SharePosterSlide extends StatelessWidget {
  const _SharePosterSlide({required this.stats});
  final _WrappedStats stats;

  @override
  Widget build(BuildContext context) {
    final topBrand = stats.topBrands.isNotEmpty
        ? stats.topBrands.first.key
        : '–';
    final topFam = stats.topFamilies.isNotEmpty
        ? stats.topFamilies.first.key.label
        : '–';
    final topFinish = stats.topFinishes.isNotEmpty
        ? stats.topFinishes.first.key.label
        : '–';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'MEINE SAMMLUNG · ZUSAMMENFASSUNG',
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            letterSpacing: 1.3,
            color: AppTheme.textSecondary,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          stats.styleTitle,
          style: const TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.w800,
            color: Colors.white,
          ),
        ),
        const SizedBox(height: 16),
        // Vibrant horizontal color strip of up to 16 polishes
        if (stats.owned.isNotEmpty)
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: SizedBox(
              height: 26,
              child: Row(
                children: stats.owned.take(18).map((p) {
                  return Expanded(
                    child: ColoredBox(color: p.color),
                  );
                }).toList(),
              ),
            ),
          ),
        const SizedBox(height: 18),
        _PosterRow('Nagellacke', '${stats.owned.length} (+ ${stats.wishlistCount} Wünsche)', AppTheme.jewelCrimson),
        _PosterRow('Häufigste Marke', topBrand, AppTheme.jewelEmerald),
        _PosterRow('Lieblingsfarbe', topFam, AppTheme.jewelPurple),
        _PosterRow('Top-Finish', topFinish, AppTheme.jewelGold),
        _PosterRow(
          '3×5-Trays',
          stats.totalTrayCapacity > 0
              ? '${stats.placedCount} / ${stats.totalTrayCapacity} Fächer belegt'
              : '${stats.trayCount} Trays',
          AppTheme.jewelSapphire,
        ),
        if (stats.combosCount > 0)
          _PosterRow(
            'Kombinationen',
            '${stats.combosCount} gespeicherte Looks',
            AppTheme.jewelCrimson,
          ),
        const SizedBox(height: 16),
        const Text(
          'Tippe unten auf „Diese Karte als Bild teilen“, um diese Übersicht direkt per WhatsApp, Signal oder Instagram zu verschicken.',
          style: TextStyle(
            fontSize: 12,
            color: AppTheme.textSecondary,
            height: 1.4,
          ),
        ),
      ],
    );
  }
}

class _PosterRow extends StatelessWidget {
  const _PosterRow(this.label, this.value, this.dotColor);

  final String label;
  final String value;
  final Color dotColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 9),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
      decoration: BoxDecoration(
        color: AppTheme.cardDark,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.borderDark),
      ),
      child: Row(
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(color: dotColor, shape: BoxShape.circle),
          ),
          const SizedBox(width: 10),
          Text(
            label,
            style: const TextStyle(fontSize: 13, color: AppTheme.textSecondary),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.end,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: Colors.white,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MetricPill extends StatelessWidget {
  const _MetricPill({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppTheme.cardDark,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: color.withValues(alpha: 0.45)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: const TextStyle(
                fontSize: 11,
                color: AppTheme.textSecondary,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: Colors.white,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
