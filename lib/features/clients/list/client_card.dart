part of 'clients_list_page.dart';

extension _ClientCard on _ClientsListPageState {
  Widget _clientList(List<_ClientItem> items, bool archived) {
    if (items.isEmpty) {
      final searching = _search.trim().isNotEmpty;
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              searching
                  ? Icons.search_off_rounded
                  : archived
                  ? Icons.archive_outlined
                  : Icons.people_outline,
              color: _mutedText(context).withValues(alpha: .45),
              size: 46,
            ),
            const SizedBox(height: 10),
            Text(
              searching
                  ? 'مفيش عميل بالاسم ده'
                  : archived
                  ? 'الأرشيف فاضي'
                  : 'مفيش شغل حالي',
              style: TextStyle(color: _mutedText(context), fontSize: 16),
            ),
            if (searching && _hasMore) ...[
              const SizedBox(height: 6),
              TextButton.icon(
                onPressed: _loadingMore ? null : _searchAllClients,
                icon: const Icon(Icons.manage_search_rounded),
                label: Text(
                  _loadingMore
                      ? 'بندوّر...'
                      : 'دوّر في كل العملاء (${_ar(_items.length)} محمّل)',
                ),
              ),
            ],
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
      itemCount: items.length + (_hasMore ? 1 : 0),
      itemExtent: 78, // ارتفاع ثابت = تمرير أسرع
      itemBuilder: (context, index) {
        if (index >= items.length) return _loadMoreTile();
        return _clientTile(items[index]);
      },
    );
  }

  /// زر تحميل دفعة إضافية: القايمة بتحمّل أول [kClientsPageSize] عميل بس،
  /// والباقي بييجي عند الطلب (توفير قراءات Firestore ووقت فتح الصفحة).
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
                ? 'بنجهّز الباقي...'
                : searching
                ? 'مش لاقيه؟ دوّر في كل العملاء (${_ar(_items.length)} محمّل)'
                : 'تحميل المزيد من العملاء (${_ar(_items.length)} ظاهر)',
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

  /// الدايرة الصغيرة جنب الاسم: بتعرض رقم المرحلة بلونها،
  /// واضغط عليها تختار ١ أحمر • ٢ أصفر • ٣ أزرق • ٤ أخضر.
  Widget _stageCircle(_ClientItem c, Color color) {
    return PopupMenuButton<int>(
      tooltip: 'مرحلة الشغل',
      initialValue: c.stage,
      color: _dialogColor(context),
      onSelected: (stage) => _setStage(c.doc, stage),
      itemBuilder: (_) => [
        for (final stage in WorkStage.all)
          PopupMenuItem<int>(
            value: stage,
            child: Row(
              children: [
                Container(
                  width: 14,
                  height: 14,
                  decoration: BoxDecoration(
                    color: _stageColors[stage],
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: _stageColors[stage]!.withValues(alpha: 0.6),
                        blurRadius: 6,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                Text(
                  stageMenuLabel(stage),
                  style: TextStyle(
                    color: stage == c.stage
                        ? _stageColors[stage]
                        : _primaryText(context),
                    fontWeight: stage == c.stage
                        ? FontWeight.bold
                        : FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
      ],
      child: Padding(
        padding: const EdgeInsets.all(5),
        child: Container(
          width: 42,
          height: 42,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: color.withValues(alpha: 0.2),
            border: Border.all(color: color, width: 1.6),
            boxShadow: [
              BoxShadow(color: color.withValues(alpha: 0.5), blurRadius: 9),
            ],
          ),
          child: stageMark(c.stage, color),
        ),
      ),
    );
  }

  /// كارت العميل: خلفية نيون بلون المرحلة (مش صورة) + اسم العميل فقط.
  Widget _clientTile(_ClientItem c) {
    final color = _stageColors[c.stage]!;
    final dark = _isDark(context);
    final title = c.name.isEmpty ? 'بدون اسم' : c.name;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0.0, end: 1.0),
        duration: const Duration(milliseconds: 260),
        curve: Curves.easeOutCubic,
        builder: (context, v, child) => Opacity(
          opacity: v,
          child: Transform.translate(offset: Offset(0, (1 - v) * 8), child: child),
        ),
        child: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: AlignmentDirectional.centerStart,
              end: AlignmentDirectional.centerEnd,
              colors: [
                Color.alphaBlend(
                  color.withValues(alpha: dark ? 0.13 : 0.10),
                  _surfaceColor(context),
                ),
                _surfaceColor(context),
              ],
            ),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: color.withValues(alpha: dark ? 0.55 : 0.45),
              width: 1.2,
            ),
            boxShadow: [
              BoxShadow(
                color: color.withValues(alpha: dark ? 0.22 : 0.14),
                blurRadius: 16,
                offset: const Offset(0, 5),
              ),
              BoxShadow(
                color: Colors.black.withValues(alpha: dark ? 0.10 : 0.03),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Material(
            color: Colors.transparent,
            borderRadius: BorderRadius.circular(18),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: () => _openClient(c),
              child: Row(
                children: [
                  Container(
                    width: 4,
                    margin: const EdgeInsetsDirectional.only(start: 6, top: 10, bottom: 10),
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.9),
                      borderRadius: BorderRadius.circular(8),
                      boxShadow: [
                        BoxShadow(
                          color: color.withValues(alpha: 0.45),
                          blurRadius: 6,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 6),
                  _stageCircle(c, color),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: WorkStage.isCancelled(c.stage)
                                ? _mutedText(context)
                                : _primaryText(context),
                            fontSize: 16.5,
                            fontWeight: FontWeight.w800,
                            height: 1.2,
                            decoration: WorkStage.isCancelled(c.stage)
                                ? TextDecoration.lineThrough
                                : null,
                          ),
                        ),
                        if (c.phone.isNotEmpty || c.address.isNotEmpty) ...[
                          const SizedBox(height: 2),
                          Text(
                            c.phone.isNotEmpty ? c.phone : c.address,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: _mutedText(context),
                              fontSize: 11.5,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  PopupMenuButton<String>(
                    tooltip: 'إجراءات العميل',
                    iconColor: _mutedText(context),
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
                      _menuItem(
                        'edit',
                        Icons.edit_outlined,
                        'تعديل بيانات العميل',
                      ),
                      if (c.phone.isNotEmpty)
                        _menuItem('call', Icons.call_outlined, 'اتصال'),
                      if (c.phone.isNotEmpty)
                        _menuItem('whatsapp', Icons.chat_outlined, 'واتساب'),
                      if (c.address.isNotEmpty)
                        _menuItem(
                          'map',
                          Icons.location_on_outlined,
                          'فتح الخريطة',
                        ),
                      _menuItem(
                        'delete',
                        Icons.delete_outline_rounded,
                        'حذف العميل',
                        color: Colors.redAccent,
                      ),
                    ],
                  ),
                  const SizedBox(width: 2),
                ],
              ),
            ),
          ),
        ),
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
