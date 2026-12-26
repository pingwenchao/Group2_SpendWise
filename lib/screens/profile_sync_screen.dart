import 'package:flutter/material.dart';

import '../l10n/l10n_extensions.dart';
import '../models/currency_config.dart';
import '../models/user_profile.dart';
import '../theme/spendwise_theme.dart';
import '../widgets/ios_components.dart';
import '../widgets/section_header.dart';
import '../widgets/status_badge.dart';
import '../widgets/user_avatar.dart';
import 'settings_screen.dart';

/// Streamlined Profile hub showing:
/// 1. Compact User Card (avatar, name + edit, email, plan badge, verification & sync pills)
/// 2. Compact 3-tier Membership Banner
/// 3. Clean Menu Cards (Settings Hub, optional Family & Groups, Smart Tools) + Sign Out
///
/// Detailed account actions, appearance/region, cloud sync, BYOK AI key,
/// report exports, and demo data tools live inside [SettingsScreen].
class ProfileSyncScreen extends StatelessWidget {
  final UserProfile? user;
  final bool isFirebaseBacked;
  final bool isOnline;
  final bool isSyncing;
  final String formattedLastSynced;
  final String? syncStatusMessage;
  final String? syncErrorMessage;
  final String selectedMonthLabel;
  final int monthEntryCount;
  final int activeTransactionCount;
  final String? aiUsageSubtitle;
  final bool isDarkMode;
  final String? localeCode;
  final String currencyCode;
  final bool hasLiveFxRates;
  final bool isRefreshingFxRates;
  final bool isExportingPdf;
  final bool isExportingCsv;
  final bool autoSyncGroupShares;
  final bool hasCustomByokKey;
  final int groupCount;
  final int pendingGroupBadgeCount;
  final Future<void> Function(String newName) onUpdateName;
  final Future<void> Function() onSendEmailVerification;
  final Future<void> Function() onReloadVerification;
  final Future<void> Function()? onSendPasswordReset;
  final ValueChanged<bool> onToggleDarkMode;
  final Future<void> Function(String? localeCode)? onChangeLocale;
  final Future<void> Function(String currencyCode)? onChangeCurrency;
  final Future<void> Function()? onRefreshFxRates;
  final ValueChanged<bool> onTogglePro;
  final ValueChanged<PlanTier>? onChangePlanTier;
  final ValueChanged<bool> onToggleSyncThumbnails;
  final Future<void> Function(bool enabled)? onToggleAutoSyncGroupShares;
  final Future<String?> Function()? onLoadByokKey;
  final Future<void> Function(String? key)? onSaveByokKey;
  final VoidCallback onOpenProUpgrade;
  final VoidCallback? onOpenAiAssistant;
  final VoidCallback? onOpenBillSplitter;
  final VoidCallback? onOpenRecurringBills;
  final VoidCallback? onOpenFinancialHealth;
  final VoidCallback? onOpenSettings;
  final void Function(SettingsSubSection section)? onOpenSettingsSection;
  final VoidCallback? onOpenFamilyGroups;
  final VoidCallback? onEditProfile;
  final VoidCallback? onOpenExportReports;
  final VoidCallback onManageCategories;
  final Future<void> Function() onSyncNow;
  final Future<void> Function() onExportPdf;
  final Future<void> Function() onExportCsv;
  final Future<void> Function()? onLoadDemoData;
  final Future<void> Function()? onClearDemoData;
  final VoidCallback onSignOut;

  const ProfileSyncScreen({
    super.key,
    required this.user,
    required this.isFirebaseBacked,
    required this.isOnline,
    this.isSyncing = false,
    required this.formattedLastSynced,
    this.syncStatusMessage,
    this.syncErrorMessage,
    required this.selectedMonthLabel,
    required this.monthEntryCount,
    this.activeTransactionCount = 0,
    this.aiUsageSubtitle,
    required this.isDarkMode,
    this.localeCode,
    this.currencyCode = CurrencyCatalog.defaultCode,
    this.hasLiveFxRates = false,
    this.isRefreshingFxRates = false,
    this.isExportingPdf = false,
    this.isExportingCsv = false,
    this.autoSyncGroupShares = false,
    this.hasCustomByokKey = false,
    this.groupCount = 0,
    this.pendingGroupBadgeCount = 0,
    required this.onUpdateName,
    required this.onSendEmailVerification,
    required this.onReloadVerification,
    this.onSendPasswordReset,
    required this.onToggleDarkMode,
    this.onChangeLocale,
    this.onChangeCurrency,
    this.onRefreshFxRates,
    required this.onTogglePro,
    this.onChangePlanTier,
    required this.onToggleSyncThumbnails,
    this.onToggleAutoSyncGroupShares,
    this.onLoadByokKey,
    this.onSaveByokKey,
    required this.onOpenProUpgrade,
    this.onOpenAiAssistant,
    this.onOpenBillSplitter,
    this.onOpenRecurringBills,
    this.onOpenFinancialHealth,
    this.onOpenSettings,
    this.onOpenSettingsSection,
    this.onOpenFamilyGroups,
    this.onEditProfile,
    this.onOpenExportReports,
    required this.onManageCategories,
    required this.onSyncNow,
    required this.onExportPdf,
    required this.onExportCsv,
    this.onLoadDemoData,
    this.onClearDemoData,
    required this.onSignOut,
  });

  PlanTier get _planTier => user?.planTier ?? PlanTier.free;

  SettingsViewData _localSettingsData() => SettingsViewData(
        user: user,
        isFirebaseBacked: isFirebaseBacked,
        isOnline: isOnline,
        isSyncing: isSyncing,
        formattedLastSynced: formattedLastSynced,
        syncStatusMessage: syncStatusMessage,
        syncErrorMessage: syncErrorMessage,
        selectedMonthLabel: selectedMonthLabel,
        monthEntryCount: monthEntryCount,
        activeTransactionCount: activeTransactionCount,
        aiUsageSubtitle: aiUsageSubtitle,
        isDarkMode: isDarkMode,
        localeCode: localeCode,
        currencyCode: currencyCode,
        hasLiveFxRates: hasLiveFxRates,
        isRefreshingFxRates: isRefreshingFxRates,
        isExportingPdf: isExportingPdf,
        isExportingCsv: isExportingCsv,
        autoSyncGroupShares: autoSyncGroupShares,
        hasCustomByokKey: hasCustomByokKey,
        onUpdateName: onUpdateName,
        onSendEmailVerification: onSendEmailVerification,
        onReloadVerification: onReloadVerification,
        onSendPasswordReset: onSendPasswordReset,
        onToggleDarkMode: onToggleDarkMode,
        onChangeLocale: onChangeLocale,
        onChangeCurrency: onChangeCurrency,
        onRefreshFxRates: onRefreshFxRates,
        onToggleSyncThumbnails: onToggleSyncThumbnails,
        onToggleAutoSyncGroupShares: onToggleAutoSyncGroupShares,
        onLoadByokKey: onLoadByokKey,
        onSaveByokKey: onSaveByokKey,
        onOpenAiAssistant: onOpenAiAssistant,
        onOpenRecurringBills: onOpenRecurringBills,
        onOpenProUpgrade: onOpenProUpgrade,
        onManageCategories: onManageCategories,
        onSyncNow: onSyncNow,
        onExportPdf: onExportPdf,
        onExportCsv: onExportCsv,
        onLoadDemoData: onLoadDemoData,
        onClearDemoData: onClearDemoData,
        onSignOut: onSignOut,
      );

  void _openSettings(BuildContext context, {SettingsSubSection? section}) {
    if (section != null && onOpenSettingsSection != null) {
      onOpenSettingsSection!(section);
      return;
    }
    if (section == null && onOpenSettings != null) {
      onOpenSettings!();
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => SettingsScreen(
          dataBuilder: (_) => _localSettingsData(),
          initialSection: section,
        ),
      ),
    );
  }

  void _openExportOptions(BuildContext context) {
    if (onOpenExportReports != null) {
      onOpenExportReports!();
      return;
    }
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (sheetCtx) {
        final l10n = sheetCtx.l10n;
        return SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.only(left: 8, bottom: 8),
                  child: Text(
                    l10n.profileExportReports,
                    style: Theme.of(sheetCtx).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                ),
                ListTile(
                  leading: const AppleSettingsIconBadge(
                    icon: Icons.picture_as_pdf_rounded,
                    color: Color(0xFFE5484D),
                  ),
                  title: Text(l10n.profileExportPdfBtn),
                  onTap: () {
                    Navigator.of(sheetCtx).pop();
                    onExportPdf();
                  },
                ),
                ListTile(
                  leading: const AppleSettingsIconBadge(
                    icon: Icons.table_chart_rounded,
                    color: SpendWiseTheme.brandTeal,
                  ),
                  title: Text(l10n.profileExportCsvBtn),
                  onTap: () {
                    Navigator.of(sheetCtx).pop();
                    onExportCsv();
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    final chevronColor = scheme.onSurfaceVariant.withValues(alpha: 0.45);
    final localeLabel = switch (localeCode) {
      'zh' => l10n.profileLangZh,
      'en' => l10n.profileLangEn,
      _ => l10n.profileLangSystem,
    };
    final modeLabel = isDarkMode ? l10n.commonDarkMode : l10n.commonLightMode;
    final hasSmartGroup = onOpenFamilyGroups != null ||
        onOpenAiAssistant != null ||
        onOpenFinancialHealth != null ||
        onOpenBillSplitter != null ||
        onOpenRecurringBills != null;

    return DecoratedBox(
      decoration: SpendWiseTheme.topMistDecoration(context),
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          title: Text(l10n.profileTitle),
        ),
        body: SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(
              SpendWiseTheme.pageHorizontalPadding,
              6,
              SpendWiseTheme.pageHorizontalPadding,
              32,
            ),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 640),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // 1. Tappable User Profile Card (opens EditProfileScreen)
                    _buildUserCard(context),
                    const SizedBox(height: 14),

                    // 2. Bright Champagne-Gold Membership Card
                    _buildPlanBanner(context),

                    // 3. Smart & Collaboration Group
                    if (hasSmartGroup) ...[
                      const SizedBox(height: 18),
                      SectionHeader(title: l10n.profileToolsSection),
                      _buildToolsPanel(context),
                    ],

                    // 4. Ledger Tools Group (Categories + Report Export)
                    const SizedBox(height: 18),
                    SectionHeader(title: l10n.profileLedgerToolsSection),
                    _Panel(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Column(
                        children: [
                          ListTile(
                            onTap: onManageCategories,
                            leading: const AppleSettingsIconBadge(
                              icon: Icons.category_rounded,
                              color: Color(0xFF0EA5E9),
                            ),
                            title: Text(
                              l10n.profileManageCategories,
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            trailing: Icon(
                              Icons.chevron_right_rounded,
                              size: 20,
                              color: chevronColor,
                            ),
                          ),
                          const Divider(indent: 60, endIndent: 16),
                          ListTile(
                            onTap: () => _openExportOptions(context),
                            leading: const AppleSettingsIconBadge(
                              icon: Icons.ios_share_rounded,
                              color: Color(0xFF10B981),
                            ),
                            title: Text(
                              l10n.profileExportReports,
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            subtitle: Text(
                              l10n.profileExportReportsSub(selectedMonthLabel),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            trailing: Icon(
                              Icons.chevron_right_rounded,
                              size: 20,
                              color: chevronColor,
                            ),
                          ),
                        ],
                      ),
                    ),

                    // 5. Settings placed cleanly at the BOTTOM
                    const SizedBox(height: 16),
                    _Panel(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: ListTile(
                        onTap: () => _openSettings(context),
                        leading: const AppleSettingsIconBadge(
                          icon: Icons.settings_rounded,
                          color: Color(0xFF636366),
                        ),
                        title: Text(
                          l10n.settingsTitle,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        subtitle: Text(
                          '$localeLabel · $currencyCode · $modeLabel',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        trailing: Icon(
                          Icons.chevron_right_rounded,
                          size: 20,
                          color: chevronColor,
                        ),
                      ),
                    ),

                    const SizedBox(height: 22),
                    _buildSignOutButton(context),
                    const SizedBox(height: 14),
                    Text(
                      l10n.appFooterVersion,
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  // 1. Compact User Card -----------------------------------------------------

  Widget _buildUserCard(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final profile = user;
    final name = profile?.name ?? l10n.profileGuest;
    final email = profile?.email ?? '';

    final syncColor = syncErrorMessage != null
        ? scheme.error
        : (isOnline
            ? SpendWiseStatus.onTrack.color(context)
            : SpendWiseStatus.nearLimit.color(context));

    final subtitle = (profile?.bio ?? '').trim().isNotEmpty
        ? profile!.bio!.trim()
        : (email.isEmpty ? l10n.profileNotSignedIn : email);

    return _Panel(
      padding: EdgeInsets.zero,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: BorderRadius.circular(SpendWiseTheme.cardRadius),
          onTap: profile == null
              ? null
              : () {
                  if (onEditProfile != null) {
                    onEditProfile!();
                  } else {
                    showDialog<void>(
                      context: context,
                      builder: (_) => _EditNameDialog(
                        initialName: profile.name,
                        onSave: onUpdateName,
                      ),
                    );
                  }
                },
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    UserAvatar(
                      name: name,
                      avatarPreset: profile?.avatarPreset,
                      avatarBase64: profile?.avatarBase64,
                      size: 54,
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Flexible(
                                child: Text(
                                  name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.titleLarge?.copyWith(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: -0.3,
                                  ),
                                ),
                              ),
                              if (profile != null && profile.emailVerified) ...[
                                const SizedBox(width: 5),
                                Icon(
                                  Icons.verified_rounded,
                                  size: 16,
                                  color: SpendWiseStatus.onTrack.color(context),
                                ),
                              ],
                            ],
                          ),
                          const SizedBox(height: 2),
                          Text(
                            subtitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodySmall?.copyWith(
                              fontSize: 13,
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (profile != null)
                      Icon(
                        Icons.chevron_right_rounded,
                        size: 20,
                        color: scheme.onSurfaceVariant.withValues(alpha: 0.45),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    InkWell(
                      borderRadius: BorderRadius.circular(999),
                      onTap: onOpenProUpgrade,
                      child: _PlanPill(planTier: _planTier),
                    ),
                    if (profile != null && !profile.emailVerified)
                      InkWell(
                        borderRadius: BorderRadius.circular(999),
                        onTap: () => _openSettings(
                          context,
                          section: SettingsSubSection.account,
                        ),
                        child: StatusBadge(
                          label: l10n.profileVerifyEmail,
                          icon: Icons.mark_email_unread_rounded,
                          color: SpendWiseStatus.nearLimit.color(context),
                        ),
                      ),
                    InkWell(
                      borderRadius: BorderRadius.circular(999),
                      onTap: () => _openSettings(
                        context,
                        section: SettingsSubSection.sync,
                      ),
                      child: StatusBadge(
                        label: isSyncing
                            ? l10n.profileSyncing
                            : (syncErrorMessage != null
                                ? l10n.commonOffline
                                : formattedLastSynced),
                        icon: isSyncing
                            ? Icons.sync_rounded
                            : (isOnline
                                ? Icons.cloud_done_rounded
                                : Icons.cloud_off_rounded),
                        color: syncColor,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // 2. Compact Plan Banner ---------------------------------------------------

  Widget _buildPlanBanner(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final amberFg = isDark ? const Color(0xFFFBBF24) : const Color(0xFFB45309);
    final amberBg =
        isDark ? const Color(0x2EF59E0B) : const Color(0xFFFFF5E5);
    final currentTier = _planTier;
    final changeTier = onChangePlanTier;

    return Container(
      decoration: SpendWiseTheme.proAuroraDecoration(context),
      clipBehavior: Clip.antiAlias,
      child: Material(
        type: MaterialType.transparency,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: onOpenProUpgrade,
                child: Row(
                  children: [
                    Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: amberBg,
                        borderRadius: BorderRadius.circular(11),
                      ),
                      child: Icon(
                        Icons.workspace_premium_rounded,
                        color: amberFg,
                        size: 21,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            l10n.plansTitle,
                            style: TextStyle(
                              color: scheme.onSurface,
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Text(
                            l10n.plansActiveTier(
                              currentTier.localizedName(l10n),
                            ),
                            style: TextStyle(
                              color: scheme.onSurfaceVariant,
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Icon(
                      Icons.chevron_right_rounded,
                      color: amberFg,
                      size: 20,
                    ),
                  ],
                ),
              ),
              if (user != null) ...[
                const SizedBox(height: 10),
                AppleSegmentedControl<PlanTier>(
                  height: 36,
                  value: currentTier,
                  activeLabelColor: currentTier == PlanTier.free
                      ? scheme.onSurface
                      : amberFg,
                  segments: [
                    for (final tier in PlanTier.values)
                      (value: tier, label: tier.localizedName(l10n)),
                  ],
                  onChanged: (next) {
                    if (changeTier != null) {
                      changeTier(next);
                    } else {
                      onTogglePro(next.isProOrAbove);
                    }
                  },
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  // 3. Smart & Collaboration Panel -------------------------------------------

  Widget _buildToolsPanel(BuildContext context) {
    final l10n = context.l10n;
    final chevronColor =
        Theme.of(context).colorScheme.onSurfaceVariant.withValues(alpha: 0.45);
    const titleStyle = TextStyle(fontSize: 15, fontWeight: FontWeight.w600);
    final rows = <Widget>[
      if (onOpenFamilyGroups != null)
        ListTile(
          onTap: onOpenFamilyGroups,
          leading: const AppleSettingsIconBadge(
            icon: Icons.group_rounded,
            color: Color(0xFF007AFF),
          ),
          title: Text(l10n.profileFamilyPlaceholderTitle, style: titleStyle),
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (pendingGroupBadgeCount > 0)
                Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: Badge.count(count: pendingGroupBadgeCount),
                )
              else if (groupCount > 0)
                Padding(
                  padding: const EdgeInsets.only(right: 4),
                  child: Text(
                    '$groupCount',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                  ),
                ),
              Icon(Icons.chevron_right_rounded, size: 20, color: chevronColor),
            ],
          ),
        ),
      if (onOpenAiAssistant != null)
        ListTile(
          onTap: onOpenAiAssistant,
          leading: const AppleSettingsIconBadge(
            icon: Icons.auto_awesome_rounded,
            color: Color(0xFFFF9500),
          ),
          title: Text(l10n.aiProfileTileTitle, style: titleStyle),
          subtitle: aiUsageSubtitle != null ? Text(aiUsageSubtitle!) : null,
          trailing:
              Icon(Icons.chevron_right_rounded, size: 20, color: chevronColor),
        ),
      if (onOpenFinancialHealth != null)
        ListTile(
          onTap: onOpenFinancialHealth,
          leading: const AppleSettingsIconBadge(
            icon: Icons.health_and_safety_rounded,
            color: SpendWiseTheme.brandTeal,
          ),
          title: Text(l10n.healthTitle, style: titleStyle),
          trailing:
              Icon(Icons.chevron_right_rounded, size: 20, color: chevronColor),
        ),
      if (onOpenBillSplitter != null)
        ListTile(
          onTap: onOpenBillSplitter,
          leading: const AppleSettingsIconBadge(
            icon: Icons.receipt_long_rounded,
            color: Color(0xFF5856D6),
          ),
          title: Text(l10n.splitterTitle, style: titleStyle),
          trailing:
              Icon(Icons.chevron_right_rounded, size: 20, color: chevronColor),
        ),
      if (onOpenRecurringBills != null)
        ListTile(
          onTap: onOpenRecurringBills,
          leading: const AppleSettingsIconBadge(
            icon: Icons.event_repeat_rounded,
            color: Color(0xFFF59E0B),
          ),
          title: Text(l10n.recurringTitle, style: titleStyle),
          trailing:
              Icon(Icons.chevron_right_rounded, size: 20, color: chevronColor),
        ),
    ];

    return _Panel(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Column(
        children: [
          for (int i = 0; i < rows.length; i++) ...[
            if (i > 0) const Divider(indent: 60, endIndent: 16),
            rows[i],
          ],
        ],
      ),
    );
  }

  // 4. Sign out --------------------------------------------------------------

  Widget _buildSignOutButton(BuildContext context) {
    final l10n = context.l10n;
    final errorColor = Theme.of(context).colorScheme.error;

    return OutlinedButton.icon(
      style: OutlinedButton.styleFrom(
        foregroundColor: errorColor,
        side: BorderSide(color: errorColor.withValues(alpha: 0.55)),
      ),
      onPressed: () async {
        final confirmed = await _confirm(
          context,
          title: l10n.profileSignOutTitle,
          message: l10n.profileSignOutMsg,
          confirmLabel: l10n.profileSignOut,
          isDestructive: true,
        );
        if (confirmed) onSignOut();
      },
      icon: const Icon(Icons.logout_rounded, size: 20),
      label: Text(l10n.profileSignOut),
    );
  }
}

Future<bool> _confirm(
  BuildContext context, {
  required String title,
  required String message,
  required String confirmLabel,
  bool isDestructive = false,
}) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (dialogContext) {
      final scheme = Theme.of(dialogContext).colorScheme;
      return AlertDialog(
        scrollable: true,
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(dialogContext.l10n.commonCancel),
          ),
          FilledButton(
            style: isDestructive
                ? FilledButton.styleFrom(
                    backgroundColor: scheme.error,
                    foregroundColor: scheme.onError,
                  )
                : null,
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(confirmLabel),
          ),
        ],
      );
    },
  );
  return confirmed ?? false;
}

class _Panel extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;

  const _Panel({
    required this.child,
    this.padding = const EdgeInsets.all(16),
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: SpendWiseTheme.elevatedCard(context),
      clipBehavior: Clip.antiAlias,
      child: Material(
        type: MaterialType.transparency,
        child: Padding(padding: padding, child: child),
      ),
    );
  }
}

class _PlanPill extends StatelessWidget {
  final PlanTier planTier;

  const _PlanPill({required this.planTier});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final l10n = context.l10n;
    final isPaid = planTier != PlanTier.free;
    return StatusBadge(
      label: planTier.localizedBadge(l10n),
      icon: planTier == PlanTier.ultra
          ? Icons.auto_awesome_rounded
          : (isPaid ? Icons.workspace_premium_rounded : Icons.person_rounded),
      color: planTier == PlanTier.ultra
          ? SpendWiseTheme.warmGold
          : (isPaid
              ? SpendWiseStatus.nearLimit.color(context)
              : (isDark ? const Color(0xFFA7B8B3) : const Color(0xFF475A55))),
    );
  }
}

class _EditNameDialog extends StatefulWidget {
  final String initialName;
  final Future<void> Function(String newName) onSave;

  const _EditNameDialog({required this.initialName, required this.onSave});

  @override
  State<_EditNameDialog> createState() => _EditNameDialogState();
}

class _EditNameDialogState extends State<_EditNameDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _controller =
      TextEditingController(text: widget.initialName);
  bool _isSaving = false;
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_isSaving || !(_formKey.currentState?.validate() ?? false)) return;
    final newName = _controller.text.trim();
    if (newName == widget.initialName) {
      Navigator.of(context).pop();
      return;
    }

    setState(() {
      _isSaving = true;
      _error = null;
    });
    try {
      await widget.onSave(newName);
      if (mounted) Navigator.of(context).pop();
    } catch (error) {
      debugPrint('Name update failed: $error');
      if (!mounted) return;
      setState(() {
        _isSaving = false;
        _error = 'Could not update your name. Please try again.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AlertDialog(
      scrollable: true,
      title: Text(l10n.profileEditName),
      content: Form(
        key: _formKey,
        child: TextFormField(
          controller: _controller,
          enabled: !_isSaving,
          autofocus: true,
          maxLength: 40,
          textCapitalization: TextCapitalization.words,
          decoration: InputDecoration(
            labelText: l10n.profileDisplayNameLabel,
            errorText: _error,
          ),
          validator: (value) {
            final name = value?.trim() ?? '';
            if (name.isEmpty) return l10n.authErrNameEmpty;
            if (name.length < 2) return l10n.authErrNameShort;
            return null;
          },
          onFieldSubmitted: (_) => _save(),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isSaving ? null : () => Navigator.of(context).pop(),
          child: Text(l10n.commonCancel),
        ),
        FilledButton(
          onPressed: _isSaving ? null : _save,
          child: _isSaving
              ? const SizedBox.square(
                  dimension: 18,
                  child: CircularProgressIndicator(strokeWidth: 2.2),
                )
              : Text(l10n.commonSave),
        ),
      ],
    );
  }
}
