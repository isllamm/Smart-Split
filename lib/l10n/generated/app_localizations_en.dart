// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Smart Split';

  @override
  String get appTagline =>
      'Offline-First AI Receipt Splitting & Debt Simplification';

  @override
  String get groups => 'Groups';

  @override
  String get scanReceipt => 'Scan Receipt (AI)';

  @override
  String get settleUp => 'Settle Up';

  @override
  String get analytics => 'Analytics';

  @override
  String get netBalance => 'Net Balance';

  @override
  String get owedToYou => 'Owed to you';

  @override
  String get youOwe => 'You owe';

  @override
  String get themeLight => 'Light Mode';

  @override
  String get themeDark => 'Dark Mode';

  @override
  String get languageToggle => 'العربية';

  @override
  String get phase1StatusTitle => 'Phase 1: Foundation & Financial Core';

  @override
  String get phase1StatusSubtitle =>
      'Pure Dart Money · Largest Remainder · Minimum Cash Flow';

  @override
  String get invariantVerified => 'Invariant Verified: 0.00 minor-unit drift';

  @override
  String get sampleSimplificationTitle => 'Live Debt Simplification Demo';

  @override
  String get sampleSimplificationSubtitle =>
      '4 members reduced to minimum transfers';

  @override
  String get paysLabel => 'pays';

  @override
  String get routePlaceholderTitle => 'Coming in Upcoming Phase';

  @override
  String get backToDashboard => 'Back to Dashboard';
}
