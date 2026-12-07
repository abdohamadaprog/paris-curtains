part of 'paris_client_measurements_page.dart';

extension _MeasurementEditPanel on _ParisClientMeasurementsPageState {
  // ============================================================================
  // قائمة منبثقة سريعة بلمسة واحدة للاختيار المباشر (طراز الشغل / السقف)
  // ============================================================================
  Widget _quickSelectMenu<T>({
    required String label,
    IconData? icon,
    Widget? iconWidget,
    required Color color,
    required List<T> items,
    required String Function(T) itemLabel,
    required ValueChanged<T> onSelected,
    Widget Function(T)? itemIconBuilder,
    TextDecoration? cardDecoration,
    Color? cardDecorColor,
  }) {
    return PopupMenuButton<T>(
      tooltip: 'تغيير سريع',
      color: _panel,
      elevation: 8,
      shadowColor: Colors.black.withValues(alpha: 0.3),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: _line),
      ),
      onSelected: onSelected,
      itemBuilder: (context) => items
          .map(
            (e) => PopupMenuItem<T>(
              value: e,
              height: 40,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (itemIconBuilder != null) ...[
                    itemIconBuilder(e),
                    const SizedBox(width: 8),
                  ],
                  Text(
                    itemLabel(e),
                    style: TextStyle(
                      color: _text,
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          )
          .toList(),
      child: Container(
        constraints: const BoxConstraints(minHeight: 24),
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topRight,
            end: Alignment.bottomLeft,
            colors: [
              color.withValues(alpha: 0.16),
              Colors.transparent,
              color.withValues(alpha: 0.07),
            ],
            stops: const [0.0, 0.55, 1.0],
          ),
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: color.withValues(alpha: 0.28)),
          boxShadow: [
            BoxShadow(color: color.withValues(alpha: 0.10), blurRadius: 7),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            iconWidget ??
                Icon(icon ?? Icons.curtains_rounded, size: 12, color: color),
            const SizedBox(width: 4),
            Text(
              label,
              style: TextStyle(
                color: color,
                fontWeight: FontWeight.w800,
                fontSize: 12.5,
                decoration: cardDecoration,
                decorationColor: cardDecorColor,
              ),
            ),
            Icon(Icons.arrow_drop_down_rounded, color: color, size: 14),
          ],
        ),
      ),
    );
  }
}
