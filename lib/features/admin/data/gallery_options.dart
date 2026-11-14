import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// مصدر واحد لكل قوائم المعرض: الأقسام، أنواع الإكسسوارات، والأقمشة.
///
/// قبل كده كانت نفس القوائم مكرّرة في الرفع والإدارة والترتيب، وده اللي خلّى
/// الأقسام تختلف بين الصفحات. أي تعديل هنا بيوصل لكل الصفحات مرة واحدة.
///
/// وكمان بقى فيه **أنواع مخصصة**: أي قماش ثقيل/خفيف أو إكسسوار جديد بيتضاف
/// من الشاشة نفسها، بيتحفظ على الجهاز، وبيظهر في كل الصفحات والفلاتر.
class GalleryOptions {
  GalleryOptions._();

  static const String all = 'الكل';
  static const String accessories = 'إكسسوارات';
  static const String other = 'أخرى';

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
    'قطيفة هامر',
    'قطيفة هامر بلس',
    'قطيفة بوليفار',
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

  /// لازم تتنادى مرة قبل ما تعرض القوائم (بتحمّل الأنواع المخصصة).
  static Future<void> ensureLoaded() {
    if (_loaded) return Future<void>.value();
    return _loading ??= _load();
  }

  static Future<void> _load() async {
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
    _loaded = true;
    _loading = null;
    revision.value++;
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

  /// إضافة قماش جديد (تقيل أو خفيف) وحفظه على الجهاز.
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
    return true;
  }

  /// إضافة نوع إكسسوار جديد وحفظه على الجهاز.
  static Future<bool> addAccessoryType(String name) async {
    final value = name.trim();
    if (value.isEmpty) return false;

    await ensureLoaded();

    if (accessoryTypes.contains(value)) return false;

    _customAccessories.add(value);
    await _persistAccessories();
    revision.value++;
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
