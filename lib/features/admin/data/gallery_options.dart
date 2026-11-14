import 'package:flutter/material.dart';

/// مصدر واحد لكل قوائم المعرض: الأقسام، أنواع الإكسسوارات، والأقمشة.
///
/// قبل كده كانت نفس القوائم مكرّرة في الرفع والإدارة والترتيب، وده اللي خلّى
/// الأقسام تختلف بين الصفحات. أي تعديل هنا بيوصل لكل الصفحات مرة واحدة.
class GalleryOptions {
  GalleryOptions._();

  static const String all = 'الكل';
  static const String accessories = 'إكسسوارات';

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

  /// أنواع الإكسسوارات (شاملة "الكل" للفلاتر).
  static const List<String> accessoryTypes = [
    all,
    'تراك ويفي',
    'لمامة',
    'شماعات',
    'أربطة',
    'شيالات',
    'قمقم',
    'مواسير',
    'حلقات كبس',
    'أخرى',
  ];

  static const List<String> heavyFabrics = [
    'قطيفة هامر',
    'قطيفة هامر بلس',
    'قطيفة بوليفار',
    'كتان',
    'كتان بلاك اوت',
    'جلد مقلوب',
    'أخرى',
  ];

  static const List<String> lightFabrics = [
    'كتان سادة',
    'كتان مشجر',
    'كتان تركي',
    'أورجانزا',
    'دانتيل',
    'شيفون',
    'أخرى',
  ];

  /// أنواع الإكسسوارات بدون "الكل".
  static List<String> get accessoryTypeValues =>
      accessoryTypes.where((e) => e != all).toList(growable: false);

  static bool isAccessory(String? category) => category == accessories;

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
