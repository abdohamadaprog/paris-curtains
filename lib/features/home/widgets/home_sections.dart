import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/utils/image_url.dart';

/// عناصر صفحة الهوم للعميل: شريط المزايا، كروت الأقسام بعدّادات،
/// شرائح فلتر القماش، وكروت الإكسسوارات.
///
/// كل العناصر بتقرأ من [AppPalette] عشان تتحول مع الثيم (فاتح/غامق)
/// من غير ألوان ثابتة، وبنفس لغة التصميم الذهبية بتاعة التطبيق.

/// شريط صغير تحت البانر بيطمّن العميل: مقاس، معاينة، سعر.
class HomeTrustStrip extends StatelessWidget {
  const HomeTrustStrip({super.key});

  static const List<(IconData, String)> _items = [
    (Icons.straighten_rounded, 'تفصيل بالمقاس'),
    (Icons.home_work_rounded, 'معاينة في المنزل'),
    (Icons.request_quote_rounded, 'أسعار عند الطلب'),
  ];

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 18),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
        decoration: BoxDecoration(
          color: AppPalette.panel,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppPalette.line),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.05),
              blurRadius: 14,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Row(
          children: [
            for (var i = 0; i < _items.length; i++) ...[
              if (i > 0)
                Container(
                  width: 1,
                  height: 28,
                  color: AppPalette.line,
                ),
              Expanded(
                child: Column(
                  children: [
                    Icon(
                      _items[i].$1,
                      size: 19,
                      color: AppPalette.gold,
                    ),
                    const SizedBox(height: 5),
                    Text(
                      _items[i].$2,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontFamily: 'Cairo',
                        fontSize: 10,
                        height: 1.3,
                        fontWeight: FontWeight.w800,
                        color: AppPalette.textSoft,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// عنوان قسم في الهوم: عنوان + وصف صغير + عنصر على الشمال.
class HomeSectionHeader extends StatelessWidget {
  final String title;
  final String? subtitle;
  final Widget? trailing;

  const HomeSectionHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    final hasSubtitle = subtitle != null && subtitle!.trim().isNotEmpty;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      child: Row(
        children: [
          Container(
            width: 4,
            height: hasSubtitle ? 34 : 22,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [AppColors.lightGold, AppColors.goldDeep],
              ),
              borderRadius: BorderRadius.circular(4),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: 'Cairo',
                    fontSize: 15.5,
                    fontWeight: FontWeight.w900,
                    color: AppPalette.text,
                  ),
                ),
                if (hasSubtitle)
                  Text(
                    subtitle!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: 'Cairo',
                      fontSize: 10.5,
                      color: AppPalette.muted,
                    ),
                  ),
              ],
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }
}

/// كارت قسم كبير بصورة حقيقية من شغلنا + عدد الصور.
class CategoryShowcaseCard extends StatelessWidget {
  final String label;
  final String imageUrl;
  final int count;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  const CategoryShowcaseCard({
    super.key,
    required this.label,
    required this.imageUrl,
    required this.count,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      width: 116,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: selected ? AppPalette.gold : AppPalette.line,
          width: selected ? 2 : 1,
        ),
        boxShadow: selected
            ? [
                BoxShadow(
                  color: AppPalette.gold.withValues(alpha: 0.28),
                  blurRadius: 16,
                  offset: const Offset(0, 6),
                ),
              ]
            : const [],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Stack(
          fit: StackFit.expand,
          children: [
            CachedNetworkImage(
              imageUrl: ImageUrl.thumbnail(imageUrl, width: 340),
              memCacheWidth: 340,
              fit: BoxFit.cover,
              placeholder: (context, url) =>
                  ColoredBox(color: AppPalette.panel2),
              errorWidget: (context, url, error) => ColoredBox(
                color: AppPalette.panel2,
                child: Center(
                  child: Icon(
                    Icons.curtains_rounded,
                    color: AppPalette.gold,
                    size: 26,
                  ),
                ),
              ),
            ),
            if (!selected)
              ColoredBox(color: Colors.black.withValues(alpha: 0.22)),
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.black.withValues(alpha: 0.10),
                    Colors.black.withValues(alpha: 0.92),
                  ],
                  stops: const [0.3, 1],
                ),
              ),
            ),
            PositionedDirectional(
              top: 7,
              start: 7,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.45),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: AppPalette.gold.withValues(alpha: 0.4),
                  ),
                ),
                child: Text(
                  '$count',
                  textDirection: TextDirection.ltr,
                  style: const TextStyle(
                    fontFamily: 'Cairo',
                    fontSize: 10,
                    fontWeight: FontWeight.w900,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
            PositionedDirectional(
              top: 7,
              end: 7,
              child: Container(
                width: 26,
                height: 26,
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.4),
                  borderRadius: BorderRadius.circular(9),
                  border: Border.all(
                    color: AppPalette.gold.withValues(alpha: 0.35),
                  ),
                ),
                child: Icon(icon, size: 14, color: AppColors.lightGold),
              ),
            ),
            Align(
              alignment: Alignment.bottomCenter,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 7,
                  vertical: 9,
                ),
                child: Text(
                  label,
                  maxLines: 2,
                  textAlign: TextAlign.center,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: 'Cairo',
                    fontSize: 11,
                    height: 1.25,
                    fontWeight: FontWeight.w800,
                    color: selected ? AppColors.lightGold : Colors.white,
                  ),
                ),
              ),
            ),
            Positioned.fill(
              child: Material(
                color: Colors.transparent,
                child: InkWell(onTap: onTap),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// شريحة فلتر قماش (ثقيل أو خفيف) مع عدد الأعمال.
class FabricFilterChip extends StatelessWidget {
  final String label;
  final int count;
  final bool selected;
  final VoidCallback onTap;

  const FabricFilterChip({
    super.key,
    required this.label,
    required this.count,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(22),
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
          decoration: BoxDecoration(
            color: selected
                ? AppPalette.gold.withValues(alpha: 0.16)
                : AppPalette.panel,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(
              color: selected ? AppPalette.gold : AppPalette.line,
              width: selected ? 1.4 : 1,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                label,
                style: TextStyle(
                  fontFamily: 'Cairo',
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  color: selected ? AppPalette.goldLight : AppPalette.text,
                ),
              ),
              const SizedBox(width: 5),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 5,
                  vertical: 1,
                ),
                decoration: BoxDecoration(
                  color: AppPalette.gold.withValues(
                    alpha: selected ? 0.24 : 0.12,
                  ),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  '$count',
                  textDirection: TextDirection.ltr,
                  style: TextStyle(
                    fontFamily: 'Cairo',
                    fontSize: 9,
                    fontWeight: FontWeight.w900,
                    color: selected ? AppPalette.goldLight : AppPalette.gold,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// كارت إكسسوار في الشريط الأفقي: صورة + اسم النوع + عدد.
class AccessoryShowcaseCard extends StatelessWidget {
  final String label;
  final String imageUrl;
  final int count;
  final VoidCallback onTap;

  const AccessoryShowcaseCard({
    super.key,
    required this.label,
    required this.imageUrl,
    required this.count,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 112,
      child: Material(
        color: AppPalette.panel,
        borderRadius: BorderRadius.circular(16),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppPalette.line),
            ),
            child: Column(
              children: [
                Expanded(
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      CachedNetworkImage(
                        imageUrl: ImageUrl.thumbnail(imageUrl, width: 320),
                        memCacheWidth: 320,
                        fit: BoxFit.cover,
                        placeholder: (context, url) =>
                            ColoredBox(color: AppPalette.panel2),
                        errorWidget: (context, url, error) => ColoredBox(
                          color: AppPalette.panel2,
                          child: Center(
                            child: Icon(
                              Icons.category_rounded,
                              color: AppPalette.gold,
                              size: 24,
                            ),
                          ),
                        ),
                      ),
                      PositionedDirectional(
                        top: 6,
                        end: 6,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.5),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            '$count',
                            textDirection: TextDirection.ltr,
                            style: const TextStyle(
                              fontFamily: 'Cairo',
                              fontSize: 9,
                              fontWeight: FontWeight.w900,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 8,
                  ),
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: 'Cairo',
                      fontSize: 10.5,
                      fontWeight: FontWeight.w800,
                      color: AppPalette.text,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
