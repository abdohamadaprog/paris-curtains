part of 'upload_image_page.dart';

// اختيار الصور والرفع والتأكيدات.
extension _UploadActions on _UploadImagePageState {
  Future<void> _pickImages({bool accessory = false}) async {
    if (_isUploading) return;

    try {
      final images = await _picker.pickMultiImage(
        imageQuality: 80,
        maxWidth: 2000,
      );

      if (!mounted) return;
      if (images.isEmpty) {
        // فتح وضع الإكسسوارات ومارجعش صور: نرجّع الوضع زي ما كان.
        if (accessory && !_isAccessoryMode) {
          _rebuild(() => _isAccessoryMode = false);
        }
        return;
      }

      final supportedImages = images.where(_isSupportedImage).toList();

      if (supportedImages.isEmpty) {
        _showMessage(
          'التنسيقات المدعومة: JPG وJPEG وPNG وWebP وHEIC وHEIF.',
          isError: true,
        );
        if (accessory && !_isAccessoryMode) {
          _rebuild(() => _isAccessoryMode = false);
        }
        return;
      }

      _rebuild(() {
        if (accessory) {
          _isAccessoryMode = true;
          _selectedCategory = 'إكسسوارات';
        }
        final existing = _selectedImages.map((f) => f.path).toSet();
        for (final image in supportedImages) {
          if (existing.add(image.path)) {
            _selectedImages.add(image);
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

  /// تبديل بين وضع الستائر ووضع الإكسسوارات.
  Future<void> _switchMode({required bool accessory}) async {
    if (_isUploading || accessory == _isAccessoryMode) return;

    if (_selectedImages.isNotEmpty) {
      final ok = await _confirmClear(
        title: accessory
            ? 'التبديل لوضع الإكسسوارات؟'
            : 'التبديل لوضع الستائر؟',
        message: 'الصور المختارة هتتشال من الصفحة، وبعدها تختار صور من '
            'نوع ${accessory ? 'الإكسسوارات' : 'الستائر'}.',
      );
      if (ok != true) return;
      _clearImagesNow();
    }

    _rebuild(() {
      _isAccessoryMode = accessory;
      _selectedCategory = accessory ? 'إكسسوارات' : 'ويفي';
    });

    if (accessory) {
      await _pickImages(accessory: true);
    }
  }

  void _removeImage(int index) {
    if (index < 0 || index >= _selectedImages.length) return;
    _rebuild(() {
      final removed = _selectedImages.removeAt(index);
      _imageBytesCache.remove(removed.path);
      _imageAccessoryTypes.remove(removed.path);
      if (_selectedImages.isEmpty) {
        _isAccessoryMode = false;
        _selectedCategory = 'ويفي';
      }
    });
  }

  void _clearImagesNow() {
    _rebuild(() {
      for (final file in _selectedImages) {
        _imageBytesCache.remove(file.path);
      }
      _selectedImages.clear();
      _imageAccessoryTypes.clear();
      _isAccessoryMode = false;
      _selectedCategory = 'ويفي';
      _selectedAccessoryType = null;
    });
  }

  Future<void> _clearImages() async {
    if (_isUploading) return;
    final ok = await _confirmClear(
      title: 'مسح كل الصور؟',
      message: 'الصور المختارة (${_selectedImages.length}) هتتشال من الصفحة، '
          'وتقدر تختار غيرها.',
    );
    if (ok == true) _clearImagesNow();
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
      } else {
        _imageAccessoryTypes[file.path] = choice.type;
      }
      _selectedAccessoryType = choice.type;
    });
  }

  /// تطبيق نوع واحد على كل الصور.
  Future<void> _applyTypeToAll() async {
    if (_isUploading) return;
    final choice = await _showAccessoryTypeSheet(allowApplyAll: false);
    if (choice == null) return;
    _rebuild(() {
      for (final image in _selectedImages) {
        _imageAccessoryTypes[image.path] = choice.type;
      }
      _selectedAccessoryType = choice.type;
    });
  }

  Future<_AccessoryChoice?> _showAccessoryTypeSheet({
    required bool allowApplyAll,
  }) async {
    String? selected;
    final result = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: UploadStyle.surface,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            return SafeArea(
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  18,
                  10,
                  18,
                  16 + MediaQuery.of(sheetContext).viewInsets.bottom,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: Container(
                        width: 42,
                        height: 4,
                        decoration: BoxDecoration(
                          color: UploadStyle.border,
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
                            for (final type in _accessoryTypes)
                              Builder(
                                builder: (context) {
                                  final isSelected = selected == type;
                                  return InkWell(
                                    borderRadius: BorderRadius.circular(11),
                                    onTap: () => setSheetState(
                                      () => selected = type,
                                    ),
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
                                            ? UploadStyle.gold.withValues(
                                                alpha: 0.16,
                                              )
                                            : UploadStyle.surfaceLight,
                                        borderRadius: BorderRadius.circular(11),
                                        border: Border.all(
                                          color: isSelected
                                              ? UploadStyle.gold
                                              : UploadStyle.border,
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
                                              ? UploadStyle.goldLight
                                              : UploadStyle.textPrimary,
                                        ),
                                      ),
                                    ),
                                  );
                                },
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
                                foregroundColor: UploadStyle.goldLight,
                                side: BorderSide(color: UploadStyle.gold),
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
                              backgroundColor: UploadStyle.gold,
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

  Future<void> _showSelectionSheet(
    String title,
    List<String> options,
    ValueChanged<String> onSelected,
  ) async {
    final selected = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: UploadStyle.surface,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 42,
                  height: 4,
                  decoration: BoxDecoration(
                    color: UploadStyle.border,
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                const SizedBox(height: 18),
                Text(title, style: UploadStyle.heading),
                const SizedBox(height: 16),
                Flexible(
                  child: SingleChildScrollView(
                    child: Wrap(
                      spacing: 9,
                      runSpacing: 9,
                      alignment: WrapAlignment.center,
                      children: options.map((option) {
                        return ActionChip(
                          label: Text(
                            option,
                            style: TextStyle(
                              fontFamily: 'Cairo',
                              color: UploadStyle.textPrimary,
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          backgroundColor: UploadStyle.surfaceLight,
                          side: BorderSide(color: UploadStyle.border),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(11),
                          ),
                          onPressed: () {
                            Navigator.pop(sheetContext, option);
                          },
                        );
                      }).toList(),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );

    if (selected != null && mounted) {
      onSelected(selected);
    }
  }

  Future<void> _uploadAllImages() async {
    if (_isUploading) return;

    if (_selectedImages.isEmpty) {
      _showMessage('اختار صورة واحدة على الأقل.', isError: true);
      return;
    }

    if (_isAccessoryMode) {
      for (final file in _selectedImages) {
        if (_imageAccessoryTypes[file.path] == null) {
          _showMessage(
            'يجب تحديد نوع الإكسسوار لكل الصور المختارة.',
            isError: true,
          );
          return;
        }
      }
    }

    if (!_isAccessoryMode &&
        (_selectedHeavy == null || _selectedLight == null)) {
      _showMessage('حدد القماش الثقيل والخفيف الأول.', isError: true);
      return;
    }

    final files = List<XFile>.from(_selectedImages);

    _rebuild(() {
      _isUploading = true;
    });

    try {
      await UploadQueueService.instance.enqueue(
        files: files,
        category: _selectedCategory,
        rating: _rating,
        isAccessory: _isAccessoryMode,
        accessoryType: _selectedAccessoryType,
        fileAccessoryTypes: _isAccessoryMode ? _imageAccessoryTypes : null,
        heavyFabric: _selectedHeavy,
        lightFabric: _selectedLight,
      );

      if (!mounted) return;

      _showMessage(
        'تمت إضافة ${files.length} صورة لطابور الرفع.',
        isError: false,
      );

      Navigator.pop(context, true);
    } catch (error, stackTrace) {
      debugPrint('Failed to enqueue images: $error');
      debugPrintStack(stackTrace: stackTrace);

      if (!mounted) return;

      _rebuild(() {
        _isUploading = false;
      });

      _showMessage(
        'تعذر بدء رفع الصور. راجع الخطأ وحاول مرة أخرى.',
        isError: true,
      );
    }
  }

  void _showMessage(String message, {required bool isError}) {
    if (!mounted) return;
    GalleryUi.snack(context, message, error: isError);
  }

  Future<bool> _confirmClear({
    required String title,
    required String message,
  }) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          backgroundColor: UploadStyle.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: BorderSide(color: UploadStyle.border),
          ),
          title: Text(
            title,
            style: TextStyle(
              fontFamily: 'Cairo',
              fontSize: 15,
              fontWeight: FontWeight.w900,
              color: UploadStyle.textPrimary,
            ),
          ),
          content: Text(
            message,
            style: TextStyle(
              fontFamily: 'Cairo',
              fontSize: 12,
              height: 1.6,
              color: UploadStyle.textSecondary,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: Text(
                'رجوع',
                style: TextStyle(
                  fontFamily: 'Cairo',
                  color: UploadStyle.textSecondary,
                ),
              ),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              style: FilledButton.styleFrom(
                backgroundColor: UploadStyle.danger,
                foregroundColor: Colors.white,
              ),
              child: const Text(
                'مسح',
                style: TextStyle(
                  fontFamily: 'Cairo',
                  fontWeight: FontWeight.w800,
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

    final shouldExit = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return Directionality(
          textDirection: TextDirection.rtl,
          child: AlertDialog(
            backgroundColor: UploadStyle.surface,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
              side: BorderSide(color: UploadStyle.border),
            ),
            title: Text(
              'الخروج من الصفحة؟',
              style: TextStyle(
                fontFamily: 'Cairo',
                fontSize: 15,
                fontWeight: FontWeight.w900,
                color: UploadStyle.textPrimary,
              ),
            ),
            content: Text(
              'الصور المختارة (${_selectedImages.length}) هتتمسح من الاختيارات '
              'الحالية.',
              style: TextStyle(
                fontFamily: 'Cairo',
                fontSize: 12,
                height: 1.6,
                color: UploadStyle.textSecondary,
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext, false),
                child: Text(
                  'إلغاء',
                  style: TextStyle(
                    fontFamily: 'Cairo',
                    color: UploadStyle.goldLight,
                  ),
                ),
              ),
              TextButton(
                onPressed: () => Navigator.pop(dialogContext, true),
                child: Text(
                  'خروج',
                  style: TextStyle(
                    fontFamily: 'Cairo',
                    color: UploadStyle.danger,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );

    if (shouldExit == true && mounted) {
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
