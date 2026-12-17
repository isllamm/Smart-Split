// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Arabic (`ar`).
class AppLocalizationsAr extends AppLocalizations {
  AppLocalizationsAr([String locale = 'ar']) : super(locale);

  @override
  String get appTitle => 'سمارت سبليت';

  @override
  String get appTagline =>
      'تقسيم الفواتير بالذكاء الاصطناعي وتصفية الديون أوفلاين';

  @override
  String get groups => 'المجموعات';

  @override
  String get scanReceipt => 'مسح فاتورة (AI)';

  @override
  String get settleUp => 'تصفية الديون';

  @override
  String get analytics => 'الإحصائيات';

  @override
  String get netBalance => 'صافي الرصيد';

  @override
  String get owedToYou => 'ليك فلوس';

  @override
  String get youOwe => 'عليك فلوس';

  @override
  String get themeLight => 'الوضع الفاتح';

  @override
  String get themeDark => 'الوضع الداكن';

  @override
  String get languageToggle => 'English';

  @override
  String get phase1StatusTitle => 'المرحلة ١: الأساس والمحرك المالي';

  @override
  String get phase1StatusSubtitle =>
      'دقة Money الصحيحة · Largest Remainder · Minimum Cash Flow';

  @override
  String get invariantVerified => 'تم التحقق: صفر فرق قروش (0.00)';

  @override
  String get sampleSimplificationTitle => 'عرض حي لتصفية الديون';

  @override
  String get sampleSimplificationSubtitle =>
      'تقليص تحويلات ٤ أعضاء لأقل عدد ممكن';

  @override
  String get paysLabel => 'يحوّل إلى';

  @override
  String get routePlaceholderTitle => 'قريباً في المرحلة القادمة';

  @override
  String get backToDashboard => 'العودة للرئيسية';
}
