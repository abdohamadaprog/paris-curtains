import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/services/cloudinary_service.dart';
import '../../../core/services/telegram_backup_service.dart';

/// Upload queue shared by the upload page, dashboard and tracker.
/// Queue metadata is persisted locally. Each picked image is also copied into
/// the app's own storage folder (the picker's file is often temporary), and the
/// copy is deleted once the upload succeeds.
class UploadQueueService extends ChangeNotifier {
  UploadQueueService._() {
    _ready = _loadPersistedQueue();
  }

  late final Future<void> _ready;
  Future<void> _persistChain = Future<void>.value();

  static final UploadQueueService instance = UploadQueueService._();

  static const String _prefsKey = 'persisted_upload_queue';

  final List<UploadQueueItem> _items = <UploadQueueItem>[];

  bool _running = false;
  bool _disposed = false;

  List<UploadQueueItem> get items => List.unmodifiable(_items);
  bool get isRunning => _running;

  int get total => _items.length;

  int get succeeded =>
      _items.where((e) => e.status == UploadItemStatus.success).length;

  int get failed =>
      _items.where((e) => e.status == UploadItemStatus.failed).length;

  int get pending => _items
      .where(
        (e) =>
            e.status == UploadItemStatus.pending ||
            e.status == UploadItemStatus.uploading ||
            e.status == UploadItemStatus.saving,
      )
      .length;

  bool get hasFailures => failed > 0;

  Future<void> _loadPersistedQueue() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final String? jsonString = prefs.getString(_prefsKey);
      if (jsonString != null && jsonString.isNotEmpty) {
        final List<dynamic> decoded = jsonDecode(jsonString);
        for (final itemMap in decoded) {
          if (itemMap is Map<String, dynamic>) {
            final item = UploadQueueItem.fromJson(itemMap);
            // A process can be killed while uploading/saving. Resume from the
            // last durable stage instead of leaving the job stuck forever.
            if (item.status == UploadItemStatus.uploading) {
              item.status = item.cloudinaryUrl == null
                  ? UploadItemStatus.pending
                  : UploadItemStatus.saving;
            } else if (item.status == UploadItemStatus.saving &&
                (item.cloudinaryUrl == null || item.cloudinaryUrl!.isEmpty)) {
              item.status = UploadItemStatus.pending;
            }
            // Ignore completed jobs and malformed records rather than allowing
            // a blank Firestore document ID to be used on retry.
            if (item.status != UploadItemStatus.success &&
                item.documentId.isNotEmpty) {
              _items.add(item);
            }
          }
        }
        _notify();
        await _saveQueueToPrefs();
        if (_items.any(
          (e) =>
              e.status == UploadItemStatus.pending ||
              e.status == UploadItemStatus.saving,
        )) {
          unawaited(_processPending());
        }
      }
    } catch (e) {
      debugPrint('[UPLOAD QUEUE] Failed to load persisted queue: $e');
    }
  }

  Future<void> _saveQueueToPrefs() {
    // Serialize writes. Multiple async setString calls can otherwise complete
    // out of order and restore an older queue snapshot after a newer one.
    _persistChain = _persistChain.then((_) async {
      try {
        final prefs = await SharedPreferences.getInstance();
        final pendingOrFailed = _items
            .where((e) => e.status != UploadItemStatus.success)
            .map((e) => e.toJson())
            .toList();
        await prefs.setString(_prefsKey, jsonEncode(pendingOrFailed));
      } catch (e) {
        debugPrint('[UPLOAD QUEUE] Failed to persist queue: $e');
      }
    });
    return _persistChain;
  }

  /// Adds files to the shared queue.
  Future<void> enqueue({
    required List<XFile> files,
    required String category,
    required double rating,
    required bool isAccessory,
    String? accessoryType,
    Map<String, String>? fileAccessoryTypes,
    String? heavyFabric,
    String? lightFabric,
  }) async {
    await _ready;
    if (files.isEmpty) return;

    final jobItems = <UploadQueueItem>[];

    for (final file in files) {
      final specificAccessoryType =
          fileAccessoryTypes?[file.path] ?? accessoryType;

      final documentId = FirebaseFirestore.instance
          .collection('gallery_images')
          .doc()
          .id;

      jobItems.add(
        UploadQueueItem(
          file: await _keepLocalCopy(file, documentId),
          filename: file.name.isNotEmpty
              ? file.name
              : 'image_${DateTime.now().microsecondsSinceEpoch}',
          documentId: documentId,
          category: category,
          rating: rating,
          isAccessory: isAccessory,
          accessoryType: specificAccessoryType,
          heavyFabric: heavyFabric,
          lightFabric: lightFabric,
        ),
      );
    }

    _items.addAll(jobItems);
    _notify();

    unawaited(_processPending());
  }

  /// Retries failed jobs.
  /// If Cloudinary already returned a URL, only Firestore is retried.
  Future<void> retryFailed() async {
    await _ready;
    for (final item in _items.where(
      (e) => e.status == UploadItemStatus.failed,
    )) {
      item.status = item.cloudinaryUrl == null
          ? UploadItemStatus.pending
          : UploadItemStatus.saving;

      item.error = null;
    }

    _notify();
    unawaited(_processPending());
  }

  Future<void> clearCompleted() async {
    await _ready;
    _items.removeWhere((e) => e.status == UploadItemStatus.success);
    _notify();
  }

  Future<void> _processPending() async {
    if (_running) return;

    _running = true;
    _notify();

    try {
      // Index-based iteration also picks up new tasks enqueued while running.
      for (var index = 0; index < _items.length; index++) {
        final item = _items[index];

        if (item.status != UploadItemStatus.pending &&
            item.status != UploadItemStatus.saving) {
          continue;
        }

        var currentStage = 'بدء العملية';

        try {
          if (item.cloudinaryUrl == null) {
            item.status = UploadItemStatus.uploading;
            item.error = null;
            _notify();

            currentStage = 'قراءة الصورة';
            debugPrint(
              '[UPLOAD DEBUG] ${item.filename} | المرحلة: $currentStage',
            );

            Uint8List bytes = await item.file.readAsBytes().timeout(
              const Duration(minutes: 3),
            );

            debugPrint(
              '[UPLOAD DEBUG] ${item.filename} | '
              'تمت قراءة الصورة بنجاح | الحجم: ${bytes.length} bytes',
            );

            bytes = await _optimizeForUpload(bytes, item.filename);

            debugPrint(
              '[UPLOAD DEBUG] ${item.filename} | '
              'حجم الصورة بعد التحسين: ${bytes.length} bytes',
            );

            currentStage = 'رفع الصورة إلى Cloudinary';
            debugPrint(
              '[UPLOAD DEBUG] ${item.filename} | المرحلة: $currentStage',
            );

            // Keep the URL if upload succeeds, even if Firestore later fails.
            item.cloudinaryUrl = await _uploadToCloudinary(item, bytes);

            debugPrint(
              '[UPLOAD DEBUG] ${item.filename} | '
              'نجح رفع الصورة إلى Cloudinary',
            );
          }

          currentStage = 'حفظ البيانات في Firestore';
          item.status = UploadItemStatus.saving;
          _notify();

          debugPrint(
            '[UPLOAD DEBUG] ${item.filename} | المرحلة: $currentStage',
          );

          try {
            await _saveFirestore(item).timeout(const Duration(seconds: 30));
          } on TimeoutException {
            debugPrint(
              '[UPLOAD DEBUG] انتهت مهلة الحفظ، '
              'جارٍ التحقق من وجود السجل في Firestore...',
            );

            final doc = await FirebaseFirestore.instance
                .collection('gallery_images')
                .doc(item.documentId)
                .get()
                .timeout(const Duration(seconds: 15));

            final savedUrl = doc.data()?['url'];

            if (doc.exists && savedUrl == item.cloudinaryUrl) {
              debugPrint(
                '[UPLOAD DEBUG] السجل موجود بالفعل '
                'ورابط الصورة مطابق. سيتم اعتبار العملية ناجحة.',
              );
            } else {
              rethrow;
            }
          }
          debugPrint(
            '[UPLOAD DEBUG] ${item.filename} | '
            'تم حفظ البيانات في Firestore بنجاح',
          );
          //
          item.status = UploadItemStatus.success;
          item.error = null;
          unawaited(_deleteLocalCopy(item.file.path));
        } catch (error, stackTrace) {
          item.status = UploadItemStatus.failed;

          item.error = _friendlyError(error, stage: currentStage);

          debugPrint('========== UPLOAD DIAGNOSTICS ==========');
          debugPrint('File: ${item.filename}');
          debugPrint('Stage: $currentStage');
          debugPrint('Error type: ${error.runtimeType}');
          debugPrint('Original error: $error');
          debugPrint('Cloudinary URL saved: ${item.cloudinaryUrl != null}');
          debugPrint('User-facing error: ${item.error}');
          debugPrint('Stack trace: $stackTrace');
          debugPrint('=========================================');
        }

        _notify();
      }
    } finally {
      _running = false;
      _notify();
    }
  }

  Future<String> _uploadToCloudinary(
    UploadQueueItem item,
    Uint8List bytes,
  ) async {
    // رفع موقّع من السيرفر (مفيش preset مكشوف في التطبيق)
    final secureUrl = await CloudinaryService.uploadImage(
      bytes,
      filename: item.filename,
      folder: 'gallery',
    );

    final extension = _extension(item.filename);

    return (extension == 'heic' || extension == 'heif')
        ? secureUrl.replaceFirst('/upload/', '/upload/f_auto/')
        : secureUrl;
  }

  Future<void> _saveFirestore(UploadQueueItem item) async {
    final url = item.cloudinaryUrl;

    if (url == null || url.isEmpty) {
      throw StateError('رابط الصورة غير متاح للحفظ.');
    }

    final data = <String, dynamic>{
      'url': url,
      'category': item.category,
      'rating': item.rating,
      'created_at': FieldValue.serverTimestamp(),
      'sort_order': 0,
    };

    if (item.isAccessory) {
      data['accessory_type'] = item.accessoryType;
    } else {
      data['heavy_fabric'] = item.heavyFabric;
      data['light_fabric'] = item.lightFabric;
    }

    // Stable ID prevents duplicate records when retrying a timed-out write.
    await FirebaseFirestore.instance
        .collection('gallery_images')
        .doc(item.documentId)
        .set(data, SetOptions(merge: true));

    // نسخة احتياطية على تليجرام (best effort: لو مش متظبط أو فشل،
    // الرفع على المعرض بيكمّل عادي). النتيجة بتتسجل في المستند نفسه.
    unawaited(
      TelegramBackupService.backupGalleryImage(
        documentId: item.documentId,
        imageUrl: url,
        caption: item.category,
      ),
    );
  }

  /// بنحفظ نسخة من الصورة في فولدر التطبيق نفسه (الملف اللي بيرجعه الـ picker
  /// غالبًا مؤقت وبيتمسح)، فالطابور يكمّل حتى بعد قفل التطبيق وفتحه.
  Future<XFile> _keepLocalCopy(XFile source, String documentId) async {
    if (kIsWeb) return source;
    try {
      final base = await getApplicationSupportDirectory();
      final dir = Directory(
        '${base.path}${Platform.pathSeparator}upload_queue',
      );
      if (!await dir.exists()) await dir.create(recursive: true);

      final safeName = source.name.replaceAll(RegExp(r'[^\w.\-]'), '_');
      final destination =
          '${dir.path}${Platform.pathSeparator}${documentId}_$safeName';
      await File(source.path).copy(destination);
      return XFile(destination, name: source.name);
    } catch (e) {
      debugPrint('[UPLOAD QUEUE] Could not keep a local copy: $e');
      return source;
    }
  }

  Future<void> _deleteLocalCopy(String path) async {
    if (kIsWeb || !path.contains('upload_queue')) return;
    try {
      final file = File(path);
      if (await file.exists()) await file.delete();
    } catch (_) {
      // مش مشكلة لو النسخة ما اتمسحتش؛ مجرد ملف مؤقت.
    }
  }

  static String _extension(String filename) {
    final dot = filename.lastIndexOf('.');
    return dot < 0 ? '' : filename.substring(dot + 1).toLowerCase();
  }

  Future<Uint8List> _optimizeForUpload(Uint8List bytes, String filename) async {
    // Skip tiny files - already small enough.
    if (bytes.lengthInBytes < 350 * 1024) return bytes;

    final lower = filename.toLowerCase();
    final isPng = lower.endsWith('.png');
    final isWebp = lower.endsWith('.webp');
    final isGif = lower.endsWith('.gif');

    // GIF can be animated; compression may break it. Keep original.
    if (isGif) return bytes;

    try {
      final format = isPng
          ? CompressFormat.png
          : isWebp
          ? CompressFormat.webp
          : CompressFormat.jpeg;
      final quality = isPng ? 90 : 82;

      final compressed = await FlutterImageCompress.compressWithList(
        bytes,
        minWidth: 1920,
        minHeight: 1920,
        quality: quality,
        format: format,
        keepExif: false,
      );

      if (compressed.isEmpty) return bytes;

      final smaller = compressed.lengthInBytes < bytes.lengthInBytes;
      final muchSmaller =
          compressed.lengthInBytes < (bytes.lengthInBytes * 0.95);
      final veryLargeOriginal = bytes.lengthInBytes > 2 * 1024 * 1024;
      if (smaller && (muchSmaller || veryLargeOriginal)) {
        debugPrint(
          '[UPLOAD DEBUG] $filename | compressed '
          '${bytes.lengthInBytes} -> ${compressed.lengthInBytes} bytes',
        );
        return Uint8List.fromList(compressed);
      }
    } catch (e) {
      debugPrint('[UPLOAD DEBUG] $filename | compression skipped: $e');
    }

    return bytes;
  }

  static String _friendlyError(Object error, {required String stage}) {
    final raw = error.toString();

    String message;

    if (error is TimeoutException || raw.contains('TimeoutException')) {
      switch (stage) {
        case 'قراءة الصورة':
          message =
              'انتهت مهلة قراءة الصورة من الجهاز أو المتصفح. جرّب صورة أصغر.';
          break;

        case 'رفع الصورة إلى Cloudinary':
          message =
              'انتهت مهلة رفع الصورة إلى Cloudinary. قد يكون الاتصال بطيئًا أو الطلب لم يكتمل.';
          break;

        case 'حفظ البيانات في Firestore':
          message =
              'انتهت مهلة حفظ البيانات في Firestore. قد تكون الصورة رُفعت بالفعل؛ أعد المحاولة للحفظ.';
          break;

        default:
          message = 'انتهت المهلة أثناء تنفيذ العملية.';
      }

      return 'المرحلة: $stage\n$message\nالتفاصيل: $raw';
    }

    // Extract Cloudinary's actual error message when available.
    final start = raw.indexOf('{');

    if (start >= 0) {
      try {
        final decoded = jsonDecode(raw.substring(start));

        if (decoded is Map &&
            decoded['error'] is Map &&
            decoded['error']['message'] != null) {
          message = decoded['error']['message'].toString();

          return 'المرحلة: $stage\nCloudinary: $message';
        }
      } catch (_) {
        // Continue to the general diagnostic below.
      }
    }

    if (raw.contains('FirebaseException')) {
      return 'المرحلة: $stage\n'
          'فشل التعامل مع Firestore.\n'
          'التفاصيل الأصلية: $raw';
    }

    if (raw.contains('PathNotFoundException') ||
        raw.contains('FileSystemException') ||
        raw.contains('No such file or directory') ||
        raw.contains('NotFoundError')) {
      return 'المرحلة: $stage\n'
          'ملف الصورة الأصلي لم يعد متاحًا على الجهاز بعد إعادة فتح التطبيق. اختَر الصورة مرة أخرى ثم أعد رفعها.\n'
          'التفاصيل الأصلية: $raw';
    }

    if (raw.contains('SocketException') ||
        raw.contains('Failed host lookup') ||
        raw.contains('ClientException')) {
      return 'المرحلة: $stage\n'
          'تعذّر الاتصال بالخادم. افحص الإنترنت وإمكانية الوصول إلى الخدمة.\n'
          'التفاصيل الأصلية: $raw';
    }

    if (raw.contains('Cloudinary HTTP')) {
      return 'المرحلة: $stage\n'
          'Cloudinary رفض طلب الرفع أو أعاد استجابة خطأ.\n'
          'التفاصيل الأصلية: $raw';
    }

    message = raw
        .replaceFirst('Exception: ', '')
        .replaceFirst('Bad state: ', '');

    return 'المرحلة: $stage\nالخطأ: $message';
  }

  void _notify() {
    if (!_disposed) {
      unawaited(_saveQueueToPrefs());
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}

class UploadQueueItem {
  UploadQueueItem({
    required this.file,
    required this.filename,
    required this.documentId,
    required this.category,
    required this.rating,
    required this.isAccessory,
    this.accessoryType,
    this.heavyFabric,
    this.lightFabric,
  });

  final XFile file;
  final String filename;
  final String documentId;
  final String category;
  final double rating;
  final bool isAccessory;
  final String? accessoryType;
  final String? heavyFabric;
  final String? lightFabric;

  UploadItemStatus status = UploadItemStatus.pending;
  String? cloudinaryUrl;
  String? error;

  Map<String, dynamic> toJson() => {
    'path': file.path,
    'filename': filename,
    'documentId': documentId,
    'category': category,
    'rating': rating,
    'isAccessory': isAccessory,
    'accessoryType': accessoryType,
    'heavyFabric': heavyFabric,
    'lightFabric': lightFabric,
    'status': status.index,
    'cloudinaryUrl': cloudinaryUrl,
    'error': error,
  };

  factory UploadQueueItem.fromJson(Map<String, dynamic> json) {
    final item = UploadQueueItem(
      file: XFile(json['path'] ?? ''),
      filename: json['filename'] ?? 'unknown',
      documentId: json['documentId'] ?? '',
      category: json['category'] ?? '',
      rating: (json['rating'] as num?)?.toDouble() ?? 5.0,
      isAccessory: json['isAccessory'] ?? false,
      accessoryType: json['accessoryType'],
      heavyFabric: json['heavyFabric'],
      lightFabric: json['lightFabric'],
    );
    final rawStatus = json['status'];
    final statusIndex = rawStatus is int ? rawStatus : 0;
    item.status =
        statusIndex >= 0 && statusIndex < UploadItemStatus.values.length
        ? UploadItemStatus.values[statusIndex]
        : UploadItemStatus.pending;
    item.cloudinaryUrl = json['cloudinaryUrl'];
    item.error = json['error'];
    return item;
  }
}

enum UploadItemStatus { pending, uploading, saving, success, failed }
