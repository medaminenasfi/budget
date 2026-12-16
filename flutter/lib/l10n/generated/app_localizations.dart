import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_ar.dart';
import 'app_localizations_en.dart';
import 'app_localizations_fr.dart';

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

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
    delegate,
    GlobalMaterialLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
  ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('ar'),
    Locale('en'),
    Locale('fr')
  ];

  /// Application title
  ///
  /// In en, this message translates to:
  /// **'Smart Budget Manager'**
  String get appTitle;

  /// No description provided for @homeTitle.
  ///
  /// In en, this message translates to:
  /// **'Smart Budget'**
  String get homeTitle;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @save.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;

  /// No description provided for @add.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get add;

  /// No description provided for @edit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get edit;

  /// No description provided for @delete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get delete;

  /// No description provided for @select.
  ///
  /// In en, this message translates to:
  /// **'Select'**
  String get select;

  /// No description provided for @close.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get close;

  /// No description provided for @back.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get back;

  /// No description provided for @continueLabel.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get continueLabel;

  /// No description provided for @or.
  ///
  /// In en, this message translates to:
  /// **'or'**
  String get or;

  /// No description provided for @clearAll.
  ///
  /// In en, this message translates to:
  /// **'Clear all'**
  String get clearAll;

  /// No description provided for @clearSearch.
  ///
  /// In en, this message translates to:
  /// **'Clear search'**
  String get clearSearch;

  /// No description provided for @notSet.
  ///
  /// In en, this message translates to:
  /// **'Not set'**
  String get notSet;

  /// No description provided for @general.
  ///
  /// In en, this message translates to:
  /// **'General'**
  String get general;

  /// No description provided for @couldNotLoad.
  ///
  /// In en, this message translates to:
  /// **'Could not load data: {error}'**
  String couldNotLoad(String error);

  /// No description provided for @titleLabel.
  ///
  /// In en, this message translates to:
  /// **'Title'**
  String get titleLabel;

  /// No description provided for @categoryLabel.
  ///
  /// In en, this message translates to:
  /// **'Category'**
  String get categoryLabel;

  /// No description provided for @currency.
  ///
  /// In en, this message translates to:
  /// **'Currency'**
  String get currency;

  /// No description provided for @amountIn.
  ///
  /// In en, this message translates to:
  /// **'Amount ({currency})'**
  String amountIn(String currency);

  /// No description provided for @dateLabel.
  ///
  /// In en, this message translates to:
  /// **'Date'**
  String get dateLabel;

  /// No description provided for @notes.
  ///
  /// In en, this message translates to:
  /// **'Notes'**
  String get notes;

  /// No description provided for @selectCategory.
  ///
  /// In en, this message translates to:
  /// **'— Select category —'**
  String get selectCategory;

  /// No description provided for @allCategories.
  ///
  /// In en, this message translates to:
  /// **'All categories'**
  String get allCategories;

  /// No description provided for @allCurrencies.
  ///
  /// In en, this message translates to:
  /// **'All currencies'**
  String get allCurrencies;

  /// No description provided for @convertedPreview.
  ///
  /// In en, this message translates to:
  /// **'Converted: {amount}'**
  String convertedPreview(String amount);

  /// No description provided for @noRateWarning.
  ///
  /// In en, this message translates to:
  /// **'No exchange rate set for {currency} — converting 1:1. Set it in Settings › Exchange rates.'**
  String noRateWarning(String currency);

  /// No description provided for @budget.
  ///
  /// In en, this message translates to:
  /// **'Budget'**
  String get budget;

  /// No description provided for @spent.
  ///
  /// In en, this message translates to:
  /// **'Spent'**
  String get spent;

  /// No description provided for @remaining.
  ///
  /// In en, this message translates to:
  /// **'Remaining'**
  String get remaining;

  /// No description provided for @target.
  ///
  /// In en, this message translates to:
  /// **'Target'**
  String get target;

  /// No description provided for @funded.
  ///
  /// In en, this message translates to:
  /// **'Funded'**
  String get funded;

  /// No description provided for @goals.
  ///
  /// In en, this message translates to:
  /// **'Goals'**
  String get goals;

  /// No description provided for @saved.
  ///
  /// In en, this message translates to:
  /// **'Saved'**
  String get saved;

  /// No description provided for @budgetIn.
  ///
  /// In en, this message translates to:
  /// **'Budget ({currency})'**
  String budgetIn(String currency);

  /// No description provided for @attachReceipt.
  ///
  /// In en, this message translates to:
  /// **'Attach receipt'**
  String get attachReceipt;

  /// No description provided for @viewReceipt.
  ///
  /// In en, this message translates to:
  /// **'View receipt'**
  String get viewReceipt;

  /// No description provided for @removeReceipt.
  ///
  /// In en, this message translates to:
  /// **'Remove receipt'**
  String get removeReceipt;

  /// No description provided for @takePhoto.
  ///
  /// In en, this message translates to:
  /// **'Take photo'**
  String get takePhoto;

  /// No description provided for @chooseFromGallery.
  ///
  /// In en, this message translates to:
  /// **'Choose from gallery'**
  String get chooseFromGallery;

  /// No description provided for @receipt.
  ///
  /// In en, this message translates to:
  /// **'Receipt'**
  String get receipt;

  /// No description provided for @receiptMissing.
  ///
  /// In en, this message translates to:
  /// **'The receipt image can\'t be found on this device.'**
  String get receiptMissing;

  /// No description provided for @monthlyExpenses.
  ///
  /// In en, this message translates to:
  /// **'Monthly Expenses'**
  String get monthlyExpenses;

  /// No description provided for @specialPurchases.
  ///
  /// In en, this message translates to:
  /// **'Special Purchases'**
  String get specialPurchases;

  /// No description provided for @travel.
  ///
  /// In en, this message translates to:
  /// **'Travel'**
  String get travel;

  /// No description provided for @savings.
  ///
  /// In en, this message translates to:
  /// **'Savings'**
  String get savings;

  /// No description provided for @debtTracker.
  ///
  /// In en, this message translates to:
  /// **'Debt Tracker'**
  String get debtTracker;

  /// No description provided for @subFoodDining.
  ///
  /// In en, this message translates to:
  /// **'Food & Dining'**
  String get subFoodDining;

  /// No description provided for @subGroceries.
  ///
  /// In en, this message translates to:
  /// **'Groceries'**
  String get subGroceries;

  /// No description provided for @subTransport.
  ///
  /// In en, this message translates to:
  /// **'Transport'**
  String get subTransport;

  /// No description provided for @subShopping.
  ///
  /// In en, this message translates to:
  /// **'Shopping'**
  String get subShopping;

  /// No description provided for @subBills.
  ///
  /// In en, this message translates to:
  /// **'Bills & Utilities'**
  String get subBills;

  /// No description provided for @subRent.
  ///
  /// In en, this message translates to:
  /// **'Rent / Housing'**
  String get subRent;

  /// No description provided for @subHealth.
  ///
  /// In en, this message translates to:
  /// **'Health'**
  String get subHealth;

  /// No description provided for @subEntertainment.
  ///
  /// In en, this message translates to:
  /// **'Entertainment'**
  String get subEntertainment;

  /// No description provided for @subEducation.
  ///
  /// In en, this message translates to:
  /// **'Education'**
  String get subEducation;

  /// No description provided for @subSubscriptions.
  ///
  /// In en, this message translates to:
  /// **'Subscriptions'**
  String get subSubscriptions;

  /// No description provided for @subPersonalCare.
  ///
  /// In en, this message translates to:
  /// **'Personal Care'**
  String get subPersonalCare;

  /// No description provided for @subFamily.
  ///
  /// In en, this message translates to:
  /// **'Family'**
  String get subFamily;

  /// No description provided for @subOther.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get subOther;

  /// No description provided for @subHotel.
  ///
  /// In en, this message translates to:
  /// **'Hotel'**
  String get subHotel;

  /// No description provided for @subTickets.
  ///
  /// In en, this message translates to:
  /// **'Tickets'**
  String get subTickets;

  /// No description provided for @subFood.
  ///
  /// In en, this message translates to:
  /// **'Food'**
  String get subFood;

  /// No description provided for @subActivities.
  ///
  /// In en, this message translates to:
  /// **'Activities'**
  String get subActivities;

  /// Subtitle on Home showing display currency
  ///
  /// In en, this message translates to:
  /// **'This month in {currency}'**
  String thisMonthIn(String currency);

  /// Greeting with first name
  ///
  /// In en, this message translates to:
  /// **'Hello, {name}!'**
  String helloName(String name);

  /// No description provided for @yourBudgetSummary.
  ///
  /// In en, this message translates to:
  /// **'Your budget summary'**
  String get yourBudgetSummary;

  /// No description provided for @budgetAlerts.
  ///
  /// In en, this message translates to:
  /// **'Budget alerts'**
  String get budgetAlerts;

  /// Budget alert line, e.g. 82% used
  ///
  /// In en, this message translates to:
  /// **'{percent}% used'**
  String percentUsed(int percent);

  /// No description provided for @tripNamed.
  ///
  /// In en, this message translates to:
  /// **'Trip: {name}'**
  String tripNamed(String name);

  /// Debt badge on Home
  ///
  /// In en, this message translates to:
  /// **'You owe {owe} · Owed {owed}'**
  String youOweOwed(String owe, String owed);

  /// No description provided for @netPosition.
  ///
  /// In en, this message translates to:
  /// **'Net: {amount}'**
  String netPosition(String amount);

  /// No description provided for @spentAmount.
  ///
  /// In en, this message translates to:
  /// **'Spent {amount}'**
  String spentAmount(String amount);

  /// No description provided for @fundedAmount.
  ///
  /// In en, this message translates to:
  /// **'Funded {amount}'**
  String fundedAmount(String amount);

  /// No description provided for @remainingAmount.
  ///
  /// In en, this message translates to:
  /// **'Remaining {amount}'**
  String remainingAmount(String amount);

  /// No description provided for @noBudgetSet.
  ///
  /// In en, this message translates to:
  /// **'No budget set'**
  String get noBudgetSet;

  /// No description provided for @addPurchaseToStart.
  ///
  /// In en, this message translates to:
  /// **'Add a purchase to start'**
  String get addPurchaseToStart;

  /// No description provided for @addGoalToStart.
  ///
  /// In en, this message translates to:
  /// **'Add a goal to start'**
  String get addGoalToStart;

  /// No description provided for @noActiveDebts.
  ///
  /// In en, this message translates to:
  /// **'No active debts'**
  String get noActiveDebts;

  /// No description provided for @quickAdd.
  ///
  /// In en, this message translates to:
  /// **'Quick add'**
  String get quickAdd;

  /// No description provided for @accountAndSettings.
  ///
  /// In en, this message translates to:
  /// **'Account & settings'**
  String get accountAndSettings;

  /// No description provided for @sixMonthTrend.
  ///
  /// In en, this message translates to:
  /// **'Six-month trend'**
  String get sixMonthTrend;

  /// No description provided for @addExpense.
  ///
  /// In en, this message translates to:
  /// **'Add expense'**
  String get addExpense;

  /// No description provided for @editExpense.
  ///
  /// In en, this message translates to:
  /// **'Edit expense'**
  String get editExpense;

  /// No description provided for @filters.
  ///
  /// In en, this message translates to:
  /// **'Filters'**
  String get filters;

  /// No description provided for @setMonthlyBudget.
  ///
  /// In en, this message translates to:
  /// **'Set monthly budget'**
  String get setMonthlyBudget;

  /// No description provided for @searchExpenses.
  ///
  /// In en, this message translates to:
  /// **'Search expenses'**
  String get searchExpenses;

  /// No description provided for @noExpensesYet.
  ///
  /// In en, this message translates to:
  /// **'No expenses yet. Add your first one.'**
  String get noExpensesYet;

  /// No description provided for @selectMonth.
  ///
  /// In en, this message translates to:
  /// **'Select month'**
  String get selectMonth;

  /// No description provided for @minAmount.
  ///
  /// In en, this message translates to:
  /// **'Min ({currency})'**
  String minAmount(String currency);

  /// No description provided for @maxAmount.
  ///
  /// In en, this message translates to:
  /// **'Max ({currency})'**
  String maxAmount(String currency);

  /// No description provided for @dateRange.
  ///
  /// In en, this message translates to:
  /// **'Date range'**
  String get dateRange;

  /// No description provided for @spendingByCategory.
  ///
  /// In en, this message translates to:
  /// **'Spending by category'**
  String get spendingByCategory;

  /// No description provided for @spendingByWeek.
  ///
  /// In en, this message translates to:
  /// **'Spending by week'**
  String get spendingByWeek;

  /// Week-of-month axis label
  ///
  /// In en, this message translates to:
  /// **'W{n}'**
  String weekShort(int n);

  /// No description provided for @recurringBadge.
  ///
  /// In en, this message translates to:
  /// **'Recurring'**
  String get recurringBadge;

  /// No description provided for @specialIntro.
  ///
  /// In en, this message translates to:
  /// **'Add an item and its price, then add money until you reach the full amount. Tick it once bought.'**
  String get specialIntro;

  /// No description provided for @searchPurchases.
  ///
  /// In en, this message translates to:
  /// **'Search purchases'**
  String get searchPurchases;

  /// No description provided for @noSpecialPurchases.
  ///
  /// In en, this message translates to:
  /// **'No special purchases yet. Add one.'**
  String get noSpecialPurchases;

  /// No description provided for @addPurchase.
  ///
  /// In en, this message translates to:
  /// **'Add purchase'**
  String get addPurchase;

  /// No description provided for @addSpecialPurchase.
  ///
  /// In en, this message translates to:
  /// **'Add special purchase'**
  String get addSpecialPurchase;

  /// No description provided for @editPurchase.
  ///
  /// In en, this message translates to:
  /// **'Edit purchase'**
  String get editPurchase;

  /// No description provided for @itemName.
  ///
  /// In en, this message translates to:
  /// **'Item name'**
  String get itemName;

  /// No description provided for @targetPrice.
  ///
  /// In en, this message translates to:
  /// **'Target price ({currency})'**
  String targetPrice(String currency);

  /// No description provided for @addMoneyTo.
  ///
  /// In en, this message translates to:
  /// **'Add money to {title}'**
  String addMoneyTo(String title);

  /// No description provided for @addMoney.
  ///
  /// In en, this message translates to:
  /// **'Add money'**
  String get addMoney;

  /// No description provided for @targetSavedRemaining.
  ///
  /// In en, this message translates to:
  /// **'Target {target} · Saved {saved} · Remaining {remaining}'**
  String targetSavedRemaining(String target, String saved, String remaining);

  /// No description provided for @completedAmount.
  ///
  /// In en, this message translates to:
  /// **'Completed {amount}'**
  String completedAmount(String amount);

  /// No description provided for @savedRemaining.
  ///
  /// In en, this message translates to:
  /// **'Saved {saved} · Remaining {remaining}'**
  String savedRemaining(String saved, String remaining);

  /// No description provided for @purchased.
  ///
  /// In en, this message translates to:
  /// **'Purchased'**
  String get purchased;

  /// No description provided for @history.
  ///
  /// In en, this message translates to:
  /// **'History'**
  String get history;

  /// No description provided for @noContributions.
  ///
  /// In en, this message translates to:
  /// **'No money added yet.'**
  String get noContributions;

  /// No description provided for @autoSaveTag.
  ///
  /// In en, this message translates to:
  /// **'Auto-save'**
  String get autoSaveTag;

  /// No description provided for @noTrips.
  ///
  /// In en, this message translates to:
  /// **'No trips yet. Add your first trip.'**
  String get noTrips;

  /// No description provided for @addTrip.
  ///
  /// In en, this message translates to:
  /// **'Add trip'**
  String get addTrip;

  /// No description provided for @editTrip.
  ///
  /// In en, this message translates to:
  /// **'Edit trip'**
  String get editTrip;

  /// No description provided for @deleteTripTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete trip?'**
  String get deleteTripTitle;

  /// No description provided for @deleteTripBody.
  ///
  /// In en, this message translates to:
  /// **'{name} and all its expenses will be deleted.'**
  String deleteTripBody(String name);

  /// No description provided for @destination.
  ///
  /// In en, this message translates to:
  /// **'Destination'**
  String get destination;

  /// No description provided for @tripDates.
  ///
  /// In en, this message translates to:
  /// **'{start} – {end}'**
  String tripDates(String start, String end);

  /// No description provided for @budgetRemaining.
  ///
  /// In en, this message translates to:
  /// **'Budget {budget} · Remaining {remaining}'**
  String budgetRemaining(String budget, String remaining);

  /// No description provided for @startLabel.
  ///
  /// In en, this message translates to:
  /// **'Start'**
  String get startLabel;

  /// No description provided for @endLabel.
  ///
  /// In en, this message translates to:
  /// **'End'**
  String get endLabel;

  /// No description provided for @existingExpenses.
  ///
  /// In en, this message translates to:
  /// **'Existing expenses {spent}. Remaining with this budget: {remaining}'**
  String existingExpenses(String spent, String remaining);

  /// No description provided for @searchTravel.
  ///
  /// In en, this message translates to:
  /// **'Search travel expenses'**
  String get searchTravel;

  /// No description provided for @noTripExpenses.
  ///
  /// In en, this message translates to:
  /// **'No trip expenses yet.'**
  String get noTripExpenses;

  /// No description provided for @addTravelExpense.
  ///
  /// In en, this message translates to:
  /// **'Add travel expense'**
  String get addTravelExpense;

  /// No description provided for @editTravelExpense.
  ///
  /// In en, this message translates to:
  /// **'Edit travel expense'**
  String get editTravelExpense;

  /// No description provided for @savingsIntro.
  ///
  /// In en, this message translates to:
  /// **'Add a goal, then add money until it is complete. You can have many goals and auto-save into them.'**
  String get savingsIntro;

  /// No description provided for @searchSavings.
  ///
  /// In en, this message translates to:
  /// **'Search savings'**
  String get searchSavings;

  /// No description provided for @noSavingsGoals.
  ///
  /// In en, this message translates to:
  /// **'No savings goals yet. Add one.'**
  String get noSavingsGoals;

  /// No description provided for @addGoal.
  ///
  /// In en, this message translates to:
  /// **'Add goal'**
  String get addGoal;

  /// No description provided for @addSavingsGoal.
  ///
  /// In en, this message translates to:
  /// **'Add savings goal'**
  String get addSavingsGoal;

  /// No description provided for @editGoal.
  ///
  /// In en, this message translates to:
  /// **'Edit goal'**
  String get editGoal;

  /// No description provided for @goalName.
  ///
  /// In en, this message translates to:
  /// **'Goal name'**
  String get goalName;

  /// No description provided for @goalAmount.
  ///
  /// In en, this message translates to:
  /// **'Goal amount ({currency})'**
  String goalAmount(String currency);

  /// No description provided for @savingsGoal.
  ///
  /// In en, this message translates to:
  /// **'Savings goal'**
  String get savingsGoal;

  /// No description provided for @autoSave.
  ///
  /// In en, this message translates to:
  /// **'Auto-save'**
  String get autoSave;

  /// No description provided for @noActiveDebtsLong.
  ///
  /// In en, this message translates to:
  /// **'No active debts. Add who you owe or who owes you.'**
  String get noActiveDebtsLong;

  /// No description provided for @iOwe.
  ///
  /// In en, this message translates to:
  /// **'I owe'**
  String get iOwe;

  /// No description provided for @owedToMe.
  ///
  /// In en, this message translates to:
  /// **'Owed to me'**
  String get owedToMe;

  /// No description provided for @net.
  ///
  /// In en, this message translates to:
  /// **'Net'**
  String get net;

  /// No description provided for @dueOn.
  ///
  /// In en, this message translates to:
  /// **'Due {date}'**
  String dueOn(String date);

  /// No description provided for @originalAmount.
  ///
  /// In en, this message translates to:
  /// **'Originally {amount}'**
  String originalAmount(String amount);

  /// No description provided for @settled.
  ///
  /// In en, this message translates to:
  /// **'Settled'**
  String get settled;

  /// No description provided for @settledHistory.
  ///
  /// In en, this message translates to:
  /// **'Settled history'**
  String get settledHistory;

  /// No description provided for @noSettledDebts.
  ///
  /// In en, this message translates to:
  /// **'No settled debts yet.'**
  String get noSettledDebts;

  /// No description provided for @addDebt.
  ///
  /// In en, this message translates to:
  /// **'Add debt'**
  String get addDebt;

  /// No description provided for @person.
  ///
  /// In en, this message translates to:
  /// **'Person'**
  String get person;

  /// No description provided for @dueDate.
  ///
  /// In en, this message translates to:
  /// **'Due date'**
  String get dueDate;

  /// No description provided for @payPerson.
  ///
  /// In en, this message translates to:
  /// **'Pay {name}'**
  String payPerson(String name);

  /// No description provided for @receiveFrom.
  ///
  /// In en, this message translates to:
  /// **'Payment from {name}'**
  String receiveFrom(String name);

  /// No description provided for @payment.
  ///
  /// In en, this message translates to:
  /// **'Payment ({currency})'**
  String payment(String currency);

  /// No description provided for @settleAll.
  ///
  /// In en, this message translates to:
  /// **'Settle all'**
  String get settleAll;

  /// No description provided for @pay.
  ///
  /// In en, this message translates to:
  /// **'Pay'**
  String get pay;

  /// No description provided for @recordAsExpense.
  ///
  /// In en, this message translates to:
  /// **'Also add to Monthly Expenses'**
  String get recordAsExpense;

  /// No description provided for @debtPaymentTitle.
  ///
  /// In en, this message translates to:
  /// **'Debt payment: {name}'**
  String debtPaymentTitle(String name);

  /// No description provided for @exchangeRates.
  ///
  /// In en, this message translates to:
  /// **'Exchange rates'**
  String get exchangeRates;

  /// No description provided for @exchangeRatesSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Manual rates to TND used for conversions'**
  String get exchangeRatesSubtitle;

  /// No description provided for @ratesNote.
  ///
  /// In en, this message translates to:
  /// **'Rates are locked into each entry when it is saved, so changing a rate never changes past entries.'**
  String get ratesNote;

  /// No description provided for @rateNotSet.
  ///
  /// In en, this message translates to:
  /// **'No rate set — amounts convert 1:1'**
  String get rateNotSet;

  /// No description provided for @rateValue.
  ///
  /// In en, this message translates to:
  /// **'1 {currency} = {rate} TND'**
  String rateValue(String currency, String rate);

  /// No description provided for @updatedOn.
  ///
  /// In en, this message translates to:
  /// **'Updated {date}'**
  String updatedOn(String date);

  /// No description provided for @setRateFor.
  ///
  /// In en, this message translates to:
  /// **'Rate for {currency}'**
  String setRateFor(String currency);

  /// No description provided for @rateLabel.
  ///
  /// In en, this message translates to:
  /// **'TND for 1 {currency}'**
  String rateLabel(String currency);

  /// No description provided for @recurringExpenses.
  ///
  /// In en, this message translates to:
  /// **'Recurring expenses'**
  String get recurringExpenses;

  /// No description provided for @recurringExpensesSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Bills, subscriptions and auto-save that repeat'**
  String get recurringExpensesSubtitle;

  /// No description provided for @processDueRules.
  ///
  /// In en, this message translates to:
  /// **'Apply due rules now'**
  String get processDueRules;

  /// No description provided for @recurringIntro.
  ///
  /// In en, this message translates to:
  /// **'Bills and subscriptions (rent, Netflix) are added to Monthly Expenses on their due date. Auto-save rules put money into a savings goal. Due rules are applied every time the app opens.'**
  String get recurringIntro;

  /// No description provided for @noRecurringRules.
  ///
  /// In en, this message translates to:
  /// **'None yet. Tap + to add rent, bills, subscriptions or an auto-save.'**
  String get noRecurringRules;

  /// No description provided for @nextDue.
  ///
  /// In en, this message translates to:
  /// **'Next {date}'**
  String nextDue(String date);

  /// No description provided for @rulePaused.
  ///
  /// In en, this message translates to:
  /// **'Paused'**
  String get rulePaused;

  /// No description provided for @addRecurring.
  ///
  /// In en, this message translates to:
  /// **'Add recurring rule'**
  String get addRecurring;

  /// No description provided for @ruleKindExpense.
  ///
  /// In en, this message translates to:
  /// **'Expense'**
  String get ruleKindExpense;

  /// No description provided for @recurringHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Netflix, Rent'**
  String get recurringHint;

  /// No description provided for @frequency.
  ///
  /// In en, this message translates to:
  /// **'Frequency'**
  String get frequency;

  /// No description provided for @weekly.
  ///
  /// In en, this message translates to:
  /// **'Weekly'**
  String get weekly;

  /// No description provided for @monthly.
  ///
  /// In en, this message translates to:
  /// **'Monthly'**
  String get monthly;

  /// No description provided for @yearly.
  ///
  /// In en, this message translates to:
  /// **'Yearly'**
  String get yearly;

  /// No description provided for @firstDueDate.
  ///
  /// In en, this message translates to:
  /// **'First due'**
  String get firstDueDate;

  /// No description provided for @autoSaveInto.
  ///
  /// In en, this message translates to:
  /// **'Auto-save into {goal}'**
  String autoSaveInto(String goal);

  /// No description provided for @noGoalsForAutoSave.
  ///
  /// In en, this message translates to:
  /// **'Add an unfinished savings goal first.'**
  String get noGoalsForAutoSave;

  /// No description provided for @appliedCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{Nothing was due} =1{1 due item applied} other{{count} due items applied}}'**
  String appliedCount(int count);

  /// No description provided for @settings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settings;

  /// No description provided for @profile.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get profile;

  /// No description provided for @appearance.
  ///
  /// In en, this message translates to:
  /// **'Appearance'**
  String get appearance;

  /// No description provided for @themeSystemDefault.
  ///
  /// In en, this message translates to:
  /// **'System default'**
  String get themeSystemDefault;

  /// No description provided for @themeLight.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get themeLight;

  /// No description provided for @themeDark.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get themeDark;

  /// No description provided for @displayCurrency.
  ///
  /// In en, this message translates to:
  /// **'Display currency'**
  String get displayCurrency;

  /// No description provided for @currencyChangedNote.
  ///
  /// In en, this message translates to:
  /// **'Totals across the app are shown in this currency.'**
  String get currencyChangedNote;

  /// No description provided for @currencyChangedTo.
  ///
  /// In en, this message translates to:
  /// **'Display currency changed to {currency}.'**
  String currencyChangedTo(String currency);

  /// No description provided for @noRateForDisplay.
  ///
  /// In en, this message translates to:
  /// **'No exchange rate set for {currency}. Amounts show 1:1 until you set one below.'**
  String noRateForDisplay(String currency);

  /// No description provided for @language.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get language;

  /// No description provided for @languageEnglish.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get languageEnglish;

  /// No description provided for @languageFrench.
  ///
  /// In en, this message translates to:
  /// **'Français'**
  String get languageFrench;

  /// No description provided for @languageArabic.
  ///
  /// In en, this message translates to:
  /// **'العربية'**
  String get languageArabic;

  /// No description provided for @more.
  ///
  /// In en, this message translates to:
  /// **'Alerts & automation'**
  String get more;

  /// No description provided for @budgetAlertNotifications.
  ///
  /// In en, this message translates to:
  /// **'Budget alert notifications'**
  String get budgetAlertNotifications;

  /// No description provided for @budgetAlertNotificationsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Notify once when a budget reaches {percent}% and 100%'**
  String budgetAlertNotificationsSubtitle(int percent);

  /// No description provided for @alertThreshold.
  ///
  /// In en, this message translates to:
  /// **'Warn at'**
  String get alertThreshold;

  /// No description provided for @notificationPermissionDenied.
  ///
  /// In en, this message translates to:
  /// **'Notification permission was denied.'**
  String get notificationPermissionDenied;

  /// No description provided for @changePassword.
  ///
  /// In en, this message translates to:
  /// **'Change password'**
  String get changePassword;

  /// No description provided for @currentPassword.
  ///
  /// In en, this message translates to:
  /// **'Current password'**
  String get currentPassword;

  /// No description provided for @newPassword.
  ///
  /// In en, this message translates to:
  /// **'New password'**
  String get newPassword;

  /// No description provided for @passwordUpdated.
  ///
  /// In en, this message translates to:
  /// **'Password updated'**
  String get passwordUpdated;

  /// No description provided for @passwordTooShort.
  ///
  /// In en, this message translates to:
  /// **'Password must be at least 6 characters.'**
  String get passwordTooShort;

  /// No description provided for @accountNotFound.
  ///
  /// In en, this message translates to:
  /// **'Account not found.'**
  String get accountNotFound;

  /// No description provided for @googleNoPassword.
  ///
  /// In en, this message translates to:
  /// **'Google accounts sign in with Google, not a password.'**
  String get googleNoPassword;

  /// No description provided for @wrongCurrentPassword.
  ///
  /// In en, this message translates to:
  /// **'Current password is incorrect.'**
  String get wrongCurrentPassword;

  /// No description provided for @security.
  ///
  /// In en, this message translates to:
  /// **'Security'**
  String get security;

  /// No description provided for @appPin.
  ///
  /// In en, this message translates to:
  /// **'App PIN'**
  String get appPin;

  /// No description provided for @appPinOn.
  ///
  /// In en, this message translates to:
  /// **'The app asks for your PIN'**
  String get appPinOn;

  /// No description provided for @appPinOff.
  ///
  /// In en, this message translates to:
  /// **'Lock the app with a 4–6 digit PIN'**
  String get appPinOff;

  /// No description provided for @changePin.
  ///
  /// In en, this message translates to:
  /// **'Change PIN'**
  String get changePin;

  /// No description provided for @enterNewPin.
  ///
  /// In en, this message translates to:
  /// **'Enter a new PIN (4–6 digits)'**
  String get enterNewPin;

  /// No description provided for @confirmPin.
  ///
  /// In en, this message translates to:
  /// **'Confirm the PIN'**
  String get confirmPin;

  /// No description provided for @pinsDontMatch.
  ///
  /// In en, this message translates to:
  /// **'The PINs don\'t match.'**
  String get pinsDontMatch;

  /// No description provided for @pinTooShort.
  ///
  /// In en, this message translates to:
  /// **'The PIN must be 4 to 6 digits.'**
  String get pinTooShort;

  /// No description provided for @pinSet.
  ///
  /// In en, this message translates to:
  /// **'PIN lock is on'**
  String get pinSet;

  /// No description provided for @pinRemoved.
  ///
  /// In en, this message translates to:
  /// **'PIN removed'**
  String get pinRemoved;

  /// No description provided for @lockNote.
  ///
  /// In en, this message translates to:
  /// **'With a PIN or biometric login on, the app locks when it starts and after 30 seconds in the background.'**
  String get lockNote;

  /// No description provided for @biometricLogin.
  ///
  /// In en, this message translates to:
  /// **'Biometric unlock'**
  String get biometricLogin;

  /// No description provided for @biometricNotAvailable.
  ///
  /// In en, this message translates to:
  /// **'Not available on this device'**
  String get biometricNotAvailable;

  /// No description provided for @biometricEnabledSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Face ID / fingerprint enabled'**
  String get biometricEnabledSubtitle;

  /// No description provided for @biometricSetupSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Use fingerprint or face to unlock'**
  String get biometricSetupSubtitle;

  /// No description provided for @signOut.
  ///
  /// In en, this message translates to:
  /// **'Sign out'**
  String get signOut;

  /// No description provided for @signOutConfirm.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to sign out?'**
  String get signOutConfirm;

  /// No description provided for @about.
  ///
  /// In en, this message translates to:
  /// **'About'**
  String get about;

  /// No description provided for @dataStorage.
  ///
  /// In en, this message translates to:
  /// **'Data storage'**
  String get dataStorage;

  /// No description provided for @dataStorageSubtitle.
  ///
  /// In en, this message translates to:
  /// **'All data stored locally on device'**
  String get dataStorageSubtitle;

  /// No description provided for @version.
  ///
  /// In en, this message translates to:
  /// **'Version {version}'**
  String version(String version);

  /// No description provided for @profileUpdated.
  ///
  /// In en, this message translates to:
  /// **'Profile updated'**
  String get profileUpdated;

  /// No description provided for @notLoggedIn.
  ///
  /// In en, this message translates to:
  /// **'Not signed in'**
  String get notLoggedIn;

  /// No description provided for @googleAccount.
  ///
  /// In en, this message translates to:
  /// **'Google account'**
  String get googleAccount;

  /// No description provided for @changePhoto.
  ///
  /// In en, this message translates to:
  /// **'Change photo'**
  String get changePhoto;

  /// No description provided for @editProfile.
  ///
  /// In en, this message translates to:
  /// **'Edit profile'**
  String get editProfile;

  /// No description provided for @name.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get name;

  /// No description provided for @emailCannotChange.
  ///
  /// In en, this message translates to:
  /// **'Email (cannot be changed)'**
  String get emailCannotChange;

  /// No description provided for @region.
  ///
  /// In en, this message translates to:
  /// **'Region'**
  String get region;

  /// No description provided for @appLocked.
  ///
  /// In en, this message translates to:
  /// **'Smart Budget is locked'**
  String get appLocked;

  /// No description provided for @enterPin.
  ///
  /// In en, this message translates to:
  /// **'Enter your PIN'**
  String get enterPin;

  /// No description provided for @wrongPin.
  ///
  /// In en, this message translates to:
  /// **'Wrong PIN. Try again.'**
  String get wrongPin;

  /// No description provided for @tryAgainIn.
  ///
  /// In en, this message translates to:
  /// **'Too many attempts. Try again in {seconds} s.'**
  String tryAgainIn(int seconds);

  /// No description provided for @unlockWithBiometrics.
  ///
  /// In en, this message translates to:
  /// **'Unlock with biometrics'**
  String get unlockWithBiometrics;

  /// No description provided for @forgotPinSignOut.
  ///
  /// In en, this message translates to:
  /// **'Forgot PIN? Sign out'**
  String get forgotPinSignOut;

  /// No description provided for @authReason.
  ///
  /// In en, this message translates to:
  /// **'Authenticate to access your budget'**
  String get authReason;

  /// No description provided for @bioCancelled.
  ///
  /// In en, this message translates to:
  /// **'Authentication was cancelled.'**
  String get bioCancelled;

  /// No description provided for @bioUnsupported.
  ///
  /// In en, this message translates to:
  /// **'Device authentication isn\'t supported here.'**
  String get bioUnsupported;

  /// No description provided for @bioNoHardware.
  ///
  /// In en, this message translates to:
  /// **'No biometric hardware is available on this device.'**
  String get bioNoHardware;

  /// No description provided for @bioNotEnrolled.
  ///
  /// In en, this message translates to:
  /// **'Set up Face ID, fingerprint or another biometric in your device settings first.'**
  String get bioNotEnrolled;

  /// No description provided for @bioLockedOut.
  ///
  /// In en, this message translates to:
  /// **'Biometrics are locked. Unlock them in your device settings, then try again.'**
  String get bioLockedOut;

  /// No description provided for @bioPasscodeNotSet.
  ///
  /// In en, this message translates to:
  /// **'Set a device passcode before enabling biometrics.'**
  String get bioPasscodeNotSet;

  /// No description provided for @bioUnknown.
  ///
  /// In en, this message translates to:
  /// **'Device authentication could not be completed. Check your device security settings and try again.'**
  String get bioUnknown;

  /// No description provided for @welcomeBack.
  ///
  /// In en, this message translates to:
  /// **'Welcome back'**
  String get welcomeBack;

  /// No description provided for @signInToYourBudget.
  ///
  /// In en, this message translates to:
  /// **'Sign in to your budget'**
  String get signInToYourBudget;

  /// No description provided for @email.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get email;

  /// No description provided for @password.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get password;

  /// No description provided for @signIn.
  ///
  /// In en, this message translates to:
  /// **'Sign in'**
  String get signIn;

  /// No description provided for @noAccountSignUp.
  ///
  /// In en, this message translates to:
  /// **'Don\'t have an account? Sign up'**
  String get noAccountSignUp;

  /// No description provided for @welcomeTo.
  ///
  /// In en, this message translates to:
  /// **'Welcome to\nSmart Budget'**
  String get welcomeTo;

  /// No description provided for @createAccountToStart.
  ///
  /// In en, this message translates to:
  /// **'Create your account to get started.'**
  String get createAccountToStart;

  /// No description provided for @yourName.
  ///
  /// In en, this message translates to:
  /// **'Your name'**
  String get yourName;

  /// No description provided for @emailAddress.
  ///
  /// In en, this message translates to:
  /// **'Email address'**
  String get emailAddress;

  /// No description provided for @continueWithGoogle.
  ///
  /// In en, this message translates to:
  /// **'Continue with Google'**
  String get continueWithGoogle;

  /// No description provided for @haveAccountSignIn.
  ///
  /// In en, this message translates to:
  /// **'Already have an account? Sign in'**
  String get haveAccountSignIn;

  /// No description provided for @almostDone.
  ///
  /// In en, this message translates to:
  /// **'Almost done!'**
  String get almostDone;

  /// No description provided for @regionAndCurrencyPrompt.
  ///
  /// In en, this message translates to:
  /// **'Set your region and preferred currency.'**
  String get regionAndCurrencyPrompt;

  /// No description provided for @regionCountry.
  ///
  /// In en, this message translates to:
  /// **'Region / country'**
  String get regionCountry;

  /// No description provided for @preferredCurrency.
  ///
  /// In en, this message translates to:
  /// **'Preferred currency'**
  String get preferredCurrency;

  /// No description provided for @createAccount.
  ///
  /// In en, this message translates to:
  /// **'Create account'**
  String get createAccount;

  /// No description provided for @enableBiometricLogin.
  ///
  /// In en, this message translates to:
  /// **'Enable biometric unlock?'**
  String get enableBiometricLogin;

  /// No description provided for @biometricSetupBody.
  ///
  /// In en, this message translates to:
  /// **'Use Face ID, Touch ID or your fingerprint to open your budget quickly without typing anything.'**
  String get biometricSetupBody;

  /// No description provided for @enableBiometrics.
  ///
  /// In en, this message translates to:
  /// **'Enable biometrics'**
  String get enableBiometrics;

  /// No description provided for @skipForNow.
  ///
  /// In en, this message translates to:
  /// **'Skip for now'**
  String get skipForNow;

  /// No description provided for @enterName.
  ///
  /// In en, this message translates to:
  /// **'Please enter your name.'**
  String get enterName;

  /// No description provided for @enterValidEmail.
  ///
  /// In en, this message translates to:
  /// **'Please enter a valid email.'**
  String get enterValidEmail;

  /// No description provided for @emailRegistered.
  ///
  /// In en, this message translates to:
  /// **'This email is already registered. Please sign in.'**
  String get emailRegistered;

  /// No description provided for @googleCancelled.
  ///
  /// In en, this message translates to:
  /// **'Google Sign-In was cancelled.'**
  String get googleCancelled;

  /// No description provided for @googleFailed.
  ///
  /// In en, this message translates to:
  /// **'Google Sign-In failed: {error}'**
  String googleFailed(String error);

  /// No description provided for @fillAllFields.
  ///
  /// In en, this message translates to:
  /// **'Please fill in all fields.'**
  String get fillAllFields;

  /// No description provided for @incorrectCredentials.
  ///
  /// In en, this message translates to:
  /// **'Incorrect email or password.'**
  String get incorrectCredentials;

  /// No description provided for @dataSection.
  ///
  /// In en, this message translates to:
  /// **'Data'**
  String get dataSection;

  /// No description provided for @backupData.
  ///
  /// In en, this message translates to:
  /// **'Back up data'**
  String get backupData;

  /// No description provided for @backupDataSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Save all records to a JSON file (receipt photos not included)'**
  String get backupDataSubtitle;

  /// No description provided for @restoreData.
  ///
  /// In en, this message translates to:
  /// **'Restore from backup'**
  String get restoreData;

  /// No description provided for @restoreDataSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Replace current data with a JSON backup'**
  String get restoreDataSubtitle;

  /// No description provided for @restoreConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Restore backup?'**
  String get restoreConfirmTitle;

  /// No description provided for @restoreConfirmBody.
  ///
  /// In en, this message translates to:
  /// **'All current expenses, trips, goals, debts and recurring rules will be replaced by the backup. This cannot be undone.'**
  String get restoreConfirmBody;

  /// No description provided for @restoreAction.
  ///
  /// In en, this message translates to:
  /// **'Restore'**
  String get restoreAction;

  /// No description provided for @backupSaved.
  ///
  /// In en, this message translates to:
  /// **'Backup saved'**
  String get backupSaved;

  /// No description provided for @exportReport.
  ///
  /// In en, this message translates to:
  /// **'Export report'**
  String get exportReport;

  /// No description provided for @exportReportSubtitle.
  ///
  /// In en, this message translates to:
  /// **'CSV or PDF, per category or the full app'**
  String get exportReportSubtitle;

  /// No description provided for @reportCovers.
  ///
  /// In en, this message translates to:
  /// **'Covers'**
  String get reportCovers;

  /// No description provided for @reportPeriod.
  ///
  /// In en, this message translates to:
  /// **'Period'**
  String get reportPeriod;

  /// No description provided for @reportFormat.
  ///
  /// In en, this message translates to:
  /// **'Format'**
  String get reportFormat;

  /// No description provided for @periodThisMonth.
  ///
  /// In en, this message translates to:
  /// **'This month'**
  String get periodThisMonth;

  /// No description provided for @periodThisYear.
  ///
  /// In en, this message translates to:
  /// **'This year'**
  String get periodThisYear;

  /// No description provided for @periodAllTime.
  ///
  /// In en, this message translates to:
  /// **'All time'**
  String get periodAllTime;

  /// No description provided for @exportAction.
  ///
  /// In en, this message translates to:
  /// **'Export'**
  String get exportAction;

  /// No description provided for @reportExported.
  ///
  /// In en, this message translates to:
  /// **'Report exported'**
  String get reportExported;

  /// No description provided for @restoreDone.
  ///
  /// In en, this message translates to:
  /// **'Restored {count} records'**
  String restoreDone(int count);

  /// No description provided for @restoreFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not restore: {error}'**
  String restoreFailed(String error);

  /// No description provided for @exportFailed.
  ///
  /// In en, this message translates to:
  /// **'Export failed: {error}'**
  String exportFailed(String error);

  /// No description provided for @navHome.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get navHome;

  /// No description provided for @navExpenses.
  ///
  /// In en, this message translates to:
  /// **'Expenses'**
  String get navExpenses;

  /// No description provided for @navPurchases.
  ///
  /// In en, this message translates to:
  /// **'Purchases'**
  String get navPurchases;

  /// No description provided for @monthOverview.
  ///
  /// In en, this message translates to:
  /// **'Monthly overview'**
  String get monthOverview;

  /// No description provided for @spentThisMonth.
  ///
  /// In en, this message translates to:
  /// **'Spent this month'**
  String get spentThisMonth;

  /// No description provided for @quickActions.
  ///
  /// In en, this message translates to:
  /// **'Quick actions'**
  String get quickActions;

  /// No description provided for @yourBudgets.
  ///
  /// In en, this message translates to:
  /// **'Your budgets'**
  String get yourBudgets;

  /// No description provided for @transactions.
  ///
  /// In en, this message translates to:
  /// **'Transactions'**
  String get transactions;

  /// No description provided for @analytics.
  ///
  /// In en, this message translates to:
  /// **'Analytics'**
  String get analytics;

  /// No description provided for @byCategory.
  ///
  /// In en, this message translates to:
  /// **'By category'**
  String get byCategory;

  /// No description provided for @byWeek.
  ///
  /// In en, this message translates to:
  /// **'By week'**
  String get byWeek;

  /// No description provided for @today.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get today;

  /// No description provided for @yesterday.
  ///
  /// In en, this message translates to:
  /// **'Yesterday'**
  String get yesterday;

  /// No description provided for @seeAll.
  ///
  /// In en, this message translates to:
  /// **'See all'**
  String get seeAll;

  /// No description provided for @setBudget.
  ///
  /// In en, this message translates to:
  /// **'Set budget'**
  String get setBudget;

  /// No description provided for @noBudgetHint.
  ///
  /// In en, this message translates to:
  /// **'Set a monthly budget to see what\'s left to spend.'**
  String get noBudgetHint;

  /// No description provided for @expenseShort.
  ///
  /// In en, this message translates to:
  /// **'Expense'**
  String get expenseShort;

  /// No description provided for @purchaseShort.
  ///
  /// In en, this message translates to:
  /// **'Purchase'**
  String get purchaseShort;

  /// No description provided for @tripShort.
  ///
  /// In en, this message translates to:
  /// **'Trip'**
  String get tripShort;

  /// No description provided for @goalShort.
  ///
  /// In en, this message translates to:
  /// **'Goal'**
  String get goalShort;

  /// No description provided for @savingsProgress.
  ///
  /// In en, this message translates to:
  /// **'Savings progress'**
  String get savingsProgress;

  /// No description provided for @tripsLabel.
  ///
  /// In en, this message translates to:
  /// **'Trips'**
  String get tripsLabel;

  /// No description provided for @inProgress.
  ///
  /// In en, this message translates to:
  /// **'In progress'**
  String get inProgress;

  /// No description provided for @completed.
  ///
  /// In en, this message translates to:
  /// **'Completed'**
  String get completed;

  /// No description provided for @overBudget.
  ///
  /// In en, this message translates to:
  /// **'Over budget'**
  String get overBudget;

  /// No description provided for @onTrack.
  ///
  /// In en, this message translates to:
  /// **'On track'**
  String get onTrack;

  /// No description provided for @noTripsHint.
  ///
  /// In en, this message translates to:
  /// **'Plan a trip budget and track its expenses in any currency.'**
  String get noTripsHint;

  /// No description provided for @ofBudget.
  ///
  /// In en, this message translates to:
  /// **'of {amount}'**
  String ofBudget(String amount);

  /// No description provided for @overBudgetBy.
  ///
  /// In en, this message translates to:
  /// **'Over budget by {amount}'**
  String overBudgetBy(String amount);

  /// No description provided for @leftToSpend.
  ///
  /// In en, this message translates to:
  /// **'{amount} left to spend'**
  String leftToSpend(String amount);

  /// No description provided for @navPlans.
  ///
  /// In en, this message translates to:
  /// **'Plans'**
  String get navPlans;

  /// No description provided for @plansSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Purchases, trips and savings goals'**
  String get plansSubtitle;

  /// No description provided for @navSettings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get navSettings;

  /// No description provided for @preferences.
  ///
  /// In en, this message translates to:
  /// **'Preferences'**
  String get preferences;

  /// No description provided for @chooseCurrency.
  ///
  /// In en, this message translates to:
  /// **'Choose display currency'**
  String get chooseCurrency;

  /// No description provided for @themeSystem.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get themeSystem;

  /// No description provided for @fieldRequired.
  ///
  /// In en, this message translates to:
  /// **'This field is required'**
  String get fieldRequired;

  /// No description provided for @enterValidAmount.
  ///
  /// In en, this message translates to:
  /// **'Enter an amount greater than 0'**
  String get enterValidAmount;

  /// No description provided for @demoSection.
  ///
  /// In en, this message translates to:
  /// **'Demo'**
  String get demoSection;

  /// No description provided for @demoMode.
  ///
  /// In en, this message translates to:
  /// **'Demo mode'**
  String get demoMode;

  /// No description provided for @demoModeSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Explore the app with sample December 2026 data. Your own data stays untouched.'**
  String get demoModeSubtitle;

  /// No description provided for @demoEnterTitle.
  ///
  /// In en, this message translates to:
  /// **'Switch to demo data?'**
  String get demoEnterTitle;

  /// No description provided for @demoEnterBody.
  ///
  /// In en, this message translates to:
  /// **'The app will show a separate set of sample data. Your own data is kept safe and comes back when you turn demo mode off.'**
  String get demoEnterBody;

  /// No description provided for @demoExitTitle.
  ///
  /// In en, this message translates to:
  /// **'Leave demo mode?'**
  String get demoExitTitle;

  /// No description provided for @demoExitBody.
  ///
  /// In en, this message translates to:
  /// **'You will go back to your own data. Changes made in demo mode stay in the demo data.'**
  String get demoExitBody;

  /// No description provided for @resetDemoData.
  ///
  /// In en, this message translates to:
  /// **'Reset demo data'**
  String get resetDemoData;

  /// No description provided for @resetDemoDataSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Restore the sample data to its original state'**
  String get resetDemoDataSubtitle;

  /// No description provided for @resetDemoConfirm.
  ///
  /// In en, this message translates to:
  /// **'Every change made in demo mode will be replaced with fresh sample data. Your own data is not affected.'**
  String get resetDemoConfirm;

  /// No description provided for @demoDataRestored.
  ///
  /// In en, this message translates to:
  /// **'Demo data restored'**
  String get demoDataRestored;

  /// No description provided for @demoBadge.
  ///
  /// In en, this message translates to:
  /// **'Demo data'**
  String get demoBadge;

  /// No description provided for @turnOn.
  ///
  /// In en, this message translates to:
  /// **'Turn on'**
  String get turnOn;

  /// No description provided for @turnOff.
  ///
  /// In en, this message translates to:
  /// **'Turn off'**
  String get turnOff;

  /// No description provided for @reset.
  ///
  /// In en, this message translates to:
  /// **'Reset'**
  String get reset;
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
      <String>['ar', 'en', 'fr'].contains(locale.languageCode);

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
    case 'fr':
      return AppLocalizationsFr();
  }

  throw FlutterError(
      'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
      'an issue with the localizations generation tool. Please file an issue '
      'on GitHub with a reproducible sample app and the gen-l10n configuration '
      'that was used.');
}
