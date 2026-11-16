import 'dart:io';
import 'dart:typed_data';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:gal/gal.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/utils/contact_links.dart';
import '../../../core/utils/image_url.dart';

/// بيانات صورة واحدة في العارض الكامل: القسم + الخامة.
class GalleryPhotoMeta {
  final String title;
  final String? heavyFabric;
  final String? lightFabric;

  const GalleryPhotoMeta({
    required this.title,
    this.heavyFabric,
    this.lightFabric,
  });

  String get heavy => heavyFabric?.trim() ?? '';
  String get light => lightFabric?.trim() ?? '';
}

/// عارض الصور الكامل: الصورة كاملة من غير قص، وتحت منها تفاصيل الخامة،
/// وأزرار مشاركة على واتساب/أي تطبيق وحفظ في معرض التليفون.
class AppImageViewerPage extends StatefulWidget {
  final List<String> imageUrls;
  final List<String>? titles;
  final List<GalleryPhotoMeta>? metas;
  final List<String>? heroTags;
  final int initialIndex;

  const AppImageViewerPage({
    super.key,
    required this.imageUrls,
    this.titles,
    this.metas,
    this.heroTags,
    this.initialIndex = 0,
  });

  static Future<void> open(
    BuildContext context, {
    required List<String> imageUrls,
    List<String>? titles,
    List<GalleryPhotoMeta>? metas,
    List<String>? heroTags,
    int initialIndex = 0,
  }) {
    if (imageUrls.isEmpty) return Future.value();

    return Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => AppImageViewerPage(
          imageUrls: imageUrls,
          titles: titles,
          metas: metas,
          heroTags: heroTags,
          initialIndex: initialIndex,
        ),
      ),
    );
  }

  @override
  State<AppImageViewerPage> createState() => _AppImageViewerPageState();
}

class _AppImageViewerPageState extends State<AppImageViewerPage> {
  late final PageController _pageController;
  late final TransformationController _transform;
  late int _index;
  bool _isDownloading = false;
  bool _isSharing = false;
  bool _zoomed = false;
  TapDownDetails? _doubleTapDetails;

  static const String _phone = '01027867463';

  @override
  void initState() {
    super.initState();
    _index = widget.initialIndex.clamp(0, widget.imageUrls.length - 1);
    _pageController = PageController(initialPage: _index);
    _transform = TransformationController();
  }

  @override
  void dispose() {
    _pageController.dispose();
    _transform.dispose();
    super.dispose();
  }

  GalleryPhotoMeta _metaFor(int index) {
    final metas = widget.metas;
    if (metas != null && index >= 0 && index < metas.length) {
      return metas[index];
    }
    final titles = widget.titles;
    final title = (titles != null && index >= 0 && index < titles.length)
        ? titles[index]
        : 'باريس للستائر';
    return GalleryPhotoMeta(title: title);
  }

  void _resetZoom() {
    _transform.value = Matrix4.identity();
    _zoomed = false;
  }

  void _onInteractionEnd() {
    final zoomed = _transform.value.getMaxScaleOnAxis() > 1.05;
    if (zoomed != _zoomed) {
      setState(() => _zoomed = zoomed);
    }
  }

  void _handleDoubleTap() {
    final details = _doubleTapDetails;
    if (_zoomed || _transform.value.getMaxScaleOnAxis() > 1.05) {
      setState(_resetZoom);
      return;
    }

    final position = details?.localPosition ?? Offset.zero;
    const scale = 3.0;
    final x = -position.dx * (scale - 1);
    final y = -position.dy * (scale - 1);

    setState(() {
      _transform.value = Matrix4.identity()
        ..translateByDouble(x, y, 0.0, 1.0)
        ..scaleByDouble(scale, scale, scale, 1.0);
      _zoomed = true;
    });
  }

  Future<Uint8List> _fetchBytes(String url) async {
    final response = await http.get(Uri.parse(url));
    if (response.statusCode != 200) {
      throw Exception('تعذر تحميل الصورة من الإنترنت');
    }
    return response.bodyBytes;
  }

  String _fileExtension(String url) {
    final path = Uri.tryParse(url)?.path.toLowerCase() ?? '';
    if (path.endsWith('.png')) return 'png';
    if (path.endsWith('.webp')) return 'webp';
    return 'jpg';
  }

  String _mimeFor(String url) {
    final ext = _fileExtension(url);
    if (ext == 'png') return 'image/png';
    if (ext == 'webp') return 'image/webp';
    return 'image/jpeg';
  }

  void _snack(String message, {Color? color}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: color,
        duration: const Duration(seconds: 3),
      ),
    );
  }

  Future<void> _downloadCurrent() async {
    if (_isDownloading) return;

    final url = widget.imageUrls[_index];
    setState(() => _isDownloading = true);

    try {
      _snack('جاري حفظ الصورة في المعرض...');
      final bytes = await _fetchBytes(url);

      final hasAccess = await Gal.hasAccess();
      if (!hasAccess) {
        final granted = await Gal.requestAccess();
        if (!granted) {
          throw Exception(
            'مفيش صلاحية حفظ الصور. فعّل صلاحية المعرض من الإعدادات.',
          );
        }
      }

      await Gal.putImageBytes(
        bytes,
        name: 'paris_${DateTime.now().millisecondsSinceEpoch}',
      );

      _snack('تم حفظ الصورة في المعرض', color: AppColors.success);
    } catch (error) {
      _snack('فشل حفظ الصورة: $error', color: AppColors.danger);
    } finally {
      if (mounted) {
        setState(() => _isDownloading = false);
      }
    }
  }

  String _shareText(GalleryPhotoMeta meta) {
    final lines = <String>[
      'ستائر باريس 🌿',
      if (meta.title.trim().isNotEmpty) 'القسم: ${meta.title}',
      if (meta.heavy.isNotEmpty) 'قماش ثقيل: ${meta.heavy}',
      if (meta.light.isNotEmpty) 'قماش خفيف: ${meta.light}',
      'للتواصل والتفصيل: $_phone',
    ];
    return lines.join('\n');
  }

  /// طلب شغل زي الصورة دي على واتساب — الرسالة جاهزة بكل تفاصيل الخامة.
  Future<void> _requestSimilar() async {
    final meta = _metaFor(_index);
    final lines = <String>[
      'السلام عليكم، عجبتني الصورة دي من معرض باريس للستائر 🌿',
      if (meta.title.trim().isNotEmpty) 'القسم: ${meta.title}',
      if (meta.heavy.isNotEmpty) 'قماش ثقيل: ${meta.heavy}',
      if (meta.light.isNotEmpty) 'قماش خفيف: ${meta.light}',
      'رابط الصورة: ${widget.imageUrls[_index]}',
      'عايز أعرف التفاصيل والسعر 🙏',
    ];
    await ParisContact.openWhatsApp(context, message: lines.join('\n'));
  }

  Future<void> _shareCurrent() async {
    if (_isSharing) return;

    final url = widget.imageUrls[_index];
    final meta = _metaFor(_index);
    setState(() => _isSharing = true);

    File? tempFile;
    try {
      _snack('بنجهّز الصورة للمشاركة...');
      final bytes = await _fetchBytes(url);

      final dir = await getTemporaryDirectory();
      tempFile = File(
        '${dir.path}/paris_share_${DateTime.now().millisecondsSinceEpoch}.${_fileExtension(url)}',
      );
      await tempFile.writeAsBytes(bytes, flush: true);

      if (!mounted) return;
      final box = context.findRenderObject() as RenderBox?;
      final origin = box == null
          ? null
          : box.localToGlobal(Offset.zero) & box.size;

      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(tempFile.path, mimeType: _mimeFor(url))],
          text: _shareText(meta),
          subject: 'باريس للستائر',
          sharePositionOrigin: origin,
        ),
      );
    } catch (error) {
      _snack('فشلت المشاركة: $error', color: AppColors.danger);
    } finally {
      final file = tempFile;
      if (file != null) {
        // الملف المؤقت بيتنضف بعد ما نظام المشاركة يخلص (بنستنى شوية).
        Future<void>.delayed(const Duration(minutes: 2), () async {
          try {
            if (await file.exists()) await file.delete();
          } catch (_) {}
        });
      }
      if (mounted) {
        setState(() => _isSharing = false);
      }
    }
  }

  /// المساحة اللي بنحجزها تحت الصورة للوحة التفاصيل (عشان مايحصلش تراكب).
  double _panelReserve(BuildContext context) {
    final safe = MediaQuery.viewPaddingOf(context).bottom;
    return 220 + safe;
  }

  @override
  Widget build(BuildContext context) {
    final meta = _metaFor(_index);
    final total = widget.imageUrls.length;

    return Scaffold(
      backgroundColor: const Color(0xFF070605),
      body: Stack(
        fit: StackFit.expand,
        children: [
          // خلفية محيطية من نفس الصورة — الشاشة تبقى مليانة والصورة كاملة.
          IgnorePointer(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 350),
              child: CachedNetworkImage(
                key: ValueKey('ambient-$_index'),
                imageUrl: ImageUrl.thumbnail(
                  widget.imageUrls[_index],
                  width: 120,
                ),
                memCacheWidth: 120,
                fit: BoxFit.cover,
                color: Colors.black.withValues(alpha: 0.72),
                colorBlendMode: BlendMode.darken,
                placeholder: (context, url) =>
                    const ColoredBox(color: Color(0xFF070605)),
                errorWidget: (context, url, error) =>
                    const ColoredBox(color: Color(0xFF070605)),
              ),
            ),
          ),

          // الصور — كاملة من غير قص + زووم.
          // بنسيب مساحة تحت مخصوص للوحة التفاصيل عشان ماتغطّيش الصورة.
          PositionedDirectional(
            start: 0,
            end: 0,
            top: 0,
            bottom: _panelReserve(context),
            child: PageView.builder(
              controller: _pageController,
              physics: _zoomed
                  ? const NeverScrollableScrollPhysics()
                  : const BouncingScrollPhysics(),
              itemCount: total,
              onPageChanged: (index) {
                setState(() {
                  _index = index;
                  _resetZoom();
                });
              },
              itemBuilder: (context, index) {
                final url = widget.imageUrls[index];
                final Widget image = CachedNetworkImage(
                  imageUrl: url,
                  memCacheWidth: 1800,
                  fit: BoxFit.contain,
                  placeholder: (context, url) => const Center(
                    child: CircularProgressIndicator(
                      color: AppColors.primaryGold,
                    ),
                  ),
                  errorWidget: (context, url, error) => const Center(
                    child: Icon(
                      Icons.broken_image_outlined,
                      color: Colors.white54,
                      size: 48,
                    ),
                  ),
                );

                final tags = widget.heroTags;
                final tag = (tags != null && index < tags.length)
                    ? tags[index]
                    : null;
                final heroImage = tag == null
                    ? image
                    : Hero(tag: tag, child: image);

                if (index != _index) return heroImage;

                return GestureDetector(
                  onDoubleTapDown: (details) => _doubleTapDetails = details,
                  onDoubleTap: _handleDoubleTap,
                  child: InteractiveViewer(
                    transformationController: _transform,
                    minScale: 1,
                    maxScale: 8,
                    panEnabled: true,
                    scaleEnabled: true,
                    boundaryMargin: const EdgeInsets.all(48),
                    onInteractionEnd: (_) => _onInteractionEnd(),
                    child: image,
                  ),
                );
              },
            ),
          ),

          // تدرّج فوق عشان أزرار الأعلى تبان على أي صورة.
          PositionedDirectional(
            start: 0,
            end: 0,
            top: 0,
            child: IgnorePointer(
              child: Container(
                height: 132,
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Color(0xB3000000), Color(0x00000000)],
                  ),
                ),
              ),
            ),
          ),

          // شريط الأعلى: قفل + عدّاد
          PositionedDirectional(
            start: 12,
            end: 12,
            top: 0,
            child: SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Row(
                  children: [
                    _RoundButton(
                      icon: Icons.close_rounded,
                      tooltip: 'رجوع',
                      onTap: () => Navigator.of(context).maybePop(),
                    ),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.5),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: AppColors.primaryGold.withValues(alpha: 0.4),
                        ),
                      ),
                      child: Text(
                        '${_index + 1} / $total',
                        textDirection: TextDirection.ltr,
                        style: const TextStyle(
                          fontFamily: 'Cairo',
                          fontSize: 11.5,
                          fontWeight: FontWeight.w800,
                          color: AppColors.lightGold,
                        ),
                      ),
                    ),
                    const Spacer(),
                    const SizedBox(width: 40),
                  ],
                ),
              ),
            ),
          ),

          // لوحة التفاصيل والأزرار تحت
          PositionedDirectional(
            start: 0,
            end: 0,
            bottom: 0,
            child: Container(
              padding: const EdgeInsets.fromLTRB(16, 40, 16, 14),
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0x00070604), Color(0xF2070604)],
                  stops: [0, 0.45],
                ),
              ),
              child: SafeArea(
                top: false,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 4,
                          height: 16,
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [AppColors.lightGold, AppColors.goldDeep],
                            ),
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            meta.title.trim().isEmpty
                                ? 'باريس للستائر'
                                : meta.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontFamily: 'Cairo',
                              fontSize: 15,
                              fontWeight: FontWeight.w900,
                              color: Colors.white,
                            ),
                          ),
                        ),
                        if (total > 1 && total <= 12)
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: List.generate(
                              total,
                              (i) => AnimatedContainer(
                                duration: const Duration(milliseconds: 220),
                                margin: const EdgeInsets.symmetric(
                                  horizontal: 2,
                                ),
                                width: i == _index ? 14 : 5,
                                height: 5,
                                decoration: BoxDecoration(
                                  color: i == _index
                                      ? AppColors.lightGold
                                      : Colors.white24,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    if (meta.heavy.isNotEmpty || meta.light.isNotEmpty)
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          if (meta.heavy.isNotEmpty)
                            _FabricBadge(
                              caption: 'قماش ثقيل',
                              value: meta.heavy,
                              icon: Icons.layers_rounded,
                              color: AppColors.lightGold,
                            ),
                          if (meta.light.isNotEmpty)
                            _FabricBadge(
                              caption: 'قماش خفيف',
                              value: meta.light,
                              icon: Icons.blur_on_rounded,
                              color: AppPalette.violet,
                            ),
                        ],
                      )
                    else
                      Row(
                        children: [
                          const Icon(
                            Icons.auto_awesome,
                            size: 14,
                            color: AppColors.primaryGold,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            'شغل باريس للستائر — تصميم وتنفيذ',
                            style: TextStyle(
                              fontFamily: 'Cairo',
                              fontSize: 11,
                              color: Colors.white.withValues(alpha: 0.72),
                            ),
                          ),
                        ],
                      ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: SizedBox(
                            height: 46,
                            child: FilledButton.icon(
                              onPressed: _requestSimilar,
                              style: FilledButton.styleFrom(
                                backgroundColor: const Color(0xFF25D366),
                                foregroundColor: const Color(0xFF06281A),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(13),
                                ),
                              ),
                              icon: const Icon(
                                Icons.chat_bubble_rounded,
                                size: 17,
                              ),
                              label: const Text(
                                'اطلب زي كده',
                                style: TextStyle(
                                  fontFamily: 'Cairo',
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        _PanelAction(
                          icon: Icons.share_rounded,
                          tooltip: 'مشاركة',
                          busy: _isSharing,
                          onTap: _shareCurrent,
                        ),
                        const SizedBox(width: 8),
                        _PanelAction(
                          icon: Icons.download_rounded,
                          tooltip: 'حفظ',
                          busy: _isDownloading,
                          onTap: _downloadCurrent,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// زر دائري صغير فوق الصورة.
class _RoundButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  const _RoundButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.black.withValues(alpha: 0.45),
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: Tooltip(
          message: tooltip,
          child: SizedBox(
            width: 40,
            height: 40,
            child: Icon(icon, size: 20, color: Colors.white),
          ),
        ),
      ),
    );
  }
}

/// زر مربّع صغير في لوحة التفاصيل (مشاركة / حفظ).
class _PanelAction extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final bool busy;
  final VoidCallback onTap;

  const _PanelAction({
    required this.icon,
    required this.tooltip,
    required this.busy,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: Colors.white.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(13),
        child: InkWell(
          borderRadius: BorderRadius.circular(13),
          onTap: busy ? null : onTap,
          child: Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(13),
              border: Border.all(
                color: AppColors.primaryGold.withValues(alpha: 0.35),
              ),
            ),
            child: busy
                ? const Center(
                    child: SizedBox(
                      width: 17,
                      height: 17,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white70,
                      ),
                    ),
                  )
                : Icon(icon, size: 19, color: Colors.white),
          ),
        ),
      ),
    );
  }
}

/// شارة خامة: "قماش ثقيل: قطيفة بوليفار" بحدود ولون مميز.
class _FabricBadge extends StatelessWidget {
  final String caption;
  final String value;
  final IconData icon;
  final Color color;

  const _FabricBadge({
    required this.caption,
    required this.value,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.4),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.45)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: color),
          const SizedBox(width: 5),
          Text(
            '$caption: ',
            style: TextStyle(
              fontFamily: 'Cairo',
              fontSize: 10,
              color: Colors.white.withValues(alpha: 0.6),
            ),
          ),
          Flexible(
            child: Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: 'Cairo',
                fontSize: 11,
                fontWeight: FontWeight.w800,
                color: color,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
