part of 'upload_image_page.dart';

// شبكة الصور المختارة، الغلاف، والمعاينة.
extension _UploadImagesUi on _UploadImagePageState {
  Widget _buildSelectedImages() {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: _selectedImages.length + 1,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        crossAxisSpacing: 8,
        mainAxisSpacing: 8,
      ),
      itemBuilder: (context, index) {
        if (index == _selectedImages.length) {
          return _addTile();
        }

        final file = _selectedImages[index];
        final isCover = index == 0;
        final type = _imageAccessoryTypes[file.path];

        return Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(13),
            onTap: _isUploading
                ? null
                : () {
                    if (_accessoryMode == true) {
                      _pickAccessoryTypeFor(file);
                    } else {
                      _previewImage(file);
                    }
                  },
            onLongPress: _isUploading
                ? null
                : () => _showPhotoActions(file, index),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(13),
                border: Border.all(
                  color: isCover ? AppPalette.gold : AppPalette.line,
                  width: isCover ? 2 : 1,
                ),
                boxShadow: isCover
                    ? [
                        BoxShadow(
                          color: AppPalette.gold.withValues(alpha: 0.22),
                          blurRadius: 10,
                          offset: const Offset(0, 3),
                        ),
                      ]
                    : null,
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(11),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    _buildImagePreview(file),
                    if (_accessoryMode == true)
                      const DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [Colors.transparent, Colors.black54],
                            stops: [0.55, 1],
                          ),
                        ),
                      ),
                    Positioned(
                      top: 5,
                      left: 5,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: isCover
                              ? AppPalette.gold
                              : Colors.black.withValues(alpha: 0.62),
                          borderRadius: BorderRadius.circular(7),
                        ),
                        child: Text(
                          '${index + 1}',
                          textDirection: TextDirection.ltr,
                          style: TextStyle(
                            fontFamily: 'Cairo',
                            fontSize: 9,
                            fontWeight: FontWeight.w900,
                            color: isCover
                                ? AppColors.bgDark
                                : AppPalette.text,
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      top: 3,
                      right: 3,
                      child: Material(
                        color: Colors.black.withValues(alpha: 0.62),
                        shape: const CircleBorder(),
                        child: InkWell(
                          customBorder: const CircleBorder(),
                          onTap: _isUploading
                              ? null
                              : () => _removeImage(index),
                          child: Padding(
                            padding: const EdgeInsets.all(4),
                            child: Icon(
                              Icons.close_rounded,
                              size: 14,
                              color: AppPalette.text,
                            ),
                          ),
                        ),
                      ),
                    ),
                    if (isCover)
                      Positioned(
                        left: 0,
                        right: 0,
                        bottom: 0,
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 3),
                          color: AppPalette.gold.withValues(alpha: 0.92),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(
                                Icons.star_rounded,
                                size: 11,
                                color: Colors.black,
                              ),
                              const SizedBox(width: 3),
                              Text(
                                'الغلاف',
                                style: TextStyle(
                                  fontFamily: 'Cairo',
                                  fontSize: 8.5,
                                  fontWeight: FontWeight.w900,
                                  color: AppColors.bgDark,
                                ),
                              ),
                            ],
                          ),
                        ),
                      )
                    else if (_accessoryMode == true)
                      Positioned(
                        left: 0,
                        right: 0,
                        bottom: 0,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 4,
                            vertical: 4,
                          ),
                          color: Colors.black.withValues(alpha: 0.42),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                type == null
                                    ? Icons.add_circle_outline_rounded
                                    : Icons.check_circle_rounded,
                                size: 10,
                                color: type == null
                                    ? AppPalette.orange
                                    : AppPalette.green,
                              ),
                              const SizedBox(width: 3),
                              Flexible(
                                child: Text(
                                  type ?? 'حدد النوع',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontFamily: 'Cairo',
                                    fontSize: 8,
                                    fontWeight: FontWeight.w800,
                                    color: type == null
                                        ? AppPalette.amberSoft
                                        : AppPalette.text,
                                  ),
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
          ),
        );
      },
    );
  }

  Widget _addTile() {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(13),
        onTap: _isUploading ? null : _pickImages,
        child: Container(
          decoration: BoxDecoration(
            color: AppPalette.panel,
            borderRadius: BorderRadius.circular(13),
            border: Border.all(
              color: AppPalette.gold.withValues(alpha: 0.4),
            ),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.add_photo_alternate_outlined,
                color: AppPalette.gold,
                size: 24,
              ),
              const SizedBox(height: 4),
              Text(
                'إضافة صور',
                style: TextStyle(
                  fontFamily: 'Cairo',
                  fontSize: 9,
                  fontWeight: FontWeight.w800,
                  color: AppPalette.goldLight,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _previewImage(XFile file) async {
    await showDialog<void>(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.88),
      builder: (dialogContext) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.all(12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: IconButton(
                tooltip: 'إغلاق',
                onPressed: () => Navigator.of(dialogContext).pop(),
                icon: Icon(Icons.close_rounded, color: AppPalette.text),
              ),
            ),
            ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: SizedBox(
                width: double.infinity,
                height: MediaQuery.of(context).size.height * 0.68,
                child: InteractiveViewer(
                  maxScale: 4,
                  child: _buildImagePreview(file, fit: BoxFit.contain),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _imageExtension(XFile file) {
    final candidate = file.name.isNotEmpty ? file.name : file.path;
    final dot = candidate.lastIndexOf('.');
    return dot < 0 ? '' : candidate.substring(dot + 1).toLowerCase();
  }

  bool _isSupportedImage(XFile file) {
    return const {
      'jpg',
      'jpeg',
      'png',
      'webp',
      'heic',
      'heif',
    }.contains(_imageExtension(file));
  }

  Widget _buildImagePreview(XFile file, {BoxFit fit = BoxFit.cover}) {
    final extension = _imageExtension(file);

    if (extension == 'heic' || extension == 'heif') {
      return Container(
        color: AppPalette.panel2,
        alignment: Alignment.center,
        padding: const EdgeInsets.all(8),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.image_outlined, color: AppPalette.gold, size: 25),
            const SizedBox(height: 5),
            Text(
              'HEIC',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: AppPalette.muted,
                fontSize: 9,
                fontWeight: FontWeight.bold,
              ),
            ),
            Text(
              'هتظهر بعد الرفع',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppPalette.muted, fontSize: 8),
            ),
          ],
        ),
      );
    }

    final bytesFuture = _imageBytesCache.putIfAbsent(
      file.path,
      () => file.readAsBytes(),
    );

    return FutureBuilder<Uint8List>(
      future: bytesFuture,
      builder: (context, snapshot) {
        if (snapshot.hasData) {
          return Image.memory(
            snapshot.data!,
            fit: fit,
            errorBuilder: (_, _, _) => _imagePreviewError(),
          );
        }
        if (snapshot.hasError) {
          return _imagePreviewError();
        }
        return Center(
          child: SizedBox(
            width: 16,
            height: 16,
            child: CircularProgressIndicator(
              strokeWidth: 1.8,
              color: AppPalette.gold,
            ),
          ),
        );
      },
    );
  }

  Widget _imagePreviewError() {
    return Container(
      color: AppPalette.panel2,
      alignment: Alignment.center,
      child: Icon(
        Icons.broken_image_outlined,
        color: AppPalette.muted,
        size: 20,
      ),
    );
  }
}
