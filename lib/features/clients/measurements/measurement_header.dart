part of 'paris_client_measurements_page.dart';

extension _MeasurementHeader on _ParisClientMeasurementsPageState {
  // ============================================================================
  // تبويبات (الشقة / البلكونات)
  // ============================================================================
  Widget _measureTabsBar() {
    return Container(
      margin: const EdgeInsets.fromLTRB(12, 8, 12, 6),
      child: _goldFrame(
        TabBar(
          controller: _tabs,
          dividerColor: Colors.transparent,
          indicatorSize: TabBarIndicatorSize.tab,
          indicator: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topRight,
              end: Alignment.bottomLeft,
              colors: [_gold, _neon],
            ),
            borderRadius: BorderRadius.circular(14),
            boxShadow: [
              BoxShadow(
                color: _gold.withValues(alpha: 0.16),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          labelColor: _bg,
          unselectedLabelColor: _textSoft,
          labelStyle: const TextStyle(
            fontWeight: FontWeight.w900,
            fontSize: 13,
          ),
          unselectedLabelStyle: const TextStyle(
            fontWeight: FontWeight.w700,
            fontSize: 13,
          ),
          splashBorderRadius: BorderRadius.circular(14),
          overlayColor: WidgetStateProperty.all(Colors.transparent),
          tabs: [
            _tabLabel(Icons.window_rounded, 'الشقة', _measurements.length, 0),
            _tabLabel(Icons.balcony_rounded, 'البلكونات', _balconies.length, 1),
          ],
        ),
        radius: 18,
        active: true,
        padding: const EdgeInsets.all(5),
      ),
    );
  }

  Tab _tabLabel(IconData icon, String label, int count, int index) {
    final active = _tabs.index == index;
    return Tab(
      height: 40,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _goldFrame(
            _goldIcon3D(icon, size: 15, active: active),
            active: active,
            padding: const EdgeInsets.all(5),
          ),
          const SizedBox(width: 6),
          Text(label),
          const SizedBox(width: 6),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 200),
            transitionBuilder: (child, anim) =>
                ScaleTransition(scale: anim, child: child),
            child: Container(
              key: ValueKey(count),
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 1),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.18),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                _toArabic(count),
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================================
  // شريط الإضافة العايم: أزرار بس من غير ملخص/تواريخ، عشان الكروت تبان أكتر.
  // ============================================================================
  Widget _actionDock() {
    final isBalcony = _tabs.index == 1;
    return Container(
      padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: AppPalette.isDark
              ? const [Color(0xFF1C2538), Color(0xFF0C111C)]
              : const [Color(0xFFFFF9EC), Color(0xFFF4EDDC)],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _gold.withValues(alpha: 0.30)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.34),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
          BoxShadow(
            color: _gold.withValues(alpha: 0.14),
            blurRadius: 12,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: _add3DButton(
              label: isBalcony ? 'إضافة بلكونة' : 'إضافة مقاس',
              fontSize: 14.5,
              height: 48,
              onTap: isBalcony ? () => _addBalcony() : _addMeasurement,
            ),
          ),
          if (!isBalcony) ...[
            const SizedBox(width: 8),
            _dockIconButton(
              icon: Icons.playlist_add_rounded,
              tooltip: 'إضافة سريعة (مجموعة مقاسات)',
              onTap: _openQuickAdd,
            ),
            const SizedBox(width: 8),
            _dockIconButton(
              icon: Icons.bookmarks_rounded,
              tooltip: 'إضافة من قالب',
              onTap: _openTemplates,
            ),
          ],
          if (AdminAuthService.effectiveRole.canSeeInvoice) ...[
            const SizedBox(width: 8),
            SizedBox(
              height: 48,
              child: OutlinedButton.icon(
                onPressed: _openInvoice,
                style: OutlinedButton.styleFrom(
                  foregroundColor: _gold,
                  backgroundColor: _gold.withValues(alpha: 0.06),
                  side: BorderSide(color: _gold.withValues(alpha: 0.30)),
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                icon: _goldIcon3D(
                  Icons.receipt_long_rounded,
                  size: 18,
                  active: true,
                ),
                label: const Text(
                  'الفاتورة',
                  style: TextStyle(fontWeight: FontWeight.w900, fontSize: 13.5),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  /// ملخص المقاسات/التقيل/الخفيف — نزلناه لآخر السكرول بعد خطوات الشغل.
  List<Widget> _summaryPills() {
    final isBalcony = _tabs.index == 1;
    final pills = <Widget>[];

    if (!isBalcony) {
      var heavy = 0.0;
      var light = 0.0;
      var blackout = 0.0;
      var wheels = 0;
      var count = 0;
      for (final m in _measurements) {
        if (!m.enabled) continue;
        count++;
        final c = m.calculation;
        heavy += c.heavyMeters;
        light += c.lightMeters;
        blackout += c.blackoutMeters;
        wheels += c.heavyWheels + c.lightWheels;
      }
      if (count > 0) {
        pills.addAll([
          _summaryPill('مقاسات', _toArabic(count), _gold),
          _summaryPill('ثقيل', '${_fmtAr(heavy)} م', AppPalette.cyan),
          _summaryPill('خفيف', '${_fmtAr(light)} م', AppPalette.redStrong),
          if (blackout > 0)
            _summaryPill(
              'بلاك أوت',
              '${_fmtAr(blackout)} م',
              AppPalette.violet,
            ),
          _summaryPill('عجل', _toArabic(wheels), _gold),
        ]);
      }
    } else {
      var width = 0.0;
      var fabric = 0.0;
      var avez = 0;
      var count = 0;
      for (final b in _balconies) {
        if (!b.enabled) continue;
        count++;
        width += b.totalWidth;
        fabric += b.fabricMeters;
        avez += b.totalAvez;
      }
      if (count > 0) {
        pills.addAll([
          _summaryPill('بلكونات', _toArabic(count), _gold),
          _summaryPill('عرض', '${_fmtAr(width)} م', AppPalette.cyan),
          _summaryPill('قماش', '${_fmtAr(fabric)} م', _roseGold),
          _summaryPill('أفيز', _toArabic(avez), _gold),
        ]);
      }
    }
    return pills;
  }

  Widget _summaryStrip() {
    final pills = _summaryPills();
    if (pills.isEmpty) return const SizedBox.shrink();
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 5),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: [
            _gold.withValues(alpha: 0.10),
            Colors.transparent,
            Color(0xFF05080F).withValues(alpha: 0.24),
          ],
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _gold.withValues(alpha: 0.18)),
      ),
      child: SizedBox(
        height: 28,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 8),
          itemCount: pills.length,
          separatorBuilder: (_, _) => const SizedBox(width: 6),
          itemBuilder: (_, i) =>
              Align(alignment: Alignment.centerLeft, child: pills[i]),
        ),
      ),
    );
  }

  Widget _dockIconButton({
    required IconData icon,
    required String tooltip,
    required VoidCallback onTap,
  }) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: _goldFrame(
            SizedBox(
              width: 48,
              height: 48,
              child: Center(child: _goldIcon3D(icon, size: 20, active: true)),
            ),
            radius: 16,
            active: true,
          ),
        ),
      ),
    );
  }

  Widget _summaryPill(String label, String value, Color color) {
    return _goldFrame(
      Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 6),
          Text(label, style: TextStyle(color: _muted, fontSize: 11)),
          const SizedBox(width: 5),
          Text(
            value,
            style: TextStyle(
              color: color,
              fontSize: 12.5,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
      radius: 999,
      active: true,
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
    );
  }
}

extension _TrashPanelUi on _ParisClientMeasurementsPageState {
  // ============================================================================
  // سلة المحذوفات القابلة للاسترجاع
  // ============================================================================
  Widget _trashPanel() {
    if (_trash.isEmpty) {
      return Container(
        margin: const EdgeInsets.fromLTRB(12, 8, 12, 4),
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
        decoration: BoxDecoration(
          color: _panel,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: _line),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.delete_outline_rounded, color: _muted, size: 17),
            const SizedBox(width: 7),
            Text(
              'سلة المحذوفات فاضية',
              style: TextStyle(color: _muted, fontSize: 12.5),
            ),
          ],
        ),
      );
    }

    return Container(
      margin: const EdgeInsets.fromLTRB(12, 8, 12, 4),
      padding: const EdgeInsets.fromLTRB(12, 8, 8, 8),
      decoration: BoxDecoration(
        color: _panel,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppPalette.redStrong.withValues(alpha: 0.28)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(
                Icons.delete_sweep_rounded,
                color: AppPalette.redStrong,
                size: 17,
              ),
              const SizedBox(width: 7),
              Text(
                'المحذوفات (${_toArabic(_trash.length)})',
                style: TextStyle(
                  color: AppPalette.redStrong,
                  fontWeight: FontWeight.w900,
                  fontSize: 13,
                ),
              ),
              const Spacer(),
              TextButton(
                onPressed: () {
                  _rebuild(() => _trash.clear());
                  _triggerAutoSave();
                },
                style: TextButton.styleFrom(
                  foregroundColor: _muted,
                  minimumSize: const Size(0, 32),
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  textStyle: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                child: const Text('تفريغ السلة'),
              ),
            ],
          ),
          const SizedBox(height: 2),
          ..._trash.map(
            (item) => Padding(
              padding: const EdgeInsets.symmetric(vertical: 2),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      item.name.isEmpty ? 'عنصر محذوف' : item.name,
                      style: TextStyle(color: _textSoft, fontSize: 12.5),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  TextButton.icon(
                    onPressed: () {
                      _rebuild(() {
                        _trash.remove(item);
                        if (item.isBalcony) {
                          _balconies.add(item.toBalcony());
                        } else {
                          _measurements.add(item.toMeasurement());
                        }
                      });
                      _triggerAutoSave();
                    },
                    style: TextButton.styleFrom(
                      foregroundColor: _gold,
                      minimumSize: const Size(0, 32),
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                    ),
                    icon: const Icon(Icons.undo_rounded, size: 15),
                    label: const Text(
                      'استرجاع',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
