import 'package:cloud_firestore/cloud_firestore.dart';

import '../../auth/admin_auth_service.dart';

/// أدمن مسجّل أو دعوة أدمن بالإيميل.
class AdminMember {
  const AdminMember({
    required this.id,
    required this.role,
    required this.isInvite,
    this.email,
  });

  /// الـ UID للحسابات المسجّلة، أو الإيميل للدعوات.
  final String id;
  final AdminRole role;
  final bool isInvite;
  final String? email;
}

/// إدارة فريق الأدمن: دعوة بإيميل Gmail + عرض الحسابات المسجّلة.
///
/// الدعوة بتتحفظ في `admin_invites/{email}`، وأول ما صاحب الإيميل يسجّل
/// دخول (أو يعمل حساب جديد) بيتعرف عليه من الإيميل ويدخل لوحة الإدارة.
class AdminTeamService {
  AdminTeamService._();

  static CollectionReference<Map<String, dynamic>> get _admins =>
      FirebaseFirestore.instance.collection('admins');

  static CollectionReference<Map<String, dynamic>> get _invites =>
      FirebaseFirestore.instance.collection(AdminAuthService.invitesCollection);

  /// الحسابات المسجّلة في `admins`. لو القواعد لسه مش منشورة بترجع فاضية.
  static Future<List<AdminMember>> loadAdmins() async {
    try {
      final snap = await _admins.get();
      final list = [
        for (final doc in snap.docs)
          AdminMember(
            id: doc.id,
            role: AdminAuthService.parseRole(doc.data()['role']),
            isInvite: false,
            email: (doc.data()['email'] as String?)?.trim(),
          ),
      ];
      list.sort((a, b) => a.id.compareTo(b.id));
      return list;
    } on FirebaseException {
      return const [];
    }
  }

  /// الدعوات المستنية في `admin_invites`.
  static Future<List<AdminMember>> loadInvites() async {
    try {
      final snap = await _invites.get();
      final list = [
        for (final doc in snap.docs)
          AdminMember(
            id: doc.id,
            role: AdminAuthService.parseRole(doc.data()['role']),
            isInvite: true,
            email: (doc.data()['email'] as String?)?.trim() ?? doc.id,
          ),
      ];
      list.sort((a, b) => (a.email ?? '').compareTo(b.email ?? ''));
      return list;
    } on FirebaseException {
      return const [];
    }
  }

  /// دعوة أدمن جديد بإيميله. [role] بتحكم اللي هيشوفه في اللوحة.
  static Future<void> invite(String email, AdminRole role) async {
    final key = AdminAuthService.emailKey(email);
    await _invites.doc(key).set({
      'email': key,
      'role': role.name,
      'added_by': AdminAuthService.currentUser?.uid,
      'added_at': FieldValue.serverTimestamp(),
    });
  }

  static Future<void> updateInviteRole(String email, AdminRole role) async {
    final key = AdminAuthService.emailKey(email);
    await _invites.doc(key).update({
      'role': role.name,
      'updated_at': FieldValue.serverTimestamp(),
    });
  }

  static Future<void> removeInvite(String email) async {
    await _invites.doc(AdminAuthService.emailKey(email)).delete();
  }
}
