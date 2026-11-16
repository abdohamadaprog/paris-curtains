import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/utils/contact_links.dart';
import '../../auth/login_page.dart';

/// رأس الصفحة الرئيسية: هوية باريس + تواصل سريع + تبديل الثيم.
class HomeAppBar extends StatelessWidget {
  final bool isDarkMode;
  final VoidCallback onThemeToggle;

  const HomeAppBar({
    super.key,
    required this.isDarkMode,
    required this.onThemeToggle,
  });

  @override
  Widget build(BuildContext context) {
    final gold = AppPalette.gold;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 8, 14, 6),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
          padding: const EdgeInsets.fromLTRB(12, 9, 12, 8),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topRight,
              end: Alignment.bottomLeft,
              colors: isDark
                  ? const [Color(0xFF23232F), Color(0xFF12121A)]
                  : const [Colors.white, AppColors.bgCreamy],
            ),
            borderRadius: BorderRadius.circular(26),
            border: Border.all(color: gold.withValues(alpha: 0.38)),
            boxShadow: [
              BoxShadow(
                color: gold.withValues(alpha: isDark ? 0.13 : 0.20),
                blurRadius: 26,
                offset: const Offset(0, 10),
              ),
              BoxShadow(
                color: Colors.black.withValues(alpha: isDark ? 0.35 : 0.06),
                blurRadius: 8,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  // اللوجو: الضغط المطول يفتح تسجيل الدخول
                  GestureDetector(
                    onLongPress: () {
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => const LoginPage(),
                        ),
                      );
                    },
                    child: Container(
                      width: 50,
                      height: 50,
                      padding: const EdgeInsets.all(2.5),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: AppColors.goldGradient,
                        boxShadow: [
                          BoxShadow(
                            color: gold.withValues(alpha: 0.35),
                            blurRadius: 12,
                            offset: const Offset(0, 3),
                          ),
                        ],
                      ),
                      child: Container(
                        padding: const EdgeInsets.all(2),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: isDark ? AppColors.bgDark : Colors.white,
                        ),
                        child: ClipOval(
                          child: Image.asset(
                            'assets/images/logo.png',
                            fit: BoxFit.cover,
                            errorBuilder: (context, error, stackTrace) {
                              return Icon(
                                Icons.curtains,
                                color: gold,
                                size: 26,
                              );
                            },
                          ),
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(width: 12),

                  // اسم المحل والشعار
                  Expanded(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'باريس للستائر',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontFamily: 'Aref Ruqaa',
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                            height: 1.15,
                            color: isDark ? AppColors.lightGold : gold,
                            shadows: [
                              Shadow(
                                color: AppColors.primaryGold.withValues(alpha: 0.28),
                                blurRadius: 8,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 2),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 14,
                              height: 1.4,
                              color: gold.withValues(alpha: 0.8),
                            ),
                            const SizedBox(width: 6),
                            Flexible(
                              child: Text(
                                'فخامة التصميم وأناقة التفصيل الملكي',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontFamily: 'Cairo',
                                  fontSize: 9,
                                  fontWeight: FontWeight.w600,
                                  color: AppPalette.muted,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(width: 6),

                  _HeaderIconButton(
                    tooltip: isDarkMode ? 'الوضع الفاتح' : 'الوضع الداكن',
                    icon: isDarkMode
                        ? Icons.light_mode_rounded
                        : Icons.dark_mode_rounded,
                    onPressed: onThemeToggle,
                  ),
                ],
              ),

              // فاصل ذهبي رفيع
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 7),
                child: Container(
                  height: 1,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        gold.withValues(alpha: 0.0),
                        gold.withValues(alpha: 0.45),
                        gold.withValues(alpha: 0.0),
                      ],
                    ),
                  ),
                ),
              ),

              // سطر سريع: الموقع + واتساب + اتصال
              Row(
                children: [
                  Icon(
                    Icons.location_on_rounded,
                    size: 13,
                    color: gold.withValues(alpha: 0.9),
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      'بنها · معاينة وتوصيل لجميع المحافظات',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: 'Cairo',
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                        color: AppPalette.muted,
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  _QuickAction(
                    tooltip: 'واتساب',
                    icon: Icons.chat_rounded,
                    color: const Color(0xFF25D366),
                    onTap: () => ParisContact.openWhatsApp(context),
                  ),
                  const SizedBox(width: 6),
                  _QuickAction(
                    tooltip: 'اتصال',
                    icon: Icons.call_rounded,
                    color: gold,
                    onTap: () => ParisContact.call(context),
                  ),
                ],
              ),
            ],
          ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HeaderIconButton extends StatelessWidget {
  final String tooltip;
  final IconData icon;
  final VoidCallback onPressed;

  const _HeaderIconButton({
    required this.tooltip,
    required this.icon,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    final gold = AppPalette.gold;

    return Tooltip(
      message: tooltip,
      child: Material(
        color: gold.withValues(alpha: 0.10),
        shape: CircleBorder(
          side: BorderSide(color: gold.withValues(alpha: 0.32)),
        ),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onPressed,
          child: SizedBox(
            width: 40,
            height: 40,
            child: Icon(icon, color: gold, size: 20),
          ),
        ),
      ),
    );
  }
}

/// زر سريع صغير (واتساب / اتصال) على شكل كبسولة.
class _QuickAction extends StatelessWidget {
  final String tooltip;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const _QuickAction({
    required this.tooltip,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: color.withValues(alpha: 0.12),
        shape: StadiumBorder(
          side: BorderSide(color: color.withValues(alpha: 0.45)),
        ),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 13, color: color),
                const SizedBox(width: 4),
                Text(
                  tooltip,
                  style: TextStyle(
                    fontFamily: 'Cairo',
                    fontSize: 9.5,
                    fontWeight: FontWeight.w800,
                    color: color,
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
