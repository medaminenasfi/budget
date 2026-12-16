// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Smart Budget Manager';

  @override
  String get homeTitle => 'Smart Budget';

  @override
  String get cancel => 'Cancel';

  @override
  String get save => 'Save';

  @override
  String get add => 'Add';

  @override
  String get edit => 'Edit';

  @override
  String get delete => 'Delete';

  @override
  String get select => 'Select';

  @override
  String get close => 'Close';

  @override
  String get back => 'Back';

  @override
  String get continueLabel => 'Continue';

  @override
  String get or => 'or';

  @override
  String get clearAll => 'Clear all';

  @override
  String get clearSearch => 'Clear search';

  @override
  String get notSet => 'Not set';

  @override
  String get general => 'General';

  @override
  String couldNotLoad(String error) {
    return 'Could not load data: $error';
  }

  @override
  String get titleLabel => 'Title';

  @override
  String get categoryLabel => 'Category';

  @override
  String get currency => 'Currency';

  @override
  String amountIn(String currency) {
    return 'Amount ($currency)';
  }

  @override
  String get dateLabel => 'Date';

  @override
  String get notes => 'Notes';

  @override
  String get selectCategory => '— Select category —';

  @override
  String get allCategories => 'All categories';

  @override
  String get allCurrencies => 'All currencies';

  @override
  String convertedPreview(String amount) {
    return 'Converted: $amount';
  }

  @override
  String noRateWarning(String currency) {
    return 'No exchange rate set for $currency — converting 1:1. Set it in Settings › Exchange rates.';
  }

  @override
  String get budget => 'Budget';

  @override
  String get spent => 'Spent';

  @override
  String get remaining => 'Remaining';

  @override
  String get target => 'Target';

  @override
  String get funded => 'Funded';

  @override
  String get goals => 'Goals';

  @override
  String get saved => 'Saved';

  @override
  String budgetIn(String currency) {
    return 'Budget ($currency)';
  }

  @override
  String get attachReceipt => 'Attach receipt';

  @override
  String get viewReceipt => 'View receipt';

  @override
  String get removeReceipt => 'Remove receipt';

  @override
  String get takePhoto => 'Take photo';

  @override
  String get chooseFromGallery => 'Choose from gallery';

  @override
  String get receipt => 'Receipt';

  @override
  String get receiptMissing =>
      'The receipt image can\'t be found on this device.';

  @override
  String get monthlyExpenses => 'Monthly Expenses';

  @override
  String get specialPurchases => 'Special Purchases';

  @override
  String get travel => 'Travel';

  @override
  String get savings => 'Savings';

  @override
  String get debtTracker => 'Debt Tracker';

  @override
  String get subFoodDining => 'Food & Dining';

  @override
  String get subGroceries => 'Groceries';

  @override
  String get subTransport => 'Transport';

  @override
  String get subShopping => 'Shopping';

  @override
  String get subBills => 'Bills & Utilities';

  @override
  String get subRent => 'Rent / Housing';

  @override
  String get subHealth => 'Health';

  @override
  String get subEntertainment => 'Entertainment';

  @override
  String get subEducation => 'Education';

  @override
  String get subSubscriptions => 'Subscriptions';

  @override
  String get subPersonalCare => 'Personal Care';

  @override
  String get subFamily => 'Family';

  @override
  String get subOther => 'Other';

  @override
  String get subHotel => 'Hotel';

  @override
  String get subTickets => 'Tickets';

  @override
  String get subFood => 'Food';

  @override
  String get subActivities => 'Activities';

  @override
  String thisMonthIn(String currency) {
    return 'This month in $currency';
  }

  @override
  String helloName(String name) {
    return 'Hello, $name!';
  }

  @override
  String get yourBudgetSummary => 'Your budget summary';

  @override
  String get budgetAlerts => 'Budget alerts';

  @override
  String percentUsed(int percent) {
    return '$percent% used';
  }

  @override
  String tripNamed(String name) {
    return 'Trip: $name';
  }

  @override
  String youOweOwed(String owe, String owed) {
    return 'You owe $owe · Owed $owed';
  }

  @override
  String netPosition(String amount) {
    return 'Net: $amount';
  }

  @override
  String spentAmount(String amount) {
    return 'Spent $amount';
  }

  @override
  String fundedAmount(String amount) {
    return 'Funded $amount';
  }

  @override
  String remainingAmount(String amount) {
    return 'Remaining $amount';
  }

  @override
  String get noBudgetSet => 'No budget set';

  @override
  String get addPurchaseToStart => 'Add a purchase to start';

  @override
  String get addGoalToStart => 'Add a goal to start';

  @override
  String get noActiveDebts => 'No active debts';

  @override
  String get quickAdd => 'Quick add';

  @override
  String get accountAndSettings => 'Account & settings';

  @override
  String get sixMonthTrend => 'Six-month trend';

  @override
  String get addExpense => 'Add expense';

  @override
  String get editExpense => 'Edit expense';

  @override
  String get filters => 'Filters';

  @override
  String get setMonthlyBudget => 'Set monthly budget';

  @override
  String get searchExpenses => 'Search expenses';

  @override
  String get noExpensesYet => 'No expenses yet. Add your first one.';

  @override
  String get selectMonth => 'Select month';

  @override
  String minAmount(String currency) {
    return 'Min ($currency)';
  }

  @override
  String maxAmount(String currency) {
    return 'Max ($currency)';
  }

  @override
  String get dateRange => 'Date range';

  @override
  String get spendingByCategory => 'Spending by category';

  @override
  String get spendingByWeek => 'Spending by week';

  @override
  String weekShort(int n) {
    return 'W$n';
  }

  @override
  String get recurringBadge => 'Recurring';

  @override
  String get specialIntro =>
      'Add an item and its price, then add money until you reach the full amount. Tick it once bought.';

  @override
  String get searchPurchases => 'Search purchases';

  @override
  String get noSpecialPurchases => 'No special purchases yet. Add one.';

  @override
  String get addPurchase => 'Add purchase';

  @override
  String get addSpecialPurchase => 'Add special purchase';

  @override
  String get editPurchase => 'Edit purchase';

  @override
  String get itemName => 'Item name';

  @override
  String targetPrice(String currency) {
    return 'Target price ($currency)';
  }

  @override
  String addMoneyTo(String title) {
    return 'Add money to $title';
  }

  @override
  String get addMoney => 'Add money';

  @override
  String targetSavedRemaining(String target, String saved, String remaining) {
    return 'Target $target · Saved $saved · Remaining $remaining';
  }

  @override
  String completedAmount(String amount) {
    return 'Completed $amount';
  }

  @override
  String savedRemaining(String saved, String remaining) {
    return 'Saved $saved · Remaining $remaining';
  }

  @override
  String get purchased => 'Purchased';

  @override
  String get history => 'History';

  @override
  String get noContributions => 'No money added yet.';

  @override
  String get autoSaveTag => 'Auto-save';

  @override
  String get noTrips => 'No trips yet. Add your first trip.';

  @override
  String get addTrip => 'Add trip';

  @override
  String get editTrip => 'Edit trip';

  @override
  String get deleteTripTitle => 'Delete trip?';

  @override
  String deleteTripBody(String name) {
    return '$name and all its expenses will be deleted.';
  }

  @override
  String get destination => 'Destination';

  @override
  String tripDates(String start, String end) {
    return '$start – $end';
  }

  @override
  String budgetRemaining(String budget, String remaining) {
    return 'Budget $budget · Remaining $remaining';
  }

  @override
  String get startLabel => 'Start';

  @override
  String get endLabel => 'End';

  @override
  String existingExpenses(String spent, String remaining) {
    return 'Existing expenses $spent. Remaining with this budget: $remaining';
  }

  @override
  String get searchTravel => 'Search travel expenses';

  @override
  String get noTripExpenses => 'No trip expenses yet.';

  @override
  String get addTravelExpense => 'Add travel expense';

  @override
  String get editTravelExpense => 'Edit travel expense';

  @override
  String get savingsIntro =>
      'Add a goal, then add money until it is complete. You can have many goals and auto-save into them.';

  @override
  String get searchSavings => 'Search savings';

  @override
  String get noSavingsGoals => 'No savings goals yet. Add one.';

  @override
  String get addGoal => 'Add goal';

  @override
  String get addSavingsGoal => 'Add savings goal';

  @override
  String get editGoal => 'Edit goal';

  @override
  String get goalName => 'Goal name';

  @override
  String goalAmount(String currency) {
    return 'Goal amount ($currency)';
  }

  @override
  String get savingsGoal => 'Savings goal';

  @override
  String get autoSave => 'Auto-save';

  @override
  String get noActiveDebtsLong =>
      'No active debts. Add who you owe or who owes you.';

  @override
  String get iOwe => 'I owe';

  @override
  String get owedToMe => 'Owed to me';

  @override
  String get net => 'Net';

  @override
  String dueOn(String date) {
    return 'Due $date';
  }

  @override
  String originalAmount(String amount) {
    return 'Originally $amount';
  }

  @override
  String get settled => 'Settled';

  @override
  String get settledHistory => 'Settled history';

  @override
  String get noSettledDebts => 'No settled debts yet.';

  @override
  String get addDebt => 'Add debt';

  @override
  String get person => 'Person';

  @override
  String get dueDate => 'Due date';

  @override
  String payPerson(String name) {
    return 'Pay $name';
  }

  @override
  String receiveFrom(String name) {
    return 'Payment from $name';
  }

  @override
  String payment(String currency) {
    return 'Payment ($currency)';
  }

  @override
  String get settleAll => 'Settle all';

  @override
  String get pay => 'Pay';

  @override
  String get recordAsExpense => 'Also add to Monthly Expenses';

  @override
  String debtPaymentTitle(String name) {
    return 'Debt payment: $name';
  }

  @override
  String get exchangeRates => 'Exchange rates';

  @override
  String get exchangeRatesSubtitle =>
      'Manual rates to TND used for conversions';

  @override
  String get ratesNote =>
      'Rates are locked into each entry when it is saved, so changing a rate never changes past entries.';

  @override
  String get rateNotSet => 'No rate set — amounts convert 1:1';

  @override
  String rateValue(String currency, String rate) {
    return '1 $currency = $rate TND';
  }

  @override
  String updatedOn(String date) {
    return 'Updated $date';
  }

  @override
  String setRateFor(String currency) {
    return 'Rate for $currency';
  }

  @override
  String rateLabel(String currency) {
    return 'TND for 1 $currency';
  }

  @override
  String get recurringExpenses => 'Recurring expenses';

  @override
  String get recurringExpensesSubtitle =>
      'Bills, subscriptions and auto-save that repeat';

  @override
  String get processDueRules => 'Apply due rules now';

  @override
  String get recurringIntro =>
      'Bills and subscriptions (rent, Netflix) are added to Monthly Expenses on their due date. Auto-save rules put money into a savings goal. Due rules are applied every time the app opens.';

  @override
  String get noRecurringRules =>
      'None yet. Tap + to add rent, bills, subscriptions or an auto-save.';

  @override
  String nextDue(String date) {
    return 'Next $date';
  }

  @override
  String get rulePaused => 'Paused';

  @override
  String get addRecurring => 'Add recurring rule';

  @override
  String get ruleKindExpense => 'Expense';

  @override
  String get recurringHint => 'e.g. Netflix, Rent';

  @override
  String get frequency => 'Frequency';

  @override
  String get weekly => 'Weekly';

  @override
  String get monthly => 'Monthly';

  @override
  String get yearly => 'Yearly';

  @override
  String get firstDueDate => 'First due';

  @override
  String autoSaveInto(String goal) {
    return 'Auto-save into $goal';
  }

  @override
  String get noGoalsForAutoSave => 'Add an unfinished savings goal first.';

  @override
  String appliedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count due items applied',
      one: '1 due item applied',
      zero: 'Nothing was due',
    );
    return '$_temp0';
  }

  @override
  String get settings => 'Settings';

  @override
  String get profile => 'Profile';

  @override
  String get appearance => 'Appearance';

  @override
  String get themeSystemDefault => 'System default';

  @override
  String get themeLight => 'Light';

  @override
  String get themeDark => 'Dark';

  @override
  String get displayCurrency => 'Display currency';

  @override
  String get currencyChangedNote =>
      'Totals across the app are shown in this currency.';

  @override
  String currencyChangedTo(String currency) {
    return 'Display currency changed to $currency.';
  }

  @override
  String noRateForDisplay(String currency) {
    return 'No exchange rate set for $currency. Amounts show 1:1 until you set one below.';
  }

  @override
  String get language => 'Language';

  @override
  String get languageEnglish => 'English';

  @override
  String get languageFrench => 'Français';

  @override
  String get languageArabic => 'العربية';

  @override
  String get more => 'Alerts & automation';

  @override
  String get budgetAlertNotifications => 'Budget alert notifications';

  @override
  String budgetAlertNotificationsSubtitle(int percent) {
    return 'Notify once when a budget reaches $percent% and 100%';
  }

  @override
  String get alertThreshold => 'Warn at';

  @override
  String get notificationPermissionDenied =>
      'Notification permission was denied.';

  @override
  String get changePassword => 'Change password';

  @override
  String get currentPassword => 'Current password';

  @override
  String get newPassword => 'New password';

  @override
  String get passwordUpdated => 'Password updated';

  @override
  String get passwordTooShort => 'Password must be at least 6 characters.';

  @override
  String get accountNotFound => 'Account not found.';

  @override
  String get googleNoPassword =>
      'Google accounts sign in with Google, not a password.';

  @override
  String get wrongCurrentPassword => 'Current password is incorrect.';

  @override
  String get security => 'Security';

  @override
  String get appPin => 'App PIN';

  @override
  String get appPinOn => 'The app asks for your PIN';

  @override
  String get appPinOff => 'Lock the app with a 4–6 digit PIN';

  @override
  String get changePin => 'Change PIN';

  @override
  String get enterNewPin => 'Enter a new PIN (4–6 digits)';

  @override
  String get confirmPin => 'Confirm the PIN';

  @override
  String get pinsDontMatch => 'The PINs don\'t match.';

  @override
  String get pinTooShort => 'The PIN must be 4 to 6 digits.';

  @override
  String get pinSet => 'PIN lock is on';

  @override
  String get pinRemoved => 'PIN removed';

  @override
  String get lockNote =>
      'With a PIN or biometric login on, the app locks when it starts and after 30 seconds in the background.';

  @override
  String get biometricLogin => 'Biometric unlock';

  @override
  String get biometricNotAvailable => 'Not available on this device';

  @override
  String get biometricEnabledSubtitle => 'Face ID / fingerprint enabled';

  @override
  String get biometricSetupSubtitle => 'Use fingerprint or face to unlock';

  @override
  String get signOut => 'Sign out';

  @override
  String get signOutConfirm => 'Are you sure you want to sign out?';

  @override
  String get about => 'About';

  @override
  String get dataStorage => 'Data storage';

  @override
  String get dataStorageSubtitle => 'All data stored locally on device';

  @override
  String version(String version) {
    return 'Version $version';
  }

  @override
  String get profileUpdated => 'Profile updated';

  @override
  String get notLoggedIn => 'Not signed in';

  @override
  String get googleAccount => 'Google account';

  @override
  String get changePhoto => 'Change photo';

  @override
  String get editProfile => 'Edit profile';

  @override
  String get name => 'Name';

  @override
  String get emailCannotChange => 'Email (cannot be changed)';

  @override
  String get region => 'Region';

  @override
  String get appLocked => 'Smart Budget is locked';

  @override
  String get enterPin => 'Enter your PIN';

  @override
  String get wrongPin => 'Wrong PIN. Try again.';

  @override
  String tryAgainIn(int seconds) {
    return 'Too many attempts. Try again in $seconds s.';
  }

  @override
  String get unlockWithBiometrics => 'Unlock with biometrics';

  @override
  String get forgotPinSignOut => 'Forgot PIN? Sign out';

  @override
  String get authReason => 'Authenticate to access your budget';

  @override
  String get bioCancelled => 'Authentication was cancelled.';

  @override
  String get bioUnsupported => 'Device authentication isn\'t supported here.';

  @override
  String get bioNoHardware =>
      'No biometric hardware is available on this device.';

  @override
  String get bioNotEnrolled =>
      'Set up Face ID, fingerprint or another biometric in your device settings first.';

  @override
  String get bioLockedOut =>
      'Biometrics are locked. Unlock them in your device settings, then try again.';

  @override
  String get bioPasscodeNotSet =>
      'Set a device passcode before enabling biometrics.';

  @override
  String get bioUnknown =>
      'Device authentication could not be completed. Check your device security settings and try again.';

  @override
  String get welcomeBack => 'Welcome back';

  @override
  String get signInToYourBudget => 'Sign in to your budget';

  @override
  String get email => 'Email';

  @override
  String get password => 'Password';

  @override
  String get signIn => 'Sign in';

  @override
  String get noAccountSignUp => 'Don\'t have an account? Sign up';

  @override
  String get welcomeTo => 'Welcome to\nSmart Budget';

  @override
  String get createAccountToStart => 'Create your account to get started.';

  @override
  String get yourName => 'Your name';

  @override
  String get emailAddress => 'Email address';

  @override
  String get continueWithGoogle => 'Continue with Google';

  @override
  String get haveAccountSignIn => 'Already have an account? Sign in';

  @override
  String get almostDone => 'Almost done!';

  @override
  String get regionAndCurrencyPrompt =>
      'Set your region and preferred currency.';

  @override
  String get regionCountry => 'Region / country';

  @override
  String get preferredCurrency => 'Preferred currency';

  @override
  String get createAccount => 'Create account';

  @override
  String get enableBiometricLogin => 'Enable biometric unlock?';

  @override
  String get biometricSetupBody =>
      'Use Face ID, Touch ID or your fingerprint to open your budget quickly without typing anything.';

  @override
  String get enableBiometrics => 'Enable biometrics';

  @override
  String get skipForNow => 'Skip for now';

  @override
  String get enterName => 'Please enter your name.';

  @override
  String get enterValidEmail => 'Please enter a valid email.';

  @override
  String get emailRegistered =>
      'This email is already registered. Please sign in.';

  @override
  String get googleCancelled => 'Google Sign-In was cancelled.';

  @override
  String googleFailed(String error) {
    return 'Google Sign-In failed: $error';
  }

  @override
  String get fillAllFields => 'Please fill in all fields.';

  @override
  String get incorrectCredentials => 'Incorrect email or password.';

  @override
  String get dataSection => 'Data';

  @override
  String get backupData => 'Back up data';

  @override
  String get backupDataSubtitle =>
      'Save all records to a JSON file (receipt photos not included)';

  @override
  String get restoreData => 'Restore from backup';

  @override
  String get restoreDataSubtitle => 'Replace current data with a JSON backup';

  @override
  String get restoreConfirmTitle => 'Restore backup?';

  @override
  String get restoreConfirmBody =>
      'All current expenses, trips, goals, debts and recurring rules will be replaced by the backup. This cannot be undone.';

  @override
  String get restoreAction => 'Restore';

  @override
  String get backupSaved => 'Backup saved';

  @override
  String get exportReport => 'Export report';

  @override
  String get exportReportSubtitle => 'CSV or PDF, per category or the full app';

  @override
  String get reportCovers => 'Covers';

  @override
  String get reportPeriod => 'Period';

  @override
  String get reportFormat => 'Format';

  @override
  String get periodThisMonth => 'This month';

  @override
  String get periodThisYear => 'This year';

  @override
  String get periodAllTime => 'All time';

  @override
  String get exportAction => 'Export';

  @override
  String get reportExported => 'Report exported';

  @override
  String restoreDone(int count) {
    return 'Restored $count records';
  }

  @override
  String restoreFailed(String error) {
    return 'Could not restore: $error';
  }

  @override
  String exportFailed(String error) {
    return 'Export failed: $error';
  }

  @override
  String get navHome => 'Home';

  @override
  String get navExpenses => 'Expenses';

  @override
  String get navPurchases => 'Purchases';

  @override
  String get monthOverview => 'Monthly overview';

  @override
  String get spentThisMonth => 'Spent this month';

  @override
  String get quickActions => 'Quick actions';

  @override
  String get yourBudgets => 'Your budgets';

  @override
  String get transactions => 'Transactions';

  @override
  String get analytics => 'Analytics';

  @override
  String get byCategory => 'By category';

  @override
  String get byWeek => 'By week';

  @override
  String get today => 'Today';

  @override
  String get yesterday => 'Yesterday';

  @override
  String get seeAll => 'See all';

  @override
  String get setBudget => 'Set budget';

  @override
  String get noBudgetHint =>
      'Set a monthly budget to see what\'s left to spend.';

  @override
  String get expenseShort => 'Expense';

  @override
  String get purchaseShort => 'Purchase';

  @override
  String get tripShort => 'Trip';

  @override
  String get goalShort => 'Goal';

  @override
  String get savingsProgress => 'Savings progress';

  @override
  String get tripsLabel => 'Trips';

  @override
  String get inProgress => 'In progress';

  @override
  String get completed => 'Completed';

  @override
  String get overBudget => 'Over budget';

  @override
  String get onTrack => 'On track';

  @override
  String get noTripsHint =>
      'Plan a trip budget and track its expenses in any currency.';

  @override
  String ofBudget(String amount) {
    return 'of $amount';
  }

  @override
  String overBudgetBy(String amount) {
    return 'Over budget by $amount';
  }

  @override
  String leftToSpend(String amount) {
    return '$amount left to spend';
  }

  @override
  String get navPlans => 'Plans';

  @override
  String get plansSubtitle => 'Purchases, trips and savings goals';

  @override
  String get navSettings => 'Settings';

  @override
  String get preferences => 'Preferences';

  @override
  String get chooseCurrency => 'Choose display currency';

  @override
  String get themeSystem => 'System';

  @override
  String get fieldRequired => 'This field is required';

  @override
  String get enterValidAmount => 'Enter an amount greater than 0';

  @override
  String get demoSection => 'Demo';

  @override
  String get demoMode => 'Demo mode';

  @override
  String get demoModeSubtitle =>
      'Explore the app with sample December 2026 data. Your own data stays untouched.';

  @override
  String get demoEnterTitle => 'Switch to demo data?';

  @override
  String get demoEnterBody =>
      'The app will show a separate set of sample data. Your own data is kept safe and comes back when you turn demo mode off.';

  @override
  String get demoExitTitle => 'Leave demo mode?';

  @override
  String get demoExitBody =>
      'You will go back to your own data. Changes made in demo mode stay in the demo data.';

  @override
  String get resetDemoData => 'Reset demo data';

  @override
  String get resetDemoDataSubtitle =>
      'Restore the sample data to its original state';

  @override
  String get resetDemoConfirm =>
      'Every change made in demo mode will be replaced with fresh sample data. Your own data is not affected.';

  @override
  String get demoDataRestored => 'Demo data restored';

  @override
  String get demoBadge => 'Demo data';

  @override
  String get turnOn => 'Turn on';

  @override
  String get turnOff => 'Turn off';

  @override
  String get reset => 'Reset';
}
