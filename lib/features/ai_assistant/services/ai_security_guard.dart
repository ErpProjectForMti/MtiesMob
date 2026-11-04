class AiSecurityGuard {
  // الكلمات المفتاحية الحساسة التي يُنصح بتنبيه المستخدم بشأنها محلياً
  static final RegExp _sensitivePattern = RegExp(
    r'(سورس كود|كود النظام|كود الفلاتر|كود الباك|connection string|password|باسورد قاعدة البيانات|رواتب الموظفين|مرتبات الموظفين|api key|secret key)',
    caseSensitive: false,
  );

  /// فحص ما إذا كان النص يحتوي على محتوى حساس
  static bool containsSensitiveKeywords(String text) {
    return _sensitivePattern.hasMatch(text);
  }

  /// رسالة تنبيه محلية
  static const String localWarningMessage =
      'تنبيه: تنص سياسة أمان MTI على حظر مشاركة أو طلب الكود المصدري، أو كلمات المرور، أو بيانات الرواتب وأسرار الشركة عبر الشات.';
}

