part of 'upload_image_page.dart';

// أقسام شاشة الرفع: الصور، نوع الإكسسوار الموحّد، وبيانات الشغل.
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
            color: AdminLux.gold.withValues(alpha: 0.11),
            borderRadius: BorderRadius.circular(11),
            border: Border.all(color: AdminLux.gold.withValues(alpha: 0.28)),
          ),
          child: Icon(icon, color: AdminLux.gold, size: 19),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: UploadStyle.heading),
              const SizedBox(height: 1),
              Text(
                subtitle,
                style: UploadStyle.body,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
        ?trailing,
      ],
    );
  }

  Widget _buildPhotosSection() {
    final hasImages = _selectedImages.isNotEmpty;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _sectionHeader(
          'الصور (${_selectedImages.length})',
          hasImages
              ? 'الغلاف هو أول صورة — اضغط مطول لتغييره'
              : 'ابدأ باختيار صور الشغل',
          Icons.photo_size_select_actual_rounded,
          trailing: TextButton.icon(
            onPressed: _isUploading ? null : _pickImages,
            style: TextButton.styleFrom(
              foregroundColor: AdminLux.gold,
              visualDensity: VisualDensity.compact,
              padding: const EdgeInsets.symmetric(horizontal: 6),
            ),
            icon: const Icon(Icons.add_rounded, size: 17),
            label: Text(
              hasImages ? 'إضافة' : 'اختار',
              style: const TextStyle(
                fontFamily: 'Cairo',
                fontSize: 10.5,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
        ),
        const SizedBox(height: 10),
        if (!hasImages)
          _buildPickerCard()
        else ...[
          _buildSelectedImages(),
          const SizedBox(height: 8),
          Row(
            children: [
              _miniStat(
                icon: Icons.star_rounded,
                label: 'الغلاف: صورة ١',
                color: AdminLux.gold,
              ),
              const SizedBox(width: 8),
              _miniStat(
                icon: Icons.photo_library_outlined,
                label: '${_selectedImages.length} صورة',
                color: AdminLux.sky,
              ),
              const Spacer(),
              if (_selectedImages.length > 1)
                TextButton(
                  onPressed: _isUploading ? null : _clearImages,
                  style: TextButton.styleFrom(
                    foregroundColor: AdminLux.red,
                    visualDensity: VisualDensity.compact,
                  ),
                  child: const Text(
                    'مسح الكل',
                    style: TextStyle(
                      fontFamily: 'Cairo',
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
            ],
          ),
        ],
      ],
    );
  }

  /// كارت اختيار الصور لما مفيش صور لسه.
  Widget _buildPickerCard() {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: _isUploading ? null : _pickImages,
        borderRadius: BorderRadius.circular(18),
        child: Ink(
          decoration: BoxDecoration(
            color: AdminLux.panel,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: AdminLux.gold.withValues(alpha: 0.55),
              width: 1.3,
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.all(15),
            child: Row(
              children: [
                Container(
                  width: 50,
                  height: 50,
                  decoration: BoxDecoration(
                    gradient: AppColors.goldGradient,
                    borderRadius: BorderRadius.circular(15),
                  ),
                  child: const Icon(
                    Icons.photo_library_rounded,
                    color: AppColors.bgDark,
                    size: 25,
                  ),
                ),
                const SizedBox(width: 13),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'اختار صور الشغل',
                        style: TextStyle(
                          fontFamily: 'Cairo',
                          fontSize: 14,
                          fontWeight: FontWeight.w900,
                          color: AdminLux.text,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'تقدر تختار أكتر من صورة في مرة واحدة',
                        style: UploadStyle.body,
                      ),
                    ],
                  ),
                ),
                Icon(Icons.add_circle_rounded, color: AdminLux.gold, size: 27),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _miniStat({
    required IconData icon,
    required String label,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: 0.28)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: color),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              fontFamily: 'Cairo',
              fontSize: 9,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  /// نوع الإكسسوار الموحّد لكل الصور.
  Widget _buildAccessoryTypeSection() {
    final total = _selectedImages.length;
    final typed = _selectedImages
        .where((file) => _imageAccessoryTypes[file.path] != null)
        .length;
    final common = _commonAccessoryType;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _sectionHeader(
          'نوع الإكسسوار',
          'بضغطة واحدة على الكل — والاستثناء بتعدله من الصورة',
          Icons.category_rounded,
        ),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.fromLTRB(13, 12, 13, 13),
          decoration: BoxDecoration(
            color: AdminLux.panel,
            borderRadius: BorderRadius.circular(17),
            border: Border.all(color: AdminLux.line),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Icon(
                    typed == total && total > 0
                        ? Icons.check_circle_rounded
                        : Icons.touch_app_rounded,
                    size: 17,
                    color: typed == total && total > 0
                        ? AdminLux.green
                        : AdminLux.gold,
                  ),
                  const SizedBox(width: 7),
                  Expanded(
                    child: Text(
                      total == 0
                          ? 'اختار صور الأول'
                          : (typed == total
                                ? 'كل الصور محدد نوعها — جاهز للنشر'
                                : 'محدد $typed من $total صورة'),
                      style: TextStyle(
                        fontFamily: 'Cairo',
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                        color: AdminLux.text,
                      ),
                    ),
                  ),
                  if (_mixedAccessoryTypes)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: AdminLux.orange.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(7),
                      ),
                      child: Text(
                        'أنواع مختلفة',
                        style: TextStyle(
                          fontFamily: 'Cairo',
                          fontSize: 8.5,
                          fontWeight: FontWeight.w800,
                          color: AdminLux.orange,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 11),
              Wrap(
                spacing: 7,
                runSpacing: 7,
                children: [
                  for (final type in GalleryOptions.accessoryTypeValues)
                    _typeChip(
                      type: type,
                      selected: common == type,
                      onTap: () => _applyUnifiedType(type),
                    ),
                  _addTypeChip(onTap: _addAccessoryType),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _typeChip({
    required String type,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: _isUploading ? null : onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
          decoration: BoxDecoration(
            color: selected
                ? AdminLux.gold.withValues(alpha: 0.16)
                : AdminLux.panel2,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: selected ? AdminLux.gold : AdminLux.line,
              width: selected ? 1.4 : 1,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                type,
                style: TextStyle(
                  fontFamily: 'Cairo',
                  fontSize: 10.5,
                  fontWeight: FontWeight.w800,
                  color: selected ? AdminLux.goldLight : AdminLux.text,
                ),
              ),
              if (selected) ...[
                const SizedBox(width: 4),
                Icon(Icons.check_rounded, size: 12, color: AdminLux.gold),
              ],
            ],
          ),
        ),
      ),
    );
  }

  /// شريحة إضافة نوع إكسسوار جديد من غير ما تسيب الصفحة.
  Widget _addTypeChip({required VoidCallback onTap}) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: _isUploading ? null : onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
          decoration: BoxDecoration(
            color: AdminLux.gold.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: AdminLux.gold.withValues(alpha: 0.5)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.add_rounded, size: 13, color: AdminLux.gold),
              SizedBox(width: 3),
              Text(
                'نوع جديد',
                style: TextStyle(
                  fontFamily: 'Cairo',
                  fontSize: 10.5,
                  fontWeight: FontWeight.w800,
                  color: AdminLux.gold,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// ملخص بيانات الشغل + زر تعديل بيفتح شيت.
  Widget _buildDetailsCard() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _sectionHeader(
          'بيانات الشغل',
          'القسم والقماش والتقييم — بتتحفظ لآخر مرة',
          Icons.layers_rounded,
          trailing: TextButton(
            onPressed: _isUploading ? null : _showDetailsSheet,
            style: TextButton.styleFrom(
              foregroundColor: AdminLux.gold,
              visualDensity: VisualDensity.compact,
              padding: const EdgeInsets.symmetric(horizontal: 6),
            ),
            child: const Text(
              'تعديل',
              style: TextStyle(
                fontFamily: 'Cairo',
                fontSize: 10.5,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
        ),
        const SizedBox(height: 10),
        Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(17),
            onTap: _isUploading ? null : _showDetailsSheet,
            child: Ink(
              decoration: BoxDecoration(
                color: AdminLux.panel,
                borderRadius: BorderRadius.circular(17),
                border: Border.all(
                  color: _selectedHeavy == null || _selectedLight == null
                      ? AdminLux.gold.withValues(alpha: 0.45)
                      : AdminLux.line,
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.all(13),
                child: Column(
                  children: [
                    _detailRow(
                      iconWidget: CurtainCategoryIcon(
                        category: _selectedCategory,
                        size: 17,
                        color: AdminLux.gold,
                        active: true,
                      ),
                      label: 'القسم',
                      value: _selectedCategory,
                      color: AdminLux.sky,
                    ),
                    _detailRow(
                      icon: Icons.layers_rounded,
                      label: 'قماش ثقيل',
                      value: _selectedHeavy ?? 'لسه متحددش',
                      color: AdminLux.gold,
                    ),
                    _detailRow(
                      icon: Icons.blur_on_rounded,
                      label: 'قماش خفيف',
                      value: _selectedLight ?? 'لسه متحددش',
                      color: AdminLux.violet,
                    ),
                    _detailRow(
                      icon: Icons.star_rounded,
                      label: 'التقييم',
                      value: '${_rating.toStringAsFixed(0)} من 5',
                      color: AdminLux.orange,
                      isLast: true,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _detailRow({
    IconData? icon,
    Widget? iconWidget,
    required String label,
    required String value,
    required Color color,
    bool isLast = false,
  }) {
    return Padding(
      padding: EdgeInsets.only(bottom: isLast ? 0 : 8),
      child: Row(
        children: [
          Container(
            width: 30,
            height: 30,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.11),
              borderRadius: BorderRadius.circular(9),
            ),
            child:
                iconWidget ??
                Icon(icon ?? Icons.curtains_rounded, size: 16, color: color),
          ),
          const SizedBox(width: 9),
          Text(
            label,
            style: TextStyle(
              fontFamily: 'Cairo',
              fontSize: 10.5,
              color: AdminLux.muted,
            ),
          ),
          const Spacer(),
          Flexible(
            child: Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: 'Cairo',
                fontSize: 11,
                fontWeight: FontWeight.w800,
                color: value.startsWith('لسه')
                    ? AdminLux.orange
                    : AdminLux.text,
              ),
            ),
          ),
          const SizedBox(width: 4),
          Icon(
            Icons.chevron_left_rounded,
            size: 17,
            color: AdminLux.muted.withValues(alpha: 0.7),
          ),
        ],
      ),
    );
  }
}
