import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/user_profile.dart';
import '../theme/spendwise_theme.dart';
import '../widgets/section_header.dart';
import '../widgets/status_badge.dart';

/// Profile, cloud sync, report export, and preferences in one place.
///
/// Every value and action comes in through the constructor. The screen imports
/// no ViewModel, and `lib/app.dart` connects it to auth, sync, and export.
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
  final bool isDarkMode;
  final bool isExportingPdf;
  final bool isExportingCsv;
  final Future<void> Function(String newName) onUpdateName;
  final Future<void> Function() onSendEmailVerification;
  final Future<void> Function() onReloadVerification;
  final Future<void> Function()? onSendPasswordReset;
  final ValueChanged<bool> onToggleDarkMode;
  final ValueChanged<bool> onTogglePro;
  final ValueChanged<bool> onToggleSyncThumbnails;
  final VoidCallback onOpenProUpgrade;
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
    required this.isDarkMode,
    this.isExportingPdf = false,
    this.isExportingCsv = false,
    required this.onUpdateName,
    required this.onSendEmailVerification,
    required this.onReloadVerification,
    this.onSendPasswordReset,
    required this.onToggleDarkMode,
    required this.onTogglePro,
    required this.onToggleSyncThumbnails,
    required this.onOpenProUpgrade,
    required this.onManageCategories,
    required this.onSyncNow,
    required this.onExportPdf,
    required this.onExportCsv,
    this.onLoadDemoData,
    this.onClearDemoData,
    required this.onSignOut,
  });

  bool get _isPro => user?.isPro ?? false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Profile & Sync')),
      body: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 640),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _buildUserCard(context),
                  const SizedBox(height: 16),
                  _buildProBanner(),
                  const SizedBox(height: 12),
                  const SectionHeader(title: 'Cloud Backup & Sync'),
                  _buildSyncPanel(context),
                  const SizedBox(height: 12),
                  const SectionHeader(title: 'Monthly Report Export'),
                  _buildExportPanel(context),
                  const SizedBox(height: 12),
                  const SectionHeader(title: 'Preferences & Tools'),
                  _buildPreferencesPanel(context),
                  const SizedBox(height: 24),
                  _buildSignOutButton(context),
                  const SizedBox(height: 16),
                  Text(
                    'SpendWise v1.0.0 · Offline-First Personal Finance',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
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

  // 1. User card -------------------------------------------------------------

  Widget _buildUserCard(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final profile = user;
    final name = profile?.name ?? 'Guest';
    final email = profile?.email ?? '';

    return _Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              _InitialsAvatar(name: name),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontSize: 19,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.3,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      email.isEmpty ? 'Not signed in' : email,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 8),
                    _PlanPill(isPro: _isPro),
                  ],
                ),
              ),
              if (profile != null)
                IconButton(
                  tooltip: 'Edit display name',
                  onPressed: () => showDialog<void>(
                    context: context,
                    builder: (_) => _EditNameDialog(
                      initialName: profile.name,
                      onSave: onUpdateName,
                    ),
                  ),
                  icon: const Icon(
                    Icons.edit_rounded,
                    size: 20,
                    semanticLabel: 'Edit display name',
                  ),
                ),
            ],
          ),
          if (profile != null) ...[
            const SizedBox(height: 16),
            _buildVerificationStrip(context, profile),
            const SizedBox(height: 8),
            _buildUidRow(context, profile.uid),
          ],
        ],
      ),
    );
  }

  Widget _buildVerificationStrip(BuildContext context, UserProfile profile) {
    if (profile.emailVerified) {
      return Align(
        alignment: Alignment.centerLeft,
        child: StatusBadge(
          label: 'Email verified',
          icon: Icons.verified_rounded,
          color: SpendWiseStatus.onTrack.color(context),
        ),
      );
    }

    final color = SpendWiseStatus.nearLimit.color(context);
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 6, 2),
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
              Icon(Icons.mark_email_unread_rounded, size: 20, color: color),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  isFirebaseBacked
                      ? 'Email not verified. Check your inbox after you '
                          'request a link, then tap Refresh.'
                      : 'Email not verified. Local Preview cannot send real '
                          'emails.',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        height: 1.4,
                        fontWeight: FontWeight.w600,
                      ),
                ),
              ),
              const SizedBox(width: 8),
            ],
          ),
          Wrap(
            alignment: WrapAlignment.end,
            children: [
              _AsyncAction(
                action: onReloadVerification,
                builder: (_, onPressed, _) => TextButton(
                  onPressed: onPressed,
                  child: const Text('Refresh'),
                ),
              ),
              _AsyncAction(
                action: onSendEmailVerification,
                builder: (_, onPressed, _) => TextButton(
                  onPressed: onPressed,
                  child: const Text('Verify Email'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildUidRow(BuildContext context, String uid) {
    final theme = Theme.of(context);

    return Row(
      children: [
        Expanded(
          child: Text(
            'UID: $uid',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: SpendWiseTheme.tabular(
              theme.textTheme.bodySmall!.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        ),
        IconButton(
          tooltip: 'Copy UID',
          onPressed: () async {
            await Clipboard.setData(ClipboardData(text: uid));
            if (context.mounted) _showMessage(context, 'UID copied.');
          },
          icon: const Icon(
            Icons.copy_rounded,
            size: 18,
            semanticLabel: 'Copy UID',
          ),
        ),
      ],
    );
  }

  // 2. Pro banner ------------------------------------------------------------

  Widget _buildProBanner() {
    return Container(
      decoration: BoxDecoration(
        gradient: SpendWiseTheme.proBannerGradient,
        borderRadius: BorderRadius.circular(SpendWiseTheme.cardRadius),
        boxShadow: SpendWiseTheme.softCardShadow,
      ),
      clipBehavior: Clip.antiAlias,
      child: Material(
        type: MaterialType.transparency,
        child: Row(
          children: [
            Expanded(
              child: Semantics(
                button: true,
                child: InkWell(
                  onTap: onOpenProUpgrade,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 16, 4, 16),
                    child: Row(
                      children: [
                        Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: SpendWiseTheme.warmGold
                                .withValues(alpha: 0.20),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: const Icon(
                            Icons.workspace_premium_rounded,
                            color: Color(0xFFFCD34D),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'SpendWise Pro',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 16,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                _isPro
                                    ? 'Active. Tap to view your benefits.'
                                    : 'Cloud backup, budget alerts, exports, '
                                        'and goals from RM 5.90/month.',
                                style: const TextStyle(
                                  color: SpendWiseTheme.mintOnGradient,
                                  fontSize: 12,
                                  height: 1.35,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(right: 12),
              child: MergeSemantics(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Semantics(
                      label: 'Pro plan',
                      child: Switch(
                        value: _isPro,
                        onChanged: user == null ? null : onTogglePro,
                        activeThumbColor: SpendWiseTheme.deepEmerald,
                        activeTrackColor: const Color(0xFFFCD34D),
                      ),
                    ),
                    const Text(
                      'Demo',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // 3. Cloud backup & sync ---------------------------------------------------

  Widget _buildSyncPanel(BuildContext context) {
    final canSync = _isPro && isOnline && !isSyncing;
    final hint = !_isPro
        ? 'Cloud backup is a Pro feature. Your records stay on this device.'
        : !isOnline
            ? 'You are offline. Changes are saved here and can sync later.'
            : null;

    return _Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: _InfoText(
                  label: 'Backend',
                  value:
                      isFirebaseBacked ? 'Cloud Firestore' : 'Local Demo Sync',
                ),
              ),
              const SizedBox(width: 8),
              StatusBadge(
                label: isOnline ? 'Online' : 'Offline',
                icon: isOnline
                    ? Icons.cloud_done_rounded
                    : Icons.cloud_off_rounded,
                color: (isOnline
                        ? SpendWiseStatus.onTrack
                        : SpendWiseStatus.nearLimit)
                    .color(context),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _InfoText(label: 'Last synced', value: formattedLastSynced),
          const SizedBox(height: 8),
          const Divider(),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            value: user?.syncReceiptThumbnails ?? false,
            onChanged: _isPro ? onToggleSyncThumbnails : null,
            title: const Text(
              'Sync Compact Receipt Thumbnails (<150 KB)',
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
            ),
            subtitle: const Text(
              'Off by default. Uploads only small previews; full receipt '
              'photos never leave this device.',
              style: TextStyle(fontSize: 12, height: 1.4),
            ),
          ),
          const Divider(),
          const SizedBox(height: 14),
          if (syncErrorMessage != null) ...[
            _MessageRow(
              icon: Icons.error_outline_rounded,
              message: syncErrorMessage!,
              color: Theme.of(context).colorScheme.error,
              isLive: true,
            ),
            const SizedBox(height: 12),
          ] else if (syncStatusMessage != null) ...[
            _MessageRow(
              icon: Icons.info_outline_rounded,
              message: syncStatusMessage!,
              color: Theme.of(context).colorScheme.primary,
              isLive: true,
            ),
            const SizedBox(height: 12),
          ],
          if (hint != null) ...[
            _MessageRow(
              icon: _isPro ? Icons.cloud_off_rounded : Icons.lock_rounded,
              message: hint,
            ),
            const SizedBox(height: 12),
          ],
          _AsyncAction(
            action: canSync ? onSyncNow : null,
            builder: (_, onPressed, isBusy) {
              final showSpinner = isSyncing || isBusy;
              return FilledButton.icon(
                onPressed: onPressed,
                icon: showSpinner
                    ? const _ButtonSpinner()
                    : const Icon(Icons.sync_rounded, size: 20),
                label: Text(showSpinner ? 'Syncing...' : 'Sync Now'),
              );
            },
          ),
        ],
      ),
    );
  }

  // 4. Report export ---------------------------------------------------------

  Widget _buildExportPanel(BuildContext context) {
    final entries = monthEntryCount == 1 ? '1 entry' : '$monthEntryCount entries';
    // One export at a time, so two share sheets never open together.
    final canExport = _isPro && !isExportingPdf && !isExportingCsv;

    return _Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _InfoText(label: selectedMonthLabel, value: '$entries to export'),
          const SizedBox(height: 14),
          if (!_isPro) ...[
            const _MessageRow(
              icon: Icons.lock_rounded,
              message: 'PDF and CSV export is a Pro feature.',
            ),
            const SizedBox(height: 12),
          ],
          _ButtonPair(
            first: _buildExportButton(
              label: 'Export PDF',
              icon: Icons.picture_as_pdf_rounded,
              isExporting: isExportingPdf,
              action: canExport ? onExportPdf : null,
            ),
            second: _buildExportButton(
              label: 'Export CSV',
              icon: Icons.table_chart_rounded,
              isExporting: isExportingCsv,
              action: canExport ? onExportCsv : null,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildExportButton({
    required String label,
    required IconData icon,
    required bool isExporting,
    required Future<void> Function()? action,
  }) {
    return _AsyncAction(
      action: action,
      builder: (_, onPressed, isBusy) => OutlinedButton.icon(
        onPressed: onPressed,
        style: _ButtonPair.compactPadding,
        icon: isExporting || isBusy
            ? const _ButtonSpinner()
            : Icon(icon, size: 20),
        label: Text(label),
      ),
    );
  }

  // 5. Preferences & tools ---------------------------------------------------

  Widget _buildPreferencesPanel(BuildContext context) {
    final hasDemoTools = onLoadDemoData != null || onClearDemoData != null;
    const titleStyle = TextStyle(fontSize: 15, fontWeight: FontWeight.w700);

    return _Panel(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SwitchListTile(
            value: isDarkMode,
            onChanged: onToggleDarkMode,
            secondary: const Icon(Icons.dark_mode_rounded),
            title: const Text('Dark Mode', style: titleStyle),
          ),
          const Divider(indent: 16, endIndent: 16),
          ListTile(
            onTap: onManageCategories,
            leading: const Icon(Icons.category_rounded),
            title: const Text('Manage Categories', style: titleStyle),
            trailing: const Icon(Icons.chevron_right_rounded),
          ),
          if (onSendPasswordReset != null && user != null) ...[
            const Divider(indent: 16, endIndent: 16),
            _AsyncAction(
              action: onSendPasswordReset,
              confirm: () => _confirm(
                context,
                title: 'Reset password?',
                message: 'Send a password reset link to ${user!.email}? '
                    'Check your Spam/Junk folder if it does not arrive.',
                confirmLabel: 'Send Link',
              ),
              builder: (_, onPressed, isBusy) => ListTile(
                enabled: onPressed != null,
                onTap: onPressed,
                leading: isBusy
                    ? const _ButtonSpinner()
                    : const Icon(Icons.lock_reset_rounded),
                title: const Text('Reset Password', style: titleStyle),
                trailing: const Icon(Icons.chevron_right_rounded),
              ),
            ),
          ],
          if (hasDemoTools) ...[
            const Divider(indent: 16, endIndent: 16),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
              child: _buildDemoTools(context),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildDemoTools(BuildContext context) {
    final load = onLoadDemoData;
    final clear = onClearDemoData;

    final loadButton = load == null
        ? null
        : _AsyncAction(
            action: load,
            confirm: () => _confirm(
              context,
              title: 'Load demo data?',
              message: 'Sample student transactions, budgets, and a savings '
                  'goal will be added to this account.',
              confirmLabel: 'Load Data',
            ),
            builder: (_, onPressed, isBusy) => OutlinedButton.icon(
              onPressed: onPressed,
              style: _ButtonPair.compactPadding,
              icon: isBusy
                  ? const _ButtonSpinner()
                  : const Icon(Icons.auto_awesome_rounded, size: 20),
              label: const Text('Load Demo'),
            ),
          );

    final clearButton = clear == null
        ? null
        : _AsyncAction(
            action: clear,
            // Clearing also removes entries the user added, so say that.
            confirm: () => _confirm(
              context,
              title: 'Clear all records?',
              message: 'This removes every transaction, budget, and goal in '
                  'this account, including ones you added yourself.',
              confirmLabel: 'Clear Records',
              isDestructive: true,
            ),
            builder: (_, onPressed, isBusy) => OutlinedButton.icon(
              onPressed: onPressed,
              style: _ButtonPair.compactPadding,
              icon: isBusy
                  ? const _ButtonSpinner()
                  : const Icon(Icons.delete_sweep_rounded, size: 20),
              label: const Text('Clear Data'),
            ),
          );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'Demo Data Tools',
          style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 10),
        if (loadButton != null && clearButton != null)
          _ButtonPair(first: loadButton, second: clearButton)
        else
          loadButton ?? clearButton!,
      ],
    );
  }

  // 6. Sign out --------------------------------------------------------------

  Widget _buildSignOutButton(BuildContext context) {
    final errorColor = Theme.of(context).colorScheme.error;

    return OutlinedButton.icon(
      style: OutlinedButton.styleFrom(
        foregroundColor: errorColor,
        side: BorderSide(color: errorColor.withValues(alpha: 0.55)),
      ),
      onPressed: () async {
        final confirmed = await _confirm(
          context,
          title: 'Sign out?',
          message: 'You will need to sign in again to see your records.',
          confirmLabel: 'Sign Out',
          isDestructive: true,
        );
        if (confirmed) onSignOut();
      },
      icon: const Icon(Icons.logout_rounded, size: 20),
      label: const Text('Sign Out'),
    );
  }
}

void _showMessage(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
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
            child: const Text('Cancel'),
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

/// Runs an async callback once at a time and reports unexpected failures.
class _AsyncAction extends StatefulWidget {
  /// Null disables the control.
  final Future<void> Function()? action;

  /// Optional question to ask first; returning false cancels the action.
  final Future<bool> Function()? confirm;
  final Widget Function(
    BuildContext context,
    VoidCallback? onPressed,
    bool isBusy,
  ) builder;

  const _AsyncAction({
    required this.action,
    this.confirm,
    required this.builder,
  });

  @override
  State<_AsyncAction> createState() => _AsyncActionState();
}

class _AsyncActionState extends State<_AsyncAction> {
  bool _isBusy = false;

  Future<void> _run() async {
    final action = widget.action;
    if (_isBusy || action == null) return;
    if (widget.confirm != null && !await widget.confirm!()) return;
    if (!mounted) return;

    setState(() => _isBusy = true);
    String? errorMessage;
    try {
      await action();
    } catch (error) {
      debugPrint('Profile action failed: $error');
      errorMessage = 'Something went wrong. Please try again.';
    }

    if (!mounted) return;
    setState(() => _isBusy = false);
    if (errorMessage != null) _showMessage(context, errorMessage);
  }

  @override
  Widget build(BuildContext context) {
    final isEnabled = widget.action != null && !_isBusy;
    return widget.builder(context, isEnabled ? _run : null, _isBusy);
  }
}

/// Card container used by every section on this screen.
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

/// Two buttons side by side, stacked when space is tight or text is enlarged.
class _ButtonPair extends StatelessWidget {
  static final ButtonStyle compactPadding = OutlinedButton.styleFrom(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
  );

  final Widget first;
  final Widget second;

  const _ButtonPair({required this.first, required this.second});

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

class _InitialsAvatar extends StatelessWidget {
  final String name;

  const _InitialsAvatar({required this.name});

  String get _initials {
    final words = name.trim().split(RegExp(r'\s+')).where((w) => w.isNotEmpty);
    if (words.isEmpty) return '?';
    // `characters` keeps emoji and non-Latin letters in one piece.
    return words.take(2).map((w) => w.characters.first).join().toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: Container(
        width: 60,
        height: 60,
        alignment: Alignment.center,
        decoration: const BoxDecoration(
          gradient: SpendWiseTheme.heroGradient,
          shape: BoxShape.circle,
        ),
        child: Text(
          _initials,
          textScaler: TextScaler.noScaling,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 21,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
    );
  }
}

class _PlanPill extends StatelessWidget {
  final bool isPro;

  const _PlanPill({required this.isPro});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return StatusBadge(
      label: isPro ? 'PRO' : 'FREE',
      icon: isPro ? Icons.workspace_premium_rounded : Icons.person_rounded,
      color: isPro
          ? SpendWiseStatus.nearLimit.color(context)
          : (isDark ? const Color(0xFFA7B8B3) : const Color(0xFF475A55)),
    );
  }
}

/// Small caption above a bold value.
class _InfoText extends StatelessWidget {
  final String label;
  final String value;

  const _InfoText({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return MergeSemantics(
      child: Column(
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
      ),
    );
  }
}

class _MessageRow extends StatelessWidget {
  final IconData icon;
  final String message;
  final Color? color;

  /// Announces changes to screen readers (sync result or error).
  final bool isLive;

  const _MessageRow({
    required this.icon,
    required this.message,
    this.color,
    this.isLive = false,
  });

  @override
  Widget build(BuildContext context) {
    final textColor = color ?? Theme.of(context).colorScheme.onSurfaceVariant;

    return Semantics(
      container: true,
      liveRegion: isLive,
      child: Row(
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
      ),
    );
  }
}

class _ButtonSpinner extends StatelessWidget {
  const _ButtonSpinner();

  @override
  Widget build(BuildContext context) {
    return const SizedBox.square(
      dimension: 18,
      child: CircularProgressIndicator(
        strokeWidth: 2.2,
        semanticsLabel: 'In progress',
      ),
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
    return AlertDialog(
      scrollable: true,
      title: const Text('Edit display name'),
      content: Form(
        key: _formKey,
        child: TextFormField(
          controller: _controller,
          enabled: !_isSaving,
          autofocus: true,
          maxLength: 40,
          textCapitalization: TextCapitalization.words,
          decoration: InputDecoration(
            labelText: 'Display name',
            errorText: _error,
          ),
          validator: (value) {
            final name = value?.trim() ?? '';
            if (name.isEmpty) return 'Please enter your name.';
            if (name.length < 2) return 'Name must have at least 2 characters.';
            return null;
          },
          onFieldSubmitted: (_) => _save(),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isSaving ? null : () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _isSaving ? null : _save,
          child: _isSaving ? const _ButtonSpinner() : const Text('Save'),
        ),
      ],
    );
  }
}
