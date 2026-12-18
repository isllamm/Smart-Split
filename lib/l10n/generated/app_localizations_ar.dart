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
  String get activeGroups => 'المجموعات النشطة';

  @override
  String get createGroup => 'إنشاء مجموعة';

  @override
  String get loadDemoTrip => 'تحميل رحلة تجريبية';

  @override
  String get emptyGroupsTitle => 'لا توجد مجموعات بعد';

  @override
  String get emptyGroupsSubtitle =>
      'أنشئ مجموعة مصاريف أو حمّل رحلة دهب التجريبية لاستعراض تصفية الديون.';

  @override
  String pendingSyncCount(int count) {
    return '$count في الانتظار';
  }

  @override
  String get syncedLabel => 'محفوظ محلياً';

  @override
  String membersCount(int count) {
    return '$count أعضاء';
  }

  @override
  String expensesCount(int count) {
    return '$count مصاريف';
  }

  @override
  String get groupNameLabel => 'اسم المجموعة';

  @override
  String get currencyLabel => 'العملة';

  @override
  String get yourNameLabel => 'اسمك';

  @override
  String get otherMembersHint =>
      'أسماء الأعضاء الآخرين (مفصولة بفاصلة، مثل: عمر، سارة)';

  @override
  String get create => 'إنشاء';

  @override
  String get cancel => 'إلغاء';

  @override
  String get deleteGroup => 'حذف المجموعة';

  @override
  String get expensesTab => 'المصاريف';

  @override
  String get balancesTab => 'الأرصدة';

  @override
  String inviteCodeLabel(String code) {
    return 'الدعوة: $code';
  }

  @override
  String get addExpense => 'إضافة مصروف';

  @override
  String get addMember => 'إضافة عضو';

  @override
  String get memberNameLabel => 'اسم العضو';

  @override
  String paidByLabel(String name) {
    return 'دفعها $name';
  }

  @override
  String get noExpensesYet =>
      'لا توجد مصاريف بعد. أضف مصروفاً يدوياً أو امسح فاتورة.';

  @override
  String get deleteExpense => 'حذف المصروف';

  @override
  String get expenseTitleLabel => 'عنوان المصروف';

  @override
  String amountLabel(String currency) {
    return 'المبلغ ($currency)';
  }

  @override
  String get categoryLabel => 'الفئة';

  @override
  String get paidByFieldLabel => 'من دفع؟';

  @override
  String get splitTypeLabel => 'طريقة التقسيم';

  @override
  String get splitEqual => 'بالتساوي';

  @override
  String get splitExact => 'مبالغ محددة';

  @override
  String get splitPercentage => 'نسب ٪';

  @override
  String get saveExpense => 'حفظ المصروف';

  @override
  String get catFood => 'طعام';

  @override
  String get catAccommodation => 'إقامة';

  @override
  String get catTransport => 'مواصلات';

  @override
  String get catActivities => 'أنشطة';

  @override
  String get catUtilities => 'فواتير';

  @override
  String get catOther => 'أخرى';

  @override
  String rawDebtsLabel(int count) {
    return 'قبل التبسيط ($count)';
  }

  @override
  String simplifiedDebtsLabel(int count) {
    return 'بعد التبسيط ($count)';
  }

  @override
  String transfersReducedBadge(int percent) {
    return 'تقليل التحويلات $percent٪ بخوارزمية Minimum Cash Flow';
  }

  @override
  String get markSettled => 'تأكيد السداد';

  @override
  String get settledHistoryTitle => 'سجل التسويات';

  @override
  String get allSettledTitle => 'الحسابات متصفية بالكامل!';

  @override
  String get allSettledSubtitle => 'صافي رصيد كل عضو في المجموعة يساوي صفراً.';

  @override
  String get settlementRecorded => 'تم حفظ التسوية محلياً في Drift';

  @override
  String get paysLabel => 'يحوّل إلى';

  @override
  String get totalSpentLabel => 'إجمالي الصرف';

  @override
  String get groupNotFound => 'المجموعة غير موجودة';

  @override
  String get routePlaceholderTitle => 'قريباً في المرحلة القادمة';

  @override
  String get backToDashboard => 'العودة للرئيسية';

  @override
  String get receiptScannerTitle => 'ماسح الفواتير بالذكاء الاصطناعي';

  @override
  String get scannerSubtitle =>
      'صوّر الفاتورة أو اختارها لاستخراج الأصناف والضريبة والخدمة عبر Gemini 4 Hydrogen Edge Function.';

  @override
  String get captureReceiptCamera => 'تصوير الفاتورة';

  @override
  String get pickReceiptGallery => 'اختيار من المعرض';

  @override
  String get trySampleReceipt => 'تجربة فاتورة نموذجية';

  @override
  String get scanningReceiptMessage =>
      'جاري تحليل الفاتورة عبر Gemini 4 Hydrogen...';

  @override
  String get demoFixtureBadge => 'فاتورة نموذجية · عرض أوفلاين';

  @override
  String get splitCanvasTitle => 'تقسيم الفاتورة التفاعلي';

  @override
  String aiConfidenceBadge(int percent) {
    return 'Gemini 4 Hydrogen · دقة $percent٪';
  }

  @override
  String get subtotalMismatchWarning =>
      'المجموع الفرعي المقروء يختلف عن مجموع الأصناف. تم إعادة الحساب تلقائياً من الأصناف القابلة للتعديل.';

  @override
  String get tapOrDragHint =>
      'اضغط على الصنف لتعيينه للعضو المحدد، أو اسحبه على كارت العضو، أو اضغط على الكل.';

  @override
  String get splitAll => 'على الكل';

  @override
  String get unassignedLabel => 'غير معيّن';

  @override
  String get includeTaxLabel => 'الضريبة';

  @override
  String get includeServiceLabel => 'الخدمة';

  @override
  String get discountLabel => 'الخصم';

  @override
  String get receiptTotalLabel => 'إجمالي الفاتورة';

  @override
  String get invariantOkLabel =>
      'تطابق ١٠٠٪: مجموع الأنصبة يساوي الإجمالي (فرق 0.00)';

  @override
  String get invariantWarnLabel =>
      'عيّن كل الأصناف ليتطابق مجموع الأنصبة بدون فرق';

  @override
  String get confirmSplitButton => 'حفظ التقسيم في المجموعة';

  @override
  String get editItemTitle => 'تعديل صنف الفاتورة';

  @override
  String get itemNameLabel => 'اسم الصنف';

  @override
  String itemPriceLabel(String currency) {
    return 'إجمالي الصنف ($currency)';
  }

  @override
  String get saveChanges => 'حفظ التعديل';

  @override
  String get splitSavedMessage =>
      'تم حفظ الفاتورة المفصّلة محلياً في Drift و Outbox';
}
