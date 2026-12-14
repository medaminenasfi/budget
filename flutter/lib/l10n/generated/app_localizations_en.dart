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
  String get addExpense => 'Add expense';

  @override
  String get accountAndSettings => 'Account & settings';

  @override
  String get sixMonthTrend => 'Six-month trend';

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
  String get currency => 'Currency';

  @override
  String get displayCurrency => 'Display Currency';

  @override
  String get currencyChangedNote =>
      'Changing currency updates amounts across the entire app.';

  @override
  String get language => 'Language';

  @override
  String get languageEnglish => 'English';

  @override
  String get languageFrench => 'Français';

  @override
  String get languageArabic => 'العربية';

  @override
  String get more => 'More';

  @override
  String get budgetAlertNotifications => 'Budget alert notifications';

  @override
  String get budgetAlertNotificationsSubtitle =>
      'Get notified when a budget reaches 80% or 100%';

  @override
  String get notificationPermissionDenied =>
      'Notification permission was denied.';

  @override
  String get recurringExpenses => 'Recurring expenses';

  @override
  String get recurringExpensesSubtitle =>
      'Subscriptions and bills that repeat automatically';

  @override
  String get changePassword => 'Change password';

  @override
  String get security => 'Security';

  @override
  String get biometricLogin => 'Biometric Login';

  @override
  String get biometricNotAvailable => 'Not available on this device';

  @override
  String get biometricEnabledSubtitle => 'Face ID / Fingerprint enabled';

  @override
  String get biometricSetupSubtitle => 'Use fingerprint or face to log in';

  @override
  String get signOut => 'Sign Out';

  @override
  String get about => 'About';

  @override
  String get dataStorage => 'Data Storage';

  @override
  String get dataStorageSubtitle => 'All data stored locally on device';

  @override
  String version(String version) {
    return 'Version $version';
  }

  @override
  String get welcomeBack => 'Welcome back';

  @override
  String get signInToYourBudget => 'Sign in to your budget';

  @override
  String get email => 'Email';

  @override
  String get password => 'Password';

  @override
  String get signIn => 'Sign In';

  @override
  String get useBiometrics => 'Use Biometrics';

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
  String get continueLabel => 'Continue';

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
  String get regionCountry => 'Region / Country';

  @override
  String get preferredCurrency => 'Preferred currency';

  @override
  String get createAccount => 'Create Account';

  @override
  String get back => 'Back';

  @override
  String get enableBiometricLogin => 'Enable Biometric Login?';

  @override
  String get biometricSetupBody =>
      'Use Face ID, Touch ID, or fingerprint to quickly access your budget without typing your password.';

  @override
  String get enableBiometrics => 'Enable Biometrics';

  @override
  String get skipForNow => 'Skip for now';
}
