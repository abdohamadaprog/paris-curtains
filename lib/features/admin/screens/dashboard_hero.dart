part of 'admin_dashboard_page.dart';

/// الجزء العلوي من لوحة الإدارة: هوية بصرية واحدة بتحتوي البراند والترحيب
/// والاسم والدور وتاريخ اليوم وحالة المزامنة، بدل بار الهيدر + كارت الترحيب
/// اللي كانوا منفصلين.
class _AdminHero extends StatelessWidget {
  const _AdminHero({
    required this.name,
    required this.role,
    required this.onMenuSelected,
    required this.onPendingTap,
  });

  final String name;
  final AdminRole role;
  final ValueChanged<String> onMenuSelected;
  final VoidCallback onPendingTap;

  /// لون النص الغامق فوق التدرّج الذهبي للأفاتار.
  static const Color _ink = Color(0xFF1F1607);

  static const List<String> _weekdays = [
    'الاثنين',
    'الثلاثاء',
    'الأربعاء',
    'الخميس',
    'الجمعة',
    'السبت',
    'الأحد',
  ];

  static const List<String> _months = [
    'يناير',
    'فبراير',
    'مارس',
    'أبريل',
    'مايو',
    'يونيو',
    'يوليو',
    'أغسطس',
    'سبتمبر',
    'أكتوبر',
    'نوفمبر',
    'ديسمبر',
  ];

  bool get _morning => DateTime.now().hour >= 4 && DateTime.now().hour < 12;

  String get _greeting => _morning ? 'صباح الخير' : 'مساء الخير';

  /// أول حرف من الاسم كحرف مونوجرام جوه الأفاتار.
  String get _initial {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return 'ب';
    return String.fromCharCode(trimmed.runes.first).toUpperCase();
  }

  String get _today {
    final now = DateTime.now();
    return '${_weekdays[now.weekday - 1]} ${_ar(now.day)} '
        '${_months[now.month - 1]}';
  }

  Color get _roleColor {
    switch (role) {
      case AdminRole.owner:
        return AppPalette.gold;
      case AdminRole.manager:
        return AppPalette.sky;
      case AdminRole.worker:
        return AppPalette.green;
    }
  }

  IconData get _roleIcon {
    switch (role) {
      case AdminRole.owner:
        return Icons.workspace_premium_rounded;
      case AdminRole.manager:
        return Icons.verified_rounded;
      case AdminRole.worker:
        return Icons.engineering_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    Theme.of(context); // يعيد البناء عند تغيير الثيم
    final dark = AppPalette.isDark;
    final gold = AppPalette.gold;
    final roleColor = _roleColor;

    return Container(
      margin: const EdgeInsets.fromLTRB(14, 10, 14, 0),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(26),
        gradient: LinearGradient(
          begin: AlignmentDirectional.topStart,
          end: AlignmentDirectional.bottomEnd,
          colors: dark
              ? const [
                  Color(0xFF263755),
                  Color(0xFF1A2740),
                  Color(0xFF111A2C),
                ]
              : const [Color(0xFFFFFEFA), Color(0xFFFAF2E1)],
        ),
        border: Border.all(
          color: gold.withValues(alpha: dark ? 0.28 : 0.32),
        ),
        boxShadow: [
          BoxShadow(
            color: dark
                ? Colors.black.withValues(alpha: 0.35)
                : gold.withValues(alpha: 0.12),
            blurRadius: 26,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          // وهج ذهبي ناعم في الركن العلوي + لمسة سماوي في الأسفل
          Positioned(
            top: -80,
            right: -55,
            child: _glow(170, gold.withValues(alpha: dark ? 0.30 : 0.18)),
          ),
          Positioned(
            bottom: -95,
            left: -60,
            child: _glow(
              190,
              AppPalette.sky.withValues(alpha: dark ? 0.16 : 0.08),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _brandBar(dark),
                const SizedBox(height: 18),
                Row(
                  children: [
                    _avatar(roleColor, dark),
                    const SizedBox(width: 14),
                    Expanded(child: _identity(roleColor, dark)),
                  ],
                ),
                const SizedBox(height: 12),
                Container(
                  height: 1,
                  color: dark
                      ? Colors.white.withValues(alpha: 0.07)
                      : Colors.black.withValues(alpha: 0.05),
                ),
                _syncFooter(),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _glow(double size, Color color) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          colors: [color, color.withValues(alpha: 0)],
        ),
      ),
    );
  }

  /// سطر البراند: اسم المحل بحروف مفرّقة + خط ذهبي رفيع + زرار القائمة.
  Widget _brandBar(bool dark) {
    final gold = AppPalette.gold;
    return Row(
      children: [
        Text(
          'PARIS CURTAINS',
          style: TextStyle(
            fontFamily: 'Cairo',
            fontSize: 10,
            letterSpacing: 2.4,
            fontWeight: FontWeight.w800,
            color: gold,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Container(
            height: 1,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: AlignmentDirectional.centerStart,
                end: AlignmentDirectional.centerEnd,
                colors: [
                  gold.withValues(alpha: 0.40),
                  gold.withValues(alpha: 0),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(width: 10),
        _menuButton(dark),
      ],
    );
  }

  Widget _menuButton(bool dark) {
    final line = dark
        ? Colors.white.withValues(alpha: 0.13)
        : Colors.black.withValues(alpha: 0.08);
    return PopupMenuButton<String>(
      tooltip: 'القائمة',
      offset: const Offset(0, 46),
      color: AppPalette.panel,
      elevation: 10,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: AppPalette.line),
      ),
      onSelected: onMenuSelected,
      itemBuilder: (_) => [
        _item(
          'team',
          Icons.admin_panel_settings_rounded,
          'الفريق والصلاحيات',
          AppPalette.violet,
        ),
        _item('search', Icons.search_rounded, 'بحث عن عميل', AppPalette.sky),
        _item(
          'security',
          Icons.fingerprint_rounded,
          'أمان التطبيق (البصمة)',
          AppPalette.gold,
        ),
        _item(
          'home',
          Icons.storefront_rounded,
          'الواجهة الرئيسية',
          AppPalette.violet,
        ),
        _item(
          'logout',
          Icons.logout_rounded,
          'تسجيل الخروج',
          AppPalette.red,
        ),
      ],
      child: Container(
        width: 38,
        height: 38,
        decoration: BoxDecoration(
          color: dark
              ? Colors.white.withValues(alpha: 0.06)
              : Colors.black.withValues(alpha: 0.04),
          borderRadius: BorderRadius.circular(13),
          border: Border.all(color: line),
        ),
        child: Icon(
          Icons.more_horiz_rounded,
          size: 21,
          color: AppPalette.textSoft,
        ),
      ),
    );
  }

  PopupMenuItem<String> _item(
    String value,
    IconData icon,
    String label,
    Color color,
  ) {
    return PopupMenuItem<String>(
      value: value,
      child: Row(
        children: [
          Icon(icon, size: 19, color: color),
          const SizedBox(width: 10),
          Text(
            label,
            style: TextStyle(
              fontFamily: 'Cairo',
              fontSize: 13,
              color: AppPalette.text,
            ),
          ),
        ],
      ),
    );
  }

  Widget _avatar(Color roleColor, bool dark) {
    return SizedBox(
      width: 68,
      height: 68,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            width: 68,
            height: 68,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: const LinearGradient(
                begin: Alignment.topRight,
                end: Alignment.bottomLeft,
                colors: [
                  Color(0xFFF8E7B8),
                  Color(0xFFDFBE75),
                  Color(0xFFC0984A),
                ],
              ),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.25),
                width: 2,
              ),
              boxShadow: [
                BoxShadow(
                  color: AppPalette.gold.withValues(alpha: 0.40),
                  blurRadius: 22,
                  spreadRadius: 1,
                ),
              ],
            ),
            child: Text(
              _initial,
              style: const TextStyle(
                fontFamily: 'Cairo',
                fontSize: 27,
                fontWeight: FontWeight.w900,
                color: _ink,
                height: 1.2,
              ),
            ),
          ),
          Positioned(
            bottom: -1,
            left: -1,
            child: Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: dark ? const Color(0xFF18233A) : Colors.white,
                border: Border.all(color: roleColor, width: 1.5),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.25),
                    blurRadius: 6,
                  ),
                ],
              ),
              child: Icon(_roleIcon, size: 12, color: roleColor),
            ),
          ),
        ],
      ),
    );
  }

  Widget _identity(Color roleColor, bool dark) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(
              _morning ? Icons.wb_sunny_rounded : Icons.nightlight_round,
              size: 14,
              color: AppPalette.gold,
            ),
            const SizedBox(width: 6),
            Text(
              _greeting,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: AppPalette.muted,
              ),
            ),
          ],
        ),
        const SizedBox(height: 3),
        Text(
          name,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 21,
            fontWeight: FontWeight.w900,
            height: 1.25,
            letterSpacing: 0.2,
            color: AppPalette.text,
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            _chip(
              icon: _roleIcon,
              text: role.label,
              color: roleColor,
              dark: dark,
            ),
            _chip(
              icon: Icons.calendar_today_rounded,
              text: _today,
              color: AppPalette.muted,
              dark: dark,
              tinted: false,
            ),
          ],
        ),
      ],
    );
  }

  Widget _chip({
    required IconData icon,
    required String text,
    required Color color,
    required bool dark,
    bool tinted = true,
  }) {
    final bg = tinted
        ? color.withValues(alpha: dark ? 0.16 : 0.12)
        : (dark
              ? Colors.white.withValues(alpha: 0.05)
              : Colors.black.withValues(alpha: 0.035));
    final borderColor = tinted
        ? color.withValues(alpha: 0.45)
        : (dark
              ? Colors.white.withValues(alpha: 0.10)
              : Colors.black.withValues(alpha: 0.06));
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3.5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(30),
        border: Border.all(color: borderColor),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 11, color: color),
          const SizedBox(width: 4),
          Text(
            text,
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w700,
              color: tinted ? color : AppPalette.textSoft,
            ),
          ),
        ],
      ),
    );
  }

  /// سطر حالة المزامنة الحي: بيتحدّث لوحده من [SyncStatus] من غير قراءة سيرفر.
  Widget _syncFooter() {
    final sync = SyncStatus.instance;
    return AnimatedBuilder(
      animation: sync,
      builder: (context, _) {
        late final Color color;
        late final IconData icon;
        late final String text;
        if (sync.rejected > 0) {
          color = AppPalette.red;
          icon = Icons.error_outline_rounded;
          text = 'السيرفر رفض تعديل محفوظ — اضغط للمراجعة';
        } else if (sync.offline) {
          color = AppPalette.orange;
          icon = Icons.cloud_off_rounded;
          text = sync.hasPending
              ? 'أوفلاين • ${_ar(sync.pendingCount)} تعديل محفوظ هيترفع لوحده'
              : 'أوفلاين • كل شغلك بيتحفظ على الجهاز';
        } else if (sync.hasPending) {
          color = AppPalette.gold;
          icon = Icons.cloud_sync_rounded;
          text = 'جاري رفع ${_ar(sync.pendingCount)} تعديل للسيرفر…';
        } else {
          color = AppPalette.green;
          icon = Icons.cloud_done_rounded;
          text = 'متزامن • كل حاجة محفوظة';
        }
        return InkWell(
          onTap: onPendingTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 11),
            child: Row(
              children: [
                Container(
                  width: 7,
                  height: 7,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: color,
                    boxShadow: [
                      BoxShadow(
                        color: color.withValues(alpha: 0.6),
                        blurRadius: 6,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Icon(icon, size: 15, color: color),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    text,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: color,
                    ),
                  ),
                ),
                Icon(
                  Icons.chevron_left_rounded,
                  size: 16,
                  color: AppPalette.muted,
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
