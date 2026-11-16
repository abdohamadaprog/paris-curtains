import 'package:flutter/material.dart';

import '../../../core/theme/app_palette.dart';

/// هيكل تحميل أنيق للهوم — بدل السبانر بيعرض شكل الصفحة وهي بتجهّز.
class HomeSkeleton extends StatefulWidget {
  const HomeSkeleton({super.key});

  @override
  State<HomeSkeleton> createState() => _HomeSkeletonState();
}

class _HomeSkeletonState extends State<HomeSkeleton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller =
      AnimationController(
        vsync: this,
        duration: const Duration(milliseconds: 850),
      )..repeat(reverse: true);

  late final Animation<double> _opacity = Tween<double>(
    begin: 0.4,
    end: 0.95,
  ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeInOut));

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Widget _block({
    double? height,
    double? width,
    double radius = 18,
    EdgeInsetsGeometry? margin,
  }) {
    return Container(
      height: height,
      width: width,
      margin: margin,
      decoration: BoxDecoration(
        color: AppPalette.panel2,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: AppPalette.line.withValues(alpha: 0.5)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _opacity,
      child: ListView(
        physics: const NeverScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
        children: [
          _block(height: 150, radius: 24),
          const SizedBox(height: 14),
          Row(
            children: [
              for (var i = 0; i < 3; i++) ...[
                Expanded(child: _block(height: 34, radius: 20)),
                if (i != 2) const SizedBox(width: 8),
              ],
            ],
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(child: _block(height: 12, width: 120, radius: 6)),
              _block(height: 30, width: 86, radius: 12),
            ],
          ),
          const SizedBox(height: 12),
          _block(height: 300, radius: 20),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  children: [
                    _block(height: 262, radius: 20),
                    const SizedBox(height: 12),
                    _block(height: 276, radius: 20),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  children: [
                    _block(height: 318, radius: 20),
                    const SizedBox(height: 12),
                    _block(height: 244, radius: 20),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
