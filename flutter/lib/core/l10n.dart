import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart';

import '../data/repositories/auth_repository.dart';
import '../l10n/generated/app_localizations.dart';

export '../l10n/generated/app_localizations.dart';

extension L10nContext on BuildContext {
  AppLocalizations get l10n => AppLocalizations.of(this)!;
}

/// Display name of a top-level category type.
String categoryLabel(AppLocalizations l10n, String type) {
  switch (type) {
    case 'monthly':
      return l10n.monthlyExpenses;
    case 'special':
      return l10n.specialPurchases;
    case 'travel':
      return l10n.travel;
    case 'savings':
      return l10n.savings;
    case 'debt':
      return l10n.debtTracker;
    default:
      return type;
  }
}

/// Subcategories are stored in English (stable keys); this shows them in the
/// current language. Custom names entered by the user are shown unchanged.
String subcategoryLabel(AppLocalizations l10n, String? name) {
  switch (name) {
    case null:
    case '':
      return l10n.general;
    case 'Food & Dining':
      return l10n.subFoodDining;
    case 'Groceries':
      return l10n.subGroceries;
    case 'Transport':
      return l10n.subTransport;
    case 'Shopping':
      return l10n.subShopping;
    case 'Bills & Utilities':
      return l10n.subBills;
    case 'Rent / Housing':
      return l10n.subRent;
    case 'Health':
      return l10n.subHealth;
    case 'Entertainment':
      return l10n.subEntertainment;
    case 'Education':
      return l10n.subEducation;
    case 'Travel':
      return l10n.travel;
    case 'Subscriptions':
      return l10n.subSubscriptions;
    case 'Personal Care':
      return l10n.subPersonalCare;
    case 'Family':
      return l10n.subFamily;
    case 'Other':
      return l10n.subOther;
    case 'Hotel':
      return l10n.subHotel;
    case 'Tickets':
      return l10n.subTickets;
    case 'Food':
      return l10n.subFood;
    case 'Activities':
      return l10n.subActivities;
    case 'General':
      return l10n.general;
    default:
      return name;
  }
}

String frequencyLabel(AppLocalizations l10n, String frequency) {
  switch (frequency) {
    case 'weekly':
      return l10n.weekly;
    case 'yearly':
      return l10n.yearly;
    default:
      return l10n.monthly;
  }
}

String biometricFailureMessage(AppLocalizations l10n, BiometricFailure? f) {
  switch (f) {
    case BiometricFailure.cancelled:
      return l10n.bioCancelled;
    case BiometricFailure.unsupported:
      return l10n.bioUnsupported;
    case BiometricFailure.noHardware:
      return l10n.bioNoHardware;
    case BiometricFailure.notEnrolled:
      return l10n.bioNotEnrolled;
    case BiometricFailure.lockedOut:
      return l10n.bioLockedOut;
    case BiometricFailure.passcodeNotSet:
      return l10n.bioPasscodeNotSet;
    case BiometricFailure.unknown:
    case null:
      return l10n.bioUnknown;
  }
}

String changePasswordErrorMessage(
    AppLocalizations l10n, ChangePasswordError error) {
  switch (error) {
    case ChangePasswordError.tooShort:
      return l10n.passwordTooShort;
    case ChangePasswordError.notFound:
      return l10n.accountNotFound;
    case ChangePasswordError.googleAccount:
      return l10n.googleNoPassword;
    case ChangePasswordError.wrongCurrent:
      return l10n.wrongCurrentPassword;
  }
}

String _localeName(BuildContext context) =>
    Localizations.localeOf(context).toLanguageTag();

/// "December 2026" / "décembre 2026" / "ديسمبر 2026".
String monthYearLabel(BuildContext context, DateTime month) =>
    DateFormat.yMMMM(_localeName(context)).format(month);

/// "Dec" in the current language.
String shortMonthLabel(BuildContext context, int month) =>
    DateFormat.MMM(_localeName(context)).format(DateTime(2000, month));

/// Numeric date, the same in every language: 31/12/2026.
String shortDate(DateTime date) {
  return '${date.day.toString().padLeft(2, '0')}/'
      '${date.month.toString().padLeft(2, '0')}/${date.year}';
}
