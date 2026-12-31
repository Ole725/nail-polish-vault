import 'dart:io';

import 'package:material_ui/material_ui.dart';

import '../models/nail_polish.dart';
import '../theme/app_theme.dart';
import 'color_swatch_dot.dart';

class PolishCard extends StatelessWidget {
  const PolishCard({
    super.key,
    required this.polish,
    required this.photosDirPath,
    this.trayLocationLabel,
    required this.onTap,
    this.onMoveToCollection,
  });

  final NailPolish polish;
  final String photosDirPath;
  final String? trayLocationLabel;
  final VoidCallback onTap;
  final VoidCallback? onMoveToCollection;

  File? _primaryImageFile() {
    final filename = polish.primaryPhoto;
    if (filename == null || photosDirPath.isEmpty) return null;
    final file = File('$photosDirPath/$filename');
    return file.existsSync() ? file : null;
  }

  @override
  Widget build(BuildContext context) {
    final photoFile = _primaryImageFile();
    final isDried = polish.condition == PolishCondition.driedOut;
    final colors = Theme.of(context).colorScheme;

    return Card(
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: polish.color.withValues(alpha: 0.32),
          width: 1,
        ),
      ),
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Vivid color swatch (plus tiny photo thumbnail badge if present)
                  Stack(
                    clipBehavior: Clip.none,
                    children: [
                      ColorSwatchDot(
                        color: polish.color,
                        finish: polish.finish,
                        size: 56,
                        borderRadius: 16,
                      ),
                      if (photoFile != null)
                        Positioned(
                          right: -4,
                          bottom: -4,
                          child: Container(
                            width: 24,
                            height: 24,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(7),
                              border: Border.all(
                                color: AppTheme.surfaceDark,
                                width: 2,
                              ),
                              image: DecorationImage(
                                image: FileImage(photoFile),
                                fit: BoxFit.cover,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (polish.brand.isNotEmpty)
                          Text(
                            polish.brand.toUpperCase(),
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              letterSpacing: 0.8,
                              color: AppTheme.textSecondary,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        const SizedBox(height: 2),
                        Text(
                          polish.name,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: AppTheme.textPrimary,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 4),
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: [
                            if (polish.itemType != ProductType.colorPolish)
                              _MiniTag(
                                label: polish.itemType.label,
                                color: AppTheme.jewelEmerald,
                              ),
                            if (polish.colorNumber.isNotEmpty)
                              _MiniTag(label: '#${polish.colorNumber}'),
                            _MiniTag(label: polish.finish.label),
                            if (!polish.isWishlist)
                              _MiniTag(label: polish.fillLevel.label),
                            if (isDried)
                              const _MiniTag(
                                label: 'Eingetrocknet',
                                color: AppTheme.warning,
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  if (polish.rating > 0)
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.star_rounded,
                          size: 16,
                          color: Color(0xFFFFD54F),
                        ),
                        const SizedBox(width: 2),
                        Text(
                          '${polish.rating}',
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: AppTheme.textPrimary,
                          ),
                        ),
                      ],
                    ),
                ],
              ),
              if (trayLocationLabel != null ||
                  (polish.isWishlist && polish.price != null)) ...[
                const SizedBox(height: 10),
                Row(
                  children: [
                    if (trayLocationLabel != null)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: AppTheme.cardDark,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: AppTheme.borderDark),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.grid_view_rounded,
                              size: 13,
                              color: colors.primary,
                            ),
                            const SizedBox(width: 5),
                            Text(
                              trayLocationLabel!,
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                                color: AppTheme.textPrimary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    if (polish.isWishlist && polish.price != null) ...[
                      const Icon(
                        Icons.euro_rounded,
                        size: 14,
                        color: AppTheme.textSecondary,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        '${polish.price!.toStringAsFixed(2).replaceAll('.', ',')} €',
                        style: const TextStyle(
                          fontSize: 13,
                          color: AppTheme.textSecondary,
                        ),
                      ),
                    ],
                    if (polish.isWishlist && polish.shopLinks.isNotEmpty) ...[
                      const SizedBox(width: 10),
                      Icon(
                        Icons.link_rounded,
                        size: 14,
                        color: colors.primary.withValues(alpha: 0.9),
                      ),
                      const SizedBox(width: 3),
                      Text(
                        '${polish.shopLinks.length} Shop-Link${polish.shopLinks.length == 1 ? '' : 's'}',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppTheme.textSecondary,
                        ),
                      ),
                    ],
                  ],
                ),
              ],
              if (polish.isWishlist && onMoveToCollection != null) ...[
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: onMoveToCollection,
                    icon: const Icon(
                      Icons.shopping_bag_outlined,
                      size: 18,
                      color: Colors.white,
                    ),
                    label: const Text(
                      'Gekauft → in Sammlung verschieben',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    style: FilledButton.styleFrom(
                      backgroundColor: colors.primary,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 11),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _MiniTag extends StatelessWidget {
  const _MiniTag({required this.label, this.color});

  final String label;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final fg = color ?? AppTheme.textSecondary;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: color != null
            ? color!.withValues(alpha: 0.14)
            : AppTheme.cardDark,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w500,
          color: fg,
        ),
      ),
    );
  }
}
