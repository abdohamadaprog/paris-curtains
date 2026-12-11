import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/theme/theme_manager.dart';
import '../../../core/utils/digits.dart';
import '../../../core/utils/gallery_flags.dart';
import '../../../core/utils/responsive.dart';
import '../widgets/gallery_grid.dart';
import '../widgets/gallery_widgets.dart';

/// كتالوج الإكسسوارات للعميل.
///
/// أنواع الإكسسوارات بتتبني من الشغل المرفوع نفسه (Firestore) مش من قائمة
/// ثابتة، فأي نوع جديد بتضيفه من لوحة الإدارة بيظهر للعميل هنا على طول.
class AccessoriesGalleryPage extends StatefulWidget {
  /// نوع مبدئي يتحدد لما العميل ييجي من كارت إكسسوار في الهوم.
  final String? initialType;

  const AccessoriesGalleryPage({super.key, this.initialType});

  @override
  State<AccessoriesGalleryPage> createState() => _AccessoriesGalleryPageState();
}

class _AccessoriesGalleryPageState extends State<AccessoriesGalleryPage> {
  String _selectedType = 'الكل';
  int _gridCount = 2;

  late final Stream<QuerySnapshot<Map<String, dynamic>>> _stream =
      FirebaseFirestore.instance.collection('gallery_images').snapshots();

  @override
  void initState() {
    super.initState();
    final initial = widget.initialType?.trim();
    if (initial != null && initial.isNotEmpty) {
      _selectedType = initial;
    }
  }

  /// أنواع الإكسسوارات الموجودة فعليًا + عدد الصور لكل نوع.
  List<_TypeItem> _types(
    List<QueryDocumentSnapshot<Map<String, dynamic>>> docs,
  ) {
    final counts = <String, int>{};
    var total = 0;

    for (final doc in docs) {
      final data = doc.data();
      if (!galleryIsVisible(data)) continue;
      final category = (data['category'] ?? '').toString();
      if (category != 'إكسسوارات' && category != 'اكسسوارات') continue;
      final url = (data['url'] ?? '').toString().trim();
      if (url.isEmpty) continue;

      total++;
      final type = (data['accessory_type'] ?? '').toString().trim();
      if (type.isEmpty) continue;
      counts.update(type, (current) => current + 1, ifAbsent: () => 1);
    }

    final items = [
      _TypeItem(label: 'الكل', count: total),
      ...counts.entries.map(
        (entry) => _TypeItem(label: entry.key, count: entry.value),
      ),
    ];
    // "الكل" بتفضل الأول، والباقي الأكثر استخدامًا الأول.
    final rest = items.skip(1).toList()
      ..sort((a, b) {
        final byCount = b.count.compareTo(a.count);
        return byCount != 0 ? byCount : a.label.compareTo(b.label);
      });
    return [items.first, ...rest];
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: themeManager,
      builder: (context, child) {
        final isDarkMode = themeManager.isDarkMode;

        return DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: isDarkMode
                  ? const [Color(0xFF1C1B25), AppColors.bgDark]
                  : const [AppColors.bgCreamy, AppColors.background],
            ),
          ),
          child: Scaffold(
            backgroundColor: Colors.transparent,
            appBar: AppBar(
              backgroundColor: Colors.transparent,
              elevation: 0,
              scrolledUnderElevation: 0,
              centerTitle: true,
              leadingWidth: 64,
              leading: Padding(
                padding: const EdgeInsetsDirectional.only(start: 14),
                child: Center(
                  child: _CircleIconButton(
                    tooltip: 'رجوع',
                    icon: Icons.arrow_back_ios_new_rounded,
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ),
              ),
              title: Text(
                'كتالوج الإكسسوارات',
                style: TextStyle(
                  fontFamily: 'Aref Ruqaa',
                  fontWeight: FontWeight.bold,
                  fontSize: 26,
                  color: isDarkMode ? AppColors.lightGold : AppColors.goldDeep,
                ),
              ),
              actions: [
                Padding(
                  padding: const EdgeInsetsDirectional.only(end: 14),
                  child: _CircleIconButton(
                    tooltip: isDarkMode ? 'الوضع الفاتح' : 'الوضع الداكن',
                    icon: isDarkMode
                        ? Icons.light_mode_rounded
                        : Icons.dark_mode_rounded,
                    onPressed: () => themeManager.toggleTheme(),
                  ),
                ),
              ],
            ),
            body: Responsive.center(
              StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                stream: _stream,
                builder: (context, snapshot) {
                  final types = _types(snapshot.data?.docs ?? const []);
                  final selected = types.any((t) => t.label == _selectedType)
                      ? _selectedType
                      : 'الكل';

                  return Column(
                    children: [
                      SectionTitle(
                        title: 'اختر نوع الإكسسوار',
                        padding: const EdgeInsetsDirectional.fromSTEB(
                          16,
                          6,
                          16,
                          12,
                        ),
                        trailing: _GridCountButton(
                          count: _gridCount,
                          onTap: () {
                            setState(() {
                              _gridCount = _gridCount == 4 ? 2 : _gridCount + 1;
                            });
                          },
                        ),
                      ),
                      SizedBox(
                        height: 46,
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          itemCount: types.length,
                          separatorBuilder: (_, _) => const SizedBox(width: 8),
                          itemBuilder: (context, index) {
                            final type = types[index];

                            return _TypeChip(
                              label: type.label,
                              count: type.count,
                              selected: selected == type.label,
                              isDark: isDarkMode,
                              onTap: () =>
                                  setState(() => _selectedType = type.label),
                            );
                          },
                        ),
                      ),
                      const SizedBox(height: 14),
                      Expanded(
                        child: GalleryGrid(
                          category: 'إكسسوارات',
                          accessoryType: selected,
                          crossAxisCount: _gridCount,
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        );
      },
    );
  }
}

/// نوع إكسسوار واحد في شريط الفلترة.
class _TypeItem {
  final String label;
  final int count;

  const _TypeItem({required this.label, required this.count});
}

class _CircleIconButton extends StatelessWidget {
  final String tooltip;
  final IconData icon;
  final VoidCallback onPressed;

  const _CircleIconButton({
    required this.tooltip,
    required this.icon,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    const gold = AppColors.primaryGold;

    return Tooltip(
      message: tooltip,
      child: Material(
        color: gold.withValues(alpha: 0.1),
        shape: CircleBorder(
          side: BorderSide(color: gold.withValues(alpha: 0.35)),
        ),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onPressed,
          child: SizedBox(
            width: 42,
            height: 42,
            child: Icon(icon, color: gold, size: 20),
          ),
        ),
      ),
    );
  }
}

class _GridCountButton extends StatelessWidget {
  final int count;
  final VoidCallback onTap;

  const _GridCountButton({required this.count, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    const gold = AppColors.primaryGold;

    return Material(
      color: gold.withValues(alpha: 0.1),
      shape: StadiumBorder(
        side: BorderSide(color: gold.withValues(alpha: 0.45)),
      ),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.grid_view_rounded, size: 16, color: gold),
              const SizedBox(width: 6),
              Text(
                '×${toArabicDigits(count)}',
                style: theme.textTheme.labelMedium?.copyWith(
                  color: gold,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TypeChip extends StatelessWidget {
  final String label;
  final int count;
  final bool selected;
  final bool isDark;
  final VoidCallback onTap;

  const _TypeChip({
    required this.label,
    required this.count,
    required this.selected,
    required this.isDark,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      decoration: BoxDecoration(
        gradient: selected ? AppColors.goldGradient : null,
        color: selected
            ? null
            : (isDark ? AppColors.surfaceDark : Colors.white),
        borderRadius: BorderRadius.circular(23),
        border: Border.all(
          color: selected
              ? AppColors.lightGold
              : AppColors.primaryGold.withValues(alpha: 0.35),
        ),
        boxShadow: selected
            ? [
                BoxShadow(
                  color: AppColors.primaryGold.withValues(alpha: 0.3),
                  blurRadius: 10,
                  offset: const Offset(0, 3),
                ),
              ]
            : const [],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(23),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    fontFamily: 'Cairo',
                    fontSize: 12.5,
                    fontWeight: FontWeight.bold,
                    color: selected
                        ? AppColors.bgDark
                        : theme.colorScheme.onSurface,
                  ),
                ),
                const SizedBox(width: 6),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 5,
                    vertical: 1,
                  ),
                  decoration: BoxDecoration(
                    color: selected
                        ? AppColors.bgDark.withValues(alpha: 0.18)
                        : AppColors.primaryGold.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    toArabicDigits(count),
                    textDirection: TextDirection.ltr,
                    style: TextStyle(
                      fontFamily: 'Cairo',
                      fontSize: 9.5,
                      fontWeight: FontWeight.w900,
                      color: selected
                          ? AppColors.bgDark
                          : AppColors.primaryGold,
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
