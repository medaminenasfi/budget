// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Arabic (`ar`).
class AppLocalizationsAr extends AppLocalizations {
  AppLocalizationsAr([String locale = 'ar']) : super(locale);

  @override
  String get appTitle => 'مدير الميزانية الذكي';

  @override
  String get homeTitle => 'الميزانية الذكية';

  @override
  String thisMonthIn(String currency) {
    return 'هذا الشهر بـ $currency';
  }

  @override
  String helloName(String name) {
    return 'مرحبًا، $name!';
  }

  @override
  String get yourBudgetSummary => 'ملخص ميزانيتك';

  @override
  String get budgetAlerts => 'تنبيهات الميزانية';

  @override
  String percentUsed(int percent) {
    return 'تم استخدام $percent%';
  }

  @override
  String youOweOwed(String owe, String owed) {
    return 'أنت مدين بـ $owe · لك $owed';
  }

  @override
  String netPosition(String amount) {
    return 'الصافي: $amount';
  }

  @override
  String spentAmount(String amount) {
    return 'المصروف $amount';
  }

  @override
  String fundedAmount(String amount) {
    return 'الممول $amount';
  }

  @override
  String remainingAmount(String amount) {
    return 'المتبقي $amount';
  }

  @override
  String get noBudgetSet => 'لا توجد ميزانية محددة';

  @override
  String get addPurchaseToStart => 'أضف عملية شراء للبدء';

  @override
  String get addGoalToStart => 'أضف هدفًا للبدء';

  @override
  String get addExpense => 'إضافة مصروف';

  @override
  String get accountAndSettings => 'الحساب والإعدادات';

  @override
  String get sixMonthTrend => 'الاتجاه خلال ستة أشهر';

  @override
  String get monthlyExpenses => 'المصروفات الشهرية';

  @override
  String get specialPurchases => 'المشتريات الخاصة';

  @override
  String get travel => 'السفر';

  @override
  String get savings => 'المدخرات';

  @override
  String get debtTracker => 'متابعة الديون';

  @override
  String get settings => 'الإعدادات';

  @override
  String get profile => 'الملف الشخصي';

  @override
  String get appearance => 'المظهر';

  @override
  String get themeSystemDefault => 'النظام الافتراضي';

  @override
  String get themeLight => 'فاتح';

  @override
  String get themeDark => 'داكن';

  @override
  String get currency => 'العملة';

  @override
  String get displayCurrency => 'عملة العرض';

  @override
  String get currencyChangedNote =>
      'تغيير العملة يحدّث المبالغ في التطبيق بأكمله.';

  @override
  String get language => 'اللغة';

  @override
  String get languageEnglish => 'English';

  @override
  String get languageFrench => 'Français';

  @override
  String get languageArabic => 'العربية';

  @override
  String get more => 'المزيد';

  @override
  String get budgetAlertNotifications => 'إشعارات تنبيه الميزانية';

  @override
  String get budgetAlertNotificationsSubtitle =>
      'احصل على إشعار عندما تصل الميزانية إلى 80% أو 100%';

  @override
  String get notificationPermissionDenied => 'تم رفض إذن الإشعارات.';

  @override
  String get recurringExpenses => 'المصروفات المتكررة';

  @override
  String get recurringExpensesSubtitle =>
      'الاشتراكات والفواتير التي تتكرر تلقائيًا';

  @override
  String get changePassword => 'تغيير كلمة المرور';

  @override
  String get security => 'الأمان';

  @override
  String get biometricLogin => 'تسجيل الدخول البيومتري';

  @override
  String get biometricNotAvailable => 'غير متوفر على هذا الجهاز';

  @override
  String get biometricEnabledSubtitle => 'تم تفعيل Face ID / بصمة الإصبع';

  @override
  String get biometricSetupSubtitle =>
      'استخدم بصمة الإصبع أو الوجه لتسجيل الدخول';

  @override
  String get signOut => 'تسجيل الخروج';

  @override
  String get about => 'حول';

  @override
  String get dataStorage => 'تخزين البيانات';

  @override
  String get dataStorageSubtitle => 'جميع البيانات مخزنة محليًا على الجهاز';

  @override
  String version(String version) {
    return 'الإصدار $version';
  }

  @override
  String get welcomeBack => 'مرحبًا بعودتك';

  @override
  String get signInToYourBudget => 'سجّل الدخول إلى ميزانيتك';

  @override
  String get email => 'البريد الإلكتروني';

  @override
  String get password => 'كلمة المرور';

  @override
  String get signIn => 'تسجيل الدخول';

  @override
  String get useBiometrics => 'استخدام البصمة';

  @override
  String get noAccountSignUp => 'ليس لديك حساب؟ سجّل الآن';

  @override
  String get welcomeTo => 'مرحبًا بك في\nالميزانية الذكية';

  @override
  String get createAccountToStart => 'أنشئ حسابك للبدء.';

  @override
  String get yourName => 'اسمك';

  @override
  String get emailAddress => 'عنوان البريد الإلكتروني';

  @override
  String get continueLabel => 'متابعة';

  @override
  String get continueWithGoogle => 'المتابعة عبر Google';

  @override
  String get haveAccountSignIn => 'لديك حساب بالفعل؟ سجّل الدخول';

  @override
  String get almostDone => 'على وشك الانتهاء!';

  @override
  String get regionAndCurrencyPrompt => 'حدد منطقتك وعملتك المفضلة.';

  @override
  String get regionCountry => 'المنطقة / البلد';

  @override
  String get preferredCurrency => 'العملة المفضلة';

  @override
  String get createAccount => 'إنشاء حساب';

  @override
  String get back => 'رجوع';

  @override
  String get enableBiometricLogin => 'تفعيل تسجيل الدخول البيومتري؟';

  @override
  String get biometricSetupBody =>
      'استخدم Face ID أو Touch ID أو بصمة الإصبع للوصول السريع إلى ميزانيتك دون كتابة كلمة المرور.';

  @override
  String get enableBiometrics => 'تفعيل البصمة';

  @override
  String get skipForNow => 'التخطي الآن';
}
