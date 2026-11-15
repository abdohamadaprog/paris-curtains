import 'dart:async';
import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/services/sync_status_service.dart';

/// مصدر واحد لكل قوائم المعرض: الأقسام، أنواع الإكسسوارات، والأقمشة.
///
/// قبل كده كانت نفس القوائم مكرّرة في الرفع والإدارة والترتيب، وده اللي خلّى
/// الأقسام تختلف بين الصفحات. أي تعديل هنا بيوصل لكل الصفحات مرة واحدة.
///
/// وكمان بقى فيه **أنواع مخصصة**: أي قماش ثقيل/خفيف أو إكسسوار جديد بيتضاف
/// من الشاشة نفسها، بيتحفظ على الجهاز **وعلى السحابة** (public_config/gallery_types)،
/// فبيظهر على كل الأجهزة ويفضل موجود بعد تحديث التطبيق أو تغيير الموبايل.
class GalleryOptions {
  GalleryOptions._();

  static const String all = 'الكل';
  static const String accessories = 'إكسسوارات';
  static const String other = 'أخرى';

  /// مكان الأنواع المخصصة على السحابة (قراءة عامة، كتابة للأدمن).
  static const String cloudDocId = 'gallery_types';

  /// أقسام المعرض الرئيسية (شاملة "الكل" و"إكسسوارات").
  static const List<String> categories = [
    all,
    'ويفي',
    'دابل ويفي',
    'حلقات كبس ومواسير',
    'بلتكانة',
    accessories,
  ];

  /// الأقسام اللي المستخدم بيختار منها وقت الرفع.
  static const List<String> curtainCategories = [
    'ويفي',
    'دابل ويفي',
    'حلقات كبس ومواسير',
    'بلتكانة',
  ];

  static const List<String> _defaultAccessoryTypes = [
    'تراك ويفي',
    'لمامة',
    'شماعات',
    'أربطة',
    'شيالات',
    'قمقم',
    'مواسير',
    'حلقات كبس',
  ];

  static const List<String> _defaultHeavyFabrics = [
    'قطيفة بوليفار',
    'قطيفة هامر',
    'قطيفة هامر بلس',
    'كتان',
    'كتان بلاك اوت',
    'جلد مقلوب',
  ];

  static const List<String> _defaultLightFabrics = [
    'كتان سادة',
    'كتان مشجر',
    'كتان تركي',
    'أورجانزا',
    'دانتيل',
    'شيفون',
  ];

  static const String _fabricsPrefsKey = 'gallery_custom_fabrics_v1';
  static const String _accessoriesPrefsKey = 'gallery_custom_accessories_v1';

  static final List<String> _customHeavy = [];
  static final List<String> _customLight = [];
  static final List<String> _customAccessories = [];

  /// بيتغيّر لما نوع جديد يتضاف، عشان الصفحات المفتوحة تعيد البناء.
  static final ValueNotifier<int> revision = ValueNotifier<int>(0);

  static bool _loaded = false;
  static Future<void>? _loading;
  static StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? _cloudSub;

  /// أقصى وقت نستنى فيه السحابة أول مرة. بعدها بنكمّل بالنسخة المحلية
  /// (الشغل مايقفش لو النت بطيء أو مقطوع).
  static const Duration _cloudWait = Duration(milliseconds: 900);

  static DocumentReference<Map<String, dynamic>>? get _cloudDoc {
    try {
      return FirebaseFirestore.instance
          .collection('public_config')
          .doc(cloudDocId);
    } catch (_) {
      return null;
    }
  }

  /// لازم تتنادى مرة قبل ما تعرض القوائم (بتحمّل الأنواع المخصصة).
  static Future<void> ensureLoaded() {
    if (_loaded) return Future<void>.value();
    return _loading ??= _load();
  }

  static Future<void> _load() async {
    await _loadLocal();
    _loaded = true;

    // مزامنة السحابة (قراءة + سماع للتغييرات). أي فشل هنا مايوقفش التطبيق.
    try {
      await _syncFromCloud();
    } catch (error) {
      debugPrint('Gallery options cloud unavailable: $error');
    }
    try {
      _listenCloud();
    } catch (error) {
      debugPrint('Gallery options listener failed: $error');
    }

    _loading = null;
    revision.value++;
  }

  /// قراءة الأنواع المخصصة من نسخة الجهاز (بتشتغل من غير نت فورًا).
  static Future<void> _loadLocal() async {
    try {
      final prefs = await SharedPreferences.getInstance();

      final fabricsRaw = prefs.getString(_fabricsPrefsKey);
      if (fabricsRaw != null && fabricsRaw.isNotEmpty) {
        final decoded = jsonDecode(fabricsRaw);
        if (decoded is Map) {
          _customHeavy.addAll(_stringList(decoded['heavy']));
          _customLight.addAll(_stringList(decoded['light']));
        }
      }

      final accessoriesRaw = prefs.getString(_accessoriesPrefsKey);
      if (accessoriesRaw != null && accessoriesRaw.isNotEmpty) {
        final decoded = jsonDecode(accessoriesRaw);
        if (decoded is List) {
          _customAccessories.addAll(_stringList(decoded));
        }
      }
    } catch (error) {
      debugPrint('Failed to load custom gallery options: $error');
    }
  }

  static List<String> _stringList(Object? value) {
    if (value is! List) return const [];
    return value
        .map((item) => item?.toString().trim() ?? '')
        .where((item) => item.isNotEmpty)
        .toList();
  }

  /// دمج الافتراضي مع المخصص بدون تكرار، مع تثبيت "أخرى" في الآخر.
  static List<String> _merge(List<String> defaults, List<String> custom) {
    final seen = <String>{...defaults, all, other};
    final result = <String>[...defaults];
    for (final item in custom) {
      final value = item.trim();
      if (value.isEmpty || value == all || value == other) continue;
      if (seen.add(value)) result.add(value);
    }
    return result;
  }

  /// أنواع الإكسسوارات (شاملة "الكل" للفلاتر + المخصصة).
  static List<String> get accessoryTypes => [
    all,
    ..._merge(_defaultAccessoryTypes, _customAccessories),
    other,
  ];

  static List<String> get heavyFabrics => [
    ..._merge(_defaultHeavyFabrics, _customHeavy),
    other,
  ];

  static List<String> get lightFabrics => [
    ..._merge(_defaultLightFabrics, _customLight),
    other,
  ];

  /// أنواع الإكسسوارات بدون "الكل".
  static List<String> get accessoryTypeValues =>
      accessoryTypes.where((e) => e != all).toList(growable: false);

  /// هل القيمة دي من الأنواع الافتراضية (مش مخصصة)؟
  static bool isDefaultAccessoryType(String value) =>
      _defaultAccessoryTypes.contains(value) || value == other;

  static bool isDefaultFabric(String value, {required bool heavy}) =>
      (heavy ? _defaultHeavyFabrics : _defaultLightFabrics).contains(value) ||
      value == other;

  /// إضافة قماش جديد (تقيل أو خفيف): بيتحفظ على الجهاز وعلى السحابة،
  /// فبيظهر على كل الأجهزة ويفضل بعد تحديث التطبيق.
  /// بيرجع false لو الاسم فاضي أو موجود بالفعل.
  static Future<bool> addFabric({
    required String name,
    required bool heavy,
  }) async {
    final value = name.trim();
    if (value.isEmpty) return false;

    await ensureLoaded();

    final current = heavy ? heavyFabrics : lightFabrics;
    if (current.contains(value)) return false;

    (heavy ? _customHeavy : _customLight).add(value);
    await _persistFabrics();
    revision.value++;
    unawaited(_pushFabricsToCloud());
    return true;
  }

  /// إضافة نوع إكسسوار جديد: بيتحفظ على الجهاز وعلى السحابة.
  static Future<bool> addAccessoryType(String name) async {
    final value = name.trim();
    if (value.isEmpty) return false;

    await ensureLoaded();

    if (accessoryTypes.contains(value)) return false;

    _customAccessories.add(value);
    await _persistAccessories();
    revision.value++;
    unawaited(_pushAccessoriesToCloud());
    return true;
  }

  static Future<void> _persistFabrics() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _fabricsPrefsKey,
        jsonEncode({'heavy': _customHeavy, 'light': _customLight}),
      );
    } catch (error) {
      debugPrint('Failed to save custom fabrics: $error');
    }
  }

  static Future<void> _persistAccessories() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _accessoriesPrefsKey,
        jsonEncode(_customAccessories),
      );
    } catch (error) {
      debugPrint('Failed to save custom accessory types: $error');
    }
  }

  // ============================ مزامنة السحابة ============================
  //
  // الأنواع المخصصة متخزّنة في public_config/gallery_types:
  //   custom_heavy       [أسماء الأقمشة الثقيلة المضافة]
  //   custom_light       [أسماء الأقمشة الخفيفة المضافة]
  //   custom_accessories [أنواع الإكسسوارات المضافة]
  //
  // القواعد: قراءة للجميع وكتابة للأدمن فقط، فمفيش أي بيانات حساسة هنا.
  // الدمج "اتحاد" (union) عشان مفيش إضافة تضيع من أي جهاز، والقيمة اللي
  // على الجهاز بتترفع لوحدها لو كانت لسه مرفعتش.

  /// أول تحميل: بنقرأ السحابة (بحد أقصى [_cloudWait])، ولو المستند مش موجود
  /// بنرفع اللي على الجهاز عشان يبدأ من عنده.
  static Future<void> _syncFromCloud() async {
    final doc = _cloudDoc;
    if (doc == null) return;

    final snap = await doc.get().timeout(_cloudWait);
    if (!snap.exists) {
      await _seedCloud(doc);
      return;
    }

    final data = snap.data() ?? const <String, dynamic>{};
    await _applyCloud(data);

    // لو الجهاز فيه أنواع السحابة ماشافتهاش (إضافة حصلت وإنت أوفلاين)
    // بنرفعها لوحدها من غير ما نستنى.
    unawaited(_healCloud(doc, data));
  }

  /// سماع مباشر لتغييرات السحابة: أي نوع تضيفه من جهاز تاني يظهر هنا فورًا
  /// من غير ما تقفل التطبيق.
  static void _listenCloud() {
    if (_cloudSub != null) return;
    final doc = _cloudDoc;
    if (doc == null) return;

    _cloudSub = doc.snapshots().listen(
      (snap) {
        if (!snap.exists) return;
        unawaited(_applyCloud(snap.data() ?? const <String, dynamic>{}));
      },
      onError: (Object error) {
        debugPrint('Gallery options cloud stream error: $error');
      },
    );
  }

  /// دمج اللي جاي من السحابة في نسخة الجهاز.
  static Future<void> _applyCloud(Map<String, dynamic> data) async {
    var changed = false;
    changed = _mergeCloudList(_customHeavy, data['custom_heavy']) || changed;
    changed = _mergeCloudList(_customLight, data['custom_light']) || changed;
    changed =
        _mergeCloudList(_customAccessories, data['custom_accessories']) ||
        changed;

    if (!changed) return;

    await _persistFabrics();
    await _persistAccessories();
    revision.value++;
  }

  static bool _mergeCloudList(List<String> target, Object? raw) {
    var changed = false;
    for (final value in _stringList(raw)) {
      if (value == all || value == other) continue;
      if (!target.contains(value)) {
        target.add(value);
        changed = true;
      }
    }
    return changed;
  }

  /// أول مرة: بنرفع اللي على الجهاز للسحابة.
  ///
  /// بنرفع الحقول اللي فيها بيانات بس، عشان لو جهاز تاني أنشأ المستند في نفس
  /// اللحظة مايحصلش استبدال لقائمة فاضية فوق قائمته (واللي ضاع بيترجع
  /// لوحده من [_healCloud] في أول تحميل).
  static Future<void> _seedCloud(
    DocumentReference<Map<String, dynamic>> doc,
  ) async {
    final payload = <String, dynamic>{};
    if (_customHeavy.isNotEmpty) payload['custom_heavy'] = [..._customHeavy];
    if (_customLight.isNotEmpty) payload['custom_light'] = [..._customLight];
    if (_customAccessories.isNotEmpty) {
      payload['custom_accessories'] = [..._customAccessories];
    }
    if (payload.isEmpty) return;
    payload['updated_at'] = FieldValue.serverTimestamp();

    try {
      await SyncStatus.instance.settle(
        doc.set(payload, SetOptions(merge: true)),
      );
    } catch (error) {
      debugPrint('Failed to seed gallery options: $error');
    }
  }

  /// رفع أي أنواع موجودة على الجهاز ومش موجودة في السحابة.
  static Future<void> _healCloud(
    DocumentReference<Map<String, dynamic>> doc,
    Map<String, dynamic> data,
  ) async {
    final missingHeavy = _missingInCloud(_customHeavy, data['custom_heavy']);
    final missingLight = _missingInCloud(_customLight, data['custom_light']);
    final missingAccessories = _missingInCloud(
      _customAccessories,
      data['custom_accessories'],
    );
    if (missingHeavy.isEmpty &&
        missingLight.isEmpty &&
        missingAccessories.isEmpty) {
      return;
    }

    final payload = <String, dynamic>{
      'updated_at': FieldValue.serverTimestamp(),
    };
    if (missingHeavy.isNotEmpty) {
      payload['custom_heavy'] = FieldValue.arrayUnion(missingHeavy);
    }
    if (missingLight.isNotEmpty) {
      payload['custom_light'] = FieldValue.arrayUnion(missingLight);
    }
    if (missingAccessories.isNotEmpty) {
      payload['custom_accessories'] = FieldValue.arrayUnion(missingAccessories);
    }

    try {
      await SyncStatus.instance.settle(
        doc.set(payload, SetOptions(merge: true)),
      );
    } catch (error) {
      debugPrint('Failed to sync gallery options: $error');
    }
  }

  static List<String> _missingInCloud(List<String> local, Object? raw) {
    final cloud = _stringList(raw).toSet();
    return local.where((value) => !cloud.contains(value)).toList();
  }

  static Future<void> _pushFabricsToCloud() async {
    final doc = _cloudDoc;
    if (doc == null) return;

    final payload = <String, dynamic>{
      'updated_at': FieldValue.serverTimestamp(),
    };
    if (_customHeavy.isNotEmpty) {
      payload['custom_heavy'] = FieldValue.arrayUnion([..._customHeavy]);
    }
    if (_customLight.isNotEmpty) {
      payload['custom_light'] = FieldValue.arrayUnion([..._customLight]);
    }

    try {
      await SyncStatus.instance.settle(
        doc.set(payload, SetOptions(merge: true)),
      );
    } catch (error) {
      debugPrint('Failed to push fabrics to cloud: $error');
    }
  }

  static Future<void> _pushAccessoriesToCloud() async {
    final doc = _cloudDoc;
    if (doc == null) return;

    try {
      await SyncStatus.instance.settle(
        doc.set({
          'custom_accessories': FieldValue.arrayUnion([
            ..._customAccessories,
          ]),
          'updated_at': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true)),
      );
    } catch (error) {
      debugPrint('Failed to push accessories to cloud: $error');
    }
  }

  static bool isAccessory(String? category) => category == accessories;

  /// قائمة آمنة للـ Dropdown: بتضم القيمة الحالية حتى لو مش موجودة في القائمة
  /// (مثلًا صورة قديمة بنوع اتشال من الجهاز).
  static List<String> withCurrent(List<String> items, String? current) {
    final value = current?.trim() ?? '';
    if (value.isEmpty || items.contains(value)) return items;
    return [...items, value];
  }

  static IconData categoryIcon(String category) {
    switch (category) {
      case 'ويفي':
        return Icons.waves_rounded;
      case 'دابل ويفي':
        return Icons.layers_rounded;
      case 'حلقات كبس ومواسير':
        return Icons.circle_outlined;
      case 'بلتكانة':
        return Icons.window_rounded;
      case accessories:
        return Icons.category_rounded;
      case all:
        return Icons.apps_rounded;
      default:
        return Icons.curtains_rounded;
    }
  }

  /// وصف قصير يظهر تحت اسم القسم.
  static String categoryLabel(String category) {
    switch (category) {
      case 'ويفي':
        return 'ستارة ويفي';
      case 'دابل ويفي':
        return 'دابل ويفي';
      case 'حلقات كبس ومواسير':
        return 'كبس ومواسير';
      case 'بلتكانة':
        return 'بلتكانة';
      case accessories:
        return 'إكسسوارات';
      default:
        return category;
    }
  }
}
