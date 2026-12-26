import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../l10n/generated/app_localizations.dart';
import '../l10n/l10n_extensions.dart';
import '../models/currency_config.dart';
import '../models/user_profile.dart';
import '../services/quota_service.dart';
import '../theme/spendwise_theme.dart';
import '../widgets/ios_components.dart';
import '../widgets/section_header.dart';
import '../widgets/status_badge.dart';

/// Categories inside the 2-level SpendWise Settings Hub.
enum SettingsSubSection {
  account,
  appearance,
  sync,
  aiReports,
  dataAbout,
}

/// Immutable snapshot of state + callbacks consumed by [SettingsScreen] and
/// every Level-2 settings sub-screen.
class SettingsViewData {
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
  final Future<void> Function(String newName) onUpdateName;
  final Future<void> Function() onSendEmailVerification;
  final Future<void> Function() onReloadVerification;
  final Future<void> Function()? onSendPasswordReset;
  final ValueChanged<bool> onToggleDarkMode;
  final Future<void> Function(String? localeCode)? onChangeLocale;
  final Future<void> Function(String currencyCode)? onChangeCurrency;
  final Future<void> Function()? onRefreshFxRates;
  final ValueChanged<bool> onToggleSyncThumbnails;
  final Future<void> Function(bool enabled)? onToggleAutoSyncGroupShares;
  final Future<String?> Function()? onLoadByokKey;
  final Future<void> Function(String? key)? onSaveByokKey;
  final VoidCallback? onOpenAiAssistant;
  final VoidCallback? onOpenRecurringBills;
  final VoidCallback? onOpenProUpgrade;
  final VoidCallback onManageCategories;
  final Future<void> Function() onSyncNow;
  final Future<void> Function() onExportPdf;
  final Future<void> Function() onExportCsv;
  final Future<void> Function()? onLoadDemoData;
  final Future<void> Function()? onClearDemoData;
  final VoidCallback onSignOut;

  const SettingsViewData({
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
    required this.onUpdateName,
    required this.onSendEmailVerification,
    required this.onReloadVerification,
    this.onSendPasswordReset,
    required this.onToggleDarkMode,
    this.onChangeLocale,
    this.onChangeCurrency,
    this.onRefreshFxRates,
    required this.onToggleSyncThumbnails,
    this.onToggleAutoSyncGroupShares,
    this.onLoadByokKey,
    this.onSaveByokKey,
    this.onOpenAiAssistant,
    this.onOpenRecurringBills,
    this.onOpenProUpgrade,
    required this.onManageCategories,
    required this.onSyncNow,
    required this.onExportPdf,
    required this.onExportCsv,
    this.onLoadDemoData,
    this.onClearDemoData,
    required this.onSignOut,
  });

  bool get isPro => user?.isPro ?? false;
}

/// 2-level hierarchical Settings Hub consolidating account security,
/// appearance & region, cloud sync & ledger preferences, AI/BYOK & exports,
/// and demo data / app info.
class SettingsScreen extends StatelessWidget {
  final SettingsViewData Function(BuildContext context) dataBuilder;
  final SettingsSubSection? initialSection;

  const SettingsScreen({
    super.key,
    required this.dataBuilder,
    this.initialSection,
  });

  void _openSection(BuildContext context, SettingsSubSection section) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => SettingsSubScreen(
          section: section,
          dataBuilder: dataBuilder,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final initial = initialSection;
    if (initial != null) {
      return SettingsSubScreen(
        section: initial,
        dataBuilder: dataBuilder,
      );
    }

    final l10n = context.l10n;
    final data = dataBuilder(context);
    final scheme = Theme.of(context).colorScheme;
    final lang = Localizations.localeOf(context).languageCode;
    final currencyCfg = CurrencyCatalog.byCode(data.currencyCode);
    final localeLabel = switch (data.localeCode) {
      'zh' => l10n.profileLangZh,
      'en' => l10n.profileLangEn,
      _ => l10n.profileLangSystem,
    };
    final modeLabel =
        data.isDarkMode ? l10n.commonDarkMode : l10n.commonLightMode;

    final user = data.user;
    final accountSubtitle = user == null
        ? l10n.profileNotSignedIn
        : '${user.emailVerified ? l10n.profileEmailVerified : l10n.profileVerifyEmail} · ${user.email}';

    final hasSyncAlert = data.syncErrorMessage != null ||
        (!data.isPro &&
            data.activeTransactionCount >
                QuotaService.freeMaxCloudSyncTransactions);

    final aiEntries = l10n.commonEntriesCount(data.monthEntryCount);
    final aiSubtitle = data.aiUsageSubtitle != null
        ? '${data.aiUsageSubtitle} · $aiEntries'
        : aiEntries;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.settingsTitle)),
      body: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            SpendWiseTheme.pageHorizontalPadding,
            12,
            SpendWiseTheme.pageHorizontalPadding,
            32,
          ),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 640),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _SettingsCard(
                    child: Column(
                      children: [
                        _CategoryRow(
                          icon: Icons.manage_accounts_rounded,
                          iconColor: SpendWiseTheme.brandTeal,
                          title: l10n.settingsCatAccount,
                          subtitle: accountSubtitle,
                          onTap: () =>
                              _openSection(context, SettingsSubSection.account),
                        ),
                        const Divider(indent: 60, endIndent: 16),
                        _CategoryRow(
                          icon: Icons.palette_rounded,
                          iconColor: const Color(0xFF007AFF),
                          title: l10n.settingsCatAppearance,
                          subtitle:
                              '$localeLabel · ${currencyCfg.code} · $modeLabel',
                          onTap: () => _openSection(
                            context,
                            SettingsSubSection.appearance,
                          ),
                        ),
                        const Divider(indent: 60, endIndent: 16),
                        _CategoryRow(
                          icon: Icons.cloud_sync_rounded,
                          iconColor: const Color(0xFF5856D6),
                          title: l10n.settingsCatSync,
                          subtitle: data.formattedLastSynced,
                          showDot: hasSyncAlert,
                          dotColor: scheme.error,
                          onTap: () =>
                              _openSection(context, SettingsSubSection.sync),
                        ),
                        const Divider(indent: 60, endIndent: 16),
                        _CategoryRow(
                          icon: Icons.auto_awesome_rounded,
                          iconColor: const Color(0xFFFF9500),
                          title: l10n.settingsCatAiReports,
                          subtitle: aiSubtitle,
                          onTap: () => _openSection(
                            context,
                            SettingsSubSection.aiReports,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  _SettingsCard(
                    child: _CategoryRow(
                      icon: Icons.info_outline_rounded,
                      iconColor: const Color(0xFF636366),
                      title: l10n.settingsCatDataAbout,
                      subtitle: 'v2.0.0 · ${lang.toUpperCase()}',
                      onTap: () =>
                          _openSection(context, SettingsSubSection.dataAbout),
                    ),
                  ),
                  const SizedBox(height: 20),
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
    );
  }
}

/// Level-2 detail screen for a single [SettingsSubSection].
class SettingsSubScreen extends StatelessWidget {
  final SettingsSubSection section;
  final SettingsViewData Function(BuildContext context) dataBuilder;

  const SettingsSubScreen({
    super.key,
    required this.section,
    required this.dataBuilder,
  });

  String _title(AppLocalizations l10n) => switch (section) {
        SettingsSubSection.account => l10n.settingsCatAccount,
        SettingsSubSection.appearance => l10n.settingsCatAppearance,
        SettingsSubSection.sync => l10n.settingsCatSync,
        SettingsSubSection.aiReports => l10n.settingsCatAiReports,
        SettingsSubSection.dataAbout => l10n.settingsCatDataAbout,
      };

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final data = dataBuilder(context);

    return Scaffold(
      appBar: AppBar(title: Text(_title(l10n))),
      body: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            SpendWiseTheme.pageHorizontalPadding,
            12,
            SpendWiseTheme.pageHorizontalPadding,
            32,
          ),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 640),
              child: switch (section) {
                SettingsSubSection.account => _buildAccount(context, data),
                SettingsSubSection.appearance =>
                  _buildAppearance(context, data),
                SettingsSubSection.sync => _buildSync(context, data),
                SettingsSubSection.aiReports => _buildAiReports(context, data),
                SettingsSubSection.dataAbout => _buildDataAbout(context, data),
              },
            ),
          ),
        ),
      ),
    );
  }

  // 1. Account & Security ----------------------------------------------------

  Widget _buildAccount(BuildContext context, SettingsViewData data) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final profile = data.user;
    final errorColor = scheme.error;
    const titleStyle = TextStyle(fontSize: 15, fontWeight: FontWeight.w700);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (profile != null) ...[
          _SettingsCard(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            profile.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            profile.email,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: l10n.profileEditName,
                      onPressed: () => showDialog<void>(
                        context: context,
                        builder: (_) => _EditDisplayNameDialog(
                          initialName: profile.name,
                          onSave: data.onUpdateName,
                        ),
                      ),
                      icon: const Icon(Icons.edit_rounded, size: 20),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                if (profile.emailVerified)
                  Align(
                    alignment: Alignment.centerLeft,
                    child: StatusBadge(
                      label: l10n.profileEmailVerified,
                      icon: Icons.verified_rounded,
                      color: SpendWiseStatus.onTrack.color(context),
                    ),
                  )
                else
                  _buildUnverifiedBox(context, data),
                const SizedBox(height: 8),
                const Divider(),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'UID: ${profile.uid}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: SpendWiseTheme.tabular(
                          theme.textTheme.bodySmall!.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: l10n.profileCopyUid,
                      onPressed: () async {
                        final copiedMsg = l10n.profileUidCopied;
                        await Clipboard.setData(
                          ClipboardData(text: profile.uid),
                        );
                        if (context.mounted) _showSnack(context, copiedMsg);
                      },
                      icon: const Icon(Icons.copy_rounded, size: 18),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          if (data.onSendPasswordReset != null) ...[
            _SettingsCard(
              child: _AsyncTileAction(
                action: data.onSendPasswordReset,
                confirm: () => _confirmDialog(
                  context,
                  title: l10n.profileResetPasswordTitle,
                  message: l10n.profileResetPasswordMsg(profile.email),
                  confirmLabel: l10n.authSendLink,
                ),
                builder: (_, onPressed, isBusy) => ListTile(
                  enabled: onPressed != null,
                  onTap: onPressed,
                  leading: isBusy
                      ? const _SmallSpinner()
                      : const Icon(Icons.lock_reset_rounded),
                  title: Text(l10n.profileResetPassword, style: titleStyle),
                  trailing: const Icon(Icons.chevron_right_rounded),
                ),
              ),
            ),
            const SizedBox(height: 20),
          ],
        ],
        OutlinedButton.icon(
          style: OutlinedButton.styleFrom(
            foregroundColor: errorColor,
            side: BorderSide(color: errorColor.withValues(alpha: 0.55)),
          ),
          onPressed: () async {
            final confirmed = await _confirmDialog(
              context,
              title: l10n.profileSignOutTitle,
              message: l10n.profileSignOutMsg,
              confirmLabel: l10n.profileSignOut,
              isDestructive: true,
            );
            if (!confirmed) return;
            if (context.mounted) {
              Navigator.of(context).popUntil((r) => r.isFirst);
            }
            data.onSignOut();
          },
          icon: const Icon(Icons.logout_rounded, size: 20),
          label: Text(l10n.profileSignOut),
        ),
      ],
    );
  }

  Widget _buildUnverifiedBox(BuildContext context, SettingsViewData data) {
    final l10n = context.l10n;
    final color = SpendWiseStatus.nearLimit.color(context);
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 6, 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(SpendWiseTheme.controlRadius),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.mark_email_unread_rounded, size: 18, color: color),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  data.isFirebaseBacked
                      ? l10n.profileEmailUnverifiedCloud
                      : l10n.profileEmailUnverifiedLocal,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        height: 1.4,
                        fontWeight: FontWeight.w600,
                      ),
                ),
              ),
            ],
          ),
          Wrap(
            alignment: WrapAlignment.end,
            children: [
              _AsyncTileAction(
                action: data.onReloadVerification,
                builder: (_, onPressed, _) => TextButton(
                  onPressed: onPressed,
                  child: Text(l10n.profileRefresh),
                ),
              ),
              _AsyncTileAction(
                action: data.onSendEmailVerification,
                builder: (_, onPressed, _) => TextButton(
                  onPressed: onPressed,
                  child: Text(l10n.profileVerifyEmail),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // 2. Appearance & Region ---------------------------------------------------

  Widget _buildAppearance(BuildContext context, SettingsViewData data) {
    final l10n = context.l10n;
    final lang = Localizations.localeOf(context).languageCode;
    final currencyCfg = CurrencyCatalog.byCode(data.currencyCode);
    const titleStyle = TextStyle(fontSize: 15, fontWeight: FontWeight.w700);
    final localeLabel = switch (data.localeCode) {
      'zh' => l10n.profileLangZh,
      'en' => l10n.profileLangEn,
      _ => l10n.profileLangSystem,
    };

    return _SettingsCard(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Column(
        children: [
          SwitchListTile(
            value: data.isDarkMode,
            onChanged: data.onToggleDarkMode,
            secondary: const Icon(Icons.dark_mode_rounded),
            title: Text(l10n.profileDarkMode, style: titleStyle),
          ),
          if (data.onChangeLocale != null) ...[
            const Divider(indent: 16, endIndent: 16),
            ListTile(
              onTap: () => _openLanguageSheet(context, data),
              leading: const Icon(Icons.translate_rounded),
              title: Text(l10n.profileLanguage, style: titleStyle),
              subtitle: Text(localeLabel),
              trailing: const Icon(Icons.chevron_right_rounded),
            ),
          ],
          if (data.onChangeCurrency != null) ...[
            const Divider(indent: 16, endIndent: 16),
            ListTile(
              onTap: () => _openCurrencySheet(context, data, lang),
              leading: const Icon(Icons.currency_exchange_rounded),
              title: Text(l10n.profileBaseCurrency, style: titleStyle),
              subtitle: Text(
                '${currencyCfg.code} · ${currencyCfg.localizedName(lang)}',
              ),
              trailing: const Icon(Icons.chevron_right_rounded),
            ),
          ],
          if (data.onRefreshFxRates != null) ...[
            const Divider(indent: 16, endIndent: 16),
            _AsyncTileAction(
              action: data.onRefreshFxRates,
              builder: (_, onPressed, isBusy) => ListTile(
                enabled: onPressed != null && !data.isRefreshingFxRates,
                onTap: onPressed,
                leading: isBusy || data.isRefreshingFxRates
                    ? const _SmallSpinner()
                    : const Icon(Icons.sync_alt_rounded),
                title: Text(l10n.profileFxRates, style: titleStyle),
                subtitle: Text(
                  data.hasLiveFxRates
                      ? l10n.addFxLiveLabel
                      : l10n.profileFxUsingFallback,
                ),
                trailing: Text(l10n.addFxRefresh),
              ),
            ),
          ],
        ],
      ),
    );
  }

  // 3. Ledger & Cloud Sync ---------------------------------------------------

  Widget _buildSync(BuildContext context, SettingsViewData data) {
    final l10n = context.l10n;
    const freeLimit = QuotaService.freeMaxCloudSyncTransactions;
    final overFreeQuota = !data.isPro && data.activeTransactionCount > freeLimit;
    final canSync = data.isOnline && !data.isSyncing && !overFreeQuota;
    final hint = overFreeQuota
        ? l10n.syncQuotaExceeded(data.activeTransactionCount, freeLimit)
        : !data.isOnline
            ? l10n.profileSyncHintOffline
            : (!data.isPro ? l10n.syncFreeHint : null);
    const titleStyle = TextStyle(fontSize: 15, fontWeight: FontWeight.w700);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _SettingsCard(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: _CaptionValue(
                      label: l10n.profileBackendLabel,
                      value: data.isFirebaseBacked
                          ? l10n.profileBackendFirestore
                          : l10n.profileBackendLocalDemo,
                    ),
                  ),
                  const SizedBox(width: 8),
                  StatusBadge(
                    label: data.isOnline
                        ? l10n.commonOnline
                        : l10n.commonOffline,
                    icon: data.isOnline
                        ? Icons.cloud_done_rounded
                        : Icons.cloud_off_rounded,
                    color: (data.isOnline
                            ? SpendWiseStatus.onTrack
                            : SpendWiseStatus.nearLimit)
                        .color(context),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              _CaptionValue(
                label: l10n.profileLastSynced,
                value: data.formattedLastSynced,
              ),
              if (!data.isPro) ...[
                const SizedBox(height: 12),
                Text(
                  l10n.syncQuotaLabel(data.activeTransactionCount, freeLimit),
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: overFreeQuota
                            ? Theme.of(context).colorScheme.error
                            : Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                ),
                const SizedBox(height: 6),
                ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: LinearProgressIndicator(
                    value: (data.activeTransactionCount / freeLimit)
                        .clamp(0.0, 1.0),
                    minHeight: 8,
                    color: overFreeQuota
                        ? Theme.of(context).colorScheme.error
                        : Theme.of(context).colorScheme.primary,
                  ),
                ),
              ],
              const SizedBox(height: 8),
              const Divider(),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                value: data.isPro && (data.user?.syncReceiptThumbnails ?? false),
                onChanged: data.isPro ? data.onToggleSyncThumbnails : null,
                title: Text(
                  l10n.profileSyncThumbsTitle,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                subtitle: Text(
                  l10n.profileSyncThumbsSubtitle,
                  style: const TextStyle(fontSize: 12, height: 1.4),
                ),
              ),
              if (data.onToggleAutoSyncGroupShares != null) ...[
                const Divider(),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  value: data.autoSyncGroupShares,
                  onChanged: (enabled) =>
                      data.onToggleAutoSyncGroupShares!(enabled),
                  title: Text(
                    l10n.settingsAutoSyncGroupTitle,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  subtitle: Text(
                    l10n.settingsAutoSyncGroupSubtitle,
                    style: const TextStyle(fontSize: 12, height: 1.4),
                  ),
                ),
              ],
              const Divider(),
              const SizedBox(height: 12),
              if (data.syncErrorMessage != null) ...[
                _StatusLine(
                  icon: Icons.error_outline_rounded,
                  message: data.syncErrorMessage!,
                  color: Theme.of(context).colorScheme.error,
                ),
                const SizedBox(height: 10),
              ] else if (data.syncStatusMessage != null) ...[
                _StatusLine(
                  icon: Icons.info_outline_rounded,
                  message: data.syncStatusMessage!,
                  color: Theme.of(context).colorScheme.primary,
                ),
                const SizedBox(height: 10),
              ],
              if (hint != null) ...[
                _StatusLine(
                  icon: data.isPro
                      ? Icons.cloud_off_rounded
                      : Icons.lock_rounded,
                  message: hint,
                ),
                const SizedBox(height: 12),
              ],
              _AsyncTileAction(
                action: canSync ? data.onSyncNow : null,
                builder: (_, onPressed, isBusy) {
                  final showSpinner = data.isSyncing || isBusy;
                  return FilledButton.icon(
                    onPressed: onPressed,
                    icon: showSpinner
                        ? const _SmallSpinner()
                        : const Icon(Icons.sync_rounded, size: 20),
                    label: Text(
                      showSpinner ? l10n.profileSyncing : l10n.profileSyncNow,
                    ),
                  );
                },
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        _SettingsCard(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Column(
            children: [
              ListTile(
                onTap: data.onManageCategories,
                leading: const Icon(Icons.category_rounded),
                title: Text(l10n.profileManageCategories, style: titleStyle),
                trailing: const Icon(Icons.chevron_right_rounded),
              ),
              if (data.onOpenRecurringBills != null) ...[
                const Divider(indent: 16, endIndent: 16),
                ListTile(
                  onTap: data.onOpenRecurringBills,
                  leading: const Icon(Icons.event_repeat_rounded),
                  title: Text(l10n.recurringTitle, style: titleStyle),
                  trailing: const Icon(Icons.chevron_right_rounded),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  // 4. AI & Reports ----------------------------------------------------------

  Widget _buildAiReports(BuildContext context, SettingsViewData data) {
    final l10n = context.l10n;
    final entries = l10n.commonEntriesCount(data.monthEntryCount);
    final canExportPdf =
        data.isPro && !data.isExportingPdf && !data.isExportingCsv;
    final canExportCsv = !data.isExportingPdf && !data.isExportingCsv;
    const titleStyle = TextStyle(fontSize: 15, fontWeight: FontWeight.w700);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _SettingsCard(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Column(
            children: [
              if (data.onOpenAiAssistant != null) ...[
                ListTile(
                  onTap: data.onOpenAiAssistant,
                  leading: const Icon(
                    Icons.auto_awesome_rounded,
                    color: SpendWiseTheme.warmGold,
                  ),
                  title: Text(l10n.aiProfileTileTitle, style: titleStyle),
                  subtitle: data.aiUsageSubtitle != null
                      ? Text(data.aiUsageSubtitle!)
                      : null,
                  trailing: const Icon(Icons.chevron_right_rounded),
                ),
                if (data.onSaveByokKey != null)
                  const Divider(indent: 16, endIndent: 16),
              ],
              if (data.onSaveByokKey != null)
                ListTile(
                  onTap: () => _openByokDialog(context, data),
                  leading: const Icon(Icons.vpn_key_rounded),
                  title: Text(l10n.settingsAiByokTitle, style: titleStyle),
                  subtitle: Text(
                    data.hasCustomByokKey
                        ? l10n.settingsAiByokConfigured
                        : l10n.settingsAiByokNotSet,
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded),
                ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        SectionHeader(title: l10n.profileExportSection),
        _SettingsCard(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _CaptionValue(
                label: data.selectedMonthLabel,
                value: l10n.profileEntriesToExport(entries),
              ),
              const SizedBox(height: 12),
              if (!data.isPro) ...[
                _StatusLine(
                  icon: Icons.info_outline_rounded,
                  message: l10n.exportPdfProOnly,
                ),
                const SizedBox(height: 12),
              ],
              _ResponsiveButtonPair(
                first: _AsyncTileAction(
                  action: canExportPdf ? data.onExportPdf : null,
                  builder: (_, onPressed, isBusy) => OutlinedButton.icon(
                    onPressed: onPressed,
                    icon: data.isExportingPdf || isBusy
                        ? const _SmallSpinner()
                        : Icon(
                            data.isPro
                                ? Icons.picture_as_pdf_rounded
                                : Icons.lock_rounded,
                            size: 20,
                          ),
                    label: Text(l10n.profileExportPdf),
                  ),
                ),
                second: _AsyncTileAction(
                  action: canExportCsv ? data.onExportCsv : null,
                  builder: (_, onPressed, isBusy) => OutlinedButton.icon(
                    onPressed: onPressed,
                    icon: data.isExportingCsv || isBusy
                        ? const _SmallSpinner()
                        : const Icon(Icons.table_chart_rounded, size: 20),
                    label: Text(l10n.profileExportCsv),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // 5. Data & About ----------------------------------------------------------

  Widget _buildDataAbout(BuildContext context, SettingsViewData data) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final hasDemoTools =
        data.onLoadDemoData != null || data.onClearDemoData != null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (hasDemoTools) ...[
          SectionHeader(title: l10n.profileDemoTools),
          _SettingsCard(
            padding: const EdgeInsets.all(16),
            child: _ResponsiveButtonPair(
              first: data.onLoadDemoData == null
                  ? const SizedBox.shrink()
                  : _AsyncTileAction(
                      action: data.onLoadDemoData,
                      confirm: () => _confirmDialog(
                        context,
                        title: l10n.profileLoadDemoTitle,
                        message: l10n.profileLoadDemoMsg,
                        confirmLabel: l10n.profileLoadDemo,
                      ),
                      builder: (_, onPressed, isBusy) => OutlinedButton.icon(
                        onPressed: onPressed,
                        icon: isBusy
                            ? const _SmallSpinner()
                            : const Icon(Icons.auto_awesome_rounded, size: 20),
                        label: Text(l10n.profileLoadDemo),
                      ),
                    ),
              second: data.onClearDemoData == null
                  ? const SizedBox.shrink()
                  : _AsyncTileAction(
                      action: data.onClearDemoData,
                      confirm: () => _confirmDialog(
                        context,
                        title: l10n.profileClearTitle,
                        message: l10n.profileClearMsg,
                        confirmLabel: l10n.profileClearConfirm,
                        isDestructive: true,
                      ),
                      builder: (_, onPressed, isBusy) => OutlinedButton.icon(
                        onPressed: onPressed,
                        style: OutlinedButton.styleFrom(
                          foregroundColor: theme.colorScheme.error,
                          side: BorderSide(
                            color: theme.colorScheme.error
                                .withValues(alpha: 0.45),
                          ),
                        ),
                        icon: isBusy
                            ? const _SmallSpinner()
                            : const Icon(Icons.delete_sweep_rounded, size: 20),
                        label: Text(l10n.profileClearData),
                      ),
                    ),
            ),
          ),
          const SizedBox(height: 14),
        ],
        SectionHeader(title: l10n.settingsAboutTitle),
        _SettingsCard(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      gradient: SpendWiseTheme.heroGradient,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.account_balance_wallet_rounded,
                      color: Colors.white,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'SpendWise v2.0.0',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          'Build 12 · Flutter + SQLite + Firebase',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                l10n.settingsAboutDesc,
                style: theme.textTheme.bodySmall?.copyWith(
                  height: 1.5,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // Sheets & Dialogs ---------------------------------------------------------

  Future<void> _openLanguageSheet(
    BuildContext context,
    SettingsViewData data,
  ) async {
    final l10n = context.l10n;
    final chosen = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) {
        final scheme = Theme.of(sheetContext).colorScheme;
        final items = [
          (code: '', label: l10n.profileLangSystem),
          (code: 'en', label: l10n.profileLangEn),
          (code: 'zh', label: l10n.profileLangZh),
        ];
        return SafeArea(
          top: false,
          child: ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
            children: [
              Padding(
                padding: const EdgeInsets.only(bottom: 10, left: 4),
                child: Text(
                  l10n.profileLanguage,
                  style: Theme.of(sheetContext).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                ),
              ),
              for (final item in items)
                ListTile(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  title: Text(
                    item.label,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  trailing: (data.localeCode ?? '') == item.code
                      ? Icon(Icons.check_rounded, color: scheme.primary)
                      : null,
                  onTap: () => Navigator.of(sheetContext).pop(item.code),
                ),
            ],
          ),
        );
      },
    );
    if (chosen == null || data.onChangeLocale == null) return;
    await data.onChangeLocale!(chosen.isEmpty ? null : chosen);
  }

  Future<void> _openCurrencySheet(
    BuildContext context,
    SettingsViewData data,
    String lang,
  ) async {
    final l10n = context.l10n;
    final chosen = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) {
        final scheme = Theme.of(sheetContext).colorScheme;
        return SafeArea(
          top: false,
          child: ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
            children: [
              Padding(
                padding: const EdgeInsets.only(bottom: 4, left: 4),
                child: Text(
                  l10n.profileBaseCurrency,
                  style: Theme.of(sheetContext).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(4, 0, 4, 10),
                child: Text(
                  l10n.profileCurrencyNote,
                  style: Theme.of(sheetContext).textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                ),
              ),
              for (final cfg in CurrencyCatalog.supported)
                ListTile(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  leading: CircleAvatar(
                    backgroundColor: cfg.code == data.currencyCode
                        ? scheme.primaryContainer
                        : scheme.surfaceContainerHighest
                            .withValues(alpha: 0.6),
                    child: Text(
                      cfg.symbol,
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 13,
                        color: cfg.code == data.currencyCode
                            ? scheme.onPrimaryContainer
                            : scheme.onSurface,
                      ),
                    ),
                  ),
                  title: Text(
                    '${cfg.code} · ${cfg.localizedName(lang)}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  trailing: cfg.code == data.currencyCode
                      ? Icon(Icons.check_rounded, color: scheme.primary)
                      : null,
                  onTap: () => Navigator.of(sheetContext).pop(cfg.code),
                ),
            ],
          ),
        );
      },
    );
    if (chosen == null || data.onChangeCurrency == null) return;
    await data.onChangeCurrency!(chosen);
  }

  Future<void> _openByokDialog(
    BuildContext context,
    SettingsViewData data,
  ) async {
    final l10n = context.l10n;
    final existing =
        data.onLoadByokKey != null ? await data.onLoadByokKey!() : null;
    if (!context.mounted) return;

    final action = await showDialog<({bool clear, String? value})>(
      context: context,
      builder: (_) => _ByokKeyDialog(initialKey: existing ?? ''),
    );
    if (action == null || data.onSaveByokKey == null) return;
    if (action.clear || (action.value?.isEmpty ?? true)) {
      await data.onSaveByokKey!(null);
      if (context.mounted) _showSnack(context, l10n.aiByokCleared);
    } else {
      await data.onSaveByokKey!(action.value);
      if (context.mounted) _showSnack(context, l10n.aiByokSaved);
    }
  }
}

void _showSnack(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}

Future<bool> _confirmDialog(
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

class _SettingsCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;

  const _SettingsCard({
    required this.child,
    this.padding = EdgeInsets.zero,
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

class _CategoryRow extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String title;
  final String subtitle;
  final bool showDot;
  final Color? dotColor;
  final VoidCallback onTap;

  const _CategoryRow({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    this.showDot = false,
    this.dotColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      onTap: onTap,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
      leading: AppleSettingsIconBadge(icon: icon, color: iconColor),
      title: Text(
        title,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w600),
      ),
      subtitle: Text(
        subtitle,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (showDot)
            Container(
              width: 8,
              height: 8,
              margin: const EdgeInsets.only(right: 6),
              decoration: BoxDecoration(
                color: dotColor ?? Theme.of(context).colorScheme.error,
                shape: BoxShape.circle,
              ),
            ),
          Icon(
            Icons.chevron_right_rounded,
            size: 20,
            color: Theme.of(context)
                .colorScheme
                .onSurfaceVariant
                .withValues(alpha: 0.45),
          ),
        ],
      ),
    );
  }
}

class _CaptionValue extends StatelessWidget {
  final String label;
  final String value;

  const _CaptionValue({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: SpendWiseTheme.tabular(
            const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
          ),
        ),
      ],
    );
  }
}

class _StatusLine extends StatelessWidget {
  final IconData icon;
  final String message;
  final Color? color;

  const _StatusLine({
    required this.icon,
    required this.message,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    final textColor = color ?? Theme.of(context).colorScheme.onSurfaceVariant;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 18, color: textColor),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            message,
            style: TextStyle(
              color: textColor,
              fontSize: 13,
              height: 1.4,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ],
    );
  }
}

class _SmallSpinner extends StatelessWidget {
  const _SmallSpinner();

  @override
  Widget build(BuildContext context) {
    return const SizedBox.square(
      dimension: 18,
      child: CircularProgressIndicator(strokeWidth: 2.2),
    );
  }
}

class _ResponsiveButtonPair extends StatelessWidget {
  final Widget first;
  final Widget second;

  const _ResponsiveButtonPair({required this.first, required this.second});

  @override
  Widget build(BuildContext context) {
    final isTextEnlarged = MediaQuery.textScalerOf(context).scale(10) > 13;
    return LayoutBuilder(
      builder: (context, constraints) {
        if (isTextEnlarged || constraints.maxWidth < 280) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [first, const SizedBox(height: 10), second],
          );
        }
        return Row(
          children: [
            Expanded(child: first),
            const SizedBox(width: 10),
            Expanded(child: second),
          ],
        );
      },
    );
  }
}

class _AsyncTileAction extends StatefulWidget {
  final Future<void> Function()? action;
  final Future<bool> Function()? confirm;
  final Widget Function(
    BuildContext context,
    VoidCallback? onPressed,
    bool isBusy,
  ) builder;

  const _AsyncTileAction({
    required this.action,
    this.confirm,
    required this.builder,
  });

  @override
  State<_AsyncTileAction> createState() => _AsyncTileActionState();
}

class _AsyncTileActionState extends State<_AsyncTileAction> {
  bool _isBusy = false;

  Future<void> _run() async {
    final action = widget.action;
    if (_isBusy || action == null) return;
    if (widget.confirm != null && !await widget.confirm!()) return;
    if (!mounted) return;
    setState(() => _isBusy = true);
    String? errorMsg;
    try {
      await action();
    } catch (e) {
      debugPrint('Settings action failed: $e');
      errorMsg = 'Something went wrong. Please try again.';
    }
    if (!mounted) return;
    setState(() => _isBusy = false);
    if (errorMsg != null) _showSnack(context, errorMsg);
  }

  @override
  Widget build(BuildContext context) {
    final enabled = widget.action != null && !_isBusy;
    return widget.builder(context, enabled ? _run : null, _isBusy);
  }
}

class _EditDisplayNameDialog extends StatefulWidget {
  final String initialName;
  final Future<void> Function(String newName) onSave;

  const _EditDisplayNameDialog({
    required this.initialName,
    required this.onSave,
  });

  @override
  State<_EditDisplayNameDialog> createState() => _EditDisplayNameDialogState();
}

class _EditDisplayNameDialogState extends State<_EditDisplayNameDialog> {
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
    final next = _controller.text.trim();
    if (next == widget.initialName) {
      Navigator.of(context).pop();
      return;
    }
    setState(() {
      _isSaving = true;
      _error = null;
    });
    try {
      await widget.onSave(next);
      if (mounted) Navigator.of(context).pop();
    } catch (e) {
      debugPrint('Name update failed: $e');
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
          child: _isSaving ? const _SmallSpinner() : Text(l10n.commonSave),
        ),
      ],
    );
  }
}

class _ByokKeyDialog extends StatefulWidget {
  final String initialKey;

  const _ByokKeyDialog({required this.initialKey});

  @override
  State<_ByokKeyDialog> createState() => _ByokKeyDialogState();
}

class _ByokKeyDialogState extends State<_ByokKeyDialog> {
  late final TextEditingController _controller =
      TextEditingController(text: widget.initialKey);
  bool _obscure = true;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final dL10n = context.l10n;
    return AlertDialog(
      scrollable: true,
      title: Text(dL10n.aiByokTitle),
      content: SizedBox(
        width: 340,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              dL10n.aiByokDesc,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    height: 1.4,
                  ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _controller,
              obscureText: _obscure,
              enableSuggestions: false,
              autocorrect: false,
              decoration: InputDecoration(
                labelText: dL10n.aiByokLabel,
                hintText: dL10n.aiByokHint,
                suffixIcon: IconButton(
                  tooltip: _obscure
                      ? dL10n.authShowPassword
                      : dL10n.authHidePassword,
                  icon: Icon(
                    _obscure
                        ? Icons.visibility_rounded
                        : Icons.visibility_off_rounded,
                  ),
                  onPressed: () => setState(() => _obscure = !_obscure),
                ),
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () =>
              Navigator.of(context).pop((clear: true, value: null)),
          child: Text(dL10n.commonClear),
        ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(dL10n.commonCancel),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(
            (clear: false, value: _controller.text.trim()),
          ),
          child: Text(dL10n.commonSave),
        ),
      ],
    );
  }
}
