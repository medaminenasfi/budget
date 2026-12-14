// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for French (`fr`).
class AppLocalizationsFr extends AppLocalizations {
  AppLocalizationsFr([String locale = 'fr']) : super(locale);

  @override
  String get appTitle => 'Gestionnaire de Budget Intelligent';

  @override
  String get homeTitle => 'Budget Intelligent';

  @override
  String thisMonthIn(String currency) {
    return 'Ce mois-ci en $currency';
  }

  @override
  String helloName(String name) {
    return 'Bonjour, $name !';
  }

  @override
  String get yourBudgetSummary => 'Résumé de votre budget';

  @override
  String get budgetAlerts => 'Alertes de budget';

  @override
  String percentUsed(int percent) {
    return '$percent% utilisé';
  }

  @override
  String youOweOwed(String owe, String owed) {
    return 'Vous devez $owe · On vous doit $owed';
  }

  @override
  String netPosition(String amount) {
    return 'Net : $amount';
  }

  @override
  String spentAmount(String amount) {
    return 'Dépensé $amount';
  }

  @override
  String fundedAmount(String amount) {
    return 'Financé $amount';
  }

  @override
  String remainingAmount(String amount) {
    return 'Restant $amount';
  }

  @override
  String get noBudgetSet => 'Aucun budget défini';

  @override
  String get addPurchaseToStart => 'Ajoutez un achat pour commencer';

  @override
  String get addGoalToStart => 'Ajoutez un objectif pour commencer';

  @override
  String get addExpense => 'Ajouter une dépense';

  @override
  String get accountAndSettings => 'Compte et paramètres';

  @override
  String get sixMonthTrend => 'Tendance sur six mois';

  @override
  String get monthlyExpenses => 'Dépenses Mensuelles';

  @override
  String get specialPurchases => 'Achats Spéciaux';

  @override
  String get travel => 'Voyage';

  @override
  String get savings => 'Épargne';

  @override
  String get debtTracker => 'Suivi des Dettes';

  @override
  String get settings => 'Paramètres';

  @override
  String get profile => 'Profil';

  @override
  String get appearance => 'Apparence';

  @override
  String get themeSystemDefault => 'Valeur par défaut du système';

  @override
  String get themeLight => 'Clair';

  @override
  String get themeDark => 'Sombre';

  @override
  String get currency => 'Devise';

  @override
  String get displayCurrency => 'Devise d\'affichage';

  @override
  String get currencyChangedNote =>
      'Le changement de devise met à jour les montants dans toute l\'application.';

  @override
  String get language => 'Langue';

  @override
  String get languageEnglish => 'English';

  @override
  String get languageFrench => 'Français';

  @override
  String get languageArabic => 'العربية';

  @override
  String get more => 'Plus';

  @override
  String get budgetAlertNotifications => 'Notifications d\'alerte de budget';

  @override
  String get budgetAlertNotificationsSubtitle =>
      'Être notifié quand un budget atteint 80% ou 100%';

  @override
  String get notificationPermissionDenied =>
      'L\'autorisation de notification a été refusée.';

  @override
  String get recurringExpenses => 'Dépenses récurrentes';

  @override
  String get recurringExpensesSubtitle =>
      'Abonnements et factures qui se répètent automatiquement';

  @override
  String get changePassword => 'Changer le mot de passe';

  @override
  String get security => 'Sécurité';

  @override
  String get biometricLogin => 'Connexion biométrique';

  @override
  String get biometricNotAvailable => 'Non disponible sur cet appareil';

  @override
  String get biometricEnabledSubtitle => 'Face ID / Empreinte digitale activé';

  @override
  String get biometricSetupSubtitle =>
      'Utilisez l\'empreinte digitale ou le visage pour vous connecter';

  @override
  String get signOut => 'Se déconnecter';

  @override
  String get about => 'À propos';

  @override
  String get dataStorage => 'Stockage des données';

  @override
  String get dataStorageSubtitle =>
      'Toutes les données sont stockées localement sur l\'appareil';

  @override
  String version(String version) {
    return 'Version $version';
  }

  @override
  String get welcomeBack => 'Bon retour';

  @override
  String get signInToYourBudget => 'Connectez-vous à votre budget';

  @override
  String get email => 'E-mail';

  @override
  String get password => 'Mot de passe';

  @override
  String get signIn => 'Se connecter';

  @override
  String get useBiometrics => 'Utiliser la biométrie';

  @override
  String get noAccountSignUp => 'Pas de compte ? Inscrivez-vous';

  @override
  String get welcomeTo => 'Bienvenue dans\nBudget Intelligent';

  @override
  String get createAccountToStart => 'Créez votre compte pour commencer.';

  @override
  String get yourName => 'Votre nom';

  @override
  String get emailAddress => 'Adresse e-mail';

  @override
  String get continueLabel => 'Continuer';

  @override
  String get continueWithGoogle => 'Continuer avec Google';

  @override
  String get haveAccountSignIn => 'Vous avez déjà un compte ? Connectez-vous';

  @override
  String get almostDone => 'Presque terminé !';

  @override
  String get regionAndCurrencyPrompt =>
      'Définissez votre région et votre devise préférée.';

  @override
  String get regionCountry => 'Région / Pays';

  @override
  String get preferredCurrency => 'Devise préférée';

  @override
  String get createAccount => 'Créer un compte';

  @override
  String get back => 'Retour';

  @override
  String get enableBiometricLogin => 'Activer la connexion biométrique ?';

  @override
  String get biometricSetupBody =>
      'Utilisez Face ID, Touch ID ou l\'empreinte digitale pour accéder rapidement à votre budget sans saisir votre mot de passe.';

  @override
  String get enableBiometrics => 'Activer la biométrie';

  @override
  String get skipForNow => 'Ignorer pour l\'instant';
}
