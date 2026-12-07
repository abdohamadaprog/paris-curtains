part of 'upload_image_page.dart';

// اختيار الصور، النوع الموحّد، بيانات الشغل، والنشر.
const String _uploadDefaultsPrefsKey = 'gallery_upload_defaults_v2';

extension _UploadActions on _UploadImagePageState {
  Future<void> _loadDefaults() async {
    try {
      await GalleryOptions.ensureLoaded();
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_uploadDefaultsPrefsKey);
      if (raw != null && raw.isNotEmpty) {
        final decoded = jsonDecode(raw);
        if (decoded is Map<String, dynamic>) {
          final category = decoded['category']?.toString();
          final heavy = decoded['heavy']?.toString();
          final light = decoded['light']?.toString();
          final accessoryType = decoded['accessoryType']?.toString();
          final rating = decoded['rating'];

          if (category != null &&
              GalleryOptions.curtainCategories.contains(category)) {
            _selectedCategory = category;
          }
          if (heavy != null && GalleryOptions.heavyFabrics.contains(heavy)) {
            _selectedHeavy = heavy;
          }
          if (light != null && GalleryOptions.lightFabrics.contains(light)) {
            _selectedLight = light;
          }
          if (accessoryType != null &&
              GalleryOptions.accessoryTypeValues.contains(accessoryType)) {
            _selectedAccessoryType = accessoryType;
          }
          if (rating is num && rating >= 1 && rating <= 5) {
            _rating = rating.toDouble();
          }
        }
      }
    } catch (error) {
      debugPrint('Failed to load upload defaults: $error');
    }
    _rebuild(() => _defaultsLoaded = true);
  }

  Future<void> _saveDefaults() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _uploadDefaultsPrefsKey,
        jsonEncode({
          'category': _selectedCategory,
          'heavy': _selectedHeavy,
          'light': _selectedLight,
          'accessoryType': _selectedAccessoryType,
          'rating': _rating,
        }),
      );
    } catch (error) {
      debugPrint('Failed to save upload defaults: $error');
    }
  }

  /// اختيار نوع الرفع ثم فتح معرض الصور على طول.
  Future<void> _chooseMode({required bool accessory}) async {
    if (_isUploading) return;
    _rebuild(() {
      _accessoryMode = accessory;
      if (accessory) {
        _selectedCategory = GalleryOptions.accessories;
      } else if (_selectedCategory == GalleryOptions.accessories) {
        _selectedCategory = GalleryOptions.curtainCategories.first;
      }
    });
    await _pickImages();
  }

  /// رجوع لشاشة اختيار النوع (مع تأكيد لو فيه صور).
  Future<void> _backToChooser() async {
    if (_isUploading) {
      _showMessage('الرفع شغال، استنى لحظة.', isError: true);
      return;
    }
    if (_selectedImages.isNotEmpty) {
      final ok = await _confirmDialog(
        title: 'تغيير نوع الرفع؟',
        message:
            'الصور المختارة (${_selectedImages.length}) هتتشال، '
            'وبعدها تختار النوع الجديد وتختار صور من الأول.',
        confirmLabel: 'تغيير',
        danger: false,
      );
      if (ok != true) return;
      _clearImagesNow();
    }
    _rebuild(() {
      _accessoryMode = null;
      _selectedCategory = GalleryOptions.curtainCategories.first;
    });
  }

  Future<void> _pickImages() async {
    if (_isUploading) return;

    try {
      final images = await _picker.pickMultiImage(
        imageQuality: 80,
        maxWidth: 2000,
      );

      if (!mounted) return;
      if (images.isEmpty) return;

      final supportedImages = images.where(_isSupportedImage).toList();

      if (supportedImages.isEmpty) {
        _showMessage(
          'التنسيقات المدعومة: JPG وJPEG وPNG وWebP وHEIC وHEIF.',
          isError: true,
        );
        return;
      }

      _rebuild(() {
        final existing = _selectedImages.map((f) => f.path).toSet();
        for (final image in supportedImages) {
          if (existing.add(image.path)) {
            _selectedImages.add(image);
            // النوع الموحّد بيتطبق على الصور الجديدة على طول.
            final unified = _selectedAccessoryType;
            if (_accessoryMode == true && unified != null) {
              _imageAccessoryTypes[image.path] = unified;
            }
          }
        }
      });
    } catch (error, stackTrace) {
      debugPrint('Image picker error: $error');
      debugPrintStack(stackTrace: stackTrace);
      if (mounted) {
        _showMessage('تعذر اختيار الصور. حاول مرة أخرى.', isError: true);
      }
    }
  }

  void _applyUnifiedType(String type) {
    _rebuild(() {
      _selectedAccessoryType = type;
      for (final file in _selectedImages) {
        _imageAccessoryTypes[file.path] = type;
      }
    });
  }

  void _removeImage(int index) {
    if (index < 0 || index >= _selectedImages.length) return;
    _rebuild(() {
      final removed = _selectedImages.removeAt(index);
      _imageBytesCache.remove(removed.path);
      _imageAccessoryTypes.remove(removed.path);
    });
  }

  void _clearImagesNow() {
    _rebuild(() {
      _imageBytesCache.clear();
      _selectedImages.clear();
      _imageAccessoryTypes.clear();
    });
  }

  Future<void> _clearImages() async {
    if (_isUploading) return;
    final ok = await _confirmDialog(
      title: 'مسح كل الصور؟',
      message:
          'الصور المختارة (${_selectedImages.length}) هتتشال من الصفحة، '
          'وتقدر تختار غيرها.',
      confirmLabel: 'مسح',
      danger: true,
    );
    if (ok == true) _clearImagesNow();
  }

  void _makeCover(XFile file) {
    final index = _selectedImages.indexWhere((f) => f.path == file.path);
    if (index <= 0) return;
    _rebuild(() {
      final moved = _selectedImages.removeAt(index);
      _selectedImages.insert(0, moved);
    });
    _showMessage('اتظبطت كغلاف المعرض', isError: false);
  }

  /// خيارات الضغط المطول على صورة.
  Future<void> _showPhotoActions(XFile file, int index) async {
    final action = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: AdminLux.panel,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 42,
                height: 4,
                margin: const EdgeInsets.only(bottom: 10),
                decoration: BoxDecoration(
                  color: AdminLux.line,
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              if (index > 0)
                _actionTile(
                  icon: Icons.star_rounded,
                  color: AdminLux.gold,
                  title: 'خليها الغلاف',
                  subtitle: 'هتظهر الأولى في المعرض',
                  onTap: () => Navigator.pop(sheetContext, 'cover'),
                ),
              _actionTile(
                icon: Icons.zoom_in_rounded,
                color: AdminLux.sky,
                title: 'معاينة الصورة',
                subtitle: 'شوفها بحجم أكبر قبل النشر',
                onTap: () => Navigator.pop(sheetContext, 'preview'),
              ),
              _actionTile(
                icon: Icons.delete_outline_rounded,
                color: AdminLux.red,
                title: 'شيل الصورة',
                subtitle: 'هتتشال من الاختيار الحالي',
                onTap: () => Navigator.pop(sheetContext, 'remove'),
              ),
            ],
          ),
        ),
      ),
    );

    if (!mounted || action == null) return;
    switch (action) {
      case 'cover':
        _makeCover(file);
      case 'preview':
        await _previewImage(file);
      case 'remove':
        _removeImage(index);
    }
  }

  Widget _actionTile({
    required IconData icon,
    required Color color,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(13),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.13),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(icon, color: color, size: 20),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontFamily: 'Cairo',
                        fontSize: 12.5,
                        fontWeight: FontWeight.w800,
                        color: AdminLux.text,
                      ),
                    ),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontFamily: 'Cairo',
                        fontSize: 9.5,
                        color: AdminLux.muted,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_left_rounded, size: 19, color: AdminLux.muted),
            ],
          ),
        ),
      ),
    );
  }

  /// اختيار نوع إكسسوار لصورة واحدة (مع إمكانية التطبيق على الكل).
  Future<void> _pickAccessoryTypeFor(XFile file) async {
    if (_isUploading) return;
    final choice = await _showAccessoryTypeSheet(
      allowApplyAll: _selectedImages.length > 1,
    );
    if (choice == null) return;
    _rebuild(() {
      if (choice.applyToAll) {
        for (final image in _selectedImages) {
          _imageAccessoryTypes[image.path] = choice.type;
        }
        _selectedAccessoryType = choice.type;
      } else {
        _imageAccessoryTypes[file.path] = choice.type;
      }
    });
  }

  Future<_AccessoryChoice?> _showAccessoryTypeSheet({
    required bool allowApplyAll,
  }) async {
    final current = _selectedAccessoryType;
    String? selected = current;
    final result = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: AdminLux.panel,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            return SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(18, 10, 18, 16),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: Container(
                        width: 42,
                        height: 4,
                        decoration: BoxDecoration(
                          color: AdminLux.line,
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'نوع الإكسسوار',
                      textAlign: TextAlign.center,
                      style: UploadStyle.heading,
                    ),
                    const SizedBox(height: 3),
                    Text(
                      'اختار النوع اللي هيظهر بيه في المعرض',
                      textAlign: TextAlign.center,
                      style: UploadStyle.body,
                    ),
                    const SizedBox(height: 14),
                    Flexible(
                      child: SingleChildScrollView(
                        child: Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          alignment: WrapAlignment.center,
                          children: [
                            for (final type
                                in GalleryOptions.accessoryTypeValues)
                              Builder(
                                builder: (context) {
                                  final isSelected = selected == type;
                                  return InkWell(
                                    borderRadius: BorderRadius.circular(11),
                                    onTap: () =>
                                        setSheetState(() => selected = type),
                                    child: AnimatedContainer(
                                      duration: const Duration(
                                        milliseconds: 160,
                                      ),
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 12,
                                        vertical: 8,
                                      ),
                                      decoration: BoxDecoration(
                                        color: isSelected
                                            ? AdminLux.gold.withValues(
                                                alpha: 0.16,
                                              )
                                            : AdminLux.panel2,
                                        borderRadius: BorderRadius.circular(11),
                                        border: Border.all(
                                          color: isSelected
                                              ? AdminLux.gold
                                              : AdminLux.line,
                                          width: isSelected ? 1.5 : 1,
                                        ),
                                      ),
                                      child: Text(
                                        type,
                                        style: TextStyle(
                                          fontFamily: 'Cairo',
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w800,
                                          color: isSelected
                                              ? AdminLux.goldLight
                                              : AdminLux.text,
                                        ),
                                      ),
                                    ),
                                  );
                                },
                              ),
                            InkWell(
                              borderRadius: BorderRadius.circular(11),
                              onTap: () async {
                                final name = await showAddOptionDialog(
                                  context,
                                  title: 'نوع إكسسوار جديد',
                                  subtitle:
                                      'هيتحفظ على السحابة ويظهر على كل '
                                      'الأجهزة.',
                                  hint: 'مثال: تراك مخفي',
                                  existing: GalleryOptions.accessoryTypes,
                                );
                                if (name == null) return;
                                await GalleryOptions.addAccessoryType(name);
                                if (!sheetContext.mounted) return;
                                setSheetState(() => selected = name);
                              },
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 8,
                                ),
                                decoration: BoxDecoration(
                                  color: AdminLux.gold.withValues(alpha: 0.08),
                                  borderRadius: BorderRadius.circular(11),
                                  border: Border.all(
                                    color: AdminLux.gold.withValues(
                                      alpha: 0.55,
                                    ),
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.add_rounded,
                                      size: 14,
                                      color: AdminLux.gold,
                                    ),
                                    SizedBox(width: 4),
                                    Text(
                                      'نوع جديد',
                                      style: TextStyle(
                                        fontFamily: 'Cairo',
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w800,
                                        color: AdminLux.gold,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        if (allowApplyAll)
                          Expanded(
                            child: OutlinedButton(
                              onPressed: selected == null
                                  ? null
                                  : () => Navigator.pop(
                                      sheetContext,
                                      'all::$selected',
                                    ),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: AdminLux.gold,
                                side: BorderSide(color: AdminLux.gold),
                                padding: const EdgeInsets.symmetric(
                                  vertical: 12,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              child: const Text(
                                'تطبيق على الكل',
                                style: TextStyle(
                                  fontFamily: 'Cairo',
                                  fontWeight: FontWeight.w800,
                                  fontSize: 11.5,
                                ),
                              ),
                            ),
                          ),
                        if (allowApplyAll) const SizedBox(width: 8),
                        Expanded(
                          flex: allowApplyAll ? 1 : 2,
                          child: FilledButton(
                            onPressed: selected == null
                                ? null
                                : () => Navigator.pop(sheetContext, selected),
                            style: FilledButton.styleFrom(
                              backgroundColor: AdminLux.gold,
                              foregroundColor: AppColors.bgDark,
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            child: const Text(
                              'تطبيق',
                              style: TextStyle(
                                fontFamily: 'Cairo',
                                fontWeight: FontWeight.w900,
                                fontSize: 12,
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
          },
        );
      },
    );

    if (result == null) return null;
    if (result.startsWith('all::')) {
      return _AccessoryChoice(
        type: result.substring('all::'.length),
        applyToAll: true,
      );
    }
    return _AccessoryChoice(type: result, applyToAll: false);
  }

  /// شيت بيانات الشغل: القسم + القماش + التقييم.
  Future<void> _showDetailsSheet() async {
    if (_isUploading) return;

    var category = _selectedCategory;
    var heavy = _selectedHeavy;
    var light = _selectedLight;
    var rating = _rating;

    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setSheet) {
            return Directionality(
              textDirection: TextDirection.rtl,
              child: Container(
                constraints: BoxConstraints(
                  maxHeight: MediaQuery.of(context).size.height * 0.9,
                ),
                decoration: BoxDecoration(
                  color: AdminLux.bg,
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(26),
                  ),
                  border: Border(
                    top: BorderSide(
                      color: AdminLux.gold.withValues(alpha: 0.35),
                    ),
                  ),
                ),
                child: SafeArea(
                  top: false,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const SizedBox(height: 10),
                      Container(
                        width: 44,
                        height: 4,
                        decoration: BoxDecoration(
                          color: AdminLux.line,
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      const SizedBox(height: 14),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 18),
                        child: Row(
                          children: [
                            Container(
                              width: 38,
                              height: 38,
                              decoration: BoxDecoration(
                                gradient: AppColors.goldGradient,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: const Icon(
                                Icons.layers_rounded,
                                color: AppColors.bgDark,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'بيانات الشغل',
                                    style: TextStyle(
                                      fontFamily: 'Cairo',
                                      fontSize: 15.5,
                                      fontWeight: FontWeight.w900,
                                      color: AdminLux.text,
                                    ),
                                  ),
                                  Text(
                                    'بتتحفظ تلقائيًا للمرة الجاية',
                                    style: TextStyle(
                                      fontFamily: 'Cairo',
                                      fontSize: 10.5,
                                      color: AdminLux.muted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            IconButton(
                              tooltip: 'إغلاق',
                              onPressed: () => Navigator.pop(sheetContext),
                              icon: Icon(
                                Icons.close_rounded,
                                color: AdminLux.muted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 4),
                      Flexible(
                        child: SingleChildScrollView(
                          padding: const EdgeInsets.fromLTRB(18, 8, 18, 14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              _sheetLabel('نوع الستارة'),
                              const SizedBox(height: 8),
                              Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: [
                                  for (final option
                                      in GalleryOptions.curtainCategories)
                                    _sheetChoice(
                                      label: option,
                                      icon: GalleryOptions.categoryIcon(option),
                                      iconWidget: CurtainCategoryIcon(
                                        category: option,
                                        size: 15,
                                        color: category == option
                                            ? AdminLux.gold
                                            : AdminLux.muted,
                                        active: category == option,
                                      ),
                                      selected: category == option,
                                      onTap: () =>
                                          setSheet(() => category = option),
                                    ),
                                ],
                              ),
                              const SizedBox(height: 18),
                              _sheetLabel('القماش الثقيل'),
                              const SizedBox(height: 8),
                              Wrap(
                                spacing: 7,
                                runSpacing: 7,
                                children: [
                                  for (final option
                                      in GalleryOptions.heavyFabrics)
                                    _sheetChoice(
                                      label: option,
                                      selected: heavy == option,
                                      onTap: () =>
                                          setSheet(() => heavy = option),
                                    ),
                                  _addOptionChip(
                                    label: 'قماش جديد',
                                    onTap: () async {
                                      final name = await showAddOptionDialog(
                                        context,
                                        title: 'قماش ثقيل جديد',
                                        subtitle:
                                            'هيتحفظ على السحابة ويظهر على كل '
                                            'الأجهزة.',
                                        hint: 'مثال: قطيفة ملكي',
                                        existing: GalleryOptions.heavyFabrics,
                                      );
                                      if (name == null) return;
                                      await GalleryOptions.addFabric(
                                        name: name,
                                        heavy: true,
                                      );
                                      if (!context.mounted) return;
                                      setSheet(() => heavy = name);
                                    },
                                  ),
                                ],
                              ),
                              const SizedBox(height: 18),
                              _sheetLabel('القماش الخفيف'),
                              const SizedBox(height: 8),
                              Wrap(
                                spacing: 7,
                                runSpacing: 7,
                                children: [
                                  for (final option
                                      in GalleryOptions.lightFabrics)
                                    _sheetChoice(
                                      label: option,
                                      selected: light == option,
                                      onTap: () =>
                                          setSheet(() => light = option),
                                    ),
                                  _addOptionChip(
                                    label: 'قماش جديد',
                                    onTap: () async {
                                      final name = await showAddOptionDialog(
                                        context,
                                        title: 'قماش خفيف جديد',
                                        subtitle:
                                            'هيتحفظ على السحابة ويظهر على كل '
                                            'الأجهزة.',
                                        hint: 'مثال: شيفون مطرز',
                                        existing: GalleryOptions.lightFabrics,
                                      );
                                      if (name == null) return;
                                      await GalleryOptions.addFabric(
                                        name: name,
                                        heavy: false,
                                      );
                                      if (!context.mounted) return;
                                      setSheet(() => light = name);
                                    },
                                  ),
                                ],
                              ),
                              const SizedBox(height: 18),
                              Row(
                                children: [
                                  Expanded(child: _sheetLabel('تقييم العمل')),
                                  for (var i = 0; i < 5; i++)
                                    IconButton(
                                      visualDensity: VisualDensity.compact,
                                      padding: EdgeInsets.zero,
                                      constraints: const BoxConstraints(
                                        minWidth: 32,
                                        minHeight: 32,
                                      ),
                                      tooltip: 'تقييم ${i + 1}',
                                      onPressed: () =>
                                          setSheet(() => rating = i + 1.0),
                                      icon: Icon(
                                        i < rating
                                            ? Icons.star_rounded
                                            : Icons.star_border_rounded,
                                        color: AdminLux.gold,
                                        size: 26,
                                      ),
                                    ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.fromLTRB(18, 10, 18, 12),
                        decoration: BoxDecoration(
                          color: AdminLux.panel,
                          border: Border(top: BorderSide(color: AdminLux.line)),
                        ),
                        child: SizedBox(
                          height: 48,
                          width: double.infinity,
                          child: FilledButton.icon(
                            style: FilledButton.styleFrom(
                              backgroundColor: AdminLux.gold,
                              foregroundColor: AppColors.bgDark,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            onPressed: heavy == null || light == null
                                ? null
                                : () => Navigator.pop(sheetContext, true),
                            icon: const Icon(Icons.check_rounded, size: 19),
                            label: const Text(
                              'حفظ البيانات',
                              style: TextStyle(
                                fontFamily: 'Cairo',
                                fontWeight: FontWeight.w900,
                                fontSize: 13,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );

    if (saved != true || !mounted) return;
    _rebuild(() {
      _selectedCategory = category;
      _selectedHeavy = heavy;
      _selectedLight = light;
      _rating = rating;
    });
    await _saveDefaults();
  }

  Widget _sheetLabel(String text) => Text(
    text,
    style: TextStyle(
      fontFamily: 'Cairo',
      fontSize: 11.5,
      fontWeight: FontWeight.w800,
      color: AdminLux.muted,
    ),
  );

  /// شريحة "إضافة نوع جديد" جوه شيت البيانات.
  Widget _addOptionChip({required String label, required VoidCallback onTap}) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(11),
        onTap: _isUploading ? null : onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
          decoration: BoxDecoration(
            color: AdminLux.gold.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(11),
            border: Border.all(color: AdminLux.gold.withValues(alpha: 0.55)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.add_rounded, size: 14, color: AdminLux.gold),
              const SizedBox(width: 4),
              Text(
                label,
                style: TextStyle(
                  fontFamily: 'Cairo',
                  fontSize: 11,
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

  /// إضافة نوع إكسسوار جديد من شاشة الرفع.
  Future<void> _addAccessoryType() async {
    if (_isUploading) return;
    final name = await showAddOptionDialog(
      context,
      title: 'نوع إكسسوار جديد',
      subtitle: 'اكتب الاسم اللي ظهر جديد — هيفضل محفوظ في كل مرة.',
      hint: 'مثال: تراك مخفي',
      existing: GalleryOptions.accessoryTypes,
    );
    if (name == null || !mounted) return;
    await GalleryOptions.addAccessoryType(name);
    if (!mounted) return;
    if (_selectedImages.isEmpty) {
      _rebuild(() => _selectedAccessoryType = name);
    } else {
      // النوع الجديد هو اللي المستخدم عايزه دلوقتي — يتطبق على الكل.
      _applyUnifiedType(name);
    }
  }

  Widget _sheetChoice({
    required String label,
    required bool selected,
    required VoidCallback onTap,
    IconData? icon,
    Widget? iconWidget,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(11),
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
          decoration: BoxDecoration(
            color: selected
                ? AdminLux.gold.withValues(alpha: 0.16)
                : AdminLux.panel,
            borderRadius: BorderRadius.circular(11),
            border: Border.all(
              color: selected ? AdminLux.gold : AdminLux.line,
              width: selected ? 1.4 : 1,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (iconWidget != null) ...[
                iconWidget,
                const SizedBox(width: 5),
              ] else if (icon != null) ...[
                Icon(
                  icon,
                  size: 14,
                  color: selected ? AdminLux.gold : AdminLux.muted,
                ),
                const SizedBox(width: 5),
              ],
              Text(
                label,
                style: TextStyle(
                  fontFamily: 'Cairo',
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  color: selected ? AdminLux.goldLight : AdminLux.text,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _publish() async {
    if (_isUploading) return;

    final hint = _publishHint;
    if (hint != null) {
      _showMessage(hint, isError: true);
      return;
    }

    final files = List<XFile>.from(_selectedImages);

    _rebuild(() => _isUploading = true);

    try {
      await UploadQueueService.instance.enqueue(
        files: files,
        category: _accessoryMode == true
            ? GalleryOptions.accessories
            : _selectedCategory,
        rating: _rating,
        isAccessory: _accessoryMode == true,
        accessoryType: _accessoryMode == true ? _selectedAccessoryType : null,
        fileAccessoryTypes: _accessoryMode == true
            ? Map<String, String>.from(_imageAccessoryTypes)
            : null,
        heavyFabric: _accessoryMode == true ? null : _selectedHeavy,
        lightFabric: _accessoryMode == true ? null : _selectedLight,
      );

      await _saveDefaults();

      if (!mounted) return;

      // تنظيف الاختيارات فورًا عشان مفيش نشر مكرر لو الشيت اتقفل.
      _clearImagesNow();
      _rebuild(() => _isUploading = false);

      final action = await _showPublishedSheet(files.length);
      if (!mounted) return;

      switch (action) {
        case _AfterPublish.queue:
          Navigator.of(context).push(
            MaterialPageRoute<void>(builder: (_) => const UploadQueuePage()),
          );
        case _AfterPublish.more:
          break;
        case _AfterPublish.done:
        case null:
          Navigator.of(context).pop(true);
      }
    } catch (error, stackTrace) {
      debugPrint('Failed to enqueue images: $error');
      debugPrintStack(stackTrace: stackTrace);
      if (!mounted) return;
      _rebuild(() => _isUploading = false);
      _showMessage(
        'تعذر بدء رفع الصور. راجع الخطأ وحاول مرة أخرى.',
        isError: true,
      );
    }
  }

  Future<_AfterPublish?> _showPublishedSheet(int count) {
    return showModalBottomSheet<_AfterPublish>(
      context: context,
      backgroundColor: AdminLux.panel,
      isDismissible: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 14),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 42,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(
                    color: AdminLux.line,
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
              ),
              Center(
                child: Container(
                  width: 62,
                  height: 62,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: AdminLux.green.withValues(alpha: 0.13),
                    border: Border.all(
                      color: AdminLux.green.withValues(alpha: 0.35),
                    ),
                  ),
                  child: Icon(
                    Icons.cloud_done_rounded,
                    color: AdminLux.green,
                    size: 30,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'تمت الإضافة لطابور الرفع',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: 'Cairo',
                  fontSize: 15,
                  fontWeight: FontWeight.w900,
                  color: AdminLux.text,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '$count صورة — الرفع بيكمل في الخلفية، وتقدر تتنقل عادي.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: 'Cairo',
                  fontSize: 10.5,
                  height: 1.6,
                  color: AdminLux.muted,
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                height: 46,
                child: FilledButton.icon(
                  onPressed: () =>
                      Navigator.pop(sheetContext, _AfterPublish.queue),
                  style: FilledButton.styleFrom(
                    backgroundColor: AdminLux.gold,
                    foregroundColor: AppColors.bgDark,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(13),
                    ),
                  ),
                  icon: const Icon(Icons.cloud_upload_rounded, size: 18),
                  label: const Text(
                    'متابعة الرفع',
                    style: TextStyle(
                      fontFamily: 'Cairo',
                      fontWeight: FontWeight.w900,
                      fontSize: 12.5,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: SizedBox(
                      height: 44,
                      child: OutlinedButton(
                        onPressed: () =>
                            Navigator.pop(sheetContext, _AfterPublish.more),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AdminLux.text,
                          side: BorderSide(color: AdminLux.line),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(13),
                          ),
                        ),
                        child: const Text(
                          'رفع المزيد',
                          style: TextStyle(
                            fontFamily: 'Cairo',
                            fontWeight: FontWeight.w800,
                            fontSize: 11.5,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: SizedBox(
                      height: 44,
                      child: TextButton(
                        onPressed: () =>
                            Navigator.pop(sheetContext, _AfterPublish.done),
                        style: TextButton.styleFrom(
                          foregroundColor: AdminLux.muted,
                        ),
                        child: const Text(
                          'تم',
                          style: TextStyle(
                            fontFamily: 'Cairo',
                            fontWeight: FontWeight.w800,
                            fontSize: 11.5,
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
      ),
    );
  }

  void _showMessage(String message, {required bool isError}) {
    if (!mounted) return;
    GalleryUi.snack(context, message, error: isError);
  }

  Future<bool> _confirmDialog({
    required String title,
    required String message,
    required String confirmLabel,
    required bool danger,
  }) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          backgroundColor: AdminLux.panel,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: BorderSide(color: AdminLux.line),
          ),
          title: Text(
            title,
            style: TextStyle(
              fontFamily: 'Cairo',
              fontSize: 15,
              fontWeight: FontWeight.w900,
              color: AdminLux.text,
            ),
          ),
          content: Text(
            message,
            style: TextStyle(
              fontFamily: 'Cairo',
              fontSize: 12,
              height: 1.6,
              color: AdminLux.muted,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: Text(
                'رجوع',
                style: TextStyle(fontFamily: 'Cairo', color: AdminLux.muted),
              ),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              style: FilledButton.styleFrom(
                backgroundColor: danger ? AdminLux.red : AdminLux.gold,
                foregroundColor: danger ? Colors.white : AppColors.bgDark,
              ),
              child: Text(
                confirmLabel,
                style: const TextStyle(
                  fontFamily: 'Cairo',
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
          ],
        ),
      ),
    );
    return result == true;
  }

  Future<void> _confirmExit() async {
    if (_isUploading) {
      _showMessage('جاري إضافة الصور لطابور الرفع، استنى لحظة.', isError: true);
      return;
    }

    if (_selectedImages.isEmpty) {
      Navigator.pop(context);
      return;
    }

    final shouldExit = await _confirmDialog(
      title: 'الخروج من الصفحة؟',
      message:
          'الصور المختارة (${_selectedImages.length}) هتتمسح من الاختيارات '
          'الحالية.',
      confirmLabel: 'خروج',
      danger: true,
    );

    if (shouldExit && mounted) {
      Navigator.pop(context);
    }
  }
}

/// اختيار نوع إكسسوار + هل يتطبق على كل الصور.
class _AccessoryChoice {
  const _AccessoryChoice({required this.type, required this.applyToAll});

  final String type;
  final bool applyToAll;
}

enum _AfterPublish { queue, more, done }
