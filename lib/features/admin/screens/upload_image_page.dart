import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/theme/app_palette.dart';
import '../services/upload_queue_service.dart';
import '../widgets/gallery_ui.dart';
import '../widgets/upload_widgets.dart';

part 'upload_steps.dart';
part 'upload_images_ui.dart';
part 'upload_actions.dart';

/// رفع صور المعرض: صفحة واحدة بسيطة بدل خطوات متعددة.
///
/// أول ما تختار الصور بتشوفها كلها، تظبّط البيانات (نوع الستارة والقماش)
/// أو أنواع الإكسسوارات، وتنشر من الزرار الثابت تحت.
class UploadImagePage extends StatefulWidget {
  const UploadImagePage({super.key});

  @override
  State<UploadImagePage> createState() => _UploadImagePageState();
}

class _UploadImagePageState extends State<UploadImagePage> {
  final ImagePicker _picker = ImagePicker();

  final List<String> _accessoryTypes = [
    'تراك ويفي',
    'لمامة',
    'شماعات',
    'أربطة',
    'شيالات',
    'قمقم',
    'مواسير',
    'حلقات كبس',
    'أخرى',
  ];

  final List<String> _heavyFabrics = [
    'قطيفة هامر',
    'قطيفة هامر بلس',
    'قطيفة بوليفار',
    'كتان',
    'كتان بلاك اوت',
    'جلد مقلوب',
    'أخرى',
  ];

  final List<String> _lightFabrics = [
    'كتان سادة',
    'كتان مشجر',
    'كتان تركي',
    'أورجانزا',
    'دانتيل',
    'شيفون',
    'أخرى',
  ];

  final List<String> _curtainCategories = [
    'ويفي',
    'دابل ويفي',
    'حلقات كبس ومواسير',
    'بلتكانة',
  ];

  final List<XFile> _selectedImages = [];
  final Map<String, Future<Uint8List>> _imageBytesCache = {};
  final Map<String, String> _imageAccessoryTypes = {};

  bool _isUploading = false;
  bool _isAccessoryMode = false;

  String _selectedCategory = 'ويفي';
  String? _selectedHeavy;
  String? _selectedLight;
  String? _selectedAccessoryType;

  double _rating = 5;

  /// setState لأجزاء الواجهة المنقولة لملفات part
  void _rebuild(VoidCallback fn) => setState(fn);

  /// سبب تعطيل زرار النشر (null = جاهز للنشر).
  String? get _publishHint {
    if (_selectedImages.isEmpty) return 'اختار صور الأول عشان تقدر تنشر';
    if (_isAccessoryMode) {
      final missing = _selectedImages
          .where((file) => _imageAccessoryTypes[file.path] == null)
          .length;
      if (missing > 0) return 'حدد نوع الإكسسوار لـ $missing صورة';
      return null;
    }
    if (_selectedHeavy == null || _selectedLight == null) {
      return 'اختار القماش الثقيل والخفيف';
    }
    return null;
  }

  @override
  void dispose() {
    for (final file in _selectedImages) {
      _imageBytesCache.remove(file.path);
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    Theme.of(context); // يعيد البناء عند تغيير الثيم
    return Scaffold(
      backgroundColor: UploadStyle.background,
      body: Stack(
        children: [
          const _BackgroundGlow(),
          SafeArea(
            child: Column(
              children: [
                _buildHeader(),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                    children: [
                      _buildModeSwitch(),
                      const SizedBox(height: 14),
                      _buildPickerCard(),
                      if (_selectedImages.isNotEmpty) ...[
                        const SizedBox(height: 20),
                        _buildPhotosSection(),
                      ],
                      const SizedBox(height: 20),
                      if (_isAccessoryMode)
                        _buildAccessorySection()
                      else
                        _buildDetailsSection(),
                      const SizedBox(height: 20),
                      _buildRatingCard(),
                      const SizedBox(height: 14),
                      _buildTipCard(),
                    ],
                  ),
                ),
                _buildPublishBar(),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(10, 6, 14, 8),
      child: Row(
        children: [
          IconButton(
            tooltip: 'رجوع',
            onPressed: _isUploading ? null : _confirmExit,
            icon: Icon(
              Icons.arrow_back_rounded,
              color: UploadStyle.textPrimary,
            ),
          ),
          Expanded(
            child: Column(
              children: [
                Text(
                  _isAccessoryMode ? 'إضافة إكسسوارات' : 'إضافة صور للمعرض',
                  style: TextStyle(
                    fontFamily: 'Cairo',
                    fontSize: 17,
                    fontWeight: FontWeight.w900,
                    color: UploadStyle.textPrimary,
                  ),
                ),
                Text(
                  'باريس للستائر',
                  style: TextStyle(
                    fontFamily: 'Cairo',
                    fontSize: 10,
                    color: UploadStyle.gold,
                    letterSpacing: 0.6,
                  ),
                ),
              ],
            ),
          ),
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              gradient: AppColors.goldGradient,
              borderRadius: BorderRadius.circular(13),
            ),
            child: const Icon(
              Icons.add_photo_alternate_rounded,
              color: AppColors.bgDark,
              size: 21,
            ),
          ),
        ],
      ),
    );
  }

  /// زرار ثابت تحت: بيعرض عدد الصور وحالة الجاهزية.
  Widget _buildPublishBar() {
    final hint = _publishHint;
    final isReady = hint == null && !_isUploading;
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
      decoration: BoxDecoration(
        color: UploadStyle.surface,
        border: Border(top: BorderSide(color: UploadStyle.border)),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (hint != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 9),
                child: Row(
                  children: [
                    Icon(
                      Icons.info_outline_rounded,
                      size: 15,
                      color: UploadStyle.gold,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        hint,
                        style: TextStyle(
                          fontFamily: 'Cairo',
                          fontSize: 10.5,
                          color: UploadStyle.textSecondary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            Row(
              children: [
                Container(
                  width: 52,
                  height: 48,
                  decoration: BoxDecoration(
                    color: UploadStyle.surfaceLight,
                    borderRadius: BorderRadius.circular(13),
                    border: Border.all(color: UploadStyle.border),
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
                              ? UploadStyle.textSecondary
                              : UploadStyle.goldLight,
                        ),
                      ),
                      Text(
                        'صورة',
                        style: TextStyle(
                          fontFamily: 'Cairo',
                          fontSize: 8.5,
                          color: UploadStyle.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Material(
                    color: Colors.transparent,
                    borderRadius: BorderRadius.circular(14),
                    child: Ink(
                      decoration: BoxDecoration(
                        gradient: isReady ? AppColors.goldGradient : null,
                        color: isReady
                            ? null
                            : UploadStyle.surfaceLight,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: isReady
                              ? UploadStyle.gold
                              : UploadStyle.border,
                        ),
                      ),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(14),
                        onTap: isReady ? _uploadAllImages : null,
                        child: SizedBox(
                          height: 48,
                          child: Center(
                            child: _isUploading
                                ? const SizedBox(
                                    width: 21,
                                    height: 21,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2.4,
                                      color: AppColors.bgDark,
                                    ),
                                  )
                                : Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.center,
                                    children: [
                                      Icon(
                                        _isAccessoryMode
                                            ? Icons.category_rounded
                                            : Icons.cloud_upload_rounded,
                                        size: 19,
                                        color: isReady
                                            ? AppColors.bgDark
                                            : UploadStyle.textSecondary,
                                      ),
                                      const SizedBox(width: 7),
                                      Text(
                                        _isAccessoryMode
                                            ? 'نشر الإكسسوارات'
                                            : 'نشر الصور',
                                        style: TextStyle(
                                          fontFamily: 'Cairo',
                                          fontSize: 13.5,
                                          fontWeight: FontWeight.w900,
                                          color: isReady
                                              ? AppColors.bgDark
                                              : UploadStyle.textSecondary,
                                        ),
                                      ),
                                    ],
                                  ),
                          ),
                        ),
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
}

/// خلفية ناعمة بلمسة ذهبية.
class _BackgroundGlow extends StatelessWidget {
  const _BackgroundGlow();

  @override
  Widget build(BuildContext context) {
    Theme.of(context); // يعيد البناء عند تغيير الثيم
    return IgnorePointer(
      child: Stack(
        children: [
          Positioned(
            top: -110,
            left: -110,
            child: _glow(AppPalette.gold.withValues(alpha: 0.05)),
          ),
          Positioned(
            bottom: -140,
            right: -120,
            child: _glow(AppColors.primaryGold.withValues(alpha: 0.04)),
          ),
        ],
      ),
    );
  }

  Widget _glow(Color color) {
    return Container(
      width: 260,
      height: 260,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: color,
        boxShadow: [BoxShadow(color: color, blurRadius: 100, spreadRadius: 30)],
      ),
    );
  }
}

/// شريحة اختيار (نوع الستارة / نوع الإكسسوار).
class _ChoicePill extends StatelessWidget {
  const _ChoicePill({
    required this.label,
    required this.isSelected,
    required this.onTap,
    this.icon,
  });

  final String label;
  final bool isSelected;
  final VoidCallback? onTap;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
          decoration: BoxDecoration(
            color: isSelected
                ? AppPalette.gold.withValues(alpha: 0.14)
                : UploadStyle.surface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isSelected
                  ? UploadStyle.gold
                  : UploadStyle.border,
              width: isSelected ? 1.4 : 1,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(
                  icon,
                  size: 15,
                  color: isSelected
                      ? UploadStyle.goldLight
                      : UploadStyle.textSecondary,
                ),
                const SizedBox(width: 6),
              ],
              Text(
                label,
                style: TextStyle(
                  fontFamily: 'Cairo',
                  fontSize: 11.5,
                  fontWeight: FontWeight.w800,
                  color: isSelected
                      ? UploadStyle.goldLight
                      : UploadStyle.textPrimary,
                ),
              ),
              if (isSelected) ...[
                const SizedBox(width: 5),
                Icon(
                  Icons.check_circle_rounded,
                  size: 14,
                  color: UploadStyle.gold,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
