import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/utils/digits.dart';
import '../../../core/utils/image_url.dart';

/// نص بتدرج ذهبي فاخر.
class GoldText extends StatelessWidget {
  final String text;
  final TextStyle? style;
  final TextAlign? textAlign;

  const GoldText(this.text, {super.key, this.style, this.textAlign});

  @override
  Widget build(BuildContext context) {
    return ShaderMask(
      blendMode: BlendMode.srcIn,
      shaderCallback: (bounds) => AppColors.goldGradient.createShader(bounds),
      child: Text(
        text,
        textAlign: textAlign,
        style: (style ?? const TextStyle()).copyWith(color: Colors.white),
      ),
    );
  }
}

/// زر ذهبي بحواف دائرية.
class GoldPillButton extends StatelessWidget {
  final String label;
  final IconData? icon;
  final VoidCallback onTap;
  final bool compact;

  const GoldPillButton({
    super.key,
    required this.label,
    required this.onTap,
    this.icon,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Material(
      color: Colors.transparent,
      child: Ink(
        decoration: BoxDecoration(
          gradient: AppColors.goldGradient,
          borderRadius: BorderRadius.circular(30),
          boxShadow: [
            BoxShadow(
              color: AppColors.primaryGold.withValues(alpha: 0.35),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(30),
          onTap: onTap,
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: compact ? 12 : 18,
              vertical: compact ? 7 : 10,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  label,
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: AppColors.bgDark,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                if (icon != null) ...[
                  const SizedBox(width: 6),
                  Icon(icon, size: 16, color: AppColors.bgDark),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// عنوان قسم بشريط ذهبي جانبي.
class SectionTitle extends StatelessWidget {
  final String title;
  final Widget? trailing;
  final EdgeInsetsGeometry padding;

  const SectionTitle({
    super.key,
    required this.title,
    this.trailing,
    this.padding = const EdgeInsetsDirectional.fromSTEB(16, 0, 16, 12),
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Padding(
      padding: padding,
      child: Row(
        children: [
          Container(
            width: 4,
            height: 22,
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
            child: Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }
}

/// كبسولة عدد الصور.
class CountPill extends StatelessWidget {
  final int count;

  const CountPill({super.key, required this.count});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      decoration: BoxDecoration(
        color: AppColors.primaryGold.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.primaryGold.withValues(alpha: 0.4)),
      ),
      child: Text(
        '${toArabicDigits(count)} صورة',
        style: theme.textTheme.labelSmall?.copyWith(
          color: AppColors.primaryGold,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}

/// البانر الإعلاني في أعلى الصفحة — بانر سينمائي صغير مع دعوة للاكتشاف.
class PromoBanner extends StatelessWidget {
  final List<String> images;
  final int index;
  final PageController controller;
  final ValueChanged<int> onPageChanged;
  final VoidCallback onBrowse;

  const PromoBanner({
    super.key,
    required this.images,
    required this.index,
    required this.controller,
    required this.onPageChanged,
    required this.onBrowse,
  });

  @override
  Widget build(BuildContext context) {
    const gold = AppColors.primaryGold;
    const lightGold = AppColors.lightGold;
    final count = images.isEmpty ? 1 : images.length;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 10),
      child: Container(
        height: 150,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: gold.withValues(alpha: 0.55), width: 1.1),
          boxShadow: [
            BoxShadow(
              color: gold.withValues(alpha: 0.20),
              blurRadius: 22,
              offset: const Offset(0, 8),
            ),
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.22),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(23),
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (images.isEmpty)
                // مفيش برومو؟ يبقى بانر هوية أنيق بدل مكان فاضي.
                const _BrandBannerBackdrop()
              else
                PageView.builder(
                  controller: controller,
                  itemCount: count,
                  onPageChanged: onPageChanged,
                  itemBuilder: (context, i) {
                    return CachedNetworkImage(
                      imageUrl: ImageUrl.banner(images[i]),
                      memCacheWidth: 1100,
                      fit: BoxFit.cover,
                      placeholder: (context, url) =>
                          const ColoredBox(color: AppColors.bgDark),
                      errorWidget: (context, url, error) =>
                          const _BrandBannerBackdrop(),
                    );
                  },
                ),

              // تعتيم من اليمين للشمال عشان النص يبان فوق أي صورة.
              IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: AlignmentDirectional.centerStart,
                      end: AlignmentDirectional.centerEnd,
                      colors: [
                        const Color(0xF2070604),
                        const Color(0x8C070604),
                        Colors.transparent,
                      ],
                      stops: const [0, 0.52, 1],
                    ),
                  ),
                ),
              ),
              // لمعة ذهبية خفيفة أعلى البانر.
              IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        lightGold.withValues(alpha: 0.16),
                        Colors.transparent,
                      ],
                      stops: const [0, 0.45],
                    ),
                  ),
                ),
              ),

              // أي دوسة على البانر تفتح المعرض الكامل.
              Positioned.fill(
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(onTap: onBrowse),
                ),
              ),

              PositionedDirectional(
                start: 16,
                end: 96,
                top: 14,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.35),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: lightGold.withValues(alpha: 0.75),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.auto_awesome_rounded,
                            size: 10,
                            color: lightGold,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            'تشكيلة باريس',
                            style: TextStyle(
                              fontFamily: 'Cairo',
                              fontSize: 9,
                              fontWeight: FontWeight.w800,
                              color: lightGold,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'ستائر تليق ببيتك',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: 'Aref Ruqaa',
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        height: 1.15,
                        color: Colors.white,
                        shadows: [
                          Shadow(blurRadius: 10, color: Colors.black54),
                        ],
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'تصميم وتنفيذ بأيدي باريس للستائر',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: 'Cairo',
                        fontSize: 9.5,
                        height: 1.4,
                        color: Colors.white.withValues(alpha: 0.78),
                      ),
                    ),
                  ],
                ),
              ),

              // دعوة الاكتشاف أسفل يمين البانر.
              PositionedDirectional(
                start: 16,
                bottom: 12,
                child: Material(
                  color: gold.withValues(alpha: 0.94),
                  shape: const StadiumBorder(),
                  child: InkWell(
                    customBorder: const StadiumBorder(),
                    onTap: onBrowse,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 11,
                        vertical: 6,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: const [
                          Text(
                            'اكتشف التشكيلة',
                            style: TextStyle(
                              fontFamily: 'Cairo',
                              fontSize: 10,
                              fontWeight: FontWeight.w900,
                              color: AppColors.bgDark,
                            ),
                          ),
                          SizedBox(width: 4),
                          Icon(
                            Icons.arrow_back_rounded,
                            size: 13,
                            color: AppColors.bgDark,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),

              // مؤشرات الصفحات (خطوط ذهبية) — أو عدّاد لو الصور كتير.
              if (count > 1)
                PositionedDirectional(
                  end: 14,
                  bottom: 14,
                  child: count <= 7
                      ? Row(
                          mainAxisSize: MainAxisSize.min,
                          children: List.generate(count, (i) {
                            final active = index == i;
                            return AnimatedContainer(
                              duration: const Duration(milliseconds: 260),
                              curve: Curves.easeOutCubic,
                              margin: const EdgeInsets.symmetric(horizontal: 2),
                              width: active ? 16 : 5,
                              height: 4,
                              decoration: BoxDecoration(
                                color: active ? lightGold : Colors.white38,
                                borderRadius: BorderRadius.circular(8),
                                boxShadow: active
                                    ? [
                                        BoxShadow(
                                          color: lightGold.withValues(
                                            alpha: 0.6,
                                          ),
                                          blurRadius: 6,
                                        ),
                                      ]
                                    : null,
                              ),
                            );
                          }),
                        )
                      : Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.45),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: Colors.white24),
                          ),
                          child: Text(
                            '${toArabicDigits(index + 1)} / ${toArabicDigits(count)}',
                            textDirection: TextDirection.ltr,
                            style: const TextStyle(
                              fontFamily: 'Cairo',
                              fontSize: 9.5,
                              fontWeight: FontWeight.w800,
                              color: Colors.white70,
                            ),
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

/// خلفية بانر هوية بديلة (لما مفيش صور برومو مرفوعة).
class _BrandBannerBackdrop extends StatelessWidget {
  const _BrandBannerBackdrop();

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: [Color(0xFF3A2B16), Color(0xFF120F0A)],
        ),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          PositionedDirectional(
            end: -18,
            top: -26,
            child: Icon(
              Icons.curtains_rounded,
              size: 150,
              color: AppColors.primaryGold.withValues(alpha: 0.16),
            ),
          ),
          PositionedDirectional(
            end: 34,
            bottom: -30,
            child: Icon(
              Icons.auto_awesome,
              size: 68,
              color: AppColors.lightGold.withValues(alpha: 0.12),
            ),
          ),
        ],
      ),
    );
  }
}

/// بطاقة تصنيف في الشريط الأفقي.
class CategoryTile extends StatelessWidget {
  final String label;
  final String imageUrl;
  final bool selected;
  final VoidCallback onTap;

  const CategoryTile({
    super.key,
    required this.label,
    required this.imageUrl,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      width: 94,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: selected
              ? AppColors.lightGold
              : AppColors.primaryGold.withValues(alpha: 0.3),
          width: selected ? 2 : 1,
        ),
        boxShadow: selected
            ? [
                BoxShadow(
                  color: AppColors.primaryGold.withValues(alpha: 0.35),
                  blurRadius: 14,
                  offset: const Offset(0, 4),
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
              imageUrl: ImageUrl.thumbnail(imageUrl, width: 300),
              memCacheWidth: 300,
              fit: BoxFit.cover,
              placeholder: (context, url) =>
                  const ColoredBox(color: AppColors.surfaceDark),
              errorWidget: (context, url, error) => const ColoredBox(
                color: AppColors.surfaceDark,
                child: Icon(
                  Icons.image_outlined,
                  color: AppColors.primaryGold,
                  size: 22,
                ),
              ),
            ),
            if (!selected)
              ColoredBox(color: Colors.black.withValues(alpha: 0.28)),
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.black.withValues(alpha: 0.02),
                    Colors.black.withValues(alpha: 0.88),
                  ],
                ),
              ),
            ),
            Align(
              alignment: Alignment.bottomCenter,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
                child: Text(
                  label,
                  maxLines: 2,
                  textAlign: TextAlign.center,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: selected ? AppColors.lightGold : Colors.white,
                    fontWeight: FontWeight.w700,
                    fontSize: 11,
                    height: 1.25,
                  ),
                ),
              ),
            ),
            if (selected)
              PositionedDirectional(
                top: 6,
                end: 6,
                child: Container(
                  width: 20,
                  height: 20,
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: AppColors.goldGradient,
                  ),
                  child: const Icon(
                    Icons.check_rounded,
                    size: 14,
                    color: AppColors.bgDark,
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

/// بطاقة صورة في شبكة المعرض.
class GalleryImageCard extends StatelessWidget {
  final String imageUrl;
  final String category;
  final bool isDark;
  final VoidCallback onTap;
  final bool compact;

  const GalleryImageCard({
    super.key,
    required this.imageUrl,
    required this.category,
    required this.isDark,
    required this.onTap,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: isDark
                ? Colors.black.withValues(alpha: 0.45)
                : AppColors.primaryGold.withValues(alpha: 0.2),
            blurRadius: 16,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Material(
        color: isDark ? AppColors.surfaceDark : Colors.white,
        borderRadius: BorderRadius.circular(20),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Stack(
            fit: StackFit.expand,
            children: [
              // خلفية محيطية مغمّقة + الصورة كاملة من غير قص.
              CachedNetworkImage(
                imageUrl: imageUrl,
                memCacheWidth: 160,
                fit: BoxFit.cover,
                color: Colors.black.withValues(alpha: 0.72),
                colorBlendMode: BlendMode.darken,
                placeholder: (context, url) =>
                    const ColoredBox(color: AppColors.surfaceDark),
                errorWidget: (context, url, error) =>
                    const ColoredBox(color: AppColors.surfaceDark),
              ),
              Padding(
                padding: EdgeInsets.all(compact ? 2 : 3),
                child: CachedNetworkImage(
                  imageUrl: imageUrl,
                  memCacheWidth: 700,
                  fit: BoxFit.contain,
                  placeholder: (context, url) => const ColoredBox(
                    color: AppColors.surfaceDark,
                    child: Center(
                      child: CircularProgressIndicator(
                        color: AppColors.primaryGold,
                        strokeWidth: 2,
                      ),
                    ),
                  ),
                  errorWidget: (context, url, error) => const ColoredBox(
                    color: AppColors.surfaceDark,
                    child: Center(
                      child: Icon(
                        Icons.broken_image_outlined,
                        color: Colors.grey,
                        size: 36,
                      ),
                    ),
                  ),
                ),
              ),
              const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Colors.transparent, Color(0xE6000000)],
                    stops: [0.55, 1],
                  ),
                ),
              ),
              IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: AppColors.primaryGold.withValues(alpha: 0.4),
                    ),
                  ),
                ),
              ),
              PositionedDirectional(
                start: compact ? 6 : 10,
                end: compact ? 6 : 10,
                bottom: compact ? 6 : 10,
                child: Row(
                  children: [
                    if (compact)
                      const Spacer()
                    else ...[
                      Expanded(
                        child: Align(
                          alignment: AlignmentDirectional.centerStart,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.black.withValues(alpha: 0.5),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: AppColors.primaryGold.withValues(
                                  alpha: 0.45,
                                ),
                              ),
                            ),
                            child: Text(
                              category,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                    ],
                    Container(
                      width: compact ? 24 : 30,
                      height: compact ? 24 : 30,
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: AppColors.goldGradient,
                      ),
                      child: Icon(
                        Icons.zoom_in_rounded,
                        size: compact ? 15 : 18,
                        color: AppColors.bgDark,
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

/// رسالة حالة (خطأ / لا توجد صور).
class GalleryMessageView extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback? onRetry;

  const GalleryMessageView({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 76,
              height: 76,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.primaryGold.withValues(alpha: 0.1),
                border: Border.all(
                  color: AppColors.primaryGold.withValues(alpha: 0.35),
                ),
              ),
              child: Icon(icon, size: 34, color: AppColors.primaryGold),
            ),
            const SizedBox(height: 14),
            Text(
              title,
              textAlign: TextAlign.center,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
              ),
            ),
            if (onRetry != null) ...[
              const SizedBox(height: 16),
              GoldPillButton(
                label: 'إعادة المحاولة',
                icon: Icons.refresh_rounded,
                onTap: onRetry!,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
