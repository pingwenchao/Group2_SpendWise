import 'package:flutter/material.dart';

import '../models/category_item.dart';
import '../models/transaction_item.dart';
import '../models/user_profile.dart';
import '../theme/spendwise_theme.dart';
import 'generated/app_localizations.dart';

extension BuildContextL10n on BuildContext {
  AppLocalizations get l10n => AppLocalizations.of(this);
}

extension CategoryItemL10n on CategoryItem {
  /// Returns localized label for the 7 built-in categories; custom categories
  /// always keep the user-entered [name].
  String localizedName(AppLocalizations l10n) {
    if (isCustom) return name;
    return switch (name.trim().toLowerCase()) {
      'food' => l10n.catFood,
      'transport' => l10n.catTransport,
      'study' => l10n.catStudy,
      'bills' => l10n.catBills,
      'shopping' => l10n.catShopping,
      'allowance' => l10n.catAllowance,
      'other' => l10n.catOther,
      _ => name,
    };
  }
}

extension TransactionTypeL10n on TransactionType {
  String localizedLabel(AppLocalizations l10n) => switch (this) {
        TransactionType.expense => l10n.commonExpense,
        TransactionType.income => l10n.commonIncome,
      };
}

extension SpendWiseStatusL10n on SpendWiseStatus {
  String localizedLabel(AppLocalizations l10n) => switch (this) {
        SpendWiseStatus.onTrack => l10n.statusOnTrack,
        SpendWiseStatus.nearLimit => l10n.statusNearLimit,
        SpendWiseStatus.overBudget => l10n.statusOverBudget,
      };
}

extension PlanTierL10n on PlanTier {
  String localizedName(AppLocalizations l10n) => switch (this) {
        PlanTier.free => l10n.planFreeName,
        PlanTier.pro => l10n.planProName,
        PlanTier.ultra => l10n.planUltraName,
      };

  String localizedBadge(AppLocalizations l10n) => switch (this) {
        PlanTier.free => l10n.commonFreeBadge,
        PlanTier.pro => l10n.commonProBadge,
        PlanTier.ultra => l10n.commonUltraBadge,
      };
}

/// Maps English backend auth error strings to localized ARB messages.
String localizeAuthError(AppLocalizations l10n, String raw) {
  final lower = raw.toLowerCase();
  if (lower.contains('valid email')) return l10n.authErrEmailInvalid;
  if (lower.contains('no account found')) return l10n.authErrUserNotFound;
  if (lower.contains('incorrect password')) return l10n.authErrWrongPassword;
  if (lower.contains('invalid email or password')) {
    return l10n.authErrInvalidCredential;
  }
  if (lower.contains('already registered')) return l10n.authErrEmailInUse;
  if (lower.contains('too weak')) return l10n.authErrWeakPassword;
  if (lower.contains('too many attempts')) return l10n.authErrTooManyRequests;
  if (lower.contains('network error')) return l10n.authErrNetwork;
  return raw;
}
