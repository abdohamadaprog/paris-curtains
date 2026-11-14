part of 'upload_image_page.dart';

// عرض الصور المختارة ومعاينتها.
extension _UploadImagesUi on _UploadImagePageState {
  Widget _buildSelectedImages() {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: _selectedImages.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        crossAxisSpacing: 8,
        mainAxisSpacing: 8,
      ),
      itemBuilder: (context, index) {
        final file = _selectedImages[index];
        final type = _imageAccessoryTypes[file.path];

        return Stack(
          fit: StackFit.expand,
          children: [
            Material(
              color: Colors.transparent,
              child: InkWell(
                borderRadius: BorderRadius.circular(13),
                onTap: _isUploading
                    ? null
                    : () => _isAccessoryMode
                          ? _pickAccessoryTypeFor(file)
                          : _previewImage(file),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(13),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      _buildImagePreview(file),
                      // تظليل خفيف تحت عشان الرقم والنوع يبانوا
                      if (_isAccessoryMode)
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
                    ],
                  ),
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
                  color: Colors.black.withValues(alpha: 0.62),
                  borderRadius: BorderRadius.circular(7),
                ),
                child: Text(
                  '${index + 1}',
                  textDirection: TextDirection.ltr,
                  style: TextStyle(
                    fontFamily: 'Cairo',
                    color: AppPalette.text,
                    fontSize: 9.5,
                    fontWeight: FontWeight.w800,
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
            if (_isAccessoryMode)
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: _isUploading
                        ? null
                        : () => _pickAccessoryTypeFor(file),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 4,
                        vertical: 5,
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            type == null
                                ? Icons.add_circle_outline_rounded
                                : Icons.check_circle_rounded,
                            size: 11,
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
                                fontSize: 8.5,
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
                ),
              ),
          ],
        );
      },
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
        color: UploadStyle.surfaceLight,
        alignment: Alignment.center,
        padding: const EdgeInsets.all(8),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.image_outlined, color: UploadStyle.goldLight, size: 26),
            const SizedBox(height: 6),
            Text(
              'HEIC / HEIF',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: UploadStyle.textSecondary,
                fontSize: 10,
                fontWeight: FontWeight.bold,
              ),
            ),
            Text(
              'ستظهر الصورة بعد الرفع',
              textAlign: TextAlign.center,
              style: TextStyle(color: UploadStyle.textSecondary, fontSize: 8.5),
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

        return const Center(child: CircularProgressIndicator(strokeWidth: 2));
      },
    );
  }

  Widget _imagePreviewError() {
    return Container(
      color: UploadStyle.surfaceLight,
      alignment: Alignment.center,
      child: Icon(
        Icons.broken_image_outlined,
        color: UploadStyle.textSecondary,
      ),
    );
  }
}
