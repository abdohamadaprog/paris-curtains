import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../core/constants/app_colors.dart';
import '../../core/theme/app_palette.dart';
import '../admin/screens/admin_dashboard_page.dart';
import 'admin_auth_service.dart';

/// إنشاء حساب أدمن جديد بإيميله (Gmail) بعد ما صاحب المحل يضيفه في
/// "الفريق والصلاحيات". الحساب بيتأكد من الدعوة أول ما يدخل بالنت.
class AdminSignupPage extends StatefulWidget {
  const AdminSignupPage({super.key});

  @override
  State<AdminSignupPage> createState() => _AdminSignupPageState();
}

class _AdminSignupPageState extends State<AdminSignupPage> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();

  bool _busy = false;
  bool _obscure = true;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    if (_formKey.currentState?.validate() != true) return;

    final email = _emailController.text.trim().toLowerCase();
    final password = _passwordController.text;
    final name = _nameController.text.trim();

    setState(() => _busy = true);
    try {
      final credential = await FirebaseAuth.instance
          .createUserWithEmailAndPassword(email: email, password: password);
      if (name.isNotEmpty) {
        await credential.user?.updateDisplayName(name);
      }

      final status = await AdminAuthService.check(refresh: true);
      if (!mounted) return;

      if (status != AdminStatus.admin) {
        await AdminAuthService.signOut();
        if (!mounted) return;
        _showMessage(
          status == AdminStatus.unknown
              ? 'محتاجين نت أول مرة عشان نتأكد من دعوة الأدمن. '
                    'اتصل بالنت وحاول تاني.'
              : 'الإيميل ده مش مضاف كأدمن. خلّي صاحب المحل يضيفه من '
                    '"الفريق والصلاحيات" الأول، وبعدها ادخل عادي.',
        );
        return;
      }

      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute<void>(builder: (_) => const AdminDashboardPage()),
        (route) => false,
      );
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;
      _showMessage(switch (e.code) {
        'email-already-in-use' =>
          'الإيميل ده معمول قبل كده. سجّل دخول عادي، ولو لسه مش مفعّل '
              'كأدمن خلّي صاحب المحل يضيفك.',
        'weak-password' => 'كلمة المرور لازم ٦ حروف على الأقل.',
        'invalid-email' => 'الإيميل مش صحيح.',
        'operation-not-allowed' =>
          'إنشاء الحسابات بالبريد مش مفعّل في Firebase.',
        'network-request-failed' => 'اتأكد من اتصال الإنترنت وحاول تاني.',
        'too-many-requests' => 'محاولات كتيرة. حاول بعد شوية.',
        _ => 'مقدرناش نعمل الحساب. حاول تاني.',
      });
    } catch (_) {
      if (mounted) _showMessage('حصل خطأ غير متوقع. حاول تاني.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message, textDirection: TextDirection.rtl),
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 6),
        ),
      );
  }

  InputDecoration _field({
    required String label,
    required String hint,
    required IconData icon,
    Widget? suffixIcon,
  }) {
    const gold = AppColors.primaryGold;
    OutlineInputBorder border(Color color) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: BorderSide(color: color),
    );
    return InputDecoration(
      labelText: label,
      hintText: hint,
      filled: true,
      fillColor: AppPalette.isDark ? AppColors.glassWhite : Colors.white,
      prefixIcon: Icon(icon, color: gold, size: 20),
      suffixIcon: suffixIcon,
      floatingLabelStyle: const TextStyle(color: gold),
      border: border(gold.withValues(alpha: 0.32)),
      enabledBorder: border(gold.withValues(alpha: 0.32)),
      focusedBorder: border(AppColors.lightGold),
    );
  }

  @override
  Widget build(BuildContext context) {
    final dark = AppPalette.isDark;
    const gold = AppColors.primaryGold;
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: AppPalette.bg,
        appBar: AppBar(
          backgroundColor: AppPalette.panel,
          foregroundColor: AppPalette.text,
          title: Text(
            'تفعيل حساب أدمن',
            style: TextStyle(
              fontFamily: 'Cairo',
              fontWeight: FontWeight.w900,
              color: AppPalette.gold,
            ),
          ),
        ),
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 440),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topRight,
                          end: Alignment.bottomLeft,
                          colors: dark
                              ? const [
                                  AppColors.surfaceDark2,
                                  AppColors.surfaceDark,
                                ]
                              : const [Colors.white, AppColors.bgCreamy],
                        ),
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(
                          color: gold.withValues(alpha: 0.4),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            'أول مرة تدخل؟',
                            style: TextStyle(
                              fontFamily: 'Cairo',
                              fontSize: 18,
                              fontWeight: FontWeight.w900,
                              color: AppPalette.text,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'اعمل حسابك بنفس الإيميل اللي صاحب المحل ضافه، '
                            'وبعدها هتدخل اللوحة بصلاحياتك على طول.',
                            style: TextStyle(
                              color: AppPalette.muted,
                              fontSize: 12,
                              height: 1.6,
                            ),
                          ),
                          const SizedBox(height: 18),
                          Form(
                            key: _formKey,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                TextFormField(
                                  controller: _nameController,
                                  textInputAction: TextInputAction.next,
                                  decoration: _field(
                                    label: 'اسمك (اختياري)',
                                    hint: 'هيظهر في الترحيب',
                                    icon: Icons.person_outline_rounded,
                                  ),
                                  style: TextStyle(color: AppPalette.text),
                                ),
                                const SizedBox(height: 12),
                                TextFormField(
                                  controller: _emailController,
                                  keyboardType: TextInputType.emailAddress,
                                  textDirection: TextDirection.ltr,
                                  textAlign: TextAlign.left,
                                  textInputAction: TextInputAction.next,
                                  decoration: _field(
                                    label: 'البريد الإلكتروني (Gmail)',
                                    hint: 'name@gmail.com',
                                    icon: Icons.alternate_email_rounded,
                                  ),
                                  style: TextStyle(color: AppPalette.text),
                                  validator: (value) {
                                    final email = (value ?? '').trim();
                                    if (email.isEmpty) return 'اكتب الإيميل';
                                    if (!email.contains('@') ||
                                        !email.contains('.')) {
                                      return 'الإيميل مش صحيح';
                                    }
                                    return null;
                                  },
                                ),
                                const SizedBox(height: 12),
                                TextFormField(
                                  controller: _passwordController,
                                  obscureText: _obscure,
                                  textInputAction: TextInputAction.next,
                                  decoration: _field(
                                    label: 'كلمة المرور',
                                    hint: '٦ حروف على الأقل',
                                    icon: Icons.lock_outline_rounded,
                                    suffixIcon: IconButton(
                                      tooltip: _obscure ? 'إظهار' : 'إخفاء',
                                      onPressed: () => setState(
                                        () => _obscure = !_obscure,
                                      ),
                                      icon: Icon(
                                        _obscure
                                            ? Icons.visibility_off_outlined
                                            : Icons.visibility_outlined,
                                        color: gold,
                                      ),
                                    ),
                                  ),
                                  style: TextStyle(color: AppPalette.text),
                                  validator: (value) {
                                    if ((value ?? '').isEmpty) {
                                      return 'اكتب كلمة المرور';
                                    }
                                    if ((value ?? '').length < 6) {
                                      return 'كلمة المرور لازم ٦ حروف على الأقل';
                                    }
                                    return null;
                                  },
                                ),
                                const SizedBox(height: 12),
                                TextFormField(
                                  controller: _confirmController,
                                  obscureText: _obscure,
                                  textInputAction: TextInputAction.done,
                                  onFieldSubmitted: (_) => _submit(),
                                  decoration: _field(
                                    label: 'تأكيد كلمة المرور',
                                    hint: 'اكتبها تاني',
                                    icon: Icons.lock_reset_rounded,
                                  ),
                                  style: TextStyle(color: AppPalette.text),
                                  validator: (value) {
                                    if (value != _passwordController.text) {
                                      return 'كلمتين المرور مش زي بعض';
                                    }
                                    return null;
                                  },
                                ),
                                const SizedBox(height: 18),
                                SizedBox(
                                  height: 52,
                                  child: FilledButton(
                                    onPressed: _busy ? null : _submit,
                                    style: FilledButton.styleFrom(
                                      backgroundColor: gold,
                                      foregroundColor: AppColors.bgDark,
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(14),
                                      ),
                                    ),
                                    child: _busy
                                        ? const SizedBox(
                                            width: 22,
                                            height: 22,
                                            child: CircularProgressIndicator(
                                              strokeWidth: 2.4,
                                              color: AppColors.bgDark,
                                            ),
                                          )
                                        : const Text(
                                            'إنشاء الحساب',
                                            style: TextStyle(
                                              fontSize: 15,
                                              fontWeight: FontWeight.w900,
                                            ),
                                          ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    Container(
                      padding: const EdgeInsets.all(13),
                      decoration: BoxDecoration(
                        color: AppPalette.panel,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: AppPalette.line),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            Icons.lightbulb_outline_rounded,
                            size: 17,
                            color: AppPalette.gold,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'لو الإيميل معمول قبل كده، سجّل دخول عادي من '
                              'شاشة الدخول — مش محتاج تعمل حساب جديد.',
                              style: TextStyle(
                                color: AppPalette.muted,
                                fontSize: 11.5,
                                height: 1.6,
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
        ),
      ),
    );
  }
}
