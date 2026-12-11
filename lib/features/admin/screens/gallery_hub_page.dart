import 'package:cloud_firestore/cloud_firestore.dart';
import '../theme/admin_lux.dart';
import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/utils/digits.dart';
import '../../../core/utils/gallery_flags.dart';
import '../../../core/utils/responsive.dart';
import '../widgets/gallery_ui.dart';
import 'featured_works_page.dart';
import 'gallery_management_page.dart';
import 'gallery_reorder_page.dart';
import 'gallery_trash_page.dart';
import 'promo_management_page.dart';
import 'upload_image_page.dart';
import 'upload_queue_page.dart';

/// نقطة الدخول الوحيدة لكل شغل المعرض: رفع، إدارة، ترتيب، عروض، ومتابعة الرفع.
class GalleryHubPage extends StatelessWidget {
  const GalleryHubPage({super.key});

  static Color get _gold => AdminLux.gold;
  static Color get _sky => AdminLux.sky;
  static Color get _violet => AdminLux.violet;
  static Color get _green => AdminLux.green;
  static Color get _orange => AdminLux.orange;

  void _open(BuildContext context, Widget page) {
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AdminLux.bg,
      appBar: AppBar(
        backgroundColor: AdminLux.bg,
        foregroundColor: AdminLux.text,
        elevation: 0,
        title: Text(
          'المعرض والمحتوى',
          style: TextStyle(
            fontFamily: 'Cairo',
            fontWeight: FontWeight.w900,
            fontSize: 17,
            color: AdminLux.text,
          ),
        ),
      ),
      body: Responsive.center(
        StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: FirebaseFirestore.instance
              .collection('gallery_images')
              .snapshots(),
          builder: (context, snap) {
            final docs = snap.data?.docs ?? const [];
            var curtains = 0;
            var accessories = 0;
            var deleted = 0;
            for (final doc in docs) {
              final data = doc.data();
              if (galleryIsDeleted(data)) {
                deleted++;
                continue;
              }
              if (data['category'] == 'إكسسوارات') {
                accessories++;
              } else {
                curtains++;
              }
            }
            final active = curtains + accessories;
            final ready = snap.hasData;

            return ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 30),
              children: [
                GalleryHero(
                  title: 'المعرض والمحتوى',
                  subtitle:
                      'من هنا ترفع صور الشغل والإكسسوارات، ترتّب ظهورها، '
                      'وتظبّط سلايدر الواجهة — كله من مكان واحد.',
                  icon: Icons.photo_library_rounded,
                  stats: [
                    GalleryStat(
                      label: 'إجمالي الصور',
                      value: ready ? toArabicDigits('$active') : '—',
                      color: _gold,
                    ),
                    GalleryStat(
                      label: 'ستائر',
                      value: ready ? toArabicDigits('$curtains') : '—',
                      color: _sky,
                    ),
                    GalleryStat(
                      label: 'إكسسوارات',
                      value: ready ? toArabicDigits('$accessories') : '—',
                      color: _violet,
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                _UploadCallToAction(
                  onTap: () => _open(context, const UploadImagePage()),
                ),
                const SizedBox(height: 22),
                _sectionTitle(
                  'تنظيم المعرض',
                  'شوف الصور اللي اترفعت ورتّبها زي ما تحب',
                  Icons.tune_rounded,
                  _sky,
                ),
                const SizedBox(height: 10),
                GridView(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: Responsive.gridCount(
                      context,
                      phone: 2,
                      tablet: 3,
                      desktop: 4,
                    ),
                    mainAxisExtent: 116,
                    crossAxisSpacing: 10,
                    mainAxisSpacing: 10,
                  ),
                  children: [
                    _HubTile(
                      title: 'إدارة المعرض',
                      subtitle: 'تعديل وحذف الصور',
                      icon: Icons.collections_rounded,
                      color: _sky,
                      onTap: () =>
                          _open(context, const GalleryManagementPage()),
                    ),
                    _HubTile(
                      title: 'ترتيب الصور',
                      subtitle: 'أول صورة تظهر الأول',
                      icon: Icons.swap_vert_rounded,
                      color: _violet,
                      onTap: () => _open(context, const GalleryReorderPage()),
                    ),
                    _HubTile(
                      title: 'أحدث الأعمال',
                      subtitle: 'مختارات الواجهة الرئيسية',
                      icon: Icons.auto_awesome_rounded,
                      color: _gold,
                      onTap: () => _open(context, const FeaturedWorksPage()),
                    ),
                    _HubTile(
                      title: 'متابعة الرفع',
                      subtitle: 'طابور الرفع وإعادة المحاولة',
                      icon: Icons.cloud_upload_rounded,
                      color: _green,
                      onTap: () => _open(context, const UploadQueuePage()),
                    ),
                    _HubTile(
                      title: 'سلة المحذوفات',
                      subtitle: deleted == 0
                          ? 'مفيش صور محذوفة'
                          : '${toArabicDigits('$deleted')} صورة — ترجيع أو حذف نهائي',
                      icon: Icons.delete_sweep_rounded,
                      color: AdminLux.red,
                      onTap: () => _open(context, const GalleryTrashPage()),
                    ),
                  ],
                ),
                const SizedBox(height: 22),
                _sectionTitle(
                  'واجهة التطبيق',
                  'الصور اللي بتظهر للعملاء أول ما يفتحوا التطبيق',
                  Icons.view_carousel_rounded,
                  _orange,
                ),
                const SizedBox(height: 10),
                _HubTile(
                  title: 'السلايدر والعروض',
                  subtitle: 'صور البانر العلوي في الصفحة الرئيسية',
                  icon: Icons.view_carousel_rounded,
                  color: _orange,
                  wide: true,
                  onTap: () => _open(context, const PromoManagementPage()),
                ),
                const SizedBox(height: 18),
                const _TipCard(),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _sectionTitle(
    String title,
    String subtitle,
    IconData icon,
    Color color,
  ) {
    return Row(
      children: [
        Container(
          width: 30,
          height: 30,
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.13),
            borderRadius: BorderRadius.circular(9),
          ),
          child: Icon(icon, size: 17, color: color),
        ),
        const SizedBox(width: 9),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontFamily: 'Cairo',
                  color: AdminLux.text,
                  fontSize: 13.5,
                  fontWeight: FontWeight.w900,
                ),
              ),
              Text(
                subtitle,
                style: TextStyle(
                  fontFamily: 'Cairo',
                  color: AdminLux.muted,
                  fontSize: 10,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// الكارت الذهبي الكبير: أهم إجراء في الصفحة.
class _UploadCallToAction extends StatelessWidget {
  const _UploadCallToAction({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Ink(
          decoration: BoxDecoration(
            gradient: AppColors.goldGradient,
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: AdminLux.gold.withValues(alpha: 0.30),
                blurRadius: 18,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 16, 14, 16),
            child: Row(
              children: [
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    color: AppColors.bgDark.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Icon(
                    Icons.add_photo_alternate_rounded,
                    color: AppColors.bgDark,
                    size: 25,
                  ),
                ),
                const SizedBox(width: 13),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'رفع صور جديدة',
                        style: TextStyle(
                          fontFamily: 'Cairo',
                          color: AppColors.bgDark,
                          fontSize: 15.5,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'ستائر أو إكسسوارات — اختار وارفع في خطوة واحدة',
                        style: TextStyle(
                          fontFamily: 'Cairo',
                          color: AppColors.bgDark.withValues(alpha: 0.78),
                          fontSize: 11,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(
                  Icons.arrow_forward_rounded,
                  color: AppColors.bgDark,
                  size: 22,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _HubTile extends StatelessWidget {
  const _HubTile({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.onTap,
    this.wide = false,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;
  final bool wide;

  @override
  Widget build(BuildContext context) {
    final content = Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Ink(
          decoration: BoxDecoration(
            color: AdminLux.panel,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AdminLux.line),
          ),
          child: Padding(
            padding: const EdgeInsets.all(13),
            child: wide
                ? Row(
                    children: [
                      _icon(),
                      const SizedBox(width: 12),
                      Expanded(child: _texts()),
                      Icon(
                        Icons.chevron_left_rounded,
                        color: AdminLux.muted,
                        size: 22,
                      ),
                    ],
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          _icon(),
                          const Spacer(),
                          Icon(
                            Icons.chevron_left_rounded,
                            color: AdminLux.muted.withValues(alpha: 0.7),
                            size: 19,
                          ),
                        ],
                      ),
                      const Spacer(),
                      _texts(),
                    ],
                  ),
          ),
        ),
      ),
    );
    return content;
  }

  Widget _icon() {
    return Container(
      width: 38,
      height: 38,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(11),
        border: Border.all(color: color.withValues(alpha: 0.28)),
      ),
      child: Icon(icon, color: color, size: 20),
    );
  }

  Widget _texts() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontFamily: 'Cairo',
            color: AdminLux.text,
            fontSize: 12.5,
            fontWeight: FontWeight.w900,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          subtitle,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontFamily: 'Cairo',
            color: AdminLux.muted,
            fontSize: 9.5,
            height: 1.4,
          ),
        ),
      ],
    );
  }
}

class _TipCard extends StatelessWidget {
  const _TipCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: AdminLux.panel.withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AdminLux.line),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.lightbulb_outline_rounded, size: 18, color: AdminLux.gold),
          const SizedBox(width: 9),
          Expanded(
            child: Text(
              'نصيحة: ارفع ٥ إلى ١٠ صور لكل شغل من زوايا مختلفة، '
              'وسيب أول صورة في الترتيب لأحسن لقطة — هي اللي بتظهر في '
              'الواجهة.',
              style: TextStyle(
                fontFamily: 'Cairo',
                color: AdminLux.textSoft,
                fontSize: 11,
                height: 1.65,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
