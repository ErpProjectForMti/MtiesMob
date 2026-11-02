import 'package:flutter/material.dart';
import 'app_help_registry.dart';

/// نموذج بيانات عنصر المساعدة والدليل الإرشادي الميداني
class HelpTopic {
  final String id;
  final String title;
  final String subtitle;
  final String description;
  final List<String> steps;
  final String? tip;
  final IconData icon;
  final Color? accentColor;

  /// رقم التبويب في الشاشة الرئيسية (0 إلى 19)
  final int? targetTabIndex;

  /// اسم المسار أو المعرف الخاص بالصفحات أو النوافذ غير المبوبة
  /// أمثلة: 'profile', 'sync_center', 'security_settings', 'global_search'
  final String? targetRouteName;

  /// نص الزر التفاعلي للانتقال إلى الصفحة
  final String? actionButtonLabel;

  /// اسم الوجهة المختصر باللغة العربية
  final String? targetName;

  const HelpTopic({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.description,
    this.steps = const [],
    this.tip,
    this.icon = Icons.help_outline_rounded,
    this.accentColor,
    this.targetTabIndex,
    this.targetRouteName,
    this.actionButtonLabel,
    this.targetName,
  });

  /// هل يحتوي الموضوع على وجهة انتقال مباشرة؟
  bool get hasNavigationTarget =>
      targetTabIndex != null || targetRouteName != null;

  /// تنفيذ الانتقال الفوري إلى الصفحة المشروحة
  void navigateToTarget(BuildContext context) {
    AppHelpRegistry.navigateToTopic(context, this);
  }
}
