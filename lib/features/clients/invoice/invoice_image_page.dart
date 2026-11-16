import 'dart:async';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:gal/gal.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/services/telegram_backup_service.dart';
import 'invoice_share_card.dart';

const Color _kBg = Color(0xFF0A0F18);
const Color _kPanel = Color(0xFF151D2B);
const Color _kGold = Color(0xFFC9A24A);
const Color _kGoldSoft = Color(0xFFE8C977);
const Color _kGreen = Color(0xFF22C55E);
const Color _kRed = Color(0xFFEF4444);

/// معاينة الفاتورة كصورة باللوجو، مع مشاركة (واتساب وغيره) أو حفظ في المعرض.
class InvoiceImagePage extends StatefulWidget {
  const InvoiceImagePage({super.key, required this.data});

  final InvoiceShareData data;

  @override
  State<InvoiceImagePage> createState() => _InvoiceImagePageState();
}

class _InvoiceImagePageState extends State<InvoiceImagePage> {
  final GlobalKey _boundaryKey = GlobalKey();
  bool _busy = false;

  /// بيصوّر الكارت PNG بجودة عالية (عرض 1500 بكسل تقريبًا)
  Future<Uint8List> _capture() async {
    // نستنى الفريم يخلص رسم عشان نضمن إن الكارت اتعمله paint
    await WidgetsBinding.instance.endOfFrame;
    final boundary =
        _boundaryKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
    if (boundary == null) throw Exception('الفاتورة لسه بتتحمل، جرّب تاني');
    final ui.Image image = await boundary.toImage(pixelRatio: 2.5);
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    if (bytes == null) throw Exception('تعذّر تحويل الفاتورة لصورة');
    return bytes.buffer.asUint8List();
  }

  String get _fileBase {
    final n = widget.data.number;
    return n == null || n.isEmpty ? 'paris_invoice' : 'paris_$n';
  }

  String get _telegramCaption {
    final number = widget.data.number;
    final suffix = number == null || number.isEmpty ? '' : ' — فاتورة $number';
    return 'فاتورة ${widget.data.clientName}$suffix';
  }

  /// بيبعت نسخة في الخلفية من غير ما يعطّل المشاركة أو الحفظ.
  void _backupToTelegram(Uint8List bytes) {
    unawaited(
      TelegramBackupService.backupGeneratedImage(
        bytes: bytes,
        filename: '$_fileBase.png',
        caption: _telegramCaption,
      ),
    );
  }

  void _toast(String msg, {Color color = _kPanel}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg, textAlign: TextAlign.center),
        backgroundColor: color,
      ),
    );
  }

  Future<void> _share() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final bytes = await _capture();
      _backupToTelegram(bytes);
      final dir = await getTemporaryDirectory();
      final file = File('${dir.path}/$_fileBase.png');
      await file.writeAsBytes(bytes, flush: true);
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(file.path, mimeType: 'image/png')],
          text: 'فاتورة ${widget.data.clientName} — باريس للستائر',
        ),
      );
    } catch (e) {
      _toast('تعذّرت المشاركة: $e', color: _kRed);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _saveToGallery() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final bytes = await _capture();
      _backupToTelegram(bytes);
      if (!await Gal.hasAccess()) {
        final granted = await Gal.requestAccess();
        if (!granted) {
          throw Exception('مفيش صلاحية حفظ الصور. فعّلها من إعدادات التليفون.');
        }
      }
      await Gal.putImageBytes(
        bytes,
        name: '${_fileBase}_${DateTime.now().millisecondsSinceEpoch}',
      );
      _toast('تم حفظ الفاتورة في المعرض ✨', color: _kGreen);
    } catch (e) {
      _toast('تعذّر الحفظ: $e', color: _kRed);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _sendToTelegram() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final bytes = await _capture();
      await TelegramBackupService.sendPhotoBytes(
        bytes: bytes,
        filename: '$_fileBase.png',
        caption: _telegramCaption,
      );
      _toast('اتبعتت نسخة على تليجرام ✨', color: _kGreen);
    } catch (e) {
      _toast('مقدرتش أبعت على تليجرام: $e', color: _kRed);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: _kBg,
        appBar: AppBar(
          backgroundColor: _kBg,
          elevation: 0,
          centerTitle: true,
          iconTheme: const IconThemeData(color: Colors.white),
          title: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'صورة الفاتورة',
                style: TextStyle(
                  fontWeight: FontWeight.w900,
                  fontSize: 17,
                  color: Colors.white,
                ),
              ),
              if (widget.data.number != null)
                Text(
                  widget.data.number!,
                  style: TextStyle(
                    fontSize: 10.5,
                    color: _kGoldSoft.withValues(alpha: 0.9),
                    fontWeight: FontWeight.w600,
                  ),
                ),
            ],
          ),
          actions: [
            IconButton(
              tooltip: 'نسخة على تليجرام',
              onPressed: _busy ? null : _sendToTelegram,
              icon: const Icon(Icons.send_rounded, color: _kGoldSoft),
            ),
          ],
        ),
        body: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xFF0A0F18), Color(0xFF121A27), Color(0xFF0A0F18)],
            ),
          ),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 2, 16, 8),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: _kPanel.withValues(alpha: 0.85),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: _kGold.withValues(alpha: 0.28)),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.auto_awesome_rounded,
                          size: 15, color: _kGoldSoft),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'معاينة جودة عالية — شاركها صورة أو احفظها في المعرض',
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.82),
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(14, 4, 14, 14),
                  child: Center(
                    child: FittedBox(
                      fit: BoxFit.fitWidth,
                      child: Container(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(10),
                          boxShadow: [
                            BoxShadow(
                              color: _kGold.withValues(alpha: 0.18),
                              blurRadius: 28,
                              offset: const Offset(0, 10),
                            ),
                            const BoxShadow(
                              color: Color(0x66000000),
                              blurRadius: 20,
                              offset: Offset(0, 8),
                            ),
                          ],
                        ),
                        child: SizedBox(
                          width: kInvoiceCardWidth,
                          child: RepaintBoundary(
                            key: _boundaryKey,
                            child: InvoiceShareCard(data: widget.data),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              SafeArea(
                top: false,
                child: Container(
                  padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
                  decoration: BoxDecoration(
                    color: _kPanel,
                    border: Border(
                      top: BorderSide(color: _kGold.withValues(alpha: 0.25)),
                    ),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x55000000),
                        blurRadius: 14,
                        offset: Offset(0, -4),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: _busy ? null : _share,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: _kGold,
                            foregroundColor: const Color(0xFF0A0F18),
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          icon: _busy
                              ? const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Color(0xFF0A0F18),
                                  ),
                                )
                              : const Icon(Icons.share_rounded, size: 19),
                          label: const Text(
                            'مشاركة الفاتورة',
                            style: TextStyle(fontWeight: FontWeight.w900, fontSize: 14),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      OutlinedButton.icon(
                        onPressed: _busy ? null : _saveToGallery,
                        style: OutlinedButton.styleFrom(
                          foregroundColor: _kGoldSoft,
                          side: BorderSide(color: _kGold.withValues(alpha: 0.7)),
                          padding: const EdgeInsets.symmetric(
                            vertical: 14,
                            horizontal: 16,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        icon: const Icon(Icons.download_rounded, size: 19),
                        label: const Text(
                          'حفظ',
                          style: TextStyle(fontWeight: FontWeight.w800),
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
    );
  }
}
