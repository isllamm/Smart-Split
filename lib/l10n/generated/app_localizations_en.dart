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
  String get activeGroups => 'Active Groups';

  @override
  String get createGroup => 'Create Group';

  @override
  String get loadDemoTrip => 'Load Sample Trip';

  @override
  String get emptyGroupsTitle => 'No groups yet';

  @override
  String get emptyGroupsSubtitle =>
      'Create an expense group or load the sample Dahab trip to explore live debt simplification.';

  @override
  String pendingSyncCount(int count) {
    return '$count queued';
  }

  @override
  String get syncedLabel => 'Local SSOT';

  @override
  String membersCount(int count) {
    return '$count members';
  }

  @override
  String expensesCount(int count) {
    return '$count expenses';
  }

  @override
  String get groupNameLabel => 'Group Name';

  @override
  String get currencyLabel => 'Currency';

  @override
  String get yourNameLabel => 'Your Name';

  @override
  String get otherMembersHint =>
      'Other members (comma-separated, e.g. Omar, Sara)';

  @override
  String get create => 'Create';

  @override
  String get cancel => 'Cancel';

  @override
  String get deleteGroup => 'Delete Group';

  @override
  String get expensesTab => 'Expenses';

  @override
  String get balancesTab => 'Balances';

  @override
  String inviteCodeLabel(String code) {
    return 'Invite: $code';
  }

  @override
  String get addExpense => 'Add Expense';

  @override
  String get addMember => 'Add Member';

  @override
  String get memberNameLabel => 'Member Name';

  @override
  String paidByLabel(String name) {
    return 'Paid by $name';
  }

  @override
  String get noExpensesYet =>
      'No expenses recorded yet. Add one manually or scan a receipt.';

  @override
  String get deleteExpense => 'Delete Expense';

  @override
  String get expenseTitleLabel => 'Expense Title';

  @override
  String amountLabel(String currency) {
    return 'Amount ($currency)';
  }

  @override
  String get categoryLabel => 'Category';

  @override
  String get paidByFieldLabel => 'Paid By';

  @override
  String get splitTypeLabel => 'Split Method';

  @override
  String get splitEqual => 'Equal';

  @override
  String get splitExact => 'Exact';

  @override
  String get splitPercentage => 'Percent %';

  @override
  String get saveExpense => 'Save Expense';

  @override
  String get catFood => 'Food';

  @override
  String get catAccommodation => 'Stay';

  @override
  String get catTransport => 'Transport';

  @override
  String get catActivities => 'Activities';

  @override
  String get catUtilities => 'Bills';

  @override
  String get catOther => 'Other';

  @override
  String rawDebtsLabel(int count) {
    return 'Raw ($count)';
  }

  @override
  String simplifiedDebtsLabel(int count) {
    return 'Simplified ($count)';
  }

  @override
  String transfersReducedBadge(int percent) {
    return '$percent% fewer transfers via Minimum Cash Flow';
  }

  @override
  String get markSettled => 'Mark Settled';

  @override
  String get settledHistoryTitle => 'Recorded Settlements';

  @override
  String get allSettledTitle => 'All Settled Up!';

  @override
  String get allSettledSubtitle =>
      'Every member\'s net balance in this group is zero.';

  @override
  String get settlementRecorded => 'Settlement saved locally in Drift';

  @override
  String get paysLabel => 'pays';

  @override
  String get totalSpentLabel => 'Total spent';

  @override
  String get groupNotFound => 'Group not found';

  @override
  String get routePlaceholderTitle => 'Coming in Upcoming Phase';

  @override
  String get backToDashboard => 'Back to Dashboard';

  @override
  String get receiptScannerTitle => 'AI Receipt Scanner';

  @override
  String get scannerSubtitle =>
      'Capture or upload a receipt to extract items, tax, and service via Gemini 4 Hydrogen Edge Function.';

  @override
  String get captureReceiptCamera => 'Capture Photo';

  @override
  String get pickReceiptGallery => 'Choose from Gallery';

  @override
  String get trySampleReceipt => 'Try Sample Bilingual Receipt';

  @override
  String get scanningReceiptMessage =>
      'Parsing receipt with Gemini 4 Hydrogen...';

  @override
  String get demoFixtureBadge => 'Sample Receipt · Offline Demo';

  @override
  String get splitCanvasTitle => 'Interactive Split Canvas';

  @override
  String aiConfidenceBadge(int percent) {
    return 'Gemini 4 Hydrogen · $percent% confidence';
  }

  @override
  String get subtotalMismatchWarning =>
      'Reported subtotal differed from extracted items. Totals are recalculated live from the editable lines below.';

  @override
  String get tapOrDragHint =>
      'Tap an item for selected member, drag onto a member card, or tap Split All.';

  @override
  String get splitAll => 'Split All';

  @override
  String get unassignedLabel => 'Unassigned';

  @override
  String get includeTaxLabel => 'Tax/VAT';

  @override
  String get includeServiceLabel => 'Service';

  @override
  String get discountLabel => 'Discount';

  @override
  String get receiptTotalLabel => 'Receipt Total';

  @override
  String get invariantOkLabel =>
      'Invariant Verified: Sum of shares == Receipt Total (0.00 diff)';

  @override
  String get invariantWarnLabel =>
      'Assign every item so all shares reconcile to 0.00 diff';

  @override
  String get confirmSplitButton => 'Save Split to Group';

  @override
  String get editItemTitle => 'Edit Receipt Item';

  @override
  String get itemNameLabel => 'Item Name';

  @override
  String itemPriceLabel(String currency) {
    return 'Line Total ($currency)';
  }

  @override
  String get saveChanges => 'Save Changes';

  @override
  String get splitSavedMessage =>
      'Itemized receipt saved locally to Drift & Outbox';

  @override
  String get accountTitle => 'Account & Cloud Sync';

  @override
  String get signInLabel => 'Sign In';

  @override
  String get signUpLabel => 'Create Account';

  @override
  String get signOutLabel => 'Sign Out';

  @override
  String get emailLabel => 'Email Address';

  @override
  String get passwordLabel => 'Password';

  @override
  String get displayNameLabel => 'Display Name';

  @override
  String get continueAsGuestLabel => 'Continue Offline as Guest';

  @override
  String get guestModeStatus => 'Offline Guest Mode';

  @override
  String get signedInStatus => 'Signed In';

  @override
  String get authSubtitleCloud =>
      'Sign in to sync groups across devices and scan receipts with Gemini 4 Hydrogen.';

  @override
  String get authSubtitleOffline =>
      'Supabase is not configured in this build. All data stays safely in local Drift SQLite.';

  @override
  String get cloudNotConfiguredNotice =>
      'Provide SUPABASE_URL and SUPABASE_PUBLISHABLE_KEY via --dart-define to enable cloud auth.';

  @override
  String get cloudSyncReadyLabel => 'Cloud sync & Realtime active';

  @override
  String get syncNowLabel => 'Sync Now';

  @override
  String get syncOfflineLabel => 'Offline';

  @override
  String get syncingLabel => 'Syncing...';

  @override
  String get syncSyncedLabel => 'Synced';

  @override
  String guestDataMigratedMessage(int count) {
    return 'Linked $count local groups to your account';
  }

  @override
  String get joinGroupTitle => 'Join Group';

  @override
  String get joinGroupSubtitle =>
      'Enter your display name to join this shared Smart Split ledger.';

  @override
  String get joinGroupButton => 'Join Group';

  @override
  String get byCategoryTitle => 'By Category';

  @override
  String get memberContributionsTitle => 'Member Contributions vs Fair Share';

  @override
  String get topContributorLabel => 'Top Contributor';

  @override
  String get paidAmountLabel => 'Paid';

  @override
  String get fairShareLabel => 'Fair Share';

  @override
  String get dailySpendTitle => 'Daily Spend Timeline';

  @override
  String get noAnalyticsTitle => 'No spending data yet';

  @override
  String get noAnalyticsSubtitle =>
      'Add expenses or scan a receipt to view category and member breakdowns.';

  @override
  String get shareCardModalTitle => 'WhatsApp / PDF Summary Card';

  @override
  String get previewShareCardButton => 'Preview WhatsApp / PDF Card';

  @override
  String get exportPdfButton => 'Export PDF';

  @override
  String get shareImageButton => 'Share Image';

  @override
  String get exportReadyMessage => 'Exported summary successfully';
}
