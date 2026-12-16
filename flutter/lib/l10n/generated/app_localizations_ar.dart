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
  String get cancel => 'إلغاء';

  @override
  String get save => 'حفظ';

  @override
  String get add => 'إضافة';

  @override
  String get edit => 'تعديل';

  @override
  String get delete => 'حذف';

  @override
  String get select => 'اختيار';

  @override
  String get close => 'إغلاق';

  @override
  String get back => 'رجوع';

  @override
  String get continueLabel => 'متابعة';

  @override
  String get or => 'أو';

  @override
  String get clearAll => 'مسح الكل';

  @override
  String get clearSearch => 'مسح البحث';

  @override
  String get notSet => 'غير محدد';

  @override
  String get general => 'عام';

  @override
  String couldNotLoad(String error) {
    return 'تعذّر تحميل البيانات: $error';
  }

  @override
  String get titleLabel => 'العنوان';

  @override
  String get categoryLabel => 'الفئة';

  @override
  String get currency => 'العملة';

  @override
  String amountIn(String currency) {
    return 'المبلغ ($currency)';
  }

  @override
  String get dateLabel => 'التاريخ';

  @override
  String get notes => 'ملاحظات';

  @override
  String get selectCategory => '— اختر فئة —';

  @override
  String get allCategories => 'كل الفئات';

  @override
  String get allCurrencies => 'كل العملات';

  @override
  String convertedPreview(String amount) {
    return 'بعد التحويل: $amount';
  }

  @override
  String noRateWarning(String currency) {
    return 'لا يوجد سعر صرف لـ $currency — يتم التحويل 1:1. حدّده من الإعدادات › أسعار الصرف.';
  }

  @override
  String get budget => 'الميزانية';

  @override
  String get spent => 'المصروف';

  @override
  String get remaining => 'المتبقي';

  @override
  String get target => 'الهدف';

  @override
  String get funded => 'المموَّل';

  @override
  String get goals => 'الأهداف';

  @override
  String get saved => 'المُدّخر';

  @override
  String budgetIn(String currency) {
    return 'الميزانية ($currency)';
  }

  @override
  String get attachReceipt => 'إرفاق إيصال';

  @override
  String get viewReceipt => 'عرض الإيصال';

  @override
  String get removeReceipt => 'إزالة الإيصال';

  @override
  String get takePhoto => 'التقاط صورة';

  @override
  String get chooseFromGallery => 'اختيار من المعرض';

  @override
  String get receipt => 'الإيصال';

  @override
  String get receiptMissing => 'تعذّر العثور على صورة الإيصال على هذا الجهاز.';

  @override
  String get monthlyExpenses => 'المصاريف الشهرية';

  @override
  String get specialPurchases => 'المشتريات الخاصة';

  @override
  String get travel => 'السفر';

  @override
  String get savings => 'الادخار';

  @override
  String get debtTracker => 'متابعة الديون';

  @override
  String get subFoodDining => 'الطعام والمطاعم';

  @override
  String get subGroceries => 'البقالة';

  @override
  String get subTransport => 'النقل';

  @override
  String get subShopping => 'التسوق';

  @override
  String get subBills => 'الفواتير والخدمات';

  @override
  String get subRent => 'الإيجار / السكن';

  @override
  String get subHealth => 'الصحة';

  @override
  String get subEntertainment => 'الترفيه';

  @override
  String get subEducation => 'التعليم';

  @override
  String get subSubscriptions => 'الاشتراكات';

  @override
  String get subPersonalCare => 'العناية الشخصية';

  @override
  String get subFamily => 'العائلة';

  @override
  String get subOther => 'أخرى';

  @override
  String get subHotel => 'الفندق';

  @override
  String get subTickets => 'التذاكر';

  @override
  String get subFood => 'الطعام';

  @override
  String get subActivities => 'الأنشطة';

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
  String tripNamed(String name) {
    return 'رحلة: $name';
  }

  @override
  String youOweOwed(String owe, String owed) {
    return 'عليك $owe · لك $owed';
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
    return 'المموَّل $amount';
  }

  @override
  String remainingAmount(String amount) {
    return 'المتبقي $amount';
  }

  @override
  String get noBudgetSet => 'لم تُحدَّد ميزانية';

  @override
  String get addPurchaseToStart => 'أضف مشترًى للبدء';

  @override
  String get addGoalToStart => 'أضف هدفًا للبدء';

  @override
  String get noActiveDebts => 'لا توجد ديون جارية';

  @override
  String get quickAdd => 'إضافة سريعة';

  @override
  String get accountAndSettings => 'الحساب والإعدادات';

  @override
  String get sixMonthTrend => 'اتجاه الأشهر الستة';

  @override
  String get addExpense => 'إضافة مصروف';

  @override
  String get editExpense => 'تعديل المصروف';

  @override
  String get filters => 'عوامل التصفية';

  @override
  String get setMonthlyBudget => 'تحديد الميزانية الشهرية';

  @override
  String get searchExpenses => 'البحث في المصاريف';

  @override
  String get noExpensesYet => 'لا توجد مصاريف بعد. أضف أول مصروف.';

  @override
  String get selectMonth => 'اختر الشهر';

  @override
  String minAmount(String currency) {
    return 'الحد الأدنى ($currency)';
  }

  @override
  String maxAmount(String currency) {
    return 'الحد الأقصى ($currency)';
  }

  @override
  String get dateRange => 'النطاق الزمني';

  @override
  String get spendingByCategory => 'المصاريف حسب الفئة';

  @override
  String get spendingByWeek => 'المصاريف حسب الأسبوع';

  @override
  String weekShort(int n) {
    return 'أ$n';
  }

  @override
  String get recurringBadge => 'متكرر';

  @override
  String get specialIntro =>
      'أضف غرضًا وسعره، ثم أضف المال حتى تبلغ المبلغ كاملًا. ضع علامة عليه بعد شرائه.';

  @override
  String get searchPurchases => 'البحث في المشتريات';

  @override
  String get noSpecialPurchases => 'لا توجد مشتريات خاصة بعد. أضف واحدة.';

  @override
  String get addPurchase => 'إضافة مشترًى';

  @override
  String get addSpecialPurchase => 'إضافة مشترًى خاص';

  @override
  String get editPurchase => 'تعديل المشترى';

  @override
  String get itemName => 'اسم الغرض';

  @override
  String targetPrice(String currency) {
    return 'السعر المستهدف ($currency)';
  }

  @override
  String addMoneyTo(String title) {
    return 'إضافة مال إلى $title';
  }

  @override
  String get addMoney => 'إضافة مال';

  @override
  String targetSavedRemaining(String target, String saved, String remaining) {
    return 'الهدف $target · المُدّخر $saved · المتبقي $remaining';
  }

  @override
  String completedAmount(String amount) {
    return 'مكتمل $amount';
  }

  @override
  String savedRemaining(String saved, String remaining) {
    return 'المُدّخر $saved · المتبقي $remaining';
  }

  @override
  String get purchased => 'تم الشراء';

  @override
  String get history => 'السجل';

  @override
  String get noContributions => 'لم تُضَف أي مبالغ بعد.';

  @override
  String get autoSaveTag => 'ادخار تلقائي';

  @override
  String get noTrips => 'لا توجد رحلات بعد. أضف أول رحلة.';

  @override
  String get addTrip => 'إضافة رحلة';

  @override
  String get editTrip => 'تعديل الرحلة';

  @override
  String get deleteTripTitle => 'حذف الرحلة؟';

  @override
  String deleteTripBody(String name) {
    return 'سيتم حذف $name وكل مصاريفها.';
  }

  @override
  String get destination => 'الوجهة';

  @override
  String tripDates(String start, String end) {
    return '$start – $end';
  }

  @override
  String budgetRemaining(String budget, String remaining) {
    return 'الميزانية $budget · المتبقي $remaining';
  }

  @override
  String get startLabel => 'البداية';

  @override
  String get endLabel => 'النهاية';

  @override
  String existingExpenses(String spent, String remaining) {
    return 'المصاريف الحالية $spent. المتبقي بهذه الميزانية: $remaining';
  }

  @override
  String get searchTravel => 'البحث في مصاريف السفر';

  @override
  String get noTripExpenses => 'لا توجد مصاريف لهذه الرحلة بعد.';

  @override
  String get addTravelExpense => 'إضافة مصروف سفر';

  @override
  String get editTravelExpense => 'تعديل مصروف السفر';

  @override
  String get savingsIntro =>
      'أضف هدفًا ثم أضف المال حتى يكتمل. يمكنك امتلاك عدة أهداف والادخار فيها تلقائيًا.';

  @override
  String get searchSavings => 'البحث في الادخار';

  @override
  String get noSavingsGoals => 'لا توجد أهداف ادخار بعد. أضف هدفًا.';

  @override
  String get addGoal => 'إضافة هدف';

  @override
  String get addSavingsGoal => 'إضافة هدف ادخار';

  @override
  String get editGoal => 'تعديل الهدف';

  @override
  String get goalName => 'اسم الهدف';

  @override
  String goalAmount(String currency) {
    return 'مبلغ الهدف ($currency)';
  }

  @override
  String get savingsGoal => 'هدف الادخار';

  @override
  String get autoSave => 'ادخار تلقائي';

  @override
  String get noActiveDebtsLong =>
      'لا توجد ديون جارية. أضف من تدين له أو من يدين لك.';

  @override
  String get iOwe => 'عليّ';

  @override
  String get owedToMe => 'لي';

  @override
  String get net => 'الصافي';

  @override
  String dueOn(String date) {
    return 'يستحق في $date';
  }

  @override
  String originalAmount(String amount) {
    return 'المبلغ الأصلي $amount';
  }

  @override
  String get settled => 'مسدَّد';

  @override
  String get settledHistory => 'سجل الديون المسدَّدة';

  @override
  String get noSettledDebts => 'لا توجد ديون مسدَّدة بعد.';

  @override
  String get addDebt => 'إضافة دين';

  @override
  String get person => 'الشخص';

  @override
  String get dueDate => 'تاريخ الاستحقاق';

  @override
  String payPerson(String name) {
    return 'الدفع لـ $name';
  }

  @override
  String receiveFrom(String name) {
    return 'دفعة من $name';
  }

  @override
  String payment(String currency) {
    return 'الدفعة ($currency)';
  }

  @override
  String get settleAll => 'تسديد الكل';

  @override
  String get pay => 'دفع';

  @override
  String get recordAsExpense => 'أضفه أيضًا إلى المصاريف الشهرية';

  @override
  String debtPaymentTitle(String name) {
    return 'سداد دين: $name';
  }

  @override
  String get exchangeRates => 'أسعار الصرف';

  @override
  String get exchangeRatesSubtitle =>
      'أسعار يدوية مقابل الدينار تُستخدم في التحويل';

  @override
  String get ratesNote =>
      'يُثبَّت السعر في كل عملية عند حفظها، لذلك تغيير السعر لا يغيّر العمليات السابقة.';

  @override
  String get rateNotSet => 'لا يوجد سعر — التحويل 1:1';

  @override
  String rateValue(String currency, String rate) {
    return '1 $currency = $rate د.ت';
  }

  @override
  String updatedOn(String date) {
    return 'حُدّث في $date';
  }

  @override
  String setRateFor(String currency) {
    return 'سعر $currency';
  }

  @override
  String rateLabel(String currency) {
    return 'دينار مقابل 1 $currency';
  }

  @override
  String get recurringExpenses => 'المصاريف المتكررة';

  @override
  String get recurringExpensesSubtitle =>
      'فواتير واشتراكات وادخار تلقائي متكرر';

  @override
  String get processDueRules => 'تطبيق القواعد المستحقة الآن';

  @override
  String get recurringIntro =>
      'تُضاف الفواتير والاشتراكات (الإيجار، Netflix) إلى المصاريف الشهرية في موعد استحقاقها. وتضع قواعد الادخار التلقائي المال في هدف ادخار. تُطبَّق القواعد المستحقة في كل مرة يُفتح فيها التطبيق.';

  @override
  String get noRecurringRules =>
      'لا شيء بعد. اضغط + لإضافة إيجار أو فاتورة أو اشتراك أو ادخار تلقائي.';

  @override
  String nextDue(String date) {
    return 'القادم في $date';
  }

  @override
  String get rulePaused => 'متوقف مؤقتًا';

  @override
  String get addRecurring => 'إضافة قاعدة متكررة';

  @override
  String get ruleKindExpense => 'مصروف';

  @override
  String get recurringHint => 'مثال: Netflix، الإيجار';

  @override
  String get frequency => 'التكرار';

  @override
  String get weekly => 'أسبوعي';

  @override
  String get monthly => 'شهري';

  @override
  String get yearly => 'سنوي';

  @override
  String get firstDueDate => 'أول استحقاق';

  @override
  String autoSaveInto(String goal) {
    return 'ادخار تلقائي في $goal';
  }

  @override
  String get noGoalsForAutoSave => 'أضف أولًا هدف ادخار غير مكتمل.';

  @override
  String appliedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'تم تطبيق $count عنصر مستحق',
      many: 'تم تطبيق $count عنصرًا مستحقًا',
      few: 'تم تطبيق $count عناصر مستحقة',
      two: 'تم تطبيق عنصرين مستحقين',
      one: 'تم تطبيق عنصر مستحق واحد',
      zero: 'لا يوجد شيء مستحق',
    );
    return '$_temp0';
  }

  @override
  String get settings => 'الإعدادات';

  @override
  String get profile => 'الملف الشخصي';

  @override
  String get appearance => 'المظهر';

  @override
  String get themeSystemDefault => 'حسب النظام';

  @override
  String get themeLight => 'فاتح';

  @override
  String get themeDark => 'داكن';

  @override
  String get displayCurrency => 'عملة العرض';

  @override
  String get currencyChangedNote =>
      'تُعرض المجاميع في كامل التطبيق بهذه العملة.';

  @override
  String currencyChangedTo(String currency) {
    return 'تم تغيير عملة العرض إلى $currency.';
  }

  @override
  String noRateForDisplay(String currency) {
    return 'لا يوجد سعر صرف لـ $currency. تُعرض المبالغ بنسبة 1:1 حتى تحدّده أدناه.';
  }

  @override
  String get language => 'اللغة';

  @override
  String get languageEnglish => 'English';

  @override
  String get languageFrench => 'Français';

  @override
  String get languageArabic => 'العربية';

  @override
  String get more => 'التنبيهات والأتمتة';

  @override
  String get budgetAlertNotifications => 'إشعارات تنبيه الميزانية';

  @override
  String budgetAlertNotificationsSubtitle(int percent) {
    return 'التنبيه مرة واحدة عند بلوغ الميزانية $percent% و100%';
  }

  @override
  String get alertThreshold => 'التنبيه عند';

  @override
  String get notificationPermissionDenied => 'تم رفض إذن الإشعارات.';

  @override
  String get changePassword => 'تغيير كلمة المرور';

  @override
  String get currentPassword => 'كلمة المرور الحالية';

  @override
  String get newPassword => 'كلمة المرور الجديدة';

  @override
  String get passwordUpdated => 'تم تحديث كلمة المرور';

  @override
  String get passwordTooShort =>
      'يجب أن تتكون كلمة المرور من 6 أحرف على الأقل.';

  @override
  String get accountNotFound => 'الحساب غير موجود.';

  @override
  String get googleNoPassword =>
      'حسابات Google تسجّل الدخول عبر Google وليس بكلمة مرور.';

  @override
  String get wrongCurrentPassword => 'كلمة المرور الحالية غير صحيحة.';

  @override
  String get security => 'الأمان';

  @override
  String get appPin => 'رمز PIN للتطبيق';

  @override
  String get appPinOn => 'يطلب التطبيق رمز PIN';

  @override
  String get appPinOff => 'قفل التطبيق برمز من 4 إلى 6 أرقام';

  @override
  String get changePin => 'تغيير رمز PIN';

  @override
  String get enterNewPin => 'أدخل رمزًا جديدًا (4 إلى 6 أرقام)';

  @override
  String get confirmPin => 'أكّد رمز PIN';

  @override
  String get pinsDontMatch => 'الرمزان غير متطابقين.';

  @override
  String get pinTooShort => 'يجب أن يتكون الرمز من 4 إلى 6 أرقام.';

  @override
  String get pinSet => 'تم تفعيل القفل برمز PIN';

  @override
  String get pinRemoved => 'تمت إزالة رمز PIN';

  @override
  String get lockNote =>
      'عند تفعيل رمز PIN أو البصمة، يُقفل التطبيق عند تشغيله وبعد 30 ثانية في الخلفية.';

  @override
  String get biometricLogin => 'الفتح بالبصمة';

  @override
  String get biometricNotAvailable => 'غير متاح على هذا الجهاز';

  @override
  String get biometricEnabledSubtitle => 'تم تفعيل Face ID / البصمة';

  @override
  String get biometricSetupSubtitle => 'استخدم البصمة أو الوجه لفتح التطبيق';

  @override
  String get signOut => 'تسجيل الخروج';

  @override
  String get signOutConfirm => 'هل تريد بالتأكيد تسجيل الخروج؟';

  @override
  String get about => 'حول التطبيق';

  @override
  String get dataStorage => 'تخزين البيانات';

  @override
  String get dataStorageSubtitle => 'كل البيانات مخزّنة محليًا على الجهاز';

  @override
  String version(String version) {
    return 'الإصدار $version';
  }

  @override
  String get profileUpdated => 'تم تحديث الملف الشخصي';

  @override
  String get notLoggedIn => 'لم يتم تسجيل الدخول';

  @override
  String get googleAccount => 'حساب Google';

  @override
  String get changePhoto => 'تغيير الصورة';

  @override
  String get editProfile => 'تعديل الملف الشخصي';

  @override
  String get name => 'الاسم';

  @override
  String get emailCannotChange => 'البريد الإلكتروني (لا يمكن تغييره)';

  @override
  String get region => 'المنطقة';

  @override
  String get appLocked => 'الميزانية الذكية مقفلة';

  @override
  String get enterPin => 'أدخل رمز PIN';

  @override
  String get wrongPin => 'رمز خاطئ. حاول مرة أخرى.';

  @override
  String tryAgainIn(int seconds) {
    return 'محاولات كثيرة. حاول بعد $seconds ث.';
  }

  @override
  String get unlockWithBiometrics => 'الفتح بالبصمة';

  @override
  String get forgotPinSignOut => 'نسيت الرمز؟ سجّل الخروج';

  @override
  String get authReason => 'تحقّق من هويتك للوصول إلى ميزانيتك';

  @override
  String get bioCancelled => 'تم إلغاء التحقق.';

  @override
  String get bioUnsupported => 'التحقق عبر الجهاز غير مدعوم هنا.';

  @override
  String get bioNoHardware => 'لا يتوفر مستشعر بصمة على هذا الجهاز.';

  @override
  String get bioNotEnrolled =>
      'اضبط أولًا Face ID أو البصمة من إعدادات الجهاز.';

  @override
  String get bioLockedOut =>
      'البصمة مقفلة. افتحها من إعدادات الجهاز ثم حاول مجددًا.';

  @override
  String get bioPasscodeNotSet => 'عيّن رمز قفل للجهاز قبل تفعيل البصمة.';

  @override
  String get bioUnknown =>
      'تعذّر إكمال التحقق. راجع إعدادات أمان الجهاز وحاول مجددًا.';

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
  String get noAccountSignUp => 'ليس لديك حساب؟ أنشئ حسابًا';

  @override
  String get welcomeTo => 'مرحبًا بك في\nالميزانية الذكية';

  @override
  String get createAccountToStart => 'أنشئ حسابك للبدء.';

  @override
  String get yourName => 'اسمك';

  @override
  String get emailAddress => 'عنوان البريد الإلكتروني';

  @override
  String get continueWithGoogle => 'المتابعة باستخدام Google';

  @override
  String get haveAccountSignIn => 'لديك حساب؟ سجّل الدخول';

  @override
  String get almostDone => 'اقتربت من النهاية!';

  @override
  String get regionAndCurrencyPrompt => 'حدّد منطقتك وعملتك المفضلة.';

  @override
  String get regionCountry => 'المنطقة / البلد';

  @override
  String get preferredCurrency => 'العملة المفضلة';

  @override
  String get createAccount => 'إنشاء الحساب';

  @override
  String get enableBiometricLogin => 'تفعيل الفتح بالبصمة؟';

  @override
  String get biometricSetupBody =>
      'استخدم Face ID أو Touch ID أو بصمتك لفتح ميزانيتك بسرعة دون كتابة أي شيء.';

  @override
  String get enableBiometrics => 'تفعيل البصمة';

  @override
  String get skipForNow => 'تخطٍّ الآن';

  @override
  String get enterName => 'يرجى إدخال اسمك.';

  @override
  String get enterValidEmail => 'يرجى إدخال بريد إلكتروني صالح.';

  @override
  String get emailRegistered => 'هذا البريد مسجّل مسبقًا. يرجى تسجيل الدخول.';

  @override
  String get googleCancelled => 'تم إلغاء تسجيل الدخول عبر Google.';

  @override
  String googleFailed(String error) {
    return 'فشل تسجيل الدخول عبر Google: $error';
  }

  @override
  String get fillAllFields => 'يرجى ملء جميع الحقول.';

  @override
  String get incorrectCredentials =>
      'البريد الإلكتروني أو كلمة المرور غير صحيحة.';

  @override
  String get dataSection => 'البيانات';

  @override
  String get backupData => 'نسخ احتياطي للبيانات';

  @override
  String get backupDataSubtitle =>
      'حفظ كل السجلات في ملف JSON (دون صور الإيصالات)';

  @override
  String get restoreData => 'استعادة من نسخة احتياطية';

  @override
  String get restoreDataSubtitle => 'استبدال البيانات الحالية بنسخة JSON';

  @override
  String get restoreConfirmTitle => 'استعادة النسخة الاحتياطية؟';

  @override
  String get restoreConfirmBody =>
      'سيتم استبدال كل المصاريف والرحلات والأهداف والديون والقواعد المتكررة الحالية بالنسخة الاحتياطية. لا يمكن التراجع عن ذلك.';

  @override
  String get restoreAction => 'استعادة';

  @override
  String get backupSaved => 'تم حفظ النسخة الاحتياطية';

  @override
  String get exportReport => 'تصدير تقرير';

  @override
  String get exportReportSubtitle => 'CSV أو PDF، حسب الفئة أو للتطبيق كاملاً';

  @override
  String get reportCovers => 'المحتوى';

  @override
  String get reportPeriod => 'الفترة';

  @override
  String get reportFormat => 'الصيغة';

  @override
  String get periodThisMonth => 'هذا الشهر';

  @override
  String get periodThisYear => 'هذه السنة';

  @override
  String get periodAllTime => 'كل الفترات';

  @override
  String get exportAction => 'تصدير';

  @override
  String get reportExported => 'تم تصدير التقرير';

  @override
  String restoreDone(int count) {
    return 'تمت استعادة $count سجل';
  }

  @override
  String restoreFailed(String error) {
    return 'تعذرت الاستعادة: $error';
  }

  @override
  String exportFailed(String error) {
    return 'فشل التصدير: $error';
  }

  @override
  String get navHome => 'الرئيسية';

  @override
  String get navExpenses => 'المصاريف';

  @override
  String get navPurchases => 'المشتريات';

  @override
  String get monthOverview => 'نظرة على الشهر';

  @override
  String get spentThisMonth => 'المصروف هذا الشهر';

  @override
  String get quickActions => 'إجراءات سريعة';

  @override
  String get yourBudgets => 'ميزانياتك';

  @override
  String get transactions => 'المعاملات';

  @override
  String get analytics => 'التحليلات';

  @override
  String get byCategory => 'حسب الفئة';

  @override
  String get byWeek => 'حسب الأسبوع';

  @override
  String get today => 'اليوم';

  @override
  String get yesterday => 'أمس';

  @override
  String get seeAll => 'عرض الكل';

  @override
  String get setBudget => 'تحديد الميزانية';

  @override
  String get noBudgetHint => 'حدد ميزانية شهرية لمعرفة المتبقي للإنفاق.';

  @override
  String get expenseShort => 'مصروف';

  @override
  String get purchaseShort => 'شراء';

  @override
  String get tripShort => 'رحلة';

  @override
  String get goalShort => 'هدف';

  @override
  String get savingsProgress => 'تقدم الادخار';

  @override
  String get tripsLabel => 'الرحلات';

  @override
  String get inProgress => 'قيد التنفيذ';

  @override
  String get completed => 'مكتمل';

  @override
  String get overBudget => 'تجاوز الميزانية';

  @override
  String get onTrack => 'ضمن الميزانية';

  @override
  String get noTripsHint => 'خطط لميزانية رحلة وتابع مصاريفها بأي عملة.';

  @override
  String ofBudget(String amount) {
    return 'من $amount';
  }

  @override
  String overBudgetBy(String amount) {
    return 'تجاوز الميزانية بـ $amount';
  }

  @override
  String leftToSpend(String amount) {
    return 'المتبقي $amount';
  }

  @override
  String get navPlans => 'الخطط';

  @override
  String get plansSubtitle => 'المشتريات والرحلات وأهداف الادخار';

  @override
  String get navSettings => 'الإعدادات';

  @override
  String get preferences => 'التفضيلات';

  @override
  String get chooseCurrency => 'اختر عملة العرض';

  @override
  String get themeSystem => 'النظام';

  @override
  String get fieldRequired => 'هذا الحقل مطلوب';

  @override
  String get enterValidAmount => 'أدخل مبلغًا أكبر من 0';

  @override
  String get demoSection => 'العرض التجريبي';

  @override
  String get demoMode => 'الوضع التجريبي';

  @override
  String get demoModeSubtitle =>
      'استكشف التطبيق ببيانات تجريبية لشهر ديسمبر 2026. تبقى بياناتك كما هي.';

  @override
  String get demoEnterTitle => 'التبديل إلى البيانات التجريبية؟';

  @override
  String get demoEnterBody =>
      'سيعرض التطبيق مجموعة منفصلة من البيانات التجريبية. تبقى بياناتك محفوظة وتعود عند إيقاف الوضع التجريبي.';

  @override
  String get demoExitTitle => 'الخروج من الوضع التجريبي؟';

  @override
  String get demoExitBody =>
      'ستعود إلى بياناتك. تبقى التغييرات التي أجريتها في الوضع التجريبي ضمن البيانات التجريبية.';

  @override
  String get resetDemoData => 'إعادة تعيين البيانات التجريبية';

  @override
  String get resetDemoDataSubtitle => 'استعادة البيانات التجريبية الأصلية';

  @override
  String get resetDemoConfirm =>
      'سيتم استبدال كل التغييرات في الوضع التجريبي ببيانات تجريبية جديدة. لن تتأثر بياناتك.';

  @override
  String get demoDataRestored => 'تمت استعادة البيانات التجريبية';

  @override
  String get demoBadge => 'بيانات تجريبية';

  @override
  String get turnOn => 'تفعيل';

  @override
  String get turnOff => 'إيقاف';

  @override
  String get reset => 'إعادة تعيين';
}
