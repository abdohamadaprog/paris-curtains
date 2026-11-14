import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/theme/app_palette.dart';

/// عناصر واجهة مشتركة لصفحات "المعرض والمحتوى":
/// الهيدر، شريط الفلاتر، والحالة الفاضية — عشان كل الصفحات تبقى بنفس اللغة.
class GalleryUi {
  GalleryUi._();

  static const double radius = 20;

  /// رسالة قصيرة بنفس ستايل التطبيق.
  static void snack(BuildContext context, String message, {bool error = false}) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppPalette.panel,
          margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: BorderSide(
              color: (error ? AppPalette.red : AppPalette.green).withValues(
                alpha: 0.45,
              ),
            ),
          ),
          content: Row(
            children: [
              Icon(
                error
                    ? Icons.error_outline_rounded
                    : Icons.check_circle_outline_rounded,
                size: 19,
                color: error ? AppPalette.red : AppPalette.green,
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Text(
                  message,
                  textDirection: TextDirection.rtl,
                  style: TextStyle(
                    fontFamily: 'Cairo',
                    color: AppPalette.text,
                    fontSize: 12.5,
                    height: 1.5,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
  }

  static BoxDecoration cardDecoration({double radius = 18}) => BoxDecoration(
    color: AppPalette.panel,
    borderRadius: BorderRadius.circular(radius),
    border: Border.all(color: AppPalette.line),
  );
}

/// رقم + وصف صغير جوه هيدر الصفحة.
class GalleryStat {
  const GalleryStat({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;
}

/// هيدر موحّد: أيقونة ذهبية، عنوان، وصف، وأرقام سريعة.
class GalleryHero extends StatelessWidget {
  const GalleryHero({
    super.key,
    required this.title,
    required this.subtitle,
    required this.icon,
    this.stats = const [],
    this.trailing,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final List<GalleryStat> stats;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: AlignmentDirectional.topStart,
          end: AlignmentDirectional.bottomEnd,
          colors: [
            Color.alphaBlend(
              AppPalette.gold.withValues(alpha: 0.13),
              AppPalette.panel,
            ),
            AppPalette.panel,
          ],
        ),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppPalette.gold.withValues(alpha: 0.30)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  gradient: AppColors.goldGradient,
                  borderRadius: BorderRadius.circular(15),
                  boxShadow: [
                    BoxShadow(
                      color: AppPalette.gold.withValues(alpha: 0.25),
                      blurRadius: 16,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: Icon(icon, color: AppColors.bgDark, size: 25),
              ),
              const SizedBox(width: 13),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'PARIS CURTAINS · GALLERY',
                      style: TextStyle(
                        fontFamily: 'Cairo',
                        color: AppPalette.gold,
                        fontSize: 9.5,
                        letterSpacing: 1.4,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      title,
                      style: TextStyle(
                        fontFamily: 'Cairo',
                        color: AppPalette.text,
                        fontSize: 17.5,
                        fontWeight: FontWeight.w900,
                        height: 1.3,
                      ),
                    ),
                  ],
                ),
              ),
              ?trailing,
            ],
          ),
          const SizedBox(height: 8),
          Text(
            subtitle,
            style: TextStyle(
              fontFamily: 'Cairo',
              color: AppPalette.muted,
              fontSize: 11.5,
              height: 1.55,
            ),
          ),
          if (stats.isNotEmpty) ...[
            const SizedBox(height: 14),
            Row(
              children: [
                for (var i = 0; i < stats.length; i++) ...[
                  if (i > 0) const SizedBox(width: 8),
                  Expanded(child: _statTile(stats[i])),
                ],
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _statTile(GalleryStat stat) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
      decoration: BoxDecoration(
        color: AppPalette.bg.withValues(alpha: 0.45),
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: AppPalette.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            stat.value,
            textDirection: TextDirection.ltr,
            style: TextStyle(
              fontFamily: 'Cairo',
              color: stat.color,
              fontSize: 17,
              fontWeight: FontWeight.w900,
              height: 1.2,
            ),
          ),
          Text(
            stat.label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontFamily: 'Cairo',
              color: AppPalette.muted,
              fontSize: 9.5,
            ),
          ),
        ],
      ),
    );
  }
}

/// شريط فلاتر أفقي بشرائح ذهبية عند الاختيار + عدّاد اختياري.
class GalleryFilterBar extends StatelessWidget {
  const GalleryFilterBar({
    super.key,
    required this.items,
    required this.selected,
    required this.onSelected,
    this.counts = const {},
  });

  final List<String> items;
  final String selected;
  final ValueChanged<String> onSelected;
  final Map<String, int> counts;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 42,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 2),
        itemCount: items.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (context, i) {
          final item = items[i];
          final isSelected = item == selected;
          final count = counts[item];
          return _chip(item, isSelected, count);
        },
      ),
    );
  }

  Widget _chip(String label, bool isSelected, int? count) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(13),
        onTap: () => onSelected(label),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
          decoration: BoxDecoration(
            gradient: isSelected ? AppColors.goldGradient : null,
            color: isSelected ? null : AppPalette.panel,
            borderRadius: BorderRadius.circular(13),
            border: Border.all(
              color: isSelected
                  ? AppPalette.gold
                  : AppPalette.line,
            ),
            boxShadow: isSelected
                ? [
                    BoxShadow(
                      color: AppPalette.gold.withValues(alpha: 0.22),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ]
                : null,
          ),
          child: Row(
            children: [
              Text(
                label,
                style: TextStyle(
                  fontFamily: 'Cairo',
                  color: isSelected ? AppColors.bgDark : AppPalette.text,
                  fontWeight: FontWeight.w800,
                  fontSize: 12,
                ),
              ),
              if (count != null) ...[
                const SizedBox(width: 6),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 1,
                  ),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? AppColors.bgDark.withValues(alpha: 0.16)
                        : AppPalette.gold.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    '$count',
                    textDirection: TextDirection.ltr,
                    style: TextStyle(
                      fontFamily: 'Cairo',
                      color: isSelected
                          ? AppColors.bgDark
                          : AppPalette.gold,
                      fontSize: 9.5,
                      fontWeight: FontWeight.w800,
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

/// حالة فاضية واضحة مع إجراء اختياري.
class GalleryEmptyState extends StatelessWidget {
  const GalleryEmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 78,
              height: 78,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppPalette.gold.withValues(alpha: 0.10),
                border: Border.all(
                  color: AppPalette.gold.withValues(alpha: 0.28),
                ),
              ),
              child: Icon(icon, size: 34, color: AppPalette.gold),
            ),
            const SizedBox(height: 16),
            Text(
              title,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'Cairo',
                color: AppPalette.text,
                fontSize: 15,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              message,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'Cairo',
                color: AppPalette.muted,
                fontSize: 11.5,
                height: 1.6,
              ),
            ),
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: onAction,
                style: FilledButton.styleFrom(
                  backgroundColor: AppPalette.gold,
                  foregroundColor: AppColors.bgDark,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 11,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(13),
                  ),
                ),
                icon: const Icon(Icons.add_photo_alternate_rounded, size: 19),
                label: Text(
                  actionLabel!,
                  style: const TextStyle(
                    fontFamily: 'Cairo',
                    fontWeight: FontWeight.w900,
                    fontSize: 12.5,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
