import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/utils/image_url.dart';

/// عناصر صفحة الهوم للعميل.
///
/// الهدف الأساسي إن العميل يشوف الصور بسرعة ويعرف الخامة: كل كارت
/// بيعرض القماش الثقيل والخفيف، والبانر بقى شريط صغير في الأول.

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

/// شريحة قسم صغيرة (ويفي / دابل ويفي / ...) مع عدد الأعمال.
class CategoryChip extends StatelessWidget {
  final String label;
  final int count;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  const CategoryChip({
    super.key,
    required this.label,
    required this.count,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(23),
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: selected
                ? AppPalette.gold.withValues(alpha: 0.18)
                : AppPalette.panel,
            borderRadius: BorderRadius.circular(23),
            border: Border.all(
              color: selected ? AppPalette.gold : AppPalette.line,
              width: selected ? 1.5 : 1,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                size: 15,
                color: selected ? AppPalette.gold : AppPalette.muted,
              ),
              const SizedBox(width: 5),
              Text(
                label,
                style: TextStyle(
                  fontFamily: 'Cairo',
                  fontSize: 11.5,
                  fontWeight: FontWeight.w800,
                  color: selected ? AppPalette.goldLight : AppPalette.text,
                ),
              ),
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 6,
                  vertical: 1,
                ),
                decoration: BoxDecoration(
                  color: selected
                      ? AppPalette.gold.withValues(alpha: 0.26)
                      : AppPalette.line.withValues(alpha: 0.55),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  '$count',
                  textDirection: TextDirection.ltr,
                  style: TextStyle(
                    fontFamily: 'Cairo',
                    fontSize: 9.5,
                    fontWeight: FontWeight.w900,
                    color: selected ? AppPalette.goldLight : AppPalette.muted,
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

/// بيانات صورة واحدة في شبكة الهوم.
class HomeWorkItem {
  final String imageUrl;
  final String category;
  final String? heavyFabric;
  final String? lightFabric;

  const HomeWorkItem({
    required this.imageUrl,
    required this.category,
    this.heavyFabric,
    this.lightFabric,
  });
}

/// كارت عمل واحد: صورة كبيرة + القسم + اسم القماش الثقيل والخفيف.
class HomeWorkCard extends StatelessWidget {
  final HomeWorkItem item;
  final double height;
  final bool wide;
  final VoidCallback onTap;

  const HomeWorkCard({
    super.key,
    required this.item,
    required this.height,
    required this.onTap,
    this.wide = false,
  });

  @override
  Widget build(BuildContext context) {
    final heavy = item.heavyFabric?.trim() ?? '';
    final light = item.lightFabric?.trim() ?? '';

    return SizedBox(
      height: height,
      child: Material(
        color: AppPalette.panel,
        borderRadius: BorderRadius.circular(18),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Stack(
            fit: StackFit.expand,
            children: [
              // خلفية محيطية من نفس الصورة (مصغّرة ومغمّقة) عشان الكارت
              // يبقى مليان من غير ما نقص الصورة.
              CachedNetworkImage(
                imageUrl: ImageUrl.thumbnail(item.imageUrl, width: 120),
                memCacheWidth: 120,
                fit: BoxFit.cover,
                placeholder: (context, url) =>
                    ColoredBox(color: AppPalette.panel2),
                errorWidget: (context, url, error) =>
                    ColoredBox(color: AppPalette.panel2),
              ),
              const ColoredBox(color: Color(0xB3060504)),
              // الصورة كاملة — العميل يشوف الستارة كلها مش جزء منها.
              Padding(
                padding: const EdgeInsets.all(2),
                child: CachedNetworkImage(
                  imageUrl: ImageUrl.thumbnail(
                    item.imageUrl,
                    width: wide ? 1000 : 620,
                  ),
                  memCacheWidth: wide ? 1000 : 620,
                  fit: BoxFit.contain,
                  placeholder: (context, url) =>
                      ColoredBox(color: AppPalette.panel2),
                  errorWidget: (context, url, error) => ColoredBox(
                    color: AppPalette.panel2,
                    child: Center(
                      child: Icon(
                        Icons.broken_image_outlined,
                        color: AppPalette.muted,
                        size: 28,
                      ),
                    ),
                  ),
                ),
              ),
              DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.black.withValues(alpha: 0.0),
                      Colors.black.withValues(alpha: 0.15),
                      Colors.black.withValues(alpha: 0.90),
                    ],
                    stops: const [0.38, 0.62, 1],
                  ),
                ),
              ),
              // القسم (ويفي / دابل ويفي / ...)
              PositionedDirectional(
                top: 9,
                start: 9,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.42),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: AppColors.primaryGold.withValues(alpha: 0.45),
                    ),
                  ),
                  child: Text(
                    item.category,
                    style: TextStyle(
                      fontFamily: 'Cairo',
                      fontSize: wide ? 10.5 : 9.5,
                      fontWeight: FontWeight.w800,
                      color: AppColors.lightGold,
                    ),
                  ),
                ),
              ),
              PositionedDirectional(
                top: 9,
                end: 9,
                child: Container(
                  width: 26,
                  height: 26,
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.40),
                    borderRadius: BorderRadius.circular(9),
                  ),
                  child: const Icon(
                    Icons.open_in_full_rounded,
                    size: 13,
                    color: Colors.white,
                  ),
                ),
              ),
              // الخامة: القماش الثقيل وتحته الخفيف
              if (heavy.isNotEmpty || light.isNotEmpty)
                PositionedDirectional(
                  start: wide ? 14 : 10,
                  end: wide ? 14 : 10,
                  bottom: wide ? 13 : 10,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (heavy.isNotEmpty)
                        _FabricLine(
                          label: heavy,
                          dotColor: AppColors.lightGold,
                          fontSize: wide ? 13 : 11,
                          bold: true,
                        ),
                      if (light.isNotEmpty)
                        _FabricLine(
                          label: light,
                          dotColor: const Color(0xFFC4B5FD),
                          fontSize: wide ? 11.5 : 10,
                          topPadding: heavy.isNotEmpty ? 4 : 0,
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

/// سطر قماش داخل الكارت: نقطة ملونة + اسم الخامة.
class _FabricLine extends StatelessWidget {
  final String label;
  final Color dotColor;
  final double fontSize;
  final bool bold;
  final double topPadding;

  const _FabricLine({
    required this.label,
    required this.dotColor,
    required this.fontSize,
    this.bold = false,
    this.topPadding = 0,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(top: topPadding),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(
              color: dotColor,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 5),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: 'Cairo',
                fontSize: fontSize,
                fontWeight: bold ? FontWeight.w900 : FontWeight.w700,
                height: 1.25,
                color: Colors.white,
                shadows: const [
                  Shadow(blurRadius: 6, color: Colors.black54),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// شبكة أعمال بشكل متدرّج (ماسونري): أول صورة كبيرة، والباقي عمودين
/// بارتفاعات مختلفة عشان الصور تبقى هي البطل مش التصميم.
class HomeWorksMasonry extends StatelessWidget {
  final List<HomeWorkItem> items;
  final void Function(int index) onTap;

  const HomeWorksMasonry({
    super.key,
    required this.items,
    required this.onTap,
  });

  static const List<double> _heights = [
    300,
    262,
    318,
    276,
    294,
    244,
  ];

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return const SizedBox.shrink();

    final hasLead = items.length > 2;
    final lead = hasLead ? items.first : null;
    final rest = items.skip(hasLead ? 1 : 0).toList(growable: false);

    final left = <Widget>[];
    final right = <Widget>[];
    var leftHeight = 0.0;
    var rightHeight = 0.0;

    for (var i = 0; i < rest.length; i++) {
      final index = i + (hasLead ? 1 : 0);
      final height = _heights[i % _heights.length];
      final card = Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: HomeWorkCard(
          item: rest[i],
          height: height,
          onTap: () => onTap(index),
        ),
      );

      if (leftHeight <= rightHeight) {
        left.add(card);
        leftHeight += height + 12;
      } else {
        right.add(card);
        rightHeight += height + 12;
      }
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        children: [
          if (lead != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: HomeWorkCard(
                item: lead,
                height: 292,
                wide: true,
                onTap: () => onTap(0),
              ),
            ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: Column(children: left)),
              const SizedBox(width: 12),
              Expanded(child: Column(children: right)),
            ],
          ),
        ],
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
      width: 108,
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
