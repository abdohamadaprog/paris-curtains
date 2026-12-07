part of 'clients_list_page.dart';

extension _ClientCard on _ClientsListPageState {
  List<Widget> _clientSlivers(List<_ClientItem> items, {required int tab}) {
    if (items.isEmpty) {
      final searching = _search.trim().isNotEmpty;
      final title = searching
          ? 'مفيش عميل بالاسم ده'
          : tab == 0
          ? 'مفيش شغل'
          : tab == 1
          ? 'مفيش مقاسات مستنية'
          : tab == 2
          ? 'مفيش شغل تم'
          : 'مفيش شغل في الانتظار';
      final subtitle = searching
          ? 'جرّب اسم تاني أو امسح البحث'
          : tab == 0
          ? 'الشغل اللي بدأنا نحضّره هيظهر هنا'
          : tab == 1
          ? 'اللي اخدت مقاساتهم ولسه مبدأوش الشغل هيظهروا هنا'
          : tab == 2
          ? 'الشغل اللي اتركّب وخلص هيظهر هنا'
          : 'الشغل اللي اتلغى/اتأجل هيظهر هنا';
      final dark = _isDark(context);
      return [
        SliverFillRemaining(
          hasScrollBody: false,
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(28),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 92,
                    height: 92,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: _gold.withValues(alpha: dark ? 0.08 : 0.10),
                      border: Border.all(color: _gold.withValues(alpha: 0.28)),
                      boxShadow: [
                        BoxShadow(
                          color: _gold.withValues(alpha: 0.12),
                          blurRadius: 28,
                        ),
                      ],
                    ),
                    child: Icon(
                      searching
                          ? Icons.search_off_rounded
                          : Icons.curtains_closed_outlined,
                      color: _gold,
                      size: 40,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    searching ? 'لم يتم العثور على عملاء بهذا الاسم' : title,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: dark ? _luxText : _primaryText(context),
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    searching ? 'جرّب اسم تاني أو امسح البحث' : subtitle,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: dark ? _luxText2 : _mutedText(context),
                      fontSize: 13,
                      height: 1.5,
                    ),
                  ),
                  const SizedBox(height: 18),
                  Opacity(
                    opacity: 0.7,
                    child: Column(
                      children: [
                        Icon(
                          Icons.window_outlined,
                          color: _gold.withValues(alpha: 0.7),
                          size: 28,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          '— باريس للستائر .. لمسة أناقة في بيتك —',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: dark
                                ? _luxGoldLight.withValues(alpha: 0.85)
                                : _luxGoldMid,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (searching && _hasMore) ...[
                    const SizedBox(height: 12),
                    TextButton.icon(
                      onPressed: _loadingMore ? null : _searchAllClients,
                      icon: const Icon(Icons.manage_search_rounded),
                      label: Text(
                        _loadingMore
                            ? 'بيحمّل...'
                            : 'دوّر في كل العملاء (${_ar(_items.length)} عميل)',
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ];
    }

    final canReorder = _canManualReorder;
    Widget buildCard(int index) {
      final c = items[index];
      final tile = _clientTile(c);
      if (!canReorder) return tile;
      return ReorderableDelayedDragStartListener(
        key: ValueKey(c.doc.id),
        index: index,
        child: tile,
      );
    }

    final footerCount = (_hasMore ? 1 : 0) + 1;
    if (canReorder) {
      return [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 110),
          sliver: SliverReorderableList(
            itemCount: items.length + footerCount,
            onReorder: (old, neu) {
              if (old >= items.length || neu > items.length) return;
              _onReorder(items, old, neu);
            },
            proxyDecorator: (child, index, animation) {
              return AnimatedBuilder(
                animation: animation,
                builder: (context, _) {
                  final t = Curves.easeOut.transform(animation.value);
                  return Material(
                    color: Colors.transparent,
                    elevation: t * 10,
                    shadowColor: _gold.withValues(alpha: 0.25),
                    borderRadius: BorderRadius.circular(20),
                    child: child,
                  );
                },
                child: child,
              );
            },
            itemBuilder: (context, index) {
              if (index == items.length + footerCount - 1) {
                return KeyedSubtree(
                  key: const ValueKey('decor-footer'),
                  child: _decorativeFooter(),
                );
              }
              if (_hasMore && index == items.length) {
                return KeyedSubtree(
                  key: const ValueKey('load-more'),
                  child: _loadMoreTile(),
                );
              }
              return buildCard(index);
            },
          ),
        ),
      ];
    }

    return [
      SliverPadding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 110),
        sliver: SliverList(
          delegate: SliverChildBuilderDelegate((context, index) {
            if (index == items.length + footerCount - 1)
              return _decorativeFooter();
            if (_hasMore && index == items.length) return _loadMoreTile();
            return KeyedSubtree(
              key: ValueKey(items[index].doc.id),
              child: buildCard(index),
            );
          }, childCount: items.length + footerCount),
        ),
      ),
    ];
  }

  Widget _decorativeFooter() {
    final dark = _isDark(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 30),
      child: Column(
        children: [
          Icon(
            Icons.window_outlined,
            color: _gold.withValues(alpha: 0.55),
            size: 40,
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 30,
                height: 1,
                color: _gold.withValues(alpha: 0.3),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 10),
                child: Text(
                  '— باريس للستائر .. لمسة أناقة في بيتك —',
                  style: TextStyle(
                    color: dark
                        ? _luxGoldLight.withValues(alpha: 0.8)
                        : _luxGoldMid,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Container(
                width: 30,
                height: 1,
                color: _gold.withValues(alpha: 0.3),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _loadMoreTile() {
    final searching = _search.trim().isNotEmpty;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 14),
      child: Center(
        child: TextButton.icon(
          onPressed: _loadingMore
              ? null
              : (searching ? _searchAllClients : _loadMore),
          icon: _loadingMore
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : Icon(
                  searching
                      ? Icons.manage_search_rounded
                      : Icons.expand_more_rounded,
                ),
          label: Text(
            _loadingMore
                ? 'بيحمّل العملاء...'
                : searching
                ? 'مش لاقيه؟ دوّر في كل العملاء (${_ar(_items.length)} عميل)'
                : 'تحميل عملاء تانيين (${_ar(_items.length)} عميل)',
          ),
        ),
      ),
    );
  }

  void _openClient(_ClientItem c) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ParisClientMeasurementsPage(
          clientId: c.doc.id,
          clientName: c.name,
          phone: c.phone.isEmpty ? null : c.phone,
          address: c.address.isEmpty ? null : c.address,
          registrationDate: c.registrationDate,
          installationDate: c.installDate,
        ),
      ),
    );
  }

  Widget _clientTile(_ClientItem c) {
    final stageColor = _stageColors[c.stage]!;
    final dark = _isDark(context);
    final title = c.name.isEmpty ? 'بدون اسم' : c.name;
    final measureDate = c.registrationDate;
    final installDate = c.installDate;
    final doneCount = WorkSteps.doneCount(c.steps);
    final statusColor = _stepStatusColor(c);
    final faint = (dark ? _luxText3 : _mutedText(context)).withValues(
      alpha: 0.55,
    );

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 1.5),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          gradient: LinearGradient(
            begin: AlignmentDirectional.topStart,
            end: AlignmentDirectional.bottomEnd,
            colors: dark
                ? [
                    const Color(0xFF1A2333),
                    const Color(0xFF131D2E),
                    const Color(0xFF0F1826),
                  ]
                : [Colors.white, const Color(0xFFFBF9F4)],
          ),
          border: Border.all(
            color: _gold.withValues(alpha: dark ? 0.26 : 0.18),
            width: 1,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: dark ? 0.18 : 0.03),
              blurRadius: 8,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(14),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () => _openClient(c),
            child: Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(4, 4, 4, 4),
              child: Row(
                children: [
                  _luxStageAvatar(c, stageColor, dark),
                  const SizedBox(width: 4),
                  Expanded(
                    flex: 5,
                    child: Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: c.waiting
                            ? (dark ? _luxText3 : _mutedText(context))
                            : (dark ? _luxText : _primaryText(context)),
                        fontSize: 16,
                        height: 1.05,
                        fontWeight: FontWeight.w900,
                        decoration: c.waiting
                            ? TextDecoration.lineThrough
                            : null,
                      ),
                    ),
                  ),
                  const SizedBox(width: 4),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 4,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: _gold.withValues(alpha: dark ? 0.06 : 0.04),
                      borderRadius: BorderRadius.circular(9),
                      border: Border.all(
                        color: _gold.withValues(alpha: dark ? 0.18 : 0.14),
                      ),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        _luxStatusBadge(_stepStatusLabel(c), statusColor),
                        const SizedBox(height: 1),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.straighten_rounded,
                              size: 9.5,
                              color: faint,
                            ),
                            const SizedBox(width: 2),
                            Text(
                              measureDate == null ? '—' : _fmtDate(measureDate),
                              style: TextStyle(
                                color: faint,
                                fontSize: 9.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.calendar_month_outlined,
                              size: 9.5,
                              color: _gold,
                            ),
                            const SizedBox(width: 2),
                            Text(
                              installDate == null ? '—' : _fmtDate(installDate),
                              style: const TextStyle(
                                color: _gold,
                                fontSize: 10,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 4),
                  // الأرقام أهم حاجة: عدد الخطوات المخلّصة من الإجمالي.
                  Tooltip(
                    message: 'خطوات الشغل المخلّصة',
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 4,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: _gold.withValues(alpha: dark ? 0.12 : 0.08),
                        borderRadius: BorderRadius.circular(9),
                        border: Border.all(
                          color: _gold.withValues(alpha: dark ? 0.32 : 0.22),
                        ),
                      ),
                      child: Text.rich(
                        TextSpan(
                          children: [
                            TextSpan(
                              text: _ar(doneCount),
                              style: const TextStyle(
                                color: _gold,
                                fontSize: 13,
                                fontWeight: FontWeight.w900,
                                height: 1.0,
                              ),
                            ),
                            TextSpan(
                              text: '/${_ar(WorkSteps.all.length)}',
                              style: TextStyle(
                                color: _gold.withValues(alpha: 0.70),
                                fontSize: 9.5,
                                fontWeight: FontWeight.w800,
                                height: 1.0,
                              ),
                            ),
                          ],
                        ),
                        maxLines: 1,
                      ),
                    ),
                  ),
                  // زرار المنيو جوه الدايرة النيون (مكان السهم القديم).
                  PopupMenuButton<String>(
                    tooltip: 'إجراءات العميل',
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(
                      minWidth: 200,
                      maxWidth: 260,
                    ),
                    position: PopupMenuPosition.under,
                    color: _dialogColor(context),
                    onSelected: (value) async {
                      switch (value) {
                        case 'edit':
                          await _editClient(c.doc);
                        case 'call':
                          _call(c.phone);
                        case 'whatsapp':
                          _whatsapp(c.phone, c.name);
                        case 'map':
                          _openMap(c.address);
                        case 'delete':
                          await _deleteClient(c.doc.id, c.name);
                      }
                    },
                    itemBuilder: (_) => [
                      _menuItem('edit', Icons.edit_outlined, 'تعديل البيانات'),
                      if (c.phone.isNotEmpty)
                        _menuItem('call', Icons.call_outlined, 'اتصال مباشر'),
                      if (c.phone.isNotEmpty)
                        _menuItem('whatsapp', Icons.chat_outlined, 'واتساب'),
                      if (c.address.isNotEmpty)
                        _menuItem(
                          'map',
                          Icons.location_on_outlined,
                          'فتح الموقع',
                        ),
                      _menuItem(
                        'delete',
                        Icons.delete_outline_rounded,
                        'حذف العميل',
                        color: Colors.redAccent,
                      ),
                    ],
                    child: SizedBox(
                      width: 36,
                      height: 36,
                      child: Center(
                        child: Container(
                          width: 30,
                          height: 30,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: _gold.withValues(alpha: dark ? 0.14 : 0.08),
                            border: Border.all(
                              color: _gold.withValues(alpha: 0.70),
                              width: 1.2,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: _gold.withValues(alpha: 0.28),
                                blurRadius: 8,
                              ),
                            ],
                          ),
                          child: const Icon(
                            Icons.more_horiz_rounded,
                            color: _gold,
                            size: 18,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  String _stepStatusLabel(_ClientItem c) {
    if (c.waiting) return 'انتظار';
    if (WorkSteps.isDone(c.steps)) return 'تم';
    if (!WorkSteps.isMeasured(c.steps)) return 'جديد';
    return 'تنفيذ';
  }

  Color _stepStatusColor(_ClientItem c) {
    if (c.waiting) return _stageColors[WorkStage.cancelled]!;
    if (WorkSteps.isDone(c.steps)) return _stageColors[WorkStage.done]!;
    if (!WorkSteps.isMeasured(c.steps)) return _stageColors[WorkStage.started]!;
    return _stageColors[WorkStage.preparing]!;
  }

  Widget _luxStageAvatar(_ClientItem c, Color stageColor, bool dark) {
    return PopupMenuButton<int>(
      tooltip: 'اختر مرحلة الشغل (١-٦)',
      initialValue: c.stage,
      padding: EdgeInsets.zero,
      constraints: const BoxConstraints(minWidth: 190, maxWidth: 260),
      color: _dialogColor(context),
      onSelected: (stage) => _setStage(c, stage),
      itemBuilder: (_) => [
        for (final stage in WorkStage.all)
          PopupMenuItem<int>(
            value: stage,
            child: Row(
              children: [
                Container(
                  width: 21,
                  height: 21,
                  decoration: BoxDecoration(
                    color: _stageColors[stage],
                    shape: BoxShape.circle,
                  ),
                  child: Center(
                    child: Text(
                      _ar(stage),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 10.5,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    WorkStage.labels[stage] ?? '',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: stage == c.stage
                          ? _stageColors[stage]
                          : _primaryText(context),
                      fontSize: 12,
                      fontWeight: stage == c.stage
                          ? FontWeight.w900
                          : FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            width: 32,
            height: 32,
            padding: const EdgeInsets.all(2),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: const LinearGradient(
                colors: [_luxGoldLight, _gold, _luxGoldMid],
                begin: Alignment.topRight,
                end: Alignment.bottomLeft,
              ),
              boxShadow: [
                BoxShadow(color: _gold.withValues(alpha: 0.16), blurRadius: 6),
              ],
            ),
            child: Container(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: dark ? const Color(0xFF10192B) : const Color(0xFFF7F2E8),
              ),
              child: Padding(
                padding: const EdgeInsets.all(2),
                child: Image.asset(
                  'assets/images/logo.png',
                  fit: BoxFit.contain,
                ),
              ),
            ),
          ),
          PositionedDirectional(
            bottom: -1,
            end: -1,
            child: Container(
              width: 14,
              height: 14,
              decoration: BoxDecoration(
                color: stageColor,
                shape: BoxShape.circle,
                border: Border.all(
                  color: dark ? const Color(0xFF10192B) : Colors.white,
                  width: 1.5,
                ),
              ),
              child: Center(child: stageMark(c.stage, Colors.white, size: 9)),
            ),
          ),
        ],
      ),
    );
  }

  String _fmtDate(DateTime? d) {
    if (d == null) return '';
    final y = d.year.toString();
    final m = d.month.toString().padLeft(2, '0');
    final day = d.day.toString().padLeft(2, '0');
    return '${_ar(y)}/${_ar(m)}/${_ar(day)}';
  }

  Widget _luxStatusBadge(String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: 0.26)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 4,
            height: 4,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: 10,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }

  PopupMenuItem<String> _menuItem(
    String value,
    IconData icon,
    String label, {
    Color? color,
  }) {
    final c = color ?? _primaryText(context);
    return PopupMenuItem<String>(
      value: value,
      child: Row(
        children: [
          Icon(icon, size: 20, color: color ?? _mutedText(context)),
          const SizedBox(width: 10),
          Text(label, style: TextStyle(color: c)),
        ],
      ),
    );
  }
}
