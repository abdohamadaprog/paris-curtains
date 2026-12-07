import 'package:cloud_firestore/cloud_firestore.dart';
import '../theme/admin_lux.dart';
import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/services/sync_status_service.dart';
import '../../../core/utils/responsive.dart';
import '../../auth/admin_auth_service.dart';
import '../services/admin_team_service.dart';

/// الفريق والصلاحيات: إضافة أدمن بإيميله (Gmail) + مراجعة الحسابات والدعوات.
///
/// الأدمن الجديد بيسجّل دخول (أو يعمل حساب جديد) بنفس الإيميل، والتطبيق
/// بيتعرف عليه من `admin_invites/{email}` ويدخله اللوحة بصلاحياته.
class AdminTeamPage extends StatefulWidget {
  const AdminTeamPage({super.key});

  @override
  State<AdminTeamPage> createState() => _AdminTeamPageState();
}

class _AdminTeamPageState extends State<AdminTeamPage> {
  static Color get _bg => AdminLux.bg;
  static Color get _panel => AdminLux.panel;
  static Color get _line => AdminLux.line;
  static Color get _gold => AdminLux.gold;
  static Color get _sky => AdminLux.sky;
  static Color get _violet => AdminLux.violet;
  static Color get _green => AdminLux.green;
  static Color get _muted => AdminLux.muted;
  static Color get _white => AdminLux.text;

  bool _loading = true;
  bool _busy = false;
  List<AdminMember> _admins = const [];
  List<AdminMember> _invites = const [];

  AdminRole get _myRole => AdminAuthService.effectiveRole;

  /// الدور اللي بيتعرض ويتطبق فعلاً (في وضع الأدمن الكامل = صاحب المحل).
  AdminRole _shownRole(AdminRole stored) => AdminAuthService.effective(stored);

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final admins = await AdminTeamService.loadAdmins();
    final invites = await AdminTeamService.loadInvites();
    if (!mounted) return;
    setState(() {
      _admins = admins;
      _invites = invites;
      _loading = false;
    });
  }

  void _snack(String message, Color color) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: _panel,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: BorderSide(color: color.withValues(alpha: 0.4)),
          ),
          content: Text(
            message,
            textDirection: TextDirection.rtl,
            style: TextStyle(fontFamily: 'Cairo', color: _white),
          ),
        ),
      );
  }

  String _roleDesc(AdminRole role) {
    switch (role) {
      case AdminRole.owner:
        return 'كل حاجة: الأسعار والنسخ الاحتياطي وحذف صور المعرض';
      case AdminRole.manager:
        return 'كل شغل العملاء والمعرض، من غير أسعار ولا نسخ ولا حذف صور';
      case AdminRole.worker:
        return 'مقاسات ومراحل الشغل بس، من غير فلوس ولا معرض ولا أسعار';
    }
  }

  Color _roleColor(AdminRole role) {
    switch (role) {
      case AdminRole.owner:
        return _gold;
      case AdminRole.manager:
        return _sky;
      case AdminRole.worker:
        return _green;
    }
  }

  IconData _roleIcon(AdminRole role) {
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
    final role = _myRole;
    final isOwner = role == AdminRole.owner;
    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        backgroundColor: _panel,
        foregroundColor: _white,
        title: Text(
          'الفريق والصلاحيات',
          style: TextStyle(
            fontFamily: 'Cairo',
            fontWeight: FontWeight.w900,
            color: _gold,
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'تحديث',
            onPressed: _loading ? null : _load,
            icon: Icon(Icons.refresh_rounded, color: _muted),
          ),
        ],
      ),
      body: Responsive.center(
        SafeArea(
          child: RefreshIndicator(
            color: _gold,
            onRefresh: _load,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(
                parent: BouncingScrollPhysics(),
              ),
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
              children: [
                _myRoleCard(role, isOwner),
                const SizedBox(height: 16),
                if (isOwner) ...[_inviteButton(), const SizedBox(height: 20)],
                _sectionHeader(
                  'طلبات الأدمن المستنية',
                  Icons.mark_email_unread_rounded,
                  _invites.length,
                ),
                const SizedBox(height: 10),
                if (_loading)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 26),
                    child: Center(child: CircularProgressIndicator()),
                  )
                else if (_invites.isEmpty)
                  _emptyCard('مفيش دعوات مستنية. ضيف أدمن جديد بإيميله.')
                else
                  _card(
                    children: [
                      for (var i = 0; i < _invites.length; i++) ...[
                        if (i > 0) Divider(color: _line, height: 1),
                        _inviteRow(_invites[i], isOwner),
                      ],
                    ],
                  ),
                const SizedBox(height: 22),
                _sectionHeader(
                  'الحسابات المسجّلة',
                  Icons.verified_user_rounded,
                  _admins.length,
                ),
                const SizedBox(height: 10),
                if (_loading)
                  const SizedBox.shrink()
                else if (_admins.isEmpty)
                  _emptyCard(
                    'مفيش حسابات ظاهرة. تأكد إن قواعد Firestore منشورة.',
                  )
                else
                  _card(
                    children: [
                      for (var i = 0; i < _admins.length; i++) ...[
                        if (i > 0) Divider(color: _line, height: 1),
                        _adminRow(_admins[i]),
                      ],
                    ],
                  ),
                const SizedBox(height: 22),
                _howItWorks(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _myRoleCard(AdminRole role, bool isOwner) {
    final color = _roleColor(role);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: AlignmentDirectional.topStart,
          end: AlignmentDirectional.bottomEnd,
          colors: [
            Color.alphaBlend(color.withValues(alpha: 0.10), AdminLux.panel),
            AdminLux.panel,
          ],
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: color.withValues(alpha: 0.45)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: color.withValues(alpha: 0.45)),
                ),
                child: Icon(_roleIcon(role), color: color, size: 24),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'دورك الحالي',
                      style: TextStyle(color: _muted, fontSize: 11.5),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      role.label,
                      style: TextStyle(
                        color: color,
                        fontSize: 17,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            AdminAuthService.fullAdminMode
                ? 'كل الصلاحيات متاحة: المعرض والأسعار والتقارير والنسخ '
                      'الاحتياطي. أي أدمن تضيفه من هنا هيبقى بنفس الصلاحيات.'
                : isOwner
                ? 'كل الصلاحيات متاحة لحسابك، وتقدر تضيف أدمن جديد من هنا.'
                : 'الأدوات زي المعرض والأسعار والتقارير بتظهر حسب الدور.',
            style: TextStyle(
              color: AdminLux.textSoft,
              fontSize: 12,
              height: 1.5,
            ),
          ),
          if (!isOwner) ...[
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: _busy ? null : _restoreOwner,
                style: FilledButton.styleFrom(
                  backgroundColor: _gold,
                  foregroundColor: Colors.black,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                icon: const Icon(Icons.lock_open_rounded, size: 19),
                label: const Text(
                  'أنا صاحب المحل — استعادة كل الصلاحيات',
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12.5),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _inviteButton() {
    return SizedBox(
      width: double.infinity,
      height: 52,
      child: Material(
        color: Colors.transparent,
        child: Ink(
          decoration: BoxDecoration(
            gradient: AppColors.goldGradient,
            borderRadius: BorderRadius.circular(15),
            boxShadow: [
              BoxShadow(
                color: _gold.withValues(alpha: 0.28),
                blurRadius: 14,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(15),
            onTap: _busy ? null : _openAddDialog,
            child: const Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.person_add_alt_1_rounded,
                  color: AppColors.bgDark,
                  size: 21,
                ),
                SizedBox(width: 8),
                Text(
                  'إضافة أدمن بإيميل Gmail',
                  style: TextStyle(
                    color: AppColors.bgDark,
                    fontWeight: FontWeight.w900,
                    fontSize: 14,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _sectionHeader(String title, IconData icon, int count) {
    return Row(
      children: [
        Icon(icon, size: 18, color: _gold),
        const SizedBox(width: 7),
        Text(
          title,
          style: TextStyle(
            color: _white,
            fontSize: 14.5,
            fontWeight: FontWeight.w900,
          ),
        ),
        const SizedBox(width: 7),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 1.5),
          decoration: BoxDecoration(
            color: _gold.withValues(alpha: 0.14),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(
            '$count',
            style: TextStyle(
              color: _gold,
              fontSize: 10.5,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
      ],
    );
  }

  Widget _card({required List<Widget> children}) {
    return Container(
      decoration: BoxDecoration(
        color: _panel,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _line),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(children: children),
    );
  }

  Widget _emptyCard(String text) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 18),
      decoration: BoxDecoration(
        color: _panel,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _line),
      ),
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: TextStyle(color: _muted, fontSize: 12),
      ),
    );
  }

  Widget _roleChip(AdminRole role) {
    final color = _roleColor(role);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.45)),
      ),
      child: Text(
        role.label,
        style: TextStyle(
          color: color,
          fontSize: 10,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }

  Widget _inviteRow(AdminMember member, bool isOwner) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 9, 6, 9),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: _violet.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(11),
            ),
            child: Icon(Icons.mail_outline_rounded, color: _violet, size: 20),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  member.email ?? member.id,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textDirection: TextDirection.ltr,
                  textAlign: TextAlign.start,
                  style: TextStyle(
                    color: _white,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 3),
                Row(
                  children: [
                    _roleChip(_shownRole(member.role)),
                    const SizedBox(width: 6),
                    Text(
                      'مستني أول دخول',
                      style: TextStyle(color: _muted, fontSize: 10),
                    ),
                  ],
                ),
              ],
            ),
          ),
          if (isOwner)
            PopupMenuButton<String>(
              tooltip: 'خيارات',
              color: _panel,
              icon: Icon(Icons.more_vert_rounded, size: 20, color: _muted),
              onSelected: (value) {
                if (value == 'role') _editInviteRole(member);
                if (value == 'delete') _removeInvite(member);
              },
              itemBuilder: (_) => [
                // تحديد الأدوار بيتأجل لحد ما نضيف عمال بصلاحيات محدودة.
                if (!AdminAuthService.fullAdminMode)
                  PopupMenuItem(
                    value: 'role',
                    child: Row(
                      children: [
                        Icon(Icons.swap_horiz_rounded, size: 18, color: _sky),
                        const SizedBox(width: 8),
                        Text('تغيير الدور', style: TextStyle(color: _white)),
                      ],
                    ),
                  ),
                PopupMenuItem(
                  value: 'delete',
                  child: Row(
                    children: [
                      Icon(
                        Icons.delete_outline_rounded,
                        size: 18,
                        color: AppColors.danger,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'إلغاء الدعوة',
                        style: TextStyle(color: AppColors.danger),
                      ),
                    ],
                  ),
                ),
              ],
            )
          else
            const SizedBox(width: 8),
        ],
      ),
    );
  }

  Widget _adminRow(AdminMember member) {
    final isMe = member.id == AdminAuthService.currentUser?.uid;
    final shown = _shownRole(member.role);
    final label = member.email?.isNotEmpty == true
        ? member.email!
        : 'حساب ${member.id.length > 10 ? '${member.id.substring(0, 10)}…' : member.id}';
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 9, 14, 9),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: _roleColor(shown).withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(11),
            ),
            child: Icon(_roleIcon(shown), color: _roleColor(shown), size: 20),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textDirection: TextDirection.ltr,
                  style: TextStyle(
                    color: _white,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 3),
                Row(
                  children: [
                    _roleChip(shown),
                    if (isMe) ...[
                      const SizedBox(width: 6),
                      Text(
                        'إنت',
                        style: TextStyle(color: _green, fontSize: 10),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _howItWorks() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _panel.withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.info_outline_rounded, size: 16, color: _gold),
              const SizedBox(width: 6),
              Text(
                'إزاي الأدمن الجديد يدخل؟',
                style: TextStyle(
                  color: _gold,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            '١) ضيف إيميله من فوق.\n'
            '٢) هو يفتح التطبيق ويعمل حساب بنفس الإيميل (أو يسجّل دخول لو '
            'عنده حساب).\n'
            '٣) أول ما يدخل بالنت، التطبيق بيعرف إنه مدعوّ ويدخله اللوحة '
            '${AdminAuthService.fullAdminMode ? 'بكل الصلاحيات على طول.' : 'بصلاحيات الدور اللي اخترته.'}',
            style: TextStyle(
              color: AdminLux.textSoft,
              fontSize: 11.5,
              height: 1.7,
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _openAddDialog() async {
    final emailController = TextEditingController();
    final formKey = GlobalKey<FormState>();
    var role = AdminRole.owner;

    final draft = await showDialog<_InviteDraft>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => Directionality(
          textDirection: TextDirection.rtl,
          child: AlertDialog(
            backgroundColor: _panel,
            title: Row(
              children: [
                Icon(Icons.person_add_alt_1_rounded, color: _gold, size: 21),
                const SizedBox(width: 8),
                Text(
                  'إضافة أدمن جديد',
                  style: TextStyle(
                    fontFamily: 'Cairo',
                    color: _gold,
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
            content: SizedBox(
              width: 380,
              child: SingleChildScrollView(
                child: Form(
                  key: formKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'اكتب إيميله (Gmail). هو هيعمل حساب بنفس الإيميل أو '
                        'يسجّل دخول، وبعدها بيدخل اللوحة على طول.',
                        style: TextStyle(
                          color: _muted,
                          fontSize: 11.5,
                          height: 1.5,
                        ),
                      ),
                      const SizedBox(height: 14),
                      TextFormField(
                        controller: emailController,
                        keyboardType: TextInputType.emailAddress,
                        textDirection: TextDirection.ltr,
                        textAlign: TextAlign.left,
                        autofocus: true,
                        decoration: InputDecoration(
                          labelText: 'الإيميل',
                          hintText: 'name@gmail.com',
                          filled: true,
                          fillColor: _bg,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide(color: _line),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide(color: _line),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide(color: _gold),
                          ),
                        ),
                        style: TextStyle(color: _white),
                        validator: (value) {
                          final email = (value ?? '').trim();
                          if (email.isEmpty) return 'اكتب الإيميل';
                          if (!email.contains('@') || !email.contains('.')) {
                            return 'الإيميل مش صحيح';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 16),
                      if (!AdminAuthService.fullAdminMode) ...[
                        Text(
                          'الدور',
                          style: TextStyle(
                            color: _white,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 8),
                        for (final option in AdminRole.values)
                          _RoleTile(
                            role: option,
                            selected: role == option,
                            description: _roleDesc(option),
                            color: _roleColor(option),
                            icon: _roleIcon(option),
                            onTap: () => setDialogState(() => role = option),
                          ),
                      ] else
                        Container(
                          padding: const EdgeInsets.all(11),
                          decoration: BoxDecoration(
                            color: _gold.withValues(alpha: 0.08),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: _gold.withValues(alpha: 0.3),
                            ),
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Icon(
                                Icons.workspace_premium_rounded,
                                size: 17,
                                color: _gold,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  'هيتضاف كـ«صاحب المحل» بكل الصلاحيات، '
                                  'زي حسابك بالظبط: يشوف ويعدّل كل حاجة. '
                                  'تحديد صلاحيات محدودة للعمال هييجي بعدين.',
                                  style: TextStyle(
                                    color: AdminLux.textSoft,
                                    fontSize: 11,
                                    height: 1.55,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(),
                child: Text('إلغاء', style: TextStyle(color: _muted)),
              ),
              FilledButton(
                onPressed: () {
                  if (formKey.currentState?.validate() != true) return;
                  Navigator.of(dialogContext).pop(
                    _InviteDraft(
                      email: emailController.text.trim(),
                      role: role,
                    ),
                  );
                },
                style: FilledButton.styleFrom(
                  backgroundColor: _gold,
                  foregroundColor: Colors.black,
                ),
                child: const Text(
                  'إضافة',
                  style: TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
            ],
          ),
        ),
      ),
    );

    Future<void>.delayed(
      const Duration(milliseconds: 500),
      emailController.dispose,
    );

    if (draft == null) return;
    await _invite(draft.email, draft.role);
  }

  Future<void> _invite(String email, AdminRole role) async {
    setState(() => _busy = true);
    try {
      final outcome = await SyncStatus.instance.settle(
        AdminTeamService.invite(email, role),
      );
      if (!mounted) return;
      final key = AdminAuthService.emailKey(email);
      _snack(
        outcome == WriteOutcome.queued
            ? 'الدعوة اتحفظت على الجهاز وهتترفع أول ما النت يرجع.'
            : 'تمت إضافة $key كـ${role.label}. خليه يعمل حساب أو يسجّل '
                  'دخول بنفس الإيميل.',
        _green,
      );
      await _load();
    } on FirebaseException catch (e) {
      _snack(
        e.code == 'permission-denied'
            ? 'مقدرناش نحفظ الدعوة: قواعد Firestore لسه محتاجة تنشر.'
            : 'حصل خطأ في حفظ الدعوة. حاول تاني.',
        AppColors.danger,
      );
    } catch (_) {
      _snack('حصل خطأ غير متوقع. حاول تاني.', AppColors.danger);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _editInviteRole(AdminMember member) async {
    final picked = await showDialog<AdminRole>(
      context: context,
      builder: (dialogContext) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          backgroundColor: _panel,
          title: Text(
            'دور ${member.email ?? member.id}',
            style: TextStyle(fontFamily: 'Cairo', color: _gold, fontSize: 14.5),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final option in AdminRole.values)
                _RoleTile(
                  role: option,
                  selected: member.role == option,
                  description: _roleDesc(option),
                  color: _roleColor(option),
                  icon: _roleIcon(option),
                  onTap: () => Navigator.of(dialogContext).pop(option),
                ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: Text('إلغاء', style: TextStyle(color: _muted)),
            ),
          ],
        ),
      ),
    );
    if (picked == null || picked == member.role) return;
    try {
      await SyncStatus.instance.settle(
        AdminTeamService.updateInviteRole(member.id, picked),
      );
      _snack(
        'اتغيّر دور ${member.email ?? member.id} لـ${picked.label}',
        _green,
      );
      await _load();
    } catch (_) {
      _snack('مقدرناش نغيّر الدور. حاول تاني.', AppColors.danger);
    }
  }

  Future<void> _removeInvite(AdminMember member) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          backgroundColor: _panel,
          title: Text(
            'إلغاء الدعوة؟',
            style: TextStyle(fontFamily: 'Cairo', color: _gold),
          ),
          content: Text(
            '${member.email ?? member.id} مش هيقدر يدخل اللوحة بعد كده.',
            style: TextStyle(color: _white, fontSize: 13, height: 1.6),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: Text('رجوع', style: TextStyle(color: _muted)),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.danger,
                foregroundColor: Colors.white,
              ),
              child: const Text('إلغاء الدعوة'),
            ),
          ],
        ),
      ),
    );
    if (ok != true) return;
    try {
      await SyncStatus.instance.settle(
        AdminTeamService.removeInvite(member.id),
      );
      _snack('اتلغت دعوة ${member.email ?? member.id}', _gold);
      await _load();
    } catch (_) {
      _snack('مقدرناش نلغي الدعوة. حاول تاني.', AppColors.danger);
    }
  }

  Future<void> _restoreOwner() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          backgroundColor: _panel,
          title: Text(
            'استعادة صلاحيات المالك',
            style: TextStyle(fontFamily: 'Cairo', color: _gold),
          ),
          content: Text(
            'الدور الحالي "${_myRole.label}". لو إنت صاحب المحل هنغيّره '
            'لـ"صاحب المحل" وكل الأدوات هترجع تظهر.',
            style: TextStyle(color: _white, fontSize: 13, height: 1.6),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: Text('رجوع', style: TextStyle(color: _muted)),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              style: FilledButton.styleFrom(
                backgroundColor: _gold,
                foregroundColor: Colors.black,
              ),
              child: const Text('استعادة'),
            ),
          ],
        ),
      ),
    );
    if (ok != true) return;
    setState(() => _busy = true);
    try {
      final outcome = await SyncStatus.instance.settle(
        AdminAuthService.setMyRole(AdminRole.owner),
      );
      _snack(
        outcome == WriteOutcome.queued
            ? 'التعديل اتحفظ على الجهاز وهيتطبق أول ما النت يرجع.'
            : 'تم رجوع صلاحيات المالك كاملة',
        _green,
      );
    } on FirebaseException catch (e) {
      _snack(
        e.code == 'permission-denied'
            ? 'مقدرناش نعدّل الدور: قواعد Firestore لسه محتاجة تنشر.'
            : 'حصل خطأ. حاول تاني.',
        AppColors.danger,
      );
    } catch (_) {
      _snack('حصل خطأ. حاول تاني.', AppColors.danger);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }
}

class _InviteDraft {
  const _InviteDraft({required this.email, required this.role});

  final String email;
  final AdminRole role;
}

class _RoleTile extends StatelessWidget {
  const _RoleTile({
    required this.role,
    required this.selected,
    required this.description,
    required this.color,
    required this.icon,
    required this.onTap,
  });

  final AdminRole role;
  final bool selected;
  final String description;
  final Color color;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: selected
            ? color.withValues(alpha: 0.12)
            : AdminLux.bg.withValues(alpha: 0.35),
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: selected ? color.withValues(alpha: 0.7) : AdminLux.line,
                width: selected ? 1.3 : 1,
              ),
            ),
            child: Row(
              children: [
                Icon(icon, size: 18, color: color),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        role.label,
                        style: TextStyle(
                          color: AdminLux.text,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 1),
                      Text(
                        description,
                        style: TextStyle(color: AdminLux.muted, fontSize: 10.5),
                      ),
                    ],
                  ),
                ),
                Icon(
                  selected
                      ? Icons.radio_button_checked_rounded
                      : Icons.radio_button_off_rounded,
                  size: 18,
                  color: selected ? color : AdminLux.muted,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
