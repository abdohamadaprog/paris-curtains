import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/utils/digits.dart';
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

/// شريحة قسم صغيرة (كل الستاير / ويفي / إكسسوارات ...) مع عدد الأعمال.
class CategoryChip extends StatelessWidget {
  final String label;
  final int count;
  final IconData? icon;
  final Widget? iconWidget;
  final bool selected;
  final bool highlight;
  final VoidCallback onTap;

  const CategoryChip({
    super.key,
    required this.label,
    required this.count,
    this.icon,
    this.iconWidget,
    required this.selected,
    this.highlight = false,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isHot = selected || highlight;
    final fg = highlight
        ? const Color(0xFF1A140A)
        : (selected ? AppPalette.goldLight : AppPalette.text);
    final border = highlight
        ? AppPalette.gold
        : (selected
              ? AppPalette.gold.withValues(alpha: 0.75)
              : AppPalette.line.withValues(alpha: 0.9));
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(999),
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          padding: const EdgeInsetsDirectional.fromSTEB(13, 8, 10, 8),
          decoration: BoxDecoration(
            gradient: highlight
                ? const LinearGradient(
                    colors: [Color(0xFFF3D98A), Color(0xFFD4AF37)],
                    begin: Alignment.topRight,
                    end: Alignment.bottomLeft,
                  )
                : (selected
                      ? LinearGradient(
                          colors: [
                            AppPalette.gold.withValues(alpha: 0.22),
                            AppPalette.gold.withValues(alpha: 0.10),
                          ],
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                        )
                      : null),
            color: isHot ? null : AppPalette.panel.withValues(alpha: 0.88),
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: border, width: highlight ? 1.2 : 1),
            boxShadow: isHot
                ? [
                    BoxShadow(
                      color: AppPalette.gold.withValues(
                        alpha: highlight ? 0.28 : 0.12,
                      ),
                      blurRadius: highlight ? 14 : 10,
                      offset: const Offset(0, 4),
                    ),
                  ]
                : null,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (highlight)
                Padding(
                  padding: const EdgeInsetsDirectional.only(end: 6),
                  child: Icon(
                    Icons.auto_awesome_rounded,
                    size: 14,
                    color: const Color(0xFF1A140A),
                  ),
                )
              else if (iconWidget != null)
                Padding(
                  padding: const EdgeInsetsDirectional.only(end: 6),
                  child: iconWidget,
                )
              else
                AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  width: 6,
                  height: 6,
                  margin: const EdgeInsetsDirectional.only(end: 7),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: selected ? AppPalette.gold : AppPalette.line,
                  ),
                ),
              Text(
                label,
                style: TextStyle(
                  fontFamily: 'Cairo',
                  fontSize: 11.8,
                  height: 1.2,
                  fontWeight: isHot ? FontWeight.w900 : FontWeight.w700,
                  color: fg,
                ),
              ),
              const SizedBox(width: 7),
              Container(
                constraints: const BoxConstraints(minWidth: 22),
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                decoration: BoxDecoration(
                  color: highlight
                      ? Colors.black.withValues(alpha: 0.12)
                      : (selected
                            ? AppPalette.gold.withValues(alpha: 0.22)
                            : Colors.white.withValues(alpha: 0.04)),
                  borderRadius: BorderRadius.circular(999),
                  border: highlight
                      ? null
                      : Border.all(
                          color: selected
                              ? AppPalette.gold.withValues(alpha: 0.35)
                              : AppPalette.line.withValues(alpha: 0.7),
                        ),
                ),
                alignment: Alignment.center,
                child: Text(
                  toArabicDigits(count),
                  textDirection: TextDirection.ltr,
                  style: TextStyle(
                    fontFamily: 'Cairo',
                    fontSize: 9.5,
                    height: 1.2,
                    fontWeight: FontWeight.w800,
                    color: highlight
                        ? const Color(0xFF1A140A)
                        : (selected ? AppPalette.goldLight : AppPalette.muted),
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
  final bool isFeatured;

  const HomeWorkItem({
    required this.imageUrl,
    required this.category,
    this.heavyFabric,
    this.lightFabric,
    this.isFeatured = false,
  });
}

/// كارت عمل واحد: صورة كبيرة + القسم + اسم القماش الثقيل والخفيف.
class HomeWorkCard extends StatefulWidget {
  final HomeWorkItem item;
  final double height;
  final bool wide;
  final VoidCallback onTap;

  /// وسم حركة الانتقال للعارض (Hero). لو null الكارت بيتحرك عادي.
  final String? heroTag;

  const HomeWorkCard({
    super.key,
    required this.item,
    required this.height,
    required this.onTap,
    this.wide = false,
    this.heroTag,
  });

  @override
  State<HomeWorkCard> createState() => _HomeWorkCardState();
}

class _HomeWorkCardState extends State<HomeWorkCard> {
  bool _pressed = false;

  void _setPressed(bool value) {
    if (_pressed == value) return;
    setState(() => _pressed = value);
  }

  Widget _heroImage() {
    final wide = widget.wide;
    final image = CachedNetworkImage(
      imageUrl: ImageUrl.thumbnail(
        widget.item.imageUrl,
        width: wide ? 1000 : 620,
      ),
      memCacheWidth: wide ? 1000 : 620,
      fit: BoxFit.contain,
      placeholder: (context, url) => ColoredBox(color: AppPalette.panel2),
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
    );

    final tag = widget.heroTag;
    if (tag == null) return image;
    return Hero(tag: tag, child: image);
  }

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    final wide = widget.wide;
    final heavy = item.heavyFabric?.trim() ?? '';
    final light = item.lightFabric?.trim() ?? '';

    return SizedBox(
      height: widget.height,
      child: AnimatedScale(
        scale: _pressed ? 0.985 : 1,
        duration: const Duration(milliseconds: 130),
        curve: Curves.easeOut,
        child: Material(
          color: AppPalette.panel,
          borderRadius: BorderRadius.circular(20),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: widget.onTap,
            onTapDown: (_) => _setPressed(true),
            onTapUp: (_) => _setPressed(false),
            onTapCancel: () => _setPressed(false),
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
                Padding(padding: const EdgeInsets.all(2), child: _heroImage()),
                DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.black.withValues(alpha: 0.0),
                        Colors.black.withValues(alpha: 0.12),
                        Colors.black.withValues(alpha: 0.92),
                      ],
                      stops: const [0.42, 0.64, 1],
                    ),
                  ),
                ),
                // إطار ذهبي رفيع جوه الكارت.
                IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: AppColors.primaryGold.withValues(alpha: 0.28),
                      ),
                    ),
                  ),
                ),
                // خط فضي نيون رفيع على الحرف العلوي — لمسة بلاتينية تكسر
                // الذهبي من غير ما تسيطر على الكارت.
                IgnorePointer(
                  child: Align(
                    alignment: Alignment.topCenter,
                    child: Container(
                      height: 1.4,
                      margin: EdgeInsets.symmetric(horizontal: wide ? 26 : 20),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(99),
                        gradient: const LinearGradient(
                          colors: [
                            Color(0x00FFFFFF),
                            Color(0xB3E8ECFA),
                            Color(0x00FFFFFF),
                          ],
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0x809FB7FF),
                            blurRadius: 9,
                            spreadRadius: 0.5,
                          ),
                        ],
                      ),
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
                      gradient: LinearGradient(
                        begin: Alignment.topRight,
                        end: Alignment.bottomLeft,
                        colors: [
                          Colors.black.withValues(alpha: 0.62),
                          const Color(0xFF2A2E3A).withValues(alpha: 0.55),
                        ],
                      ),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: const Color(0xFFE6E9F5).withValues(alpha: 0.78),
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(
                            0xFFAFC4FF,
                          ).withValues(alpha: 0.42),
                          blurRadius: 11,
                          spreadRadius: 0.6,
                        ),
                      ],
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (item.isFeatured) ...[
                          const Icon(
                            Icons.workspace_premium_rounded,
                            size: 11,
                            color: AppColors.lightGold,
                          ),
                          const SizedBox(width: 3),
                        ],
                        Text(
                          item.category,
                          style: TextStyle(
                            fontFamily: 'Cairo',
                            fontSize: wide ? 10.5 : 9.5,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.2,
                            color: const Color(0xFFF4F6FF),
                          ),
                        ),
                      ],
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
                      color: Colors.black.withValues(alpha: 0.42),
                      borderRadius: BorderRadius.circular(9),
                      border: Border.all(
                        color: const Color(0xFFE6E9F5).withValues(alpha: 0.55),
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(
                            0xFFAFC4FF,
                          ).withValues(alpha: 0.28),
                          blurRadius: 8,
                        ),
                      ],
                    ),
                    child: const Icon(
                      Icons.open_in_full_rounded,
                      size: 12,
                      color: Color(0xFFF4F6FF),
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
                            tag: 'ثقيل',
                            label: heavy,
                            dotColor: AppColors.lightGold,
                            fontSize: wide ? 13 : 11,
                            bold: true,
                          ),
                        if (light.isNotEmpty)
                          _FabricLine(
                            tag: 'خفيف',
                            label: light,
                            dotColor: const Color(0xFFC4B5FD),
                            fontSize: wide ? 11.5 : 10,
                            topPadding: heavy.isNotEmpty ? 5 : 0,
                          ),
                      ],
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

/// وسم صورة العمل في العارض (Hero) — فريد لكل صورة في القائمة.
String workHeroTag(String imageUrl, int index) => 'work-$index-$imageUrl';

/// سطر قماش داخل الكارت: شيب صغير (ثقيل/خفيف) + اسم الخامة.
class _FabricLine extends StatelessWidget {
  final String tag;
  final String label;
  final Color dotColor;
  final double fontSize;
  final bool bold;
  final double topPadding;

  const _FabricLine({
    required this.tag,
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
            padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
            decoration: BoxDecoration(
              color: dotColor.withValues(alpha: 0.18),
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: dotColor.withValues(alpha: 0.45)),
            ),
            child: Text(
              tag,
              style: TextStyle(
                fontFamily: 'Cairo',
                fontSize: fontSize - 3.5,
                fontWeight: FontWeight.w800,
                height: 1.2,
                color: dotColor,
              ),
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
                shadows: const [Shadow(blurRadius: 6, color: Colors.black54)],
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

  const HomeWorksMasonry({super.key, required this.items, required this.onTap});

  static const List<double> _heights = [300, 262, 318, 276, 294, 244];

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
        child: _FadeUp(
          index: index,
          child: HomeWorkCard(
            item: rest[i],
            height: height,
            heroTag: workHeroTag(rest[i].imageUrl, index),
            onTap: () => onTap(index),
          ),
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
              child: _FadeUp(
                index: 0,
                child: HomeWorkCard(
                  item: lead,
                  height: 300,
                  wide: true,
                  heroTag: workHeroTag(lead.imageUrl, 0),
                  onTap: () => onTap(0),
                ),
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

/// ظهور ناعم للأعلى عند أول تحميل (تدريجي كأن الكروت بتنزل واحدة ورا التانية).
class _FadeUp extends StatefulWidget {
  final Widget child;
  final int index;

  const _FadeUp({required this.child, required this.index});

  @override
  State<_FadeUp> createState() => _FadeUpState();
}

class _FadeUpState extends State<_FadeUp> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 420),
  );
  late final Animation<double> _curve = CurvedAnimation(
    parent: _controller,
    curve: Curves.easeOutCubic,
  );

  @override
  void initState() {
    super.initState();
    final delay = Duration(milliseconds: 45 * (widget.index % 6));
    Future<void>.delayed(delay, () {
      if (mounted) _controller.forward();
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _curve,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0, 0.05),
          end: Offset.zero,
        ).animate(_curve),
        child: widget.child,
      ),
    );
  }
}

/// شريحة فلتر قماش (تقيل أو خفيف) مع عدد الأعمال.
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
        borderRadius: BorderRadius.circular(999),
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOutCubic,
          padding: const EdgeInsetsDirectional.fromSTEB(10, 7, 8, 7),
          decoration: BoxDecoration(
            color: selected
                ? AppPalette.gold.withValues(alpha: 0.14)
                : AppPalette.panel.withValues(alpha: 0.9),
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: selected
                  ? AppPalette.gold.withValues(alpha: 0.8)
                  : AppPalette.line.withValues(alpha: 0.9),
              width: 1,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                width: 18,
                height: 18,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: selected
                      ? AppPalette.gold
                      : Colors.white.withValues(alpha: 0.03),
                  border: Border.all(
                    color: selected
                        ? AppPalette.gold
                        : AppPalette.line.withValues(alpha: 0.9),
                  ),
                ),
                child: Icon(
                  selected ? Icons.check_rounded : Icons.add_rounded,
                  size: 12,
                  color: selected ? AppColors.bgDark : AppPalette.muted,
                ),
              ),
              const SizedBox(width: 7),
              Text(
                label,
                style: TextStyle(
                  fontFamily: 'Cairo',
                  fontSize: 11,
                  height: 1.2,
                  fontWeight: FontWeight.w800,
                  color: selected ? AppPalette.goldLight : AppPalette.text,
                ),
              ),
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                decoration: BoxDecoration(
                  color: AppPalette.gold.withValues(
                    alpha: selected ? 0.22 : 0.10,
                  ),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  toArabicDigits(count),
                  textDirection: TextDirection.ltr,
                  style: TextStyle(
                    fontFamily: 'Cairo',
                    fontSize: 9,
                    height: 1.2,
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
                            toArabicDigits(count),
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
