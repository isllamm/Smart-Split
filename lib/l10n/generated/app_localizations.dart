import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show GlobalMaterialLocalizations;
import 'package:intl/intl.dart' as intl;

import 'app_localizations_ar.dart';
import 'app_localizations_en.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'generated/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegates.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        ...GlobalMaterialLocalizations.delegates,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('ar'),
    Locale('en'),
  ];

  /// No description provided for @appTitle.
  ///
  /// In en, this message translates to:
  /// **'Smart Split'**
  String get appTitle;

  /// No description provided for @appTagline.
  ///
  /// In en, this message translates to:
  /// **'Offline-First AI Receipt Splitting & Debt Simplification'**
  String get appTagline;

  /// No description provided for @groups.
  ///
  /// In en, this message translates to:
  /// **'Groups'**
  String get groups;

  /// No description provided for @scanReceipt.
  ///
  /// In en, this message translates to:
  /// **'Scan Receipt (AI)'**
  String get scanReceipt;

  /// No description provided for @settleUp.
  ///
  /// In en, this message translates to:
  /// **'Settle Up'**
  String get settleUp;

  /// No description provided for @analytics.
  ///
  /// In en, this message translates to:
  /// **'Analytics'**
  String get analytics;

  /// No description provided for @netBalance.
  ///
  /// In en, this message translates to:
  /// **'Net Balance'**
  String get netBalance;

  /// No description provided for @owedToYou.
  ///
  /// In en, this message translates to:
  /// **'Owed to you'**
  String get owedToYou;

  /// No description provided for @youOwe.
  ///
  /// In en, this message translates to:
  /// **'You owe'**
  String get youOwe;

  /// No description provided for @themeLight.
  ///
  /// In en, this message translates to:
  /// **'Light Mode'**
  String get themeLight;

  /// No description provided for @themeDark.
  ///
  /// In en, this message translates to:
  /// **'Dark Mode'**
  String get themeDark;

  /// No description provided for @languageToggle.
  ///
  /// In en, this message translates to:
  /// **'العربية'**
  String get languageToggle;

  /// No description provided for @activeGroups.
  ///
  /// In en, this message translates to:
  /// **'Active Groups'**
  String get activeGroups;

  /// No description provided for @createGroup.
  ///
  /// In en, this message translates to:
  /// **'Create Group'**
  String get createGroup;

  /// No description provided for @loadDemoTrip.
  ///
  /// In en, this message translates to:
  /// **'Load Sample Trip'**
  String get loadDemoTrip;

  /// No description provided for @emptyGroupsTitle.
  ///
  /// In en, this message translates to:
  /// **'No groups yet'**
  String get emptyGroupsTitle;

  /// No description provided for @emptyGroupsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Create an expense group or load the sample Dahab trip to explore live debt simplification.'**
  String get emptyGroupsSubtitle;

  /// No description provided for @pendingSyncCount.
  ///
  /// In en, this message translates to:
  /// **'{count} queued'**
  String pendingSyncCount(int count);

  /// No description provided for @syncedLabel.
  ///
  /// In en, this message translates to:
  /// **'Local SSOT'**
  String get syncedLabel;

  /// No description provided for @membersCount.
  ///
  /// In en, this message translates to:
  /// **'{count} members'**
  String membersCount(int count);

  /// No description provided for @expensesCount.
  ///
  /// In en, this message translates to:
  /// **'{count} expenses'**
  String expensesCount(int count);

  /// No description provided for @groupNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Group Name'**
  String get groupNameLabel;

  /// No description provided for @currencyLabel.
  ///
  /// In en, this message translates to:
  /// **'Currency'**
  String get currencyLabel;

  /// No description provided for @yourNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Your Name'**
  String get yourNameLabel;

  /// No description provided for @otherMembersHint.
  ///
  /// In en, this message translates to:
  /// **'Other members (comma-separated, e.g. Omar, Sara)'**
  String get otherMembersHint;

  /// No description provided for @create.
  ///
  /// In en, this message translates to:
  /// **'Create'**
  String get create;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @deleteGroup.
  ///
  /// In en, this message translates to:
  /// **'Delete Group'**
  String get deleteGroup;

  /// No description provided for @expensesTab.
  ///
  /// In en, this message translates to:
  /// **'Expenses'**
  String get expensesTab;

  /// No description provided for @balancesTab.
  ///
  /// In en, this message translates to:
  /// **'Balances'**
  String get balancesTab;

  /// No description provided for @inviteCodeLabel.
  ///
  /// In en, this message translates to:
  /// **'Invite: {code}'**
  String inviteCodeLabel(String code);

  /// No description provided for @addExpense.
  ///
  /// In en, this message translates to:
  /// **'Add Expense'**
  String get addExpense;

  /// No description provided for @addMember.
  ///
  /// In en, this message translates to:
  /// **'Add Member'**
  String get addMember;

  /// No description provided for @memberNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Member Name'**
  String get memberNameLabel;

  /// No description provided for @paidByLabel.
  ///
  /// In en, this message translates to:
  /// **'Paid by {name}'**
  String paidByLabel(String name);

  /// No description provided for @noExpensesYet.
  ///
  /// In en, this message translates to:
  /// **'No expenses recorded yet. Add one manually or scan a receipt.'**
  String get noExpensesYet;

  /// No description provided for @deleteExpense.
  ///
  /// In en, this message translates to:
  /// **'Delete Expense'**
  String get deleteExpense;

  /// No description provided for @expenseTitleLabel.
  ///
  /// In en, this message translates to:
  /// **'Expense Title'**
  String get expenseTitleLabel;

  /// No description provided for @amountLabel.
  ///
  /// In en, this message translates to:
  /// **'Amount ({currency})'**
  String amountLabel(String currency);

  /// No description provided for @categoryLabel.
  ///
  /// In en, this message translates to:
  /// **'Category'**
  String get categoryLabel;

  /// No description provided for @paidByFieldLabel.
  ///
  /// In en, this message translates to:
  /// **'Paid By'**
  String get paidByFieldLabel;

  /// No description provided for @splitTypeLabel.
  ///
  /// In en, this message translates to:
  /// **'Split Method'**
  String get splitTypeLabel;

  /// No description provided for @splitEqual.
  ///
  /// In en, this message translates to:
  /// **'Equal'**
  String get splitEqual;

  /// No description provided for @splitExact.
  ///
  /// In en, this message translates to:
  /// **'Exact'**
  String get splitExact;

  /// No description provided for @splitPercentage.
  ///
  /// In en, this message translates to:
  /// **'Percent %'**
  String get splitPercentage;

  /// No description provided for @saveExpense.
  ///
  /// In en, this message translates to:
  /// **'Save Expense'**
  String get saveExpense;

  /// No description provided for @catFood.
  ///
  /// In en, this message translates to:
  /// **'Food'**
  String get catFood;

  /// No description provided for @catAccommodation.
  ///
  /// In en, this message translates to:
  /// **'Stay'**
  String get catAccommodation;

  /// No description provided for @catTransport.
  ///
  /// In en, this message translates to:
  /// **'Transport'**
  String get catTransport;

  /// No description provided for @catActivities.
  ///
  /// In en, this message translates to:
  /// **'Activities'**
  String get catActivities;

  /// No description provided for @catUtilities.
  ///
  /// In en, this message translates to:
  /// **'Bills'**
  String get catUtilities;

  /// No description provided for @catOther.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get catOther;

  /// No description provided for @rawDebtsLabel.
  ///
  /// In en, this message translates to:
  /// **'Raw ({count})'**
  String rawDebtsLabel(int count);

  /// No description provided for @simplifiedDebtsLabel.
  ///
  /// In en, this message translates to:
  /// **'Simplified ({count})'**
  String simplifiedDebtsLabel(int count);

  /// No description provided for @transfersReducedBadge.
  ///
  /// In en, this message translates to:
  /// **'{percent}% fewer transfers via Minimum Cash Flow'**
  String transfersReducedBadge(int percent);

  /// No description provided for @markSettled.
  ///
  /// In en, this message translates to:
  /// **'Mark Settled'**
  String get markSettled;

  /// No description provided for @settledHistoryTitle.
  ///
  /// In en, this message translates to:
  /// **'Recorded Settlements'**
  String get settledHistoryTitle;

  /// No description provided for @allSettledTitle.
  ///
  /// In en, this message translates to:
  /// **'All Settled Up!'**
  String get allSettledTitle;

  /// No description provided for @allSettledSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Every member\'s net balance in this group is zero.'**
  String get allSettledSubtitle;

  /// No description provided for @settlementRecorded.
  ///
  /// In en, this message translates to:
  /// **'Settlement saved locally in Drift'**
  String get settlementRecorded;

  /// No description provided for @paysLabel.
  ///
  /// In en, this message translates to:
  /// **'pays'**
  String get paysLabel;

  /// No description provided for @totalSpentLabel.
  ///
  /// In en, this message translates to:
  /// **'Total spent'**
  String get totalSpentLabel;

  /// No description provided for @groupNotFound.
  ///
  /// In en, this message translates to:
  /// **'Group not found'**
  String get groupNotFound;

  /// No description provided for @routePlaceholderTitle.
  ///
  /// In en, this message translates to:
  /// **'Coming in Upcoming Phase'**
  String get routePlaceholderTitle;

  /// No description provided for @backToDashboard.
  ///
  /// In en, this message translates to:
  /// **'Back to Dashboard'**
  String get backToDashboard;

  /// No description provided for @receiptScannerTitle.
  ///
  /// In en, this message translates to:
  /// **'AI Receipt Scanner'**
  String get receiptScannerTitle;

  /// No description provided for @scannerSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Capture or upload a receipt to extract items, tax, and service via Gemini 4 Hydrogen Edge Function.'**
  String get scannerSubtitle;

  /// No description provided for @captureReceiptCamera.
  ///
  /// In en, this message translates to:
  /// **'Capture Photo'**
  String get captureReceiptCamera;

  /// No description provided for @pickReceiptGallery.
  ///
  /// In en, this message translates to:
  /// **'Choose from Gallery'**
  String get pickReceiptGallery;

  /// No description provided for @trySampleReceipt.
  ///
  /// In en, this message translates to:
  /// **'Try Sample Bilingual Receipt'**
  String get trySampleReceipt;

  /// No description provided for @scanningReceiptMessage.
  ///
  /// In en, this message translates to:
  /// **'Parsing receipt with Gemini 4 Hydrogen...'**
  String get scanningReceiptMessage;

  /// No description provided for @demoFixtureBadge.
  ///
  /// In en, this message translates to:
  /// **'Sample Receipt · Offline Demo'**
  String get demoFixtureBadge;

  /// No description provided for @splitCanvasTitle.
  ///
  /// In en, this message translates to:
  /// **'Interactive Split Canvas'**
  String get splitCanvasTitle;

  /// No description provided for @aiConfidenceBadge.
  ///
  /// In en, this message translates to:
  /// **'Gemini 4 Hydrogen · {percent}% confidence'**
  String aiConfidenceBadge(int percent);

  /// No description provided for @subtotalMismatchWarning.
  ///
  /// In en, this message translates to:
  /// **'Reported subtotal differed from extracted items. Totals are recalculated live from the editable lines below.'**
  String get subtotalMismatchWarning;

  /// No description provided for @tapOrDragHint.
  ///
  /// In en, this message translates to:
  /// **'Tap an item for selected member, drag onto a member card, or tap Split All.'**
  String get tapOrDragHint;

  /// No description provided for @splitAll.
  ///
  /// In en, this message translates to:
  /// **'Split All'**
  String get splitAll;

  /// No description provided for @unassignedLabel.
  ///
  /// In en, this message translates to:
  /// **'Unassigned'**
  String get unassignedLabel;

  /// No description provided for @includeTaxLabel.
  ///
  /// In en, this message translates to:
  /// **'Tax/VAT'**
  String get includeTaxLabel;

  /// No description provided for @includeServiceLabel.
  ///
  /// In en, this message translates to:
  /// **'Service'**
  String get includeServiceLabel;

  /// No description provided for @discountLabel.
  ///
  /// In en, this message translates to:
  /// **'Discount'**
  String get discountLabel;

  /// No description provided for @receiptTotalLabel.
  ///
  /// In en, this message translates to:
  /// **'Receipt Total'**
  String get receiptTotalLabel;

  /// No description provided for @invariantOkLabel.
  ///
  /// In en, this message translates to:
  /// **'Invariant Verified: Sum of shares == Receipt Total (0.00 diff)'**
  String get invariantOkLabel;

  /// No description provided for @invariantWarnLabel.
  ///
  /// In en, this message translates to:
  /// **'Assign every item so all shares reconcile to 0.00 diff'**
  String get invariantWarnLabel;

  /// No description provided for @confirmSplitButton.
  ///
  /// In en, this message translates to:
  /// **'Save Split to Group'**
  String get confirmSplitButton;

  /// No description provided for @editItemTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit Receipt Item'**
  String get editItemTitle;

  /// No description provided for @itemNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Item Name'**
  String get itemNameLabel;

  /// No description provided for @itemPriceLabel.
  ///
  /// In en, this message translates to:
  /// **'Line Total ({currency})'**
  String itemPriceLabel(String currency);

  /// No description provided for @saveChanges.
  ///
  /// In en, this message translates to:
  /// **'Save Changes'**
  String get saveChanges;

  /// No description provided for @splitSavedMessage.
  ///
  /// In en, this message translates to:
  /// **'Itemized receipt saved locally to Drift & Outbox'**
  String get splitSavedMessage;

  /// No description provided for @accountTitle.
  ///
  /// In en, this message translates to:
  /// **'Account & Cloud Sync'**
  String get accountTitle;

  /// No description provided for @signInLabel.
  ///
  /// In en, this message translates to:
  /// **'Sign In'**
  String get signInLabel;

  /// No description provided for @signUpLabel.
  ///
  /// In en, this message translates to:
  /// **'Create Account'**
  String get signUpLabel;

  /// No description provided for @signOutLabel.
  ///
  /// In en, this message translates to:
  /// **'Sign Out'**
  String get signOutLabel;

  /// No description provided for @emailLabel.
  ///
  /// In en, this message translates to:
  /// **'Email Address'**
  String get emailLabel;

  /// No description provided for @passwordLabel.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get passwordLabel;

  /// No description provided for @displayNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Display Name'**
  String get displayNameLabel;

  /// No description provided for @continueAsGuestLabel.
  ///
  /// In en, this message translates to:
  /// **'Continue Offline as Guest'**
  String get continueAsGuestLabel;

  /// No description provided for @guestModeStatus.
  ///
  /// In en, this message translates to:
  /// **'Offline Guest Mode'**
  String get guestModeStatus;

  /// No description provided for @signedInStatus.
  ///
  /// In en, this message translates to:
  /// **'Signed In'**
  String get signedInStatus;

  /// No description provided for @authSubtitleCloud.
  ///
  /// In en, this message translates to:
  /// **'Sign in to sync groups across devices and scan receipts with Gemini 4 Hydrogen.'**
  String get authSubtitleCloud;

  /// No description provided for @authSubtitleOffline.
  ///
  /// In en, this message translates to:
  /// **'Supabase is not configured in this build. All data stays safely in local Drift SQLite.'**
  String get authSubtitleOffline;

  /// No description provided for @cloudNotConfiguredNotice.
  ///
  /// In en, this message translates to:
  /// **'Provide SUPABASE_URL and SUPABASE_PUBLISHABLE_KEY via --dart-define to enable cloud auth.'**
  String get cloudNotConfiguredNotice;

  /// No description provided for @cloudSyncReadyLabel.
  ///
  /// In en, this message translates to:
  /// **'Cloud sync & Realtime active'**
  String get cloudSyncReadyLabel;

  /// No description provided for @syncNowLabel.
  ///
  /// In en, this message translates to:
  /// **'Sync Now'**
  String get syncNowLabel;

  /// No description provided for @syncOfflineLabel.
  ///
  /// In en, this message translates to:
  /// **'Offline'**
  String get syncOfflineLabel;

  /// No description provided for @syncingLabel.
  ///
  /// In en, this message translates to:
  /// **'Syncing...'**
  String get syncingLabel;

  /// No description provided for @syncSyncedLabel.
  ///
  /// In en, this message translates to:
  /// **'Synced'**
  String get syncSyncedLabel;

  /// No description provided for @guestDataMigratedMessage.
  ///
  /// In en, this message translates to:
  /// **'Linked {count} local groups to your account'**
  String guestDataMigratedMessage(int count);

  /// No description provided for @joinGroupTitle.
  ///
  /// In en, this message translates to:
  /// **'Join Group'**
  String get joinGroupTitle;

  /// No description provided for @joinGroupSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Enter your display name to join this shared Smart Split ledger.'**
  String get joinGroupSubtitle;

  /// No description provided for @joinGroupButton.
  ///
  /// In en, this message translates to:
  /// **'Join Group'**
  String get joinGroupButton;

  /// No description provided for @byCategoryTitle.
  ///
  /// In en, this message translates to:
  /// **'By Category'**
  String get byCategoryTitle;

  /// No description provided for @memberContributionsTitle.
  ///
  /// In en, this message translates to:
  /// **'Member Contributions vs Fair Share'**
  String get memberContributionsTitle;

  /// No description provided for @topContributorLabel.
  ///
  /// In en, this message translates to:
  /// **'Top Contributor'**
  String get topContributorLabel;

  /// No description provided for @paidAmountLabel.
  ///
  /// In en, this message translates to:
  /// **'Paid'**
  String get paidAmountLabel;

  /// No description provided for @fairShareLabel.
  ///
  /// In en, this message translates to:
  /// **'Fair Share'**
  String get fairShareLabel;

  /// No description provided for @dailySpendTitle.
  ///
  /// In en, this message translates to:
  /// **'Daily Spend Timeline'**
  String get dailySpendTitle;

  /// No description provided for @noAnalyticsTitle.
  ///
  /// In en, this message translates to:
  /// **'No spending data yet'**
  String get noAnalyticsTitle;

  /// No description provided for @noAnalyticsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Add expenses or scan a receipt to view category and member breakdowns.'**
  String get noAnalyticsSubtitle;

  /// No description provided for @shareCardModalTitle.
  ///
  /// In en, this message translates to:
  /// **'WhatsApp / PDF Summary Card'**
  String get shareCardModalTitle;

  /// No description provided for @previewShareCardButton.
  ///
  /// In en, this message translates to:
  /// **'Preview WhatsApp / PDF Card'**
  String get previewShareCardButton;

  /// No description provided for @exportPdfButton.
  ///
  /// In en, this message translates to:
  /// **'Export PDF'**
  String get exportPdfButton;

  /// No description provided for @shareImageButton.
  ///
  /// In en, this message translates to:
  /// **'Share Image'**
  String get shareImageButton;

  /// No description provided for @exportReadyMessage.
  ///
  /// In en, this message translates to:
  /// **'Exported summary successfully'**
  String get exportReadyMessage;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['ar', 'en'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'ar':
      return AppLocalizationsAr();
    case 'en':
      return AppLocalizationsEn();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
