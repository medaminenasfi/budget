// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for French (`fr`).
class AppLocalizationsFr extends AppLocalizations {
  AppLocalizationsFr([String locale = 'fr']) : super(locale);

  @override
  String get appTitle => 'Smart Budget Manager';

  @override
  String get homeTitle => 'Smart Budget';

  @override
  String get cancel => 'Annuler';

  @override
  String get save => 'Enregistrer';

  @override
  String get add => 'Ajouter';

  @override
  String get edit => 'Modifier';

  @override
  String get delete => 'Supprimer';

  @override
  String get select => 'Choisir';

  @override
  String get close => 'Fermer';

  @override
  String get back => 'Retour';

  @override
  String get continueLabel => 'Continuer';

  @override
  String get or => 'ou';

  @override
  String get clearAll => 'Tout effacer';

  @override
  String get clearSearch => 'Effacer la recherche';

  @override
  String get notSet => 'Non défini';

  @override
  String get general => 'Général';

  @override
  String couldNotLoad(String error) {
    return 'Impossible de charger les données : $error';
  }

  @override
  String get titleLabel => 'Titre';

  @override
  String get categoryLabel => 'Catégorie';

  @override
  String get currency => 'Devise';

  @override
  String amountIn(String currency) {
    return 'Montant ($currency)';
  }

  @override
  String get dateLabel => 'Date';

  @override
  String get notes => 'Notes';

  @override
  String get selectCategory => '— Choisir une catégorie —';

  @override
  String get allCategories => 'Toutes les catégories';

  @override
  String get allCurrencies => 'Toutes les devises';

  @override
  String convertedPreview(String amount) {
    return 'Converti : $amount';
  }

  @override
  String noRateWarning(String currency) {
    return 'Aucun taux défini pour $currency — conversion 1:1. Définissez-le dans Paramètres › Taux de change.';
  }

  @override
  String get budget => 'Budget';

  @override
  String get spent => 'Dépensé';

  @override
  String get remaining => 'Restant';

  @override
  String get target => 'Objectif';

  @override
  String get funded => 'Financé';

  @override
  String get goals => 'Objectifs';

  @override
  String get saved => 'Épargné';

  @override
  String budgetIn(String currency) {
    return 'Budget ($currency)';
  }

  @override
  String get attachReceipt => 'Joindre un reçu';

  @override
  String get viewReceipt => 'Voir le reçu';

  @override
  String get removeReceipt => 'Retirer le reçu';

  @override
  String get takePhoto => 'Prendre une photo';

  @override
  String get chooseFromGallery => 'Choisir dans la galerie';

  @override
  String get receipt => 'Reçu';

  @override
  String get receiptMissing =>
      'L\'image du reçu est introuvable sur cet appareil.';

  @override
  String get monthlyExpenses => 'Dépenses mensuelles';

  @override
  String get specialPurchases => 'Achats spéciaux';

  @override
  String get travel => 'Voyages';

  @override
  String get savings => 'Épargne';

  @override
  String get debtTracker => 'Suivi des dettes';

  @override
  String get subFoodDining => 'Restaurants';

  @override
  String get subGroceries => 'Courses';

  @override
  String get subTransport => 'Transport';

  @override
  String get subShopping => 'Shopping';

  @override
  String get subBills => 'Factures et charges';

  @override
  String get subRent => 'Loyer / Logement';

  @override
  String get subHealth => 'Santé';

  @override
  String get subEntertainment => 'Loisirs';

  @override
  String get subEducation => 'Éducation';

  @override
  String get subSubscriptions => 'Abonnements';

  @override
  String get subPersonalCare => 'Soins personnels';

  @override
  String get subFamily => 'Famille';

  @override
  String get subOther => 'Autre';

  @override
  String get subHotel => 'Hôtel';

  @override
  String get subTickets => 'Billets';

  @override
  String get subFood => 'Nourriture';

  @override
  String get subActivities => 'Activités';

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
  String get budgetAlerts => 'Alertes budget';

  @override
  String percentUsed(int percent) {
    return '$percent % utilisé';
  }

  @override
  String tripNamed(String name) {
    return 'Voyage : $name';
  }

  @override
  String youOweOwed(String owe, String owed) {
    return 'Vous devez $owe · On vous doit $owed';
  }

  @override
  String netPosition(String amount) {
    return 'Solde net : $amount';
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
  String get noActiveDebts => 'Aucune dette en cours';

  @override
  String get quickAdd => 'Ajout rapide';

  @override
  String get accountAndSettings => 'Compte et paramètres';

  @override
  String get sixMonthTrend => 'Tendance sur six mois';

  @override
  String get addExpense => 'Ajouter une dépense';

  @override
  String get editExpense => 'Modifier la dépense';

  @override
  String get filters => 'Filtres';

  @override
  String get setMonthlyBudget => 'Définir le budget mensuel';

  @override
  String get searchExpenses => 'Rechercher des dépenses';

  @override
  String get noExpensesYet => 'Aucune dépense. Ajoutez la première.';

  @override
  String get selectMonth => 'Choisir le mois';

  @override
  String minAmount(String currency) {
    return 'Min ($currency)';
  }

  @override
  String maxAmount(String currency) {
    return 'Max ($currency)';
  }

  @override
  String get dateRange => 'Période';

  @override
  String get spendingByCategory => 'Dépenses par catégorie';

  @override
  String get spendingByWeek => 'Dépenses par semaine';

  @override
  String weekShort(int n) {
    return 'S$n';
  }

  @override
  String get recurringBadge => 'Récurrente';

  @override
  String get specialIntro =>
      'Ajoutez un article et son prix, puis ajoutez de l\'argent jusqu\'à atteindre le montant. Cochez-le une fois acheté.';

  @override
  String get searchPurchases => 'Rechercher des achats';

  @override
  String get noSpecialPurchases => 'Aucun achat spécial. Ajoutez-en un.';

  @override
  String get addPurchase => 'Ajouter un achat';

  @override
  String get addSpecialPurchase => 'Ajouter un achat spécial';

  @override
  String get editPurchase => 'Modifier l\'achat';

  @override
  String get itemName => 'Nom de l\'article';

  @override
  String targetPrice(String currency) {
    return 'Prix visé ($currency)';
  }

  @override
  String addMoneyTo(String title) {
    return 'Ajouter de l\'argent à $title';
  }

  @override
  String get addMoney => 'Ajouter de l\'argent';

  @override
  String targetSavedRemaining(String target, String saved, String remaining) {
    return 'Objectif $target · Épargné $saved · Restant $remaining';
  }

  @override
  String completedAmount(String amount) {
    return 'Atteint $amount';
  }

  @override
  String savedRemaining(String saved, String remaining) {
    return 'Épargné $saved · Restant $remaining';
  }

  @override
  String get purchased => 'Acheté';

  @override
  String get history => 'Historique';

  @override
  String get noContributions => 'Aucun versement pour l\'instant.';

  @override
  String get autoSaveTag => 'Épargne auto';

  @override
  String get noTrips => 'Aucun voyage. Ajoutez le premier.';

  @override
  String get addTrip => 'Ajouter un voyage';

  @override
  String get editTrip => 'Modifier le voyage';

  @override
  String get deleteTripTitle => 'Supprimer le voyage ?';

  @override
  String deleteTripBody(String name) {
    return '$name et toutes ses dépenses seront supprimés.';
  }

  @override
  String get destination => 'Destination';

  @override
  String tripDates(String start, String end) {
    return '$start – $end';
  }

  @override
  String budgetRemaining(String budget, String remaining) {
    return 'Budget $budget · Restant $remaining';
  }

  @override
  String get startLabel => 'Début';

  @override
  String get endLabel => 'Fin';

  @override
  String existingExpenses(String spent, String remaining) {
    return 'Dépenses existantes $spent. Restant avec ce budget : $remaining';
  }

  @override
  String get searchTravel => 'Rechercher des dépenses de voyage';

  @override
  String get noTripExpenses => 'Aucune dépense pour ce voyage.';

  @override
  String get addTravelExpense => 'Ajouter une dépense de voyage';

  @override
  String get editTravelExpense => 'Modifier la dépense de voyage';

  @override
  String get savingsIntro =>
      'Ajoutez un objectif, puis versez de l\'argent jusqu\'à l\'atteindre. Vous pouvez avoir plusieurs objectifs et y épargner automatiquement.';

  @override
  String get searchSavings => 'Rechercher dans l\'épargne';

  @override
  String get noSavingsGoals => 'Aucun objectif d\'épargne. Ajoutez-en un.';

  @override
  String get addGoal => 'Ajouter un objectif';

  @override
  String get addSavingsGoal => 'Ajouter un objectif d\'épargne';

  @override
  String get editGoal => 'Modifier l\'objectif';

  @override
  String get goalName => 'Nom de l\'objectif';

  @override
  String goalAmount(String currency) {
    return 'Montant visé ($currency)';
  }

  @override
  String get savingsGoal => 'Objectif d\'épargne';

  @override
  String get autoSave => 'Épargne auto';

  @override
  String get noActiveDebtsLong =>
      'Aucune dette en cours. Ajoutez à qui vous devez ou qui vous doit.';

  @override
  String get iOwe => 'Je dois';

  @override
  String get owedToMe => 'On me doit';

  @override
  String get net => 'Net';

  @override
  String dueOn(String date) {
    return 'Échéance $date';
  }

  @override
  String originalAmount(String amount) {
    return 'Initialement $amount';
  }

  @override
  String get settled => 'Réglée';

  @override
  String get settledHistory => 'Historique des dettes réglées';

  @override
  String get noSettledDebts => 'Aucune dette réglée.';

  @override
  String get addDebt => 'Ajouter une dette';

  @override
  String get person => 'Personne';

  @override
  String get dueDate => 'Échéance';

  @override
  String payPerson(String name) {
    return 'Payer $name';
  }

  @override
  String receiveFrom(String name) {
    return 'Paiement de $name';
  }

  @override
  String payment(String currency) {
    return 'Paiement ($currency)';
  }

  @override
  String get settleAll => 'Tout régler';

  @override
  String get pay => 'Payer';

  @override
  String get recordAsExpense => 'Ajouter aussi aux dépenses mensuelles';

  @override
  String debtPaymentTitle(String name) {
    return 'Remboursement : $name';
  }

  @override
  String get exchangeRates => 'Taux de change';

  @override
  String get exchangeRatesSubtitle =>
      'Taux manuels vers le TND utilisés pour les conversions';

  @override
  String get ratesNote =>
      'Le taux est figé dans chaque saisie à l\'enregistrement : modifier un taux ne change pas les saisies passées.';

  @override
  String get rateNotSet => 'Aucun taux — conversion 1:1';

  @override
  String rateValue(String currency, String rate) {
    return '1 $currency = $rate TND';
  }

  @override
  String updatedOn(String date) {
    return 'Mis à jour le $date';
  }

  @override
  String setRateFor(String currency) {
    return 'Taux pour $currency';
  }

  @override
  String rateLabel(String currency) {
    return 'TND pour 1 $currency';
  }

  @override
  String get recurringExpenses => 'Dépenses récurrentes';

  @override
  String get recurringExpensesSubtitle =>
      'Factures, abonnements et épargne automatique';

  @override
  String get processDueRules => 'Appliquer les règles échues';

  @override
  String get recurringIntro =>
      'Les factures et abonnements (loyer, Netflix) sont ajoutés aux dépenses mensuelles à leur échéance. L\'épargne auto verse de l\'argent dans un objectif. Les règles échues sont appliquées à chaque ouverture de l\'app.';

  @override
  String get noRecurringRules =>
      'Aucune règle. Touchez + pour ajouter un loyer, une facture, un abonnement ou une épargne auto.';

  @override
  String nextDue(String date) {
    return 'Prochaine le $date';
  }

  @override
  String get rulePaused => 'En pause';

  @override
  String get addRecurring => 'Ajouter une règle récurrente';

  @override
  String get ruleKindExpense => 'Dépense';

  @override
  String get recurringHint => 'ex. Netflix, Loyer';

  @override
  String get frequency => 'Fréquence';

  @override
  String get weekly => 'Hebdomadaire';

  @override
  String get monthly => 'Mensuelle';

  @override
  String get yearly => 'Annuelle';

  @override
  String get firstDueDate => 'Première échéance';

  @override
  String autoSaveInto(String goal) {
    return 'Épargne auto vers $goal';
  }

  @override
  String get noGoalsForAutoSave =>
      'Ajoutez d\'abord un objectif d\'épargne non atteint.';

  @override
  String appliedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count éléments échus appliqués',
      one: '1 élément échu appliqué',
      zero: 'Rien n\'était échu',
    );
    return '$_temp0';
  }

  @override
  String get settings => 'Paramètres';

  @override
  String get profile => 'Profil';

  @override
  String get appearance => 'Apparence';

  @override
  String get themeSystemDefault => 'Selon le système';

  @override
  String get themeLight => 'Clair';

  @override
  String get themeDark => 'Sombre';

  @override
  String get displayCurrency => 'Devise d\'affichage';

  @override
  String get currencyChangedNote =>
      'Les totaux de l\'app sont affichés dans cette devise.';

  @override
  String currencyChangedTo(String currency) {
    return 'Devise d\'affichage : $currency.';
  }

  @override
  String noRateForDisplay(String currency) {
    return 'Aucun taux défini pour $currency. Les montants s\'affichent en 1:1 tant qu\'il n\'est pas défini ci-dessous.';
  }

  @override
  String get language => 'Langue';

  @override
  String get languageEnglish => 'English';

  @override
  String get languageFrench => 'Français';

  @override
  String get languageArabic => 'العربية';

  @override
  String get more => 'Alertes et automatisation';

  @override
  String get budgetAlertNotifications => 'Notifications d\'alerte budget';

  @override
  String budgetAlertNotificationsSubtitle(int percent) {
    return 'Prévenir une fois quand un budget atteint $percent % et 100 %';
  }

  @override
  String get alertThreshold => 'Avertir à';

  @override
  String get notificationPermissionDenied =>
      'L\'autorisation de notification a été refusée.';

  @override
  String get changePassword => 'Changer le mot de passe';

  @override
  String get currentPassword => 'Mot de passe actuel';

  @override
  String get newPassword => 'Nouveau mot de passe';

  @override
  String get passwordUpdated => 'Mot de passe mis à jour';

  @override
  String get passwordTooShort =>
      'Le mot de passe doit contenir au moins 6 caractères.';

  @override
  String get accountNotFound => 'Compte introuvable.';

  @override
  String get googleNoPassword =>
      'Les comptes Google se connectent avec Google, pas avec un mot de passe.';

  @override
  String get wrongCurrentPassword => 'Le mot de passe actuel est incorrect.';

  @override
  String get security => 'Sécurité';

  @override
  String get appPin => 'Code PIN de l\'app';

  @override
  String get appPinOn => 'L\'app demande votre code PIN';

  @override
  String get appPinOff => 'Verrouiller l\'app avec un code de 4 à 6 chiffres';

  @override
  String get changePin => 'Changer le code PIN';

  @override
  String get enterNewPin => 'Saisissez un nouveau code (4 à 6 chiffres)';

  @override
  String get confirmPin => 'Confirmez le code PIN';

  @override
  String get pinsDontMatch => 'Les codes ne correspondent pas.';

  @override
  String get pinTooShort => 'Le code doit comporter 4 à 6 chiffres.';

  @override
  String get pinSet => 'Verrouillage par code activé';

  @override
  String get pinRemoved => 'Code PIN supprimé';

  @override
  String get lockNote =>
      'Avec un code PIN ou la biométrie, l\'app se verrouille au démarrage et après 30 secondes en arrière-plan.';

  @override
  String get biometricLogin => 'Déverrouillage biométrique';

  @override
  String get biometricNotAvailable => 'Indisponible sur cet appareil';

  @override
  String get biometricEnabledSubtitle => 'Face ID / empreinte activé';

  @override
  String get biometricSetupSubtitle =>
      'Utiliser l\'empreinte ou le visage pour déverrouiller';

  @override
  String get signOut => 'Se déconnecter';

  @override
  String get signOutConfirm => 'Voulez-vous vraiment vous déconnecter ?';

  @override
  String get about => 'À propos';

  @override
  String get dataStorage => 'Stockage des données';

  @override
  String get dataStorageSubtitle =>
      'Toutes les données restent sur l\'appareil';

  @override
  String version(String version) {
    return 'Version $version';
  }

  @override
  String get profileUpdated => 'Profil mis à jour';

  @override
  String get notLoggedIn => 'Non connecté';

  @override
  String get googleAccount => 'Compte Google';

  @override
  String get changePhoto => 'Changer la photo';

  @override
  String get editProfile => 'Modifier le profil';

  @override
  String get name => 'Nom';

  @override
  String get emailCannotChange => 'E-mail (non modifiable)';

  @override
  String get region => 'Région';

  @override
  String get appLocked => 'Smart Budget est verrouillé';

  @override
  String get enterPin => 'Saisissez votre code PIN';

  @override
  String get wrongPin => 'Code incorrect. Réessayez.';

  @override
  String tryAgainIn(int seconds) {
    return 'Trop de tentatives. Réessayez dans $seconds s.';
  }

  @override
  String get unlockWithBiometrics => 'Déverrouiller par biométrie';

  @override
  String get forgotPinSignOut => 'Code oublié ? Se déconnecter';

  @override
  String get authReason => 'Authentifiez-vous pour accéder à votre budget';

  @override
  String get bioCancelled => 'Authentification annulée.';

  @override
  String get bioUnsupported =>
      'L\'authentification de l\'appareil n\'est pas prise en charge ici.';

  @override
  String get bioNoHardware => 'Aucun capteur biométrique sur cet appareil.';

  @override
  String get bioNotEnrolled =>
      'Configurez d\'abord Face ID, une empreinte ou une autre biométrie dans les réglages de l\'appareil.';

  @override
  String get bioLockedOut =>
      'La biométrie est bloquée. Débloquez-la dans les réglages, puis réessayez.';

  @override
  String get bioPasscodeNotSet =>
      'Définissez un code d\'appareil avant d\'activer la biométrie.';

  @override
  String get bioUnknown =>
      'L\'authentification n\'a pas abouti. Vérifiez les réglages de sécurité de l\'appareil et réessayez.';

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
  String get noAccountSignUp => 'Pas de compte ? Inscrivez-vous';

  @override
  String get welcomeTo => 'Bienvenue sur\nSmart Budget';

  @override
  String get createAccountToStart => 'Créez votre compte pour commencer.';

  @override
  String get yourName => 'Votre nom';

  @override
  String get emailAddress => 'Adresse e-mail';

  @override
  String get continueWithGoogle => 'Continuer avec Google';

  @override
  String get haveAccountSignIn => 'Déjà un compte ? Connectez-vous';

  @override
  String get almostDone => 'Presque fini !';

  @override
  String get regionAndCurrencyPrompt =>
      'Choisissez votre région et votre devise.';

  @override
  String get regionCountry => 'Région / pays';

  @override
  String get preferredCurrency => 'Devise préférée';

  @override
  String get createAccount => 'Créer le compte';

  @override
  String get enableBiometricLogin => 'Activer le déverrouillage biométrique ?';

  @override
  String get biometricSetupBody =>
      'Utilisez Face ID, Touch ID ou votre empreinte pour ouvrir votre budget sans rien saisir.';

  @override
  String get enableBiometrics => 'Activer la biométrie';

  @override
  String get skipForNow => 'Plus tard';

  @override
  String get enterName => 'Veuillez saisir votre nom.';

  @override
  String get enterValidEmail => 'Veuillez saisir un e-mail valide.';

  @override
  String get emailRegistered => 'Cet e-mail est déjà inscrit. Connectez-vous.';

  @override
  String get googleCancelled => 'Connexion Google annulée.';

  @override
  String googleFailed(String error) {
    return 'Échec de la connexion Google : $error';
  }

  @override
  String get fillAllFields => 'Veuillez remplir tous les champs.';

  @override
  String get incorrectCredentials => 'E-mail ou mot de passe incorrect.';

  @override
  String get dataSection => 'Données';

  @override
  String get backupData => 'Sauvegarder les données';

  @override
  String get backupDataSubtitle =>
      'Enregistrer toutes les données dans un fichier JSON (sans les photos de reçus)';

  @override
  String get restoreData => 'Restaurer une sauvegarde';

  @override
  String get restoreDataSubtitle =>
      'Remplacer les données actuelles par une sauvegarde JSON';

  @override
  String get restoreConfirmTitle => 'Restaurer la sauvegarde ?';

  @override
  String get restoreConfirmBody =>
      'Toutes les dépenses, voyages, objectifs, dettes et règles récurrentes actuels seront remplacés par la sauvegarde. Cette action est irréversible.';

  @override
  String get restoreAction => 'Restaurer';

  @override
  String get backupSaved => 'Sauvegarde enregistrée';

  @override
  String get exportReport => 'Exporter un rapport';

  @override
  String get exportReportSubtitle => 'CSV ou PDF, par catégorie ou complet';

  @override
  String get reportCovers => 'Contenu';

  @override
  String get reportPeriod => 'Période';

  @override
  String get reportFormat => 'Format';

  @override
  String get periodThisMonth => 'Ce mois-ci';

  @override
  String get periodThisYear => 'Cette année';

  @override
  String get periodAllTime => 'Tout';

  @override
  String get exportAction => 'Exporter';

  @override
  String get reportExported => 'Rapport exporté';

  @override
  String restoreDone(int count) {
    return '$count éléments restaurés';
  }

  @override
  String restoreFailed(String error) {
    return 'Restauration impossible : $error';
  }

  @override
  String exportFailed(String error) {
    return 'Échec de l\'export : $error';
  }

  @override
  String get navHome => 'Accueil';

  @override
  String get navExpenses => 'Dépenses';

  @override
  String get navPurchases => 'Achats';

  @override
  String get monthOverview => 'Aperçu du mois';

  @override
  String get spentThisMonth => 'Dépensé ce mois-ci';

  @override
  String get quickActions => 'Actions rapides';

  @override
  String get yourBudgets => 'Vos budgets';

  @override
  String get transactions => 'Transactions';

  @override
  String get analytics => 'Analyses';

  @override
  String get byCategory => 'Par catégorie';

  @override
  String get byWeek => 'Par semaine';

  @override
  String get today => 'Aujourd\'hui';

  @override
  String get yesterday => 'Hier';

  @override
  String get seeAll => 'Tout voir';

  @override
  String get setBudget => 'Définir le budget';

  @override
  String get noBudgetHint =>
      'Définissez un budget mensuel pour voir ce qu\'il vous reste.';

  @override
  String get expenseShort => 'Dépense';

  @override
  String get purchaseShort => 'Achat';

  @override
  String get tripShort => 'Voyage';

  @override
  String get goalShort => 'Objectif';

  @override
  String get savingsProgress => 'Progression de l\'épargne';

  @override
  String get tripsLabel => 'Voyages';

  @override
  String get inProgress => 'En cours';

  @override
  String get completed => 'Terminé';

  @override
  String get overBudget => 'Budget dépassé';

  @override
  String get onTrack => 'Dans le budget';

  @override
  String get noTripsHint =>
      'Planifiez le budget d\'un voyage et suivez ses dépenses dans toutes les devises.';

  @override
  String ofBudget(String amount) {
    return 'sur $amount';
  }

  @override
  String overBudgetBy(String amount) {
    return 'Dépassement de $amount';
  }

  @override
  String leftToSpend(String amount) {
    return 'Il reste $amount';
  }

  @override
  String get navPlans => 'Projets';

  @override
  String get plansSubtitle => 'Achats, voyages et objectifs d\'épargne';

  @override
  String get navSettings => 'Réglages';

  @override
  String get preferences => 'Préférences';

  @override
  String get chooseCurrency => 'Choisir la devise d\'affichage';

  @override
  String get themeSystem => 'Système';

  @override
  String get fieldRequired => 'Ce champ est obligatoire';

  @override
  String get enterValidAmount => 'Saisissez un montant supérieur à 0';

  @override
  String get demoSection => 'Démo';

  @override
  String get demoMode => 'Mode démo';

  @override
  String get demoModeSubtitle =>
      'Explorez l’application avec des données d’exemple de décembre 2026. Vos données restent intactes.';

  @override
  String get demoEnterTitle => 'Passer aux données de démo ?';

  @override
  String get demoEnterBody =>
      'L’application affichera un jeu de données d’exemple séparé. Vos données sont conservées et reviennent quand vous désactivez le mode démo.';

  @override
  String get demoExitTitle => 'Quitter le mode démo ?';

  @override
  String get demoExitBody =>
      'Vous retrouverez vos propres données. Les modifications faites en mode démo restent dans les données de démo.';

  @override
  String get resetDemoData => 'Réinitialiser la démo';

  @override
  String get resetDemoDataSubtitle =>
      'Restaurer les données d’exemple d’origine';

  @override
  String get resetDemoConfirm =>
      'Toutes les modifications faites en mode démo seront remplacées par des données d’exemple neuves. Vos données ne sont pas concernées.';

  @override
  String get demoDataRestored => 'Données de démo restaurées';

  @override
  String get demoBadge => 'Données démo';

  @override
  String get turnOn => 'Activer';

  @override
  String get turnOff => 'Désactiver';

  @override
  String get reset => 'Réinitialiser';
}
