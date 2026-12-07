import 'dart:io';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:gal/gal.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/utils/contact_links.dart';
import '../../../core/utils/digits.dart';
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

/// عارض الصور الكامل: صورة كاملة، تقليب سلس، زووم، وسحب لأسفل للإغلاق.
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
      PageRouteBuilder<void>(
        opaque: false,
        barrierColor: Colors.black,
        transitionDuration: const Duration(milliseconds: 280),
        reverseTransitionDuration: const Duration(milliseconds: 220),
        pageBuilder: (_, animation, secondaryAnimation) => FadeTransition(
          opacity: animation,
          child: AppImageViewerPage(
            imageUrls: imageUrls,
            titles: titles,
            metas: metas,
            heroTags: heroTags,
            initialIndex: initialIndex,
          ),
        ),
      ),
    );
  }

  @override
  State<AppImageViewerPage> createState() => _AppImageViewerPageState();
}

class _AppImageViewerPageState extends State<AppImageViewerPage>
    with SingleTickerProviderStateMixin {
  late final PageController _pageController;
  late final TransformationController _transform;
  late final AnimationController _zoomAnim;
  Animation<Matrix4>? _zoomMatrixAnim;
  late int _index;
  bool _isDownloading = false;
  bool _isSharing = false;
  bool _zoomed = false;
  bool _chromeVisible = true;
  double _dragDy = 0;
  bool _draggingToDismiss = false;
  Offset? _pointerStart;
  bool _dismissAxisLocked = false;
  TapDownDetails? _doubleTapDetails;

  static const String _phone = '01027867463';

  @override
  void initState() {
    super.initState();
    _index = widget.initialIndex.clamp(0, widget.imageUrls.length - 1);
    _pageController = PageController(initialPage: _index);
    _transform = TransformationController();
    _zoomAnim =
        AnimationController(
          vsync: this,
          duration: const Duration(milliseconds: 220),
        )..addListener(() {
          final a = _zoomMatrixAnim;
          if (a != null) _transform.value = a.value;
        });
  }

  @override
  void dispose() {
    _zoomAnim.dispose();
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

  void _animateZoomTo(Matrix4 target, {bool zoomed = false}) {
    _zoomMatrixAnim = Matrix4Tween(
      begin: _transform.value,
      end: target,
    ).animate(CurvedAnimation(parent: _zoomAnim, curve: Curves.easeOutCubic));
    _zoomAnim.forward(from: 0);
    setState(() => _zoomed = zoomed);
  }

  void _resetZoom({bool animate = true}) {
    if (animate) {
      _animateZoomTo(Matrix4.identity(), zoomed: false);
    } else {
      _zoomAnim.stop();
      _transform.value = Matrix4.identity();
      _zoomed = false;
    }
  }

  void _onInteractionEnd() {
    final zoomed = _transform.value.getMaxScaleOnAxis() > 1.03;
    if (zoomed != _zoomed) setState(() => _zoomed = zoomed);
  }

  void _toggleChrome() {
    if (_zoomed) return;
    setState(() => _chromeVisible = !_chromeVisible);
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  }

  void _handleDoubleTap() {
    final details = _doubleTapDetails;
    if (_zoomed || _transform.value.getMaxScaleOnAxis() > 1.03) {
      _resetZoom();
      return;
    }
    final position = details?.localPosition ?? Offset.zero;
    const scale = 2.8;
    final x = -position.dx * (scale - 1);
    final y = -position.dy * (scale - 1);
    final target = Matrix4.identity()
      ..translateByDouble(x, y, 0.0, 1.0)
      ..scaleByDouble(scale, scale, scale, 1.0);
    _animateZoomTo(target, zoomed: true);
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
      if (mounted) setState(() => _isDownloading = false);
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
        Future<void>.delayed(const Duration(minutes: 2), () async {
          try {
            if (await file.exists()) await file.delete();
          } catch (_) {}
        });
      }
      if (mounted) setState(() => _isSharing = false);
    }
  }

  void _onPointerDown(PointerDownEvent e) {
    if (_zoomed) return;
    _pointerStart = e.position;
    _dismissAxisLocked = false;
  }

  void _onPointerMove(PointerMoveEvent e) {
    final start = _pointerStart;
    if (start == null || _zoomed) return;
    final delta = e.position - start;
    if (!_draggingToDismiss && !_dismissAxisLocked) {
      if (delta.distance < 8) return;
      // Lock axis once: vertical = dismiss, horizontal = let PageView handle.
      if (delta.dy.abs() > delta.dx.abs() * 1.2) {
        _dismissAxisLocked = true;
      } else {
        _pointerStart = null;
        return;
      }
    }
    if (_dismissAxisLocked) {
      setState(() {
        _draggingToDismiss = true;
        _dragDy = delta.dy;
      });
    }
  }

  void _onPointerUp(PointerUpEvent? e) {
    if (!_draggingToDismiss) {
      _pointerStart = null;
      _dismissAxisLocked = false;
      return;
    }
    final shouldClose = _dragDy.abs() > 120;
    if (shouldClose) {
      Navigator.of(context).maybePop();
      return;
    }
    setState(() {
      _draggingToDismiss = false;
      _dragDy = 0;
      _pointerStart = null;
      _dismissAxisLocked = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final meta = _metaFor(_index);
    final total = widget.imageUrls.length;
    final dismissProgress = (_dragDy.abs() / 320).clamp(0.0, 1.0);
    final bgOpacity = (1 - dismissProgress * 0.85).clamp(0.15, 1.0);
    final scale = (1 - dismissProgress * 0.08).clamp(0.92, 1.0);

    return Scaffold(
      backgroundColor: Colors.black.withValues(alpha: bgOpacity),
      body: Listener(
        onPointerDown: _onPointerDown,
        onPointerMove: _onPointerMove,
        onPointerUp: _onPointerUp,
        onPointerCancel: (_) => _onPointerUp(null),
        child: Stack(
          fit: StackFit.expand,
          children: [
            Transform.translate(
              offset: Offset(0, _dragDy),
              child: Transform.scale(
                scale: scale,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    // خلفية محيطية
                    Positioned.fill(
                      child: IgnorePointer(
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
                            placeholder: (_, _) =>
                                const ColoredBox(color: Color(0xFF070605)),
                            errorWidget: (_, _, _) =>
                                const ColoredBox(color: Color(0xFF070605)),
                          ),
                        ),
                      ),
                    ),

                    // الصور
                    PageView.builder(
                      controller: _pageController,
                      physics: _zoomed || _draggingToDismiss
                          ? const NeverScrollableScrollPhysics()
                          : const BouncingScrollPhysics(
                              parent: PageScrollPhysics(),
                            ),
                      itemCount: total,
                      onPageChanged: (index) {
                        setState(() {
                          _index = index;
                          _chromeVisible = true;
                          _dragDy = 0;
                          _draggingToDismiss = false;
                          _pointerStart = null;
                          _dismissAxisLocked = false;
                        });
                        _resetZoom(animate: false);
                      },
                      itemBuilder: (context, index) {
                        final url = widget.imageUrls[index];
                        final image = CachedNetworkImage(
                          imageUrl: url,
                          memCacheWidth: 1800,
                          fit: BoxFit.contain,
                          fadeInDuration: const Duration(milliseconds: 180),
                          fadeOutDuration: const Duration(milliseconds: 120),
                          placeholder: (_, _) => const Center(
                            child: CircularProgressIndicator(
                              color: AppColors.primaryGold,
                            ),
                          ),
                          errorWidget: (_, _, _) => const Center(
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
                        final interactive = InteractiveViewer(
                          transformationController: index == _index
                              ? _transform
                              : null,
                          minScale: 1,
                          maxScale: 5,
                          panEnabled: index == _index,
                          scaleEnabled: index == _index,
                          boundaryMargin: const EdgeInsets.all(24),
                          onInteractionEnd: (_) => _onInteractionEnd(),
                          child: heroImage,
                        );

                        return GestureDetector(
                          onTap: _toggleChrome,
                          onDoubleTapDown: (details) =>
                              _doubleTapDetails = details,
                          onDoubleTap: _handleDoubleTap,
                          child: Container(
                            color: Colors.transparent,
                            padding: EdgeInsets.only(
                              top: MediaQuery.paddingOf(context).top + 56,
                              bottom: _chromeVisible ? 210 : 24,
                            ),
                            child: interactive,
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),
            ),

            // تدرج علوي
            PositionedDirectional(
              start: 0,
              end: 0,
              top: 0,
              child: _chromeOverlay(
                visible: _chromeVisible && !_draggingToDismiss,
                child: IgnorePointer(
                  child: Container(
                    height: 140,
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Color(0xC0000000), Color(0x00000000)],
                      ),
                    ),
                  ),
                ),
              ),
            ),

            // الشريط العلوي
            PositionedDirectional(
              start: 12,
              end: 12,
              top: 0,
              child: _chromeOverlay(
                visible: _chromeVisible && !_draggingToDismiss,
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
                            color: Colors.black.withValues(alpha: 0.45),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: AppColors.primaryGold.withValues(
                                alpha: 0.35,
                              ),
                            ),
                          ),
                          child: Text(
                            '${toArabicDigits(_index + 1)} / ${toArabicDigits(total)}',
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
                        _RoundButton(
                          icon: Icons.keyboard_arrow_down_rounded,
                          tooltip: 'إخفاء التفاصيل',
                          onTap: _toggleChrome,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),

            // اللوحة السفلية
            PositionedDirectional(
              start: 0,
              end: 0,
              bottom: 0,
              child: _chromeOverlay(
                visible: _chromeVisible && !_draggingToDismiss,
                slideFromBottom: true,
                child: Container(
                  padding: const EdgeInsets.fromLTRB(16, 38, 16, 14),
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Color(0x00070604),
                        Color(0xE8070604),
                        Color(0xF7070604),
                      ],
                      stops: [0, 0.35, 1],
                    ),
                  ),
                  child: SafeArea(
                    top: false,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (total > 1)
                          Center(
                            child: Container(
                              width: 36,
                              height: 4,
                              margin: const EdgeInsets.only(bottom: 12),
                              decoration: BoxDecoration(
                                color: Colors.white24,
                                borderRadius: BorderRadius.circular(99),
                              ),
                            ),
                          ),
                        Row(
                          children: [
                            Container(
                              width: 4,
                              height: 16,
                              decoration: BoxDecoration(
                                gradient: const LinearGradient(
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                  colors: [
                                    AppColors.lightGold,
                                    AppColors.goldDeep,
                                  ],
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
            ),
          ],
        ),
      ),
    );
  }

  Widget _chromeOverlay({
    required bool visible,
    required Widget child,
    bool slideFromBottom = false,
  }) {
    return IgnorePointer(
      ignoring: !visible,
      child: AnimatedSlide(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
        offset: visible
            ? Offset.zero
            : (slideFromBottom
                  ? const Offset(0, 0.12)
                  : const Offset(0, -0.12)),
        child: AnimatedOpacity(
          duration: const Duration(milliseconds: 180),
          opacity: visible ? 1 : 0,
          child: child,
        ),
      ),
    );
  }
}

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
      color: Colors.black.withValues(alpha: 0.42),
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
