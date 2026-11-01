import 'package:flutter/material.dart';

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

  const HelpTopic({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.description,
    this.steps = const [],
    this.tip,
    this.icon = Icons.help_outline_rounded,
    this.accentColor,
  });
}

