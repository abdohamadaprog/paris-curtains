import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

/// مراحل الشغل مع العميل — مصدر واحد للألوان والأسماء ومنطق الحفظ.
///
/// ١ برتقالي دافي: بدأنا الشغل
/// ٢ أصفر: جاري التحضير
/// ٣ بنفسجي: تمت الخياطة
/// ٤ أزرق: تم التخريم وجاهز للتركيب
/// ٥ أخضر: تمت وتم التركيب
/// ٦ رمادي: ملغي (الشغلانة اتلغت)
///
/// المرحلة ٦ مش جزء من مسار الشغل (١ ← ٥): هي حالة نهائية بتتحط على أي
/// عميل في أي وقت، وبترجع منها لأي مرحلة لو العميل غيّر رأيه.
///
/// ملاحظة توافق: قبل كده المراحل كانت ١-٥ (من غير "تمت الخياطة").
/// أي مستند قديم (من غير `stage_schema: 2`) بنحوّل مراحله وقت القراءة:
/// ٣→٤، ٤→٥، ٥→٦، وعند الحفظ بنكتب الشكل الجديد دائمًا.
class WorkStage {
  WorkStage._();

  /// إصدار مخطط المراحل الحالي (بيتحفظ مع كل تحديث لتفادي التباس القديم).
  static const int schemaVersion = 2;

  static const int started = 1;
  static const int preparing = 2;
  static const int sewn = 3;
  static const int drilled = 4;
  static const int done = 5;
  static const int cancelled = 6;

  /// كل المراحل بالترتيب (المسار ثم الإلغاء).
  static const List<int> all = [
    started,
    preparing,
    sewn,
    drilled,
    done,
    cancelled,
  ];

  /// مراحل المسار الطبيعي بس (من غير الإلغاء).
  static const List<int> flow = [started, preparing, sewn, drilled, done];

  static const Map<int, Color> colors = {
    started: Color(0xFFFF8A3D),
    preparing: Color(0xFFFFD43B),
    sewn: Color(0xFFA78BFA),
    drilled: Color(0xFF38BDF8),
    done: Color(0xFF22E58B),
    cancelled: Color(0xFF8E99A8),
  };

  static const Map<int, String> labels = {
    started: 'بدأنا الشغل',
    preparing: 'جاري التحضير',
    sewn: 'تمت الخياطة',
    drilled: 'تم التخريم وجاهز للتركيب',
    done: 'تمت وتم التركيب',
    cancelled: 'ملغي',
  };

  /// اسم مختصر للأماكن الضيقة (شريط الداشبورد والفلاتر).
  static const Map<int, String> shortLabels = {
    started: 'بدأنا الشغل',
    preparing: 'تحضير',
    sewn: 'تمت الخياطة',
    drilled: 'جاهز للتركيب',
    done: 'تمت',
    cancelled: 'ملغي',
  };

  /// الشغلانة اتلغت؟
  static bool isCancelled(int stage) => stage == cancelled;

  /// الشغلانة لسه شغالة (لا خلصت ولا اتلغت)؟
  static bool isOpen(int stage) => stage > 0 && stage < done;

  /// تحويل مرحلة قديمة (مخطط ١: قيم ١-٥) للشكل الجديد (١-٦).
  static int _migrateLegacy(int v) {
    if (v <= 2) return v.clamp(started, preparing);
    if (v == 3) return drilled; // تخريم كان ٣
    if (v == 4) return done; // تمت كان ٤
    return cancelled; // ملغي كان ٥ (وأي قيمة أعلى)
  }

  /// مرحلة العميل من مستنده. العملاء القدام (من غير work_stage) بنحددها من
  /// installation_done: تمت = ٥، وغير كده = ١.
  static int fromData(Map<String, dynamic> data) {
    final raw = data['work_stage'];
    if (raw is num) {
      final v = raw.toInt();
      final schema = data['stage_schema'];
      final isNewSchema = schema is num && schema.toInt() >= schemaVersion;
      if (!isNewSchema) {
        // مستند قديم: حوّل لمخطط ٢ عشان "تمت الخياطة" الجديدة متتلخبطش.
        return _migrateLegacy(v);
      }
      if (v == cancelled) return cancelled;
      if (v >= started && v <= done) return v;
      return v > done ? cancelled : started;
    }
    return data['installation_done'] == true ? done : started;
  }

  /// الحقول اللي بتتكتب في Firestore لما المرحلة تتغيّر.
  /// بنحدّث installation_done كمان عشان الأجندة والتقارير تفضل شغالة.
  ///
  /// - المرحلة ٥ (تمت): installation_done = true ووقت التنفيذ.
  /// - المرحلة ٦ (ملغي): installation_done = false ووقت الإلغاء في
  ///   cancelled_at (عشان العميل الملغي ميتحسبش "تم" ولا "شغال").
  /// - أي مرحلة تانية: بنمسح cancelled_at لو العميل كان ملغي قبل كده.
  ///
  /// [doneAt]: وقت التنفيذ لو عايز تحدده بنفسك (الافتراضي: وقت السيرفر).
  /// [forCreate]: لازم تبقى true لما الحقول رايحة لمستند جديد (`add`)،
  /// لأن `FieldValue.delete()` مينفعش غير مع update/set(merge).
  static Map<String, dynamic> updateFields(
    int stage, {
    Object? doneAt,
    bool forCreate = false,
  }) {
    int s;
    if (stage == cancelled) {
      s = cancelled;
    } else if (stage >= started && stage <= done) {
      s = stage;
    } else {
      s = stage > done ? cancelled : started;
    }
    return {
      'work_stage': s,
      'stage_schema': schemaVersion,
      'installation_done': s == done,
      'installation_done_at': s == done
          ? (doneAt ?? FieldValue.serverTimestamp())
          : null,
      if (s == cancelled)
        'cancelled_at': FieldValue.serverTimestamp()
      else if (!forCreate)
        'cancelled_at': FieldValue.delete(),
    };
  }
}
