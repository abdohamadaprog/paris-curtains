part of 'upload_image_page.dart';

// أقسام صفحة الرفع: الوضع، اختيار الصور، البيانات، الإكسسوارات، والتقييم.
extension _UploadSteps on _UploadImagePageState {
  Widget _sectionHeader(
    String title,
    String subtitle,
    IconData icon, {
    Widget? trailing,
  }) {
    return Row(
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: UploadStyle.gold.withValues(alpha: 0.11),
            borderRadius: BorderRadius.circular(11),
            border: Border.all(
              color: UploadStyle.gold.withValues(alpha: 0.28),
            ),
          ),
          child: Icon(icon, color: UploadStyle.goldLight, size: 19),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: UploadStyle.heading),
              const SizedBox(height: 1),
              Text(subtitle, style: UploadStyle.body),
            ],
          ),
        ),
        ?trailing,
      ],
    );
  }

  /// ستائر ↔ إكسسوارات
  Widget _buildModeSwitch() {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: UploadStyle.surfaceLight,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: UploadStyle.border),
      ),
      child: Row(
        children: [
          _modeTab(
            'صور ستائر',
            Icons.curtains_rounded,
            !_isAccessoryMode,
            () => _switchMode(accessory: false),
          ),
          _modeTab(
            'إكسسوارات',
            Icons.category_rounded,
            _isAccessoryMode,
            () => _switchMode(accessory: true),
          ),
        ],
      ),
    );
  }

  Widget _modeTab(
    String label,
    IconData icon,
    bool isSelected,
    VoidCallback onTap,
  ) {
    return Expanded(
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: _isUploading ? null : onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 190),
            padding: const EdgeInsets.symmetric(vertical: 10),
            decoration: BoxDecoration(
              color: isSelected ? UploadStyle.surface : Colors.transparent,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: isSelected ? UploadStyle.gold : Colors.transparent,
              ),
              boxShadow: isSelected
                  ? [
                      BoxShadow(
                        color: UploadStyle.gold.withValues(alpha: 0.12),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ]
                  : null,
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  icon,
                  size: 17,
                  color: isSelected
                      ? UploadStyle.goldLight
                      : UploadStyle.textSecondary,
                ),
                const SizedBox(width: 7),
                Text(
                  label,
                  style: TextStyle(
                    fontFamily: 'Cairo',
                    fontSize: 12,
                    fontWeight: FontWeight.w900,
                    color: isSelected
                        ? UploadStyle.goldLight
                        : UploadStyle.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// كارت اختيار الصور: أول إجراء في الصفحة.
  Widget _buildPickerCard() {
    final hasImages = _selectedImages.isNotEmpty;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: _isUploading ? null : _pickImages,
        borderRadius: BorderRadius.circular(18),
        child: Ink(
          decoration: BoxDecoration(
            color: UploadStyle.surface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: UploadStyle.gold.withValues(alpha: hasImages ? 0.35 : 0.6),
              width: hasImages ? 1 : 1.4,
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.all(13),
            child: Row(
              children: [
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    gradient: hasImages ? null : AppColors.goldGradient,
                    color: hasImages
                        ? UploadStyle.gold.withValues(alpha: 0.12)
                        : null,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(
                    hasImages
                        ? Icons.add_photo_alternate_outlined
                        : Icons.photo_library_rounded,
                    color: hasImages
                        ? UploadStyle.goldLight
                        : AppColors.bgDark,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        hasImages ? 'إضافة صور أخرى' : 'اختار صور الشغل',
                        style: TextStyle(
                          fontFamily: 'Cairo',
                          fontSize: 13.5,
                          fontWeight: FontWeight.w900,
                          color: UploadStyle.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        hasImages
                            ? 'تقدر تختار أكتر من صورة في مرة واحدة'
                            : 'من معرض الصور — أكتر من صورة في نفس الوقت',
                        style: UploadStyle.body,
                      ),
                    ],
                  ),
                ),
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: UploadStyle.gold.withValues(alpha: 0.12),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.add_rounded,
                    size: 20,
                    color: UploadStyle.goldLight,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPhotosSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _sectionHeader(
          _isAccessoryMode ? 'الصور وأنواعها' : 'الصور المختارة',
          _isAccessoryMode
              ? 'اضغط على أي صورة وحدد نوع الإكسسوار بتاعها'
              : 'راجع الصور قبل النشر — تقدر تشيل أي صورة',
          Icons.photo_size_select_actual_rounded,
          trailing: _selectedImages.length > 1
              ? TextButton(
                  onPressed: _isUploading ? null : _clearImages,
                  style: TextButton.styleFrom(
                    foregroundColor: UploadStyle.danger,
                    visualDensity: VisualDensity.compact,
                  ),
                  child: const Text(
                    'مسح الكل',
                    style: TextStyle(
                      fontFamily: 'Cairo',
                      fontSize: 10.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                )
              : null,
        ),
        const SizedBox(height: 10),
        _buildSelectedImages(),
      ],
    );
  }

  Widget _buildDetailsSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _sectionHeader(
          'بيانات الشغل',
          'نوع الستارة والقماش المستخدم في التنفيذ',
          Icons.layers_rounded,
        ),
        const SizedBox(height: 12),
        Text(
          'نوع الستارة',
          style: TextStyle(
            fontFamily: 'Cairo',
            fontSize: 11,
            color: UploadStyle.textSecondary,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 7),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final category in _curtainCategories)
              _ChoicePill(
                label: category,
                icon: _categoryIcon(category),
                isSelected: _selectedCategory == category,
                onTap: _isUploading
                    ? null
                    : () => _rebuild(() => _selectedCategory = category),
              ),
          ],
        ),
        const SizedBox(height: 14),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: GlassSelectionCard(
                title: 'قماش ثقيل',
                value: _selectedHeavy,
                icon: Icons.layers_rounded,
                onTap: () => _showSelectionSheet(
                  'اختيار القماش الثقيل',
                  _heavyFabrics,
                  (value) => _rebuild(() => _selectedHeavy = value),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: GlassSelectionCard(
                title: 'قماش خفيف',
                value: _selectedLight,
                icon: Icons.blur_on_rounded,
                onTap: () => _showSelectionSheet(
                  'اختيار القماش الخفيف',
                  _lightFabrics,
                  (value) => _rebuild(() => _selectedLight = value),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  IconData _categoryIcon(String category) {
    switch (category) {
      case 'ويفي':
        return Icons.waves_rounded;
      case 'دابل ويفي':
        return Icons.layers_rounded;
      case 'حلقات كبس ومواسير':
        return Icons.circle_outlined;
      case 'بلتكانة':
        return Icons.window_rounded;
      case 'إكسسوارات':
        return Icons.category_rounded;
      default:
        return Icons.curtains_rounded;
    }
  }

  Widget _buildAccessorySection() {
    final typed = _selectedImages
        .where((file) => _imageAccessoryTypes[file.path] != null)
        .length;
    final total = _selectedImages.length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _sectionHeader(
          'أنواع الإكسسوارات',
          'كل صورة ليها نوعها — بتتقري في المعرض حسب النوع',
          Icons.category_rounded,
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.fromLTRB(13, 11, 11, 11),
          decoration: BoxDecoration(
            color: UploadStyle.surface,
            borderRadius: BorderRadius.circular(15),
            border: Border.all(color: UploadStyle.border),
          ),
          child: Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: UploadStyle.gold.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(
                  typed == total && total > 0
                      ? Icons.check_rounded
                      : Icons.touch_app_rounded,
                  color: UploadStyle.goldLight,
                  size: 20,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      typed == total && total > 0
                          ? 'كل الصور اتحددت — جاهز للنشر'
                          : 'لسه $typed من $total صورة محدد نوعها',
                      style: TextStyle(
                        fontFamily: 'Cairo',
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: UploadStyle.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'اضغط على الصورة واختار النوع، أو طبّق نوع واحد على الكل.',
                      style: TextStyle(
                        fontFamily: 'Cairo',
                        fontSize: 10,
                        color: UploadStyle.textSecondary,
                        height: 1.45,
                      ),
                    ),
                  ],
                ),
              ),
              if (total > 1)
                TextButton(
                  onPressed: _isUploading ? null : _applyTypeToAll,
                  style: TextButton.styleFrom(
                    foregroundColor: UploadStyle.goldLight,
                    visualDensity: VisualDensity.compact,
                  ),
                  child: const Text(
                    'للكل',
                    style: TextStyle(
                      fontFamily: 'Cairo',
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildRatingCard() {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      decoration: BoxDecoration(
        color: UploadStyle.surface,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: UploadStyle.border),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'تقييم العمل',
                  style: TextStyle(
                    fontFamily: 'Cairo',
                    fontSize: 12,
                    fontWeight: FontWeight.w900,
                    color: UploadStyle.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'بيظهر في ترتيب المختارات',
                  style: TextStyle(
                    fontFamily: 'Cairo',
                    fontSize: 9.5,
                    color: UploadStyle.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          for (var i = 0; i < 5; i++)
            IconButton(
              visualDensity: VisualDensity.compact,
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(minWidth: 30, minHeight: 30),
              tooltip: 'تقييم ${i + 1}',
              onPressed: _isUploading
                  ? null
                  : () => _rebuild(() => _rating = i + 1.0),
              icon: Icon(
                i < _rating ? Icons.star_rounded : Icons.star_border_rounded,
                color: UploadStyle.gold,
                size: 24,
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildTipCard() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: UploadStyle.surface.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: UploadStyle.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.tips_and_updates_outlined,
            size: 17,
            color: UploadStyle.gold,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              _isAccessoryMode
                  ? 'صور الإكسسوارات بتظهر في قسم الإكسسوارات جوه المعرض، '
                        'وبتتقري حسب النوع اللي هتحدده.'
                  : 'اختار صور واضحة بإضاءة جيدة عشان تفاصيل القماش تبان، '
                        'وأول صورة هي اللي بتاخد أعلى ظهور في الترتيب.',
              style: TextStyle(
                fontFamily: 'Cairo',
                fontSize: 10.5,
                color: UploadStyle.textSecondary,
                height: 1.6,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
