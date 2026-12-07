import 'package:flutter/material.dart';
import '../theme/admin_lux.dart';

import '../../../core/utils/responsive.dart';
import '../services/upload_queue_service.dart';
import '../widgets/gallery_ui.dart';

/// متابعة طابور الرفع: التقدم، الحالات، وإعادة محاولة الفاشل.
class UploadQueuePage extends StatefulWidget {
  const UploadQueuePage({super.key});

  @override
  State<UploadQueuePage> createState() => _UploadQueuePageState();
}

class _UploadQueuePageState extends State<UploadQueuePage> {
  final UploadQueueService _queue = UploadQueueService.instance;

  @override
  void initState() {
    super.initState();
    _queue.addListener(_refresh);
  }

  @override
  void dispose() {
    _queue.removeListener(_refresh);
    super.dispose();
  }

  void _refresh() {
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    Theme.of(context); // يعيد البناء عند تغيير الثيم

    final items = _queue.items;
    final done = _queue.succeeded + _queue.failed;
    final progress = items.isEmpty ? 0.0 : done / items.length;

    return Scaffold(
      backgroundColor: AdminLux.bg,
      appBar: AppBar(
        backgroundColor: AdminLux.bg,
        foregroundColor: AdminLux.text,
        elevation: 0,
        title: Text(
          'متابعة الرفع',
          style: TextStyle(
            fontFamily: 'Cairo',
            fontWeight: FontWeight.w900,
            fontSize: 17,
            color: AdminLux.text,
          ),
        ),
      ),
      body: Responsive.center(
        ListView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 26),
          children: [
            GalleryHero(
              title: _queue.isRunning
                  ? 'الرفع شغال دلوقتي'
                  : (_queue.failed > 0
                        ? 'في صور محتاجة إعادة محاولة'
                        : 'متابعة رفع الصور'),
              subtitle:
                  'الرفع بيكمل وانت بتتنقل جوه التطبيق. لو قفلت التطبيق قبل ما '
                  'يخلص، راجع الصور اللي فشلت وأعد المحاولة.',
              icon: Icons.cloud_upload_rounded,
              stats: [
                GalleryStat(
                  label: 'الإجمالي',
                  value: '${_queue.total}',
                  color: AdminLux.text,
                ),
                GalleryStat(
                  label: 'ناجح',
                  value: '${_queue.succeeded}',
                  color: AdminLux.green,
                ),
                GalleryStat(
                  label: 'فاشل',
                  value: '${_queue.failed}',
                  color: AdminLux.red,
                ),
                GalleryStat(
                  label: 'متبقي',
                  value: '${_queue.pending}',
                  color: AdminLux.orange,
                ),
              ],
            ),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: GalleryUi.cardDecoration(radius: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Text(
                        _queue.isRunning ? 'جاري الرفع' : 'التقدم',
                        style: TextStyle(
                          fontFamily: 'Cairo',
                          fontSize: 12.5,
                          fontWeight: FontWeight.w900,
                          color: AdminLux.text,
                        ),
                      ),
                      const Spacer(),
                      Text(
                        '$done / ${items.length}',
                        textDirection: TextDirection.ltr,
                        style: TextStyle(
                          fontFamily: 'Cairo',
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          color: AdminLux.gold,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 9),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: LinearProgressIndicator(
                      value: progress,
                      minHeight: 8,
                      backgroundColor: AdminLux.panel2,
                      color: AdminLux.gold,
                    ),
                  ),
                  if (_queue.failed > 0 || _queue.succeeded > 0) ...[
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        if (_queue.failed > 0)
                          SizedBox(
                            height: 42,
                            child: OutlinedButton.icon(
                              onPressed: _queue.isRunning
                                  ? null
                                  : _queue.retryFailed,
                              style: OutlinedButton.styleFrom(
                                foregroundColor: AdminLux.gold,
                                side: BorderSide(
                                  color: AdminLux.gold.withValues(alpha: 0.6),
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              icon: const Icon(Icons.refresh_rounded, size: 18),
                              label: Text(
                                'إعادة محاولة الفاشل (${_queue.failed})',
                                style: const TextStyle(
                                  fontFamily: 'Cairo',
                                  fontWeight: FontWeight.w800,
                                  fontSize: 11.5,
                                ),
                              ),
                            ),
                          ),
                        if (_queue.succeeded > 0)
                          SizedBox(
                            height: 42,
                            child: OutlinedButton.icon(
                              onPressed: _queue.isRunning
                                  ? null
                                  : _queue.clearCompleted,
                              style: OutlinedButton.styleFrom(
                                foregroundColor: AdminLux.green,
                                side: BorderSide(
                                  color: AdminLux.green.withValues(alpha: 0.5),
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              icon: const Icon(
                                Icons.cleaning_services_rounded,
                                size: 18,
                              ),
                              label: Text(
                                'مسح المكتمل (${_queue.succeeded})',
                                style: const TextStyle(
                                  fontFamily: 'Cairo',
                                  fontWeight: FontWeight.w800,
                                  fontSize: 11.5,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 16),
            if (items.isEmpty)
              const Padding(
                padding: EdgeInsets.only(top: 10),
                child: GalleryEmptyState(
                  icon: Icons.cloud_done_outlined,
                  title: 'مفيش عمليات رفع دلوقتي',
                  message:
                      'أي صور ترفعها من صفحة المعرض هتظهر هنا بحالة كل صورة '
                      'خطوة بخطوة.',
                ),
              )
            else ...[
              Text(
                'الصور (${items.length})',
                style: TextStyle(
                  fontFamily: 'Cairo',
                  fontSize: 12.5,
                  fontWeight: FontWeight.w900,
                  color: AdminLux.text,
                ),
              ),
              const SizedBox(height: 8),
              ...items.reversed.map(_itemCard),
            ],
          ],
        ),
      ),
    );
  }

  Widget _itemCard(UploadQueueItem item) {
    final (label, color, icon) = switch (item.status) {
      UploadItemStatus.pending => (
        'في الانتظار',
        AdminLux.muted,
        Icons.schedule_rounded,
      ),
      UploadItemStatus.uploading => (
        'جاري تجهيز ورفع الصورة',
        AdminLux.orange,
        Icons.cloud_upload_outlined,
      ),
      UploadItemStatus.saving => (
        'جاري حفظ البيانات',
        AdminLux.sky,
        Icons.save_outlined,
      ),
      UploadItemStatus.success => (
        'اكتمل بنجاح',
        AdminLux.green,
        Icons.check_circle_outline_rounded,
      ),
      UploadItemStatus.failed => (
        'فشل الرفع',
        AdminLux.red,
        Icons.error_outline_rounded,
      ),
    };

    return Container(
      margin: const EdgeInsets.only(bottom: 9),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AdminLux.panel,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: item.status == UploadItemStatus.failed
              ? AdminLux.red.withValues(alpha: 0.45)
              : AdminLux.line,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.13),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: color, size: 19),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.filename,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: AdminLux.text,
                    fontFamily: 'Cairo',
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 7,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(7),
                  ),
                  child: Text(
                    label,
                    style: TextStyle(
                      color: color,
                      fontFamily: 'Cairo',
                      fontSize: 9.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                if (item.error != null) ...[
                  const SizedBox(height: 5),
                  Text(
                    'السبب: ${item.error}',
                    style: TextStyle(
                      color: AdminLux.red,
                      fontFamily: 'Cairo',
                      fontSize: 10.5,
                      height: 1.5,
                    ),
                  ),
                ],
                if (item.status == UploadItemStatus.saving &&
                    item.cloudinaryUrl != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 3),
                    child: Text(
                      'الصورة اترفعت؛ جاري حفظ سجل المعرض فقط.',
                      style: TextStyle(
                        color: AdminLux.sky,
                        fontFamily: 'Cairo',
                        fontSize: 10,
                      ),
                    ),
                  ),
                if (item.status == UploadItemStatus.uploading ||
                    item.status == UploadItemStatus.saving) ...[
                  const SizedBox(height: 8),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: LinearProgressIndicator(
                      minHeight: 3,
                      backgroundColor: color.withValues(alpha: 0.12),
                      color: color,
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (item.status == UploadItemStatus.success)
            Icon(
              Icons.verified_rounded,
              size: 17,
              color: AdminLux.green.withValues(alpha: 0.9),
            ),
        ],
      ),
    );
  }
}
