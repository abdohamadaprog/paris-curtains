part of 'admin_dashboard_page.dart';

/// شريط مراحل الشغل: عدد العملاء في كل مرحلة بلون نيون، واضغط تفتح العملاء مفلترين.
///
/// الأرقام بتيجي جاهزة من الداشبورد (count() مرة واحدة لكل مرحلة)، فالودجت
/// ده بقى عرض بس — مفيش قراءات سيرفر هنا.
class _StageStrip extends StatelessWidget {
  const _StageStrip({required this.counts, required this.onTapStage});

  /// null = لسه بيتحمّل. المفاتيح من [WorkStage.all].
  final Map<int, int>? counts;
  final ValueChanged<int> onTapStage;

  static const Map<int, Color> _colors = WorkStage.colors;
  static const Map<int, String> _labels = WorkStage.shortLabels;

  @override
  Widget build(BuildContext context) {
    Theme.of(context);
    final loaded = counts != null;
    final onTapStage = this.onTapStage;

    return Row(
      children: [
        for (final stage in WorkStage.all)
          Expanded(
            child: Padding(
              padding: EdgeInsetsDirectional.only(
                end: stage == WorkStage.cancelled ? 0 : 7,
              ),
              child: TweenAnimationBuilder<double>(
                tween: Tween(begin: 0.0, end: 1.0),
                duration: Duration(milliseconds: 320 + stage * 40),
                curve: Curves.easeOutCubic,
                builder: (context, v, child) => Opacity(
                  opacity: v,
                  child: Transform.translate(
                    offset: Offset(0, (1 - v) * 10),
                    child: child,
                  ),
                ),
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(18),
                    onTap: () => onTapStage(stage),
                    child: Ink(
                      padding: const EdgeInsets.symmetric(vertical: 11),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(18),
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Color.alphaBlend(
                              _colors[stage]!.withValues(alpha: 0.14),
                              AdminLux.panel,
                            ),
                            AdminLux.panel,
                          ],
                        ),
                        border: Border.all(
                          color: _colors[stage]!.withValues(alpha: 0.55),
                          width: 1.2,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: _colors[stage]!.withValues(alpha: 0.18),
                            blurRadius: 14,
                            offset: const Offset(0, 5),
                          ),
                        ],
                      ),
                      child: Column(
                        children: [
                          Container(
                            width: 28,
                            height: 4,
                            margin: const EdgeInsets.only(bottom: 6),
                            decoration: BoxDecoration(
                              color: _colors[stage]!.withValues(alpha: 0.85),
                              borderRadius: BorderRadius.circular(20),
                              boxShadow: [
                                BoxShadow(
                                  color: _colors[stage]!.withValues(alpha: 0.5),
                                  blurRadius: 6,
                                ),
                              ],
                            ),
                          ),
                          AnimatedSwitcher(
                            duration: const Duration(milliseconds: 260),
                            transitionBuilder: (child, anim) => FadeTransition(
                              opacity: anim,
                              child: ScaleTransition(scale: anim, child: child),
                            ),
                            child: Text(
                              loaded ? _ar(counts![stage]) : '…',
                              key: ValueKey(
                                '${loaded}_${counts?[stage]}_$stage',
                              ),
                              style: TextStyle(
                                color: _colors[stage],
                                fontSize: 24,
                                fontWeight: FontWeight.w900,
                                height: 1.05,
                              ),
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            _labels[stage]!,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: AdminLux.textSoft,
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
