import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/theme/app_palette.dart';
import '../data/gallery_options.dart';
import '../services/upload_queue_service.dart';
import '../widgets/add_option_dialog.dart';
import '../widgets/gallery_ui.dart';
import '../widgets/upload_widgets.dart';
import 'upload_queue_page.dart';

part 'upload_steps.dart';
part 'upload_images_ui.dart';
part 'upload_actions.dart';

/// رفع صور المعرض — نسخة 2.0:
///
/// 1. تختار نوع الرفع (ستائر / إكسسوارات) من كارتين كبيرين.
/// 2. تختار الصور، وأول صورة بتبقى "الغلاف" وتقدر تغيّرها.
/// 3. نوع الإكسسوار بيتطبق على الكل بضغطة، والاستثناءات بتتظبط لصورة واحدة.
/// 4. البيانات بتتحفظ من آخر مرة، فالإعداد بيبقى أسرع كل مرة.
/// 5. بعد النشر بتقدر تتابع الرفع على طول.
class UploadImagePage extends StatefulWidget {
  const UploadImagePage({super.key});

  @override
  State<UploadImagePage> createState() => _UploadImagePageState();
}

class _UploadImagePageState extends State<UploadImagePage> {
  final ImagePicker _picker = ImagePicker();

  final List<XFile> _selectedImages = [];
  final Map<String, Future<Uint8List>> _imageBytesCache = {};
  final Map<String, String> _imageAccessoryTypes = {};

  bool _isUploading = false;

  /// null = لسه بيختار النوع، false = ستائر، true = إكسسوارات.
  bool? _accessoryMode;

  bool _defaultsLoaded = false;

  String _selectedCategory = GalleryOptions.curtainCategories.first;
  String? _selectedHeavy;
  String? _selectedLight;
  String? _selectedAccessoryType;
  double _rating = 5;

  /// setState للواجهة المنقولة في ملفات part.
  void _rebuild(VoidCallback fn) {
    if (mounted) setState(fn);
  }

  String get _modeLabel => _accessoryMode == true ? 'إكسسوارات' : 'ستائر';

  /// سبب تعطيل النشر (null = جاهز).
  String? get _publishHint {
    if (_selectedImages.isEmpty) return 'اختار صور الأول عشان تنشر';
    if (_accessoryMode == true) {
      final missing = _selectedImages
          .where((file) => _imageAccessoryTypes[file.path] == null)
          .length;
      if (missing > 0) return 'حدد نوع الإكسسوار لـ $missing صورة';
      return null;
    }
    if (_selectedHeavy == null || _selectedLight == null) {
      return 'كمّل بيانات الشغل: القماش الثقيل والخفيف';
    }
    return null;
  }

  /// سطر مختصر بيوصّف اللي هيتنشر.
  String get _publishSummary {
    final parts = <String>['${_selectedImages.length} صور', _modeLabel];
    if (_accessoryMode == true) {
      final common = _commonAccessoryType;
      if (common != null) parts.add(common);
      final mixed = _mixedAccessoryTypes;
      if (mixed) parts.add('أنواع مختلفة');
    } else {
      if (_selectedCategory.isNotEmpty) parts.add(_selectedCategory);
      final fabrics = [
        ?_selectedHeavy,
        ?_selectedLight,
      ].join(' + ');
      if (fabrics.isNotEmpty) parts.add(fabrics);
    }
    return parts.join(' · ');
  }

  /// النوع المشترك بين كل الصور (لو كلهم نفس النوع).
  String? get _commonAccessoryType {
    if (_selectedImages.isEmpty) return null;
    final first = _imageAccessoryTypes[_selectedImages.first.path];
    if (first == null) return null;
    for (final file in _selectedImages) {
      if (_imageAccessoryTypes[file.path] != first) return null;
    }
    return first;
  }

  bool get _mixedAccessoryTypes {
    if (_selectedImages.length < 2) return false;
    final first = _imageAccessoryTypes[_selectedImages.first.path];
    if (first == null) return false;
    return _selectedImages.any(
      (file) => _imageAccessoryTypes[file.path] != first,
    );
  }

  @override
  void initState() {
    super.initState();
    _loadDefaults();
  }

  @override
  void dispose() {
    _imageBytesCache.clear();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    Theme.of(context); // يعيد البناء عند تغيير الثيم

    final showChooser = _accessoryMode == null;
    return Scaffold(
      backgroundColor: AppPalette.bg,
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(showChooser: showChooser),
            Expanded(
              child: showChooser ? _buildChooser() : _buildEditor(),
            ),
            if (!showChooser) _buildPublishBar(),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader({required bool showChooser}) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(10, 6, 14, 8),
      child: Row(
        children: [
          IconButton(
            tooltip: 'رجوع',
            onPressed: _isUploading
                ? null
                : (showChooser ? _confirmExit : _backToChooser),
            icon: Icon(
              Icons.arrow_back_rounded,
              color: AppPalette.text,
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  showChooser
                      ? 'إضافة للمعرض'
                      : (_accessoryMode == true
                            ? 'رفع إكسسوارات'
                            : 'رفع صور ستائر'),
                  style: TextStyle(
                    fontFamily: 'Cairo',
                    fontSize: 16.5,
                    fontWeight: FontWeight.w900,
                    color: AppPalette.text,
                  ),
                ),
                Text(
                  'باريس للستائر · المعرض',
                  style: TextStyle(
                    fontFamily: 'Cairo',
                    fontSize: 10,
                    color: AppPalette.gold,
                    letterSpacing: 0.4,
                  ),
                ),
              ],
            ),
          ),
          if (!showChooser)
            Material(
              color: Colors.transparent,
              child: InkWell(
                borderRadius: BorderRadius.circular(11),
                onTap: _isUploading ? null : _backToChooser,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: AppPalette.panel,
                    borderRadius: BorderRadius.circular(11),
                    border: Border.all(color: AppPalette.line),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        _accessoryMode == true
                            ? Icons.category_rounded
                            : Icons.curtains_rounded,
                        size: 14,
                        color: AppPalette.gold,
                      ),
                      const SizedBox(width: 5),
                      Text(
                        'تغيير',
                        style: TextStyle(
                          fontFamily: 'Cairo',
                          fontSize: 10.5,
                          fontWeight: FontWeight.w800,
                          color: AppPalette.text,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  /// شاشة الاختيار الأولى: نوع الرفع بضغطة واحدة.
  Widget _buildChooser() {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 26),
      children: [
        GalleryHero(
          title: 'هنضيف إيه للمعرض؟',
          subtitle:
              'اختار نوع الشغل الأول، وبعدها هتختار الصور وتظبّط البيانات — '
              'إعداداتك من آخر مرة محفوظة وجاهزة.',
          icon: Icons.add_photo_alternate_rounded,
          stats: _defaultsLoaded && _selectedHeavy != null
              ? [
                  GalleryStat(
                    label: 'آخر نوع ستارة',
                    value: _selectedCategory,
                    color: AppPalette.gold,
                  ),
                  GalleryStat(
                    label: 'آخر قماش ثقيل',
                    value: _selectedHeavy!,
                    color: AppPalette.sky,
                  ),
                ]
              : const [],
        ),
        const SizedBox(height: 14),
        _ModeCard(
          title: 'صور ستائر',
          subtitle: 'ويفي، دابل ويفي، كبس، بلتكانة — مع القماش والتقييم',
          icon: Icons.curtains_rounded,
          color: AppPalette.sky,
          footnote: _selectedHeavy == null
              ? 'هتختار القماش بعد الصور'
              : 'آخر مرة: ${GalleryOptions.categoryLabel(_selectedCategory)} · $_selectedHeavy',
          onTap: () => _chooseMode(accessory: false),
        ),
        const SizedBox(height: 11),
        _ModeCard(
          title: 'إكسسوارات',
          subtitle: 'تراك ويفي، لمامة، شماعات، مواسير وغيرها',
          icon: Icons.category_rounded,
          color: AppPalette.violet,
          footnote: _selectedAccessoryType == null
              ? 'تقدر تطبّق نوع واحد على كل الصور بضغطة'
              : 'آخر نوع: $_selectedAccessoryType',
          onTap: () => _chooseMode(accessory: true),
        ),
        const SizedBox(height: 16),
        _tipCard(
          'أول صورة في الاختيار بتتعلم كـ"الغلاف" — هي اللي بتظهر الأول '
          'في المعرض، وتقدر تغيّرها بالضغط المطول على أي صورة.',
        ),
      ],
    );
  }

  /// شاشة التحرير بعد اختيار النوع.
  Widget _buildEditor() {
    if (!_defaultsLoaded) {
      return Center(
        child: CircularProgressIndicator(color: AppPalette.gold),
      );
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 2, 16, 20),
      children: [
        _buildPhotosSection(),
        const SizedBox(height: 16),
        if (_accessoryMode == true)
          _buildAccessoryTypeSection()
        else
          _buildDetailsCard(),
        const SizedBox(height: 14),
        _tipCard(
          _accessoryMode == true
              ? 'النوع الموحّد بيتطبق على كل الصور. لو صورة مختلفة، اضغط عليها '
                    'واختار نوعها لوحدها.'
              : 'اختار صور واضحة بإضاءة جيدة عشان تفاصيل القماش تبان. '
                    'الغلاف هو أول صورة في الشبكة.',
        ),
      ],
    );
  }

  /// الشريط الثابت تحت: ملخص + عدد + نشر.
  Widget _buildPublishBar() {
    final hint = _publishHint;
    final isReady = hint == null && !_isUploading;
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 9, 16, 8),
      decoration: BoxDecoration(
        color: AppPalette.panel,
        border: Border(top: BorderSide(color: AppPalette.line)),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Icon(
                  hint == null
                      ? Icons.check_circle_outline_rounded
                      : Icons.info_outline_rounded,
                  size: 15,
                  color: hint == null ? AppPalette.green : AppPalette.gold,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    hint ?? _publishSummary,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: 'Cairo',
                      fontSize: 10.5,
                      color: hint == null
                          ? AppPalette.muted
                          : AppPalette.textSoft,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Container(
                  width: 54,
                  height: 46,
                  decoration: BoxDecoration(
                    color: AppPalette.panel2,
                    borderRadius: BorderRadius.circular(13),
                    border: Border.all(color: AppPalette.line),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        '${_selectedImages.length}',
                        textDirection: TextDirection.ltr,
                        style: TextStyle(
                          fontFamily: 'Cairo',
                          fontSize: 16,
                          height: 1.1,
                          fontWeight: FontWeight.w900,
                          color: _selectedImages.isEmpty
                              ? AppPalette.muted
                              : AppPalette.gold,
                        ),
                      ),
                      Text(
                        'صورة',
                        style: TextStyle(
                          fontFamily: 'Cairo',
                          fontSize: 8.5,
                          color: AppPalette.muted,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: SizedBox(
                    height: 46,
                    child: FilledButton(
                      onPressed: isReady ? _publish : null,
                      style: FilledButton.styleFrom(
                        backgroundColor: AppPalette.gold,
                        foregroundColor: AppColors.bgDark,
                        disabledBackgroundColor: AppPalette.panel2,
                        disabledForegroundColor: AppPalette.muted,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: _isUploading
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.3,
                                color: AppColors.bgDark,
                              ),
                            )
                          : Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  _accessoryMode == true
                                      ? Icons.category_rounded
                                      : Icons.cloud_upload_rounded,
                                  size: 18,
                                ),
                                const SizedBox(width: 7),
                                Text(
                                  _accessoryMode == true
                                      ? 'نشر الإكسسوارات'
                                      : 'نشر الصور',
                                  style: const TextStyle(
                                    fontFamily: 'Cairo',
                                    fontSize: 13,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                              ],
                            ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _tipCard(String text) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppPalette.panel.withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: AppPalette.line),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.tips_and_updates_outlined,
            size: 17,
            color: AppPalette.gold,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                fontFamily: 'Cairo',
                fontSize: 10.5,
                color: AppPalette.muted,
                height: 1.6,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// كارت اختيار نوع الرفع.
class _ModeCard extends StatelessWidget {
  const _ModeCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.onTap,
    this.footnote,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;
  final String? footnote;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Ink(
          decoration: BoxDecoration(
            color: AppPalette.panel,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: color.withValues(alpha: 0.35)),
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 14, 12, 14),
            child: Row(
              children: [
                Container(
                  width: 54,
                  height: 54,
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: color.withValues(alpha: 0.3)),
                  ),
                  child: Icon(icon, color: color, size: 28),
                ),
                const SizedBox(width: 13),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: TextStyle(
                          fontFamily: 'Cairo',
                          fontSize: 15,
                          fontWeight: FontWeight.w900,
                          color: AppPalette.text,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        style: TextStyle(
                          fontFamily: 'Cairo',
                          fontSize: 10.5,
                          height: 1.5,
                          color: AppPalette.muted,
                        ),
                      ),
                      if (footnote != null) ...[
                        const SizedBox(height: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: color.withValues(alpha: 0.10),
                            borderRadius: BorderRadius.circular(7),
                          ),
                          child: Text(
                            footnote!,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontFamily: 'Cairo',
                              fontSize: 9,
                              fontWeight: FontWeight.w700,
                              color: color,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: 6),
                Icon(
                  Icons.arrow_forward_rounded,
                  color: color.withValues(alpha: 0.85),
                  size: 21,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
