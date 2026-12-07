import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

/// مراحل الشغل مع العميل — مصدر واحد للألوان والأسماء ومنطق الحفظ.
///
/// ١ نيلي: بدأنا الشغل
/// ٢ أصفر: جاري التحضير
/// ٣ بنفسجي: تمت الخياطة
/// ٤ أزرق: تم التخريم وجاهز للتركيب
/// ٥ أخضر: تمت وتم التركيب
/// ٦ رمادي: انتظار (الشغلانة متأجلة/في الانتظار)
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
    started: Color(0xFF31BCEB), // سماوي واضح - بداية الشغل
    preparing: Color(0xFFEAB308), // ذهبي واضح - تجهيز
    sewn: Color(0xFF8B5CF6), // بنفسجي أنيق - خياطة
    drilled: Color(0xFF06B6D4), // فيروزي - جاهز للتركيب
    done: Color(0xFF22C55E), // أخضر نجاح - تم التركيب
    cancelled: Color(0xFF64748B), // رمادي أزرق هادي - انتظار
  };

  static const Map<int, String> labels = {
    started: 'بدأنا الشغل',
    preparing: 'جاري التحضير',
    sewn: 'تمت الخياطة',
    drilled: 'تم التخريم وجاهز للتركيب',
    done: 'تمت وتم التركيب',
    cancelled: 'في الانتظار',
  };

  /// اسم مختصر للأماكن الضيقة (شريط الداشبورد والفلاتر).
  static const Map<int, String> shortLabels = {
    started: 'بدأنا الشغل',
    preparing: 'تحضير',
    sewn: 'تمت الخياطة',
    drilled: 'جاهز للتركيب',
    done: 'تمت',
    cancelled: 'انتظار',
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

/// خطوات الشغل الفعلية لكل عميل.
/// المقاسات إجبارية الأول، والباقي (قص/خياطة/تخريم/تركيب) بأي ترتيب.
class WorkSteps {
  WorkSteps._();

  static const String measured = 'measured';
  static const String cut = 'cut';
  static const String sewn = 'sewn';
  static const String drilled = 'drilled';
  static const String installed = 'installed';

  static const List<String> all = [measured, cut, sewn, drilled, installed];

  static const Map<String, String> labels = {
    measured: 'المقاسات',
    cut: 'قص القماش',
    sewn: 'الخياطة',
    drilled: 'التخريم',
    installed: 'التركيب',
  };

  static const Map<String, IconData> icons = {
    measured: Icons.straighten_rounded,
    cut: Icons.content_cut_rounded,
    sewn: Icons.checkroom_rounded,
    drilled: Icons.hardware_rounded,
    installed: Icons.curtains_rounded,
  };

  static Map<String, bool> fromData(Map<String, dynamic> data) {
    final raw = data['work_steps'];
    if (raw is Map) {
      return {for (final k in all) k: raw[k] == true};
    }
    // توافق قديم: استنتاج من work_stage
    final stage = WorkStage.fromData(data);
    if (WorkStage.isCancelled(stage)) {
      return {for (final k in all) k: false};
    }
    return {
      measured: stage >= WorkStage.started && stage != WorkStage.cancelled
          ? stage >= WorkStage.preparing || stage >= WorkStage.started
          : false,
      cut: stage >= WorkStage.preparing,
      sewn: stage >= WorkStage.sewn,
      drilled: stage >= WorkStage.drilled,
      installed: stage >= WorkStage.done,
    };
  }

  /// توافق قديم أدق: لو مفيش work_steps، نستنتج من المرحلة القديمة.
  static Map<String, bool> fromDataCompat(Map<String, dynamic> data) {
    final raw = data['work_steps'];
    if (raw is Map) {
      return {for (final k in all) k: raw[k] == true};
    }
    final stage = WorkStage.fromData(data);
    if (WorkStage.isCancelled(stage)) {
      return {for (final k in all) k: false};
    }
    switch (stage) {
      case WorkStage.done:
        return {for (final k in all) k: true};
      case WorkStage.drilled:
        return {
          measured: true,
          cut: true,
          sewn: true,
          drilled: true,
          installed: false,
        };
      case WorkStage.sewn:
        return {
          measured: true,
          cut: true,
          sewn: true,
          drilled: false,
          installed: false,
        };
      case WorkStage.preparing:
        return {
          measured: true,
          cut: false,
          sewn: false,
          drilled: false,
          installed: false,
        };
      case WorkStage.started:
      default:
        return {for (final k in all) k: false};
    }
  }

  static bool isDone(Map<String, bool> steps) => steps[installed] == true;
  static bool isMeasured(Map<String, bool> steps) => steps[measured] == true;
  static int doneCount(Map<String, bool> steps) =>
      all.where((k) => steps[k] == true).length;

  /// تحويل مرحلة قديمة (١-٦) إلى خطوات مكافئة، مع الحفاظ على الخطوات
  /// الحالية لما المرحلة تبقى ٦ (انتظار).
  static Map<String, bool> fromStage(int stage, {Map<String, bool>? current}) {
    if (stage == WorkStage.cancelled) {
      return current ?? {for (final k in all) k: false};
    }
    switch (stage) {
      case WorkStage.done:
        return {for (final k in all) k: true};
      case WorkStage.drilled:
        return {
          measured: true,
          cut: true,
          sewn: true,
          drilled: true,
          installed: false,
        };
      case WorkStage.sewn:
        return {
          measured: true,
          cut: true,
          sewn: true,
          drilled: false,
          installed: false,
        };
      case WorkStage.preparing:
        return {
          measured: true,
          cut: false,
          sewn: false,
          drilled: false,
          installed: false,
        };
      case WorkStage.started:
      default:
        return {for (final k in all) k: false};
    }
  }

  /// هل ينفع نبدّل الخطوة دي؟
  static bool canToggle(String key, Map<String, bool> steps) {
    if (key == measured) {
      // مينفعش تشيل المقاسات لو في خطوات تانية متعلّمة
      if (steps[measured] == true) {
        return !all.where((k) => k != measured).any((k) => steps[k] == true);
      }
      return true;
    }
    // باقي الخطوات محتاجة مقاسات الأول
    return steps[measured] == true;
  }

  static Map<String, bool> toggle(String key, Map<String, bool> steps) {
    final next = Map<String, bool>.from(steps);
    next[key] = !(next[key] == true);
    return next;
  }

  /// اشتقاق work_stage القديم للتوافق مع التقارير/الأجندة.
  static int deriveStage(Map<String, bool> steps, {bool waiting = false}) {
    if (waiting) return WorkStage.cancelled;
    if (steps[installed] == true) return WorkStage.done;
    if (steps[drilled] == true) return WorkStage.drilled;
    if (steps[sewn] == true) return WorkStage.sewn;
    if (steps[measured] == true || steps[cut] == true)
      return WorkStage.preparing;
    return WorkStage.started;
  }

  static Map<String, dynamic> updateFields(
    Map<String, bool> steps, {
    bool waiting = false,
    Object? doneAt,
    bool forCreate = false,
  }) {
    final stage = deriveStage(steps, waiting: waiting);
    return {
      ...WorkStage.updateFields(stage, doneAt: doneAt, forCreate: forCreate),
      'work_steps': {for (final k in all) k: steps[k] == true},
      'work_steps_v': 1,
    };
  }
}
