import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';

import '../l10n/l10n_extensions.dart';
import '../models/currency_config.dart';
import '../models/group_models.dart';
import '../models/user_profile.dart';
import '../theme/spendwise_theme.dart';
import '../utils/formatters.dart';
import '../viewmodels/finance_viewmodel.dart';
import '../viewmodels/group_viewmodel.dart';
import '../viewmodels/settings_viewmodel.dart';
import '../widgets/ios_components.dart';
import '../widgets/section_header.dart';
import '../widgets/status_badge.dart';

/// Detail view for one Family/Roommate/Friend circle showing:
/// - Member chips (owner can remove non-owner members)
/// - 6-char invite code (Copy, Share via native sheet, owner Regenerate)
/// - Pending 1-tap sync banner + inline auto-sync switch
/// - Shared monthly budget progress bar (when configured)
/// - Proportional member paid breakdown bar + legend
/// - Settlement plan with Copy Reminder & 1-tap Settle
/// - Shared expenses with Edit/Delete (payer or owner)
class GroupDetailScreen extends StatelessWidget {
  final String groupId;
  final UserProfile user;
  final VoidCallback? onOpenPlans;

  const GroupDetailScreen({
    super.key,
    required this.groupId,
    required this.user,
    this.onOpenPlans,
  });

  static const List<Color> _memberPalette = [
    SpendWiseTheme.brandTeal,
    Color(0xFF3B82F6),
    Color(0xFFF59E0B),
    Color(0xFF8B5CF6),
    Color(0xFFEC4899),
    Color(0xFF14B8A6),
    Color(0xFFF97316),
    Color(0xFF6366F1),
  ];

  String _localizeError(BuildContext context, Object e) {
    final l10n = context.l10n;
    if (e is GroupActionException) {
      if (e.code == 'GROUP_LIMIT_REACHED') {
        return l10n.groupsLimitReached(e.limit ?? 1);
      }
      if (e.code == 'MEMBER_LIMIT_REACHED') {
        return l10n.groupsMemberLimitReached(e.limit ?? 4);
      }
      if (e.code == 'ALREADY_MEMBER') {
        return l10n.groupsAlreadyMember;
      }
    }
    return l10n.commonGenericError;
  }

  void _showSnack(BuildContext context, String msg) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(msg)));
  }

  Future<void> _syncAll(BuildContext context, SpendGroup group) async {
    final l10n = context.l10n;
    final groupVm = context.read<GroupViewModel>();
    final financeVm = context.read<FinanceViewModel>();
    final settingsVm = context.read<SettingsViewModel>();
    try {
      final count = await groupVm.syncPendingSharesForGroup(
        groupId: group.id,
        user: user,
        financeVm: financeVm,
        settingsVm: settingsVm,
      );
      if (!context.mounted) return;
      _showSnack(context, l10n.groupsSyncedResult(count));
    } catch (e) {
      if (!context.mounted) return;
      _showSnack(context, _localizeError(context, e));
    }
  }

  Future<void> _openInviteDialog(
    BuildContext context,
    SpendGroup group,
  ) async {
    final groupVm = context.read<GroupViewModel>();
    final sent = await showDialog<bool>(
      context: context,
      builder: (_) => _InviteFriendDialog(
        group: group,
        fromUser: user,
        groupVm: groupVm,
        errorLocalizer: (ctx, err) => _localizeError(ctx, err),
      ),
    );
    if (sent == true && context.mounted) {
      _showSnack(context, context.l10n.groupsInviteSent);
    }
  }

  Future<void> _openEditGroupDialog(
    BuildContext context,
    SpendGroup group,
  ) async {
    final groupVm = context.read<GroupViewModel>();
    await showDialog<SpendGroup>(
      context: context,
      builder: (_) => _EditGroupDialog(
        group: group,
        groupVm: groupVm,
      ),
    );
  }

  Future<void> _openExpenseDialog(
    BuildContext context,
    SpendGroup group, {
    SharedExpense? editing,
  }) async {
    final groupVm = context.read<GroupViewModel>();
    await showDialog<SharedExpense>(
      context: context,
      builder: (_) => _AddSharedExpenseDialog(
        group: group,
        paidBy: user,
        groupVm: groupVm,
        editingExpense: editing,
      ),
    );
  }

  Future<void> _confirmRemoveMember(
    BuildContext context,
    SpendGroup group,
    GroupMember member,
  ) async {
    final l10n = context.l10n;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dCtx) => AlertDialog(
        scrollable: true,
        title: Text(dCtx.l10n.groupsRemoveMemberTitle),
        content: Text(dCtx.l10n.groupsRemoveMemberConfirm(member.name)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dCtx).pop(false),
            child: Text(dCtx.l10n.commonCancel),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(dCtx).colorScheme.error,
              foregroundColor: Theme.of(dCtx).colorScheme.onError,
            ),
            onPressed: () => Navigator.of(dCtx).pop(true),
            child: Text(l10n.commonDelete),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    try {
      await context
          .read<GroupViewModel>()
          .removeMember(groupId: group.id, targetUid: member.uid);
    } catch (e) {
      if (!context.mounted) return;
      _showSnack(context, _localizeError(context, e));
    }
  }

  Future<void> _confirmDeleteExpense(
    BuildContext context,
    SpendGroup group,
    SharedExpense exp,
  ) async {
    final l10n = context.l10n;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dCtx) => AlertDialog(
        scrollable: true,
        title: Text(dCtx.l10n.groupsDeleteExpenseTitle),
        content: Text(dCtx.l10n.groupsDeleteExpenseConfirm(exp.title)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dCtx).pop(false),
            child: Text(dCtx.l10n.commonCancel),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(dCtx).colorScheme.error,
              foregroundColor: Theme.of(dCtx).colorScheme.onError,
            ),
            onPressed: () => Navigator.of(dCtx).pop(true),
            child: Text(l10n.commonDelete),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    try {
      await context
          .read<GroupViewModel>()
          .deleteSharedExpense(groupId: group.id, expenseId: exp.id);
    } catch (e) {
      if (!context.mounted) return;
      _showSnack(context, _localizeError(context, e));
    }
  }

  Future<void> _confirmSettleTransfer(
    BuildContext context,
    SpendGroup group,
    SettlementTransfer transfer,
    String formattedAmount,
  ) async {
    final l10n = context.l10n;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dCtx) => AlertDialog(
        scrollable: true,
        title: Text(dCtx.l10n.groupsSettleNow),
        content: Text(
          dCtx.l10n.groupsSettleConfirm(
            transfer.fromName,
            transfer.toName,
            formattedAmount,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dCtx).pop(false),
            child: Text(dCtx.l10n.commonCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dCtx).pop(true),
            child: Text(l10n.groupsSettleNow),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    try {
      await context.read<GroupViewModel>().settleTransfer(
            group: group,
            transfer: transfer,
            label:
                l10n.groupsSettlementRecord(transfer.fromName, transfer.toName),
          );
    } catch (e) {
      if (!context.mounted) return;
      _showSnack(context, _localizeError(context, e));
    }
  }

  Future<void> _leaveGroup(BuildContext context, SpendGroup group) async {
    final l10n = context.l10n;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dCtx) => AlertDialog(
        scrollable: true,
        title: Text(dCtx.l10n.groupsLeave),
        content: Text(dCtx.l10n.groupsLeaveConfirm(group.name)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dCtx).pop(false),
            child: Text(dCtx.l10n.commonCancel),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(dCtx).colorScheme.error,
              foregroundColor: Theme.of(dCtx).colorScheme.onError,
            ),
            onPressed: () => Navigator.of(dCtx).pop(true),
            child: Text(l10n.groupsLeave),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    try {
      await context
          .read<GroupViewModel>()
          .leaveGroup(groupId: group.id, uid: user.uid);
      if (context.mounted) Navigator.of(context).pop();
    } catch (e) {
      if (!context.mounted) return;
      _showSnack(context, _localizeError(context, e));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final groupVm = context.watch<GroupViewModel>();
    final settingsVm = context.watch<SettingsViewModel>();
    final group = groupVm.groups.where((g) => g.id == groupId).firstOrNull;

    if (group == null) {
      return Scaffold(
        appBar: AppBar(title: Text(l10n.groupsTitle)),
        body: Center(child: Text(l10n.groupsEmptyTitle)),
      );
    }

    final expenses = groupVm.expensesForGroup(group.id);
    final unsynced = groupVm.pendingSyncCountForGroup(group.id, user.uid);
    final transfers =
        GroupSettlementCalculator.computeTransfers(expenses, group.members);
    final paidTotals =
        GroupSettlementCalculator.computeMemberPaidTotals(expenses);
    final totalSen = expenses
        .where((e) => !e.isDeleted && !e.isSettlement)
        .fold<int>(0, (acc, e) => acc + (e.totalAmount * 100).round());

    final now = DateTime.now();
    final monthKey = SpendWiseFormatters.formatMonthKey(now);
    final monthSpendSen = expenses
        .where(
          (e) =>
              !e.isDeleted &&
              !e.isSettlement &&
              SpendWiseFormatters.formatMonthKey(e.date) == monthKey,
        )
        .fold<int>(0, (acc, e) => acc + (e.totalAmount * 100).round());

    final isOwner = group.ownerUid == user.uid;
    String fmt(double v, [String? cur]) => SpendWiseFormatters.formatMoney(
          v,
          currencyCode: cur ?? group.currencyCode,
        );

    final monthlyBudget = group.monthlyBudget;
    final hasBudget = monthlyBudget != null && monthlyBudget > 0;

    return Scaffold(
      appBar: AppBar(
        title: Text(group.name, maxLines: 1, overflow: TextOverflow.ellipsis),
        actions: [
          AppleHeaderIconButton(
            icon: Icons.person_add_alt_1_rounded,
            tooltip: l10n.groupsInviteFriend,
            onPressed: () => _openInviteDialog(context, group),
          ),
          const SizedBox(width: 4),
          PopupMenuButton<String>(
            onSelected: (value) {
              if (value == 'edit') {
                _openEditGroupDialog(context, group);
              } else if (value == 'leave') {
                _leaveGroup(context, group);
              }
            },
            itemBuilder: (_) => [
              if (isOwner)
                PopupMenuItem(
                  value: 'edit',
                  child: Text(l10n.groupsEditGroup),
                ),
              PopupMenuItem(
                value: 'leave',
                child: Text(l10n.groupsLeave),
              ),
            ],
          ),
          const SizedBox(width: 8),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openExpenseDialog(context, group),
        icon: const Icon(Icons.add_rounded),
        label: Text(l10n.groupsAddExpense),
      ),
      body: SafeArea(
        top: false,
        child: RefreshIndicator(
          onRefresh: groupVm.refresh,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(
              SpendWiseTheme.pageHorizontalPadding,
              8,
              SpendWiseTheme.pageHorizontalPadding,
              96,
            ),
            children: [
              Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 640),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Header: Members + Invite Code
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: SpendWiseTheme.elevatedCard(context),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Wrap(
                              spacing: 6,
                              runSpacing: 6,
                              children: [
                                for (final m in group.members.values)
                                  Chip(
                                    visualDensity: VisualDensity.compact,
                                    avatar: Icon(
                                      m.isOwner
                                          ? Icons.star_rounded
                                          : Icons.person_rounded,
                                      size: 16,
                                    ),
                                    label: Text(m.name),
                                    onDeleted: isOwner && m.uid != user.uid
                                        ? () => _confirmRemoveMember(
                                              context,
                                              group,
                                              m,
                                            )
                                        : null,
                                  ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            const Divider(),
                            const SizedBox(height: 6),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              alignment: WrapAlignment.spaceBetween,
                              children: [
                                Wrap(
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  children: [
                                    Text(
                                      '${l10n.groupsCodeLabel}: ',
                                      style: theme.textTheme.bodySmall,
                                    ),
                                    SelectableText(
                                      group.inviteCode,
                                      style: SpendWiseTheme.tabular(
                                        theme.textTheme.titleSmall!.copyWith(
                                          fontWeight: FontWeight.w800,
                                          letterSpacing: 1.5,
                                          color: scheme.primary,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                Wrap(
                                  spacing: 4,
                                  runSpacing: 4,
                                  children: [
                                    TextButton.icon(
                                      onPressed: () async {
                                        final msg = l10n.groupsCodeCopied;
                                        await Clipboard.setData(
                                          ClipboardData(text: group.inviteCode),
                                        );
                                        if (context.mounted) {
                                          _showSnack(context, msg);
                                        }
                                      },
                                      icon: const Icon(
                                        Icons.copy_rounded,
                                        size: 16,
                                      ),
                                      label: Text(l10n.commonCopy),
                                    ),
                                    TextButton.icon(
                                      onPressed: () async {
                                        final text = l10n.groupsShareInviteText(
                                          group.name,
                                          group.inviteCode,
                                        );
                                        await SharePlus.instance.share(
                                          ShareParams(text: text),
                                        );
                                      },
                                      icon: const Icon(
                                        Icons.ios_share_rounded,
                                        size: 16,
                                      ),
                                      label: Text(l10n.groupsShareCode),
                                    ),
                                    if (isOwner)
                                      TextButton.icon(
                                        onPressed: () async {
                                          final msg =
                                              l10n.groupsCodeRegenerated;
                                          await groupVm
                                              .regenerateInviteCode(group);
                                          if (context.mounted) {
                                            _showSnack(context, msg);
                                          }
                                        },
                                        icon: const Icon(
                                          Icons.refresh_rounded,
                                          size: 16,
                                        ),
                                        label: Text(l10n.groupsRegenCode),
                                      ),
                                  ],
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),

                      // Pending 1-Tap Sync Banner
                      if (unsynced > 0) ...[
                        Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: SpendWiseStatus.nearLimit
                                .color(context)
                                .withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(
                              SpendWiseTheme.cardRadius,
                            ),
                            border: Border.all(
                              color: SpendWiseStatus.nearLimit
                                  .color(context)
                                  .withValues(alpha: 0.35),
                            ),
                          ),
                          child: Wrap(
                            alignment: WrapAlignment.spaceBetween,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            spacing: 10,
                            runSpacing: 8,
                            children: [
                              Text(
                                l10n.groupsSyncBannerTitle(unsynced),
                                style: theme.textTheme.titleSmall?.copyWith(
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              FilledButton.icon(
                                onPressed: groupVm.isSyncingShares
                                    ? null
                                    : () => _syncAll(context, group),
                                icon: const Icon(Icons.sync_rounded, size: 18),
                                label: Text(l10n.groupsSyncAllBtn),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 10),
                      ],

                      // Inline Auto-sync toggle
                      Container(
                        decoration: SpendWiseTheme.elevatedCard(context),
                        clipBehavior: Clip.antiAlias,
                        child: Material(
                          type: MaterialType.transparency,
                          child: SwitchListTile(
                            value: settingsVm.autoSyncGroupShares,
                            onChanged: (v) =>
                                settingsVm.setAutoSyncGroupShares(user.uid, v),
                            title: Text(
                              l10n.settingsAutoSyncGroupTitle,
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                      ),

                      // Shared Monthly Budget Card
                      if (hasBudget) ...[
                        const SizedBox(height: 14),
                        SectionHeader(title: l10n.groupsMonthlyBudgetTitle),
                        Builder(
                          builder: (ctx) {
                            final spent = monthSpendSen / 100.0;
                            final ratio = spent / monthlyBudget;
                            final status = ratio >= 1.0
                                ? SpendWiseStatus.overBudget
                                : (ratio >= 0.8
                                    ? SpendWiseStatus.nearLimit
                                    : SpendWiseStatus.onTrack);
                            final tint = status.color(ctx);
                            return Container(
                              padding: const EdgeInsets.all(14),
                              decoration: SpendWiseTheme.elevatedCard(ctx),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Wrap(
                                    alignment: WrapAlignment.spaceBetween,
                                    crossAxisAlignment:
                                        WrapCrossAlignment.center,
                                    spacing: 8,
                                    runSpacing: 6,
                                    children: [
                                      Text(
                                        '${fmt(spent)} / ${fmt(monthlyBudget)}',
                                        style: SpendWiseTheme.tabular(
                                          theme.textTheme.titleSmall!.copyWith(
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                      ),
                                      StatusBadge.fromBudgetStatus(ctx, status),
                                    ],
                                  ),
                                  const SizedBox(height: 8),
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(999),
                                    child: LinearProgressIndicator(
                                      value: ratio.clamp(0.0, 1.0),
                                      minHeight: 8,
                                      color: tint,
                                    ),
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                      ],

                      // Member Spending Breakdown Bar
                      if (paidTotals.isNotEmpty && totalSen > 0) ...[
                        const SizedBox(height: 14),
                        SectionHeader(title: l10n.groupsMemberBreakdownTitle),
                        _MemberBreakdownCard(
                          paidTotals: paidTotals,
                          total: totalSen / 100.0,
                          members: group.members,
                          palette: _memberPalette,
                          formatAmount: fmt,
                        ),
                      ],

                      const SizedBox(height: 14),

                      // Settlement Plan Card
                      SectionHeader(title: l10n.groupsSettlementTitle),
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: SpendWiseTheme.elevatedCard(context),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Expanded(
                                  child: Text(
                                    l10n.groupsTotalSpend,
                                    style: theme.textTheme.bodyMedium?.copyWith(
                                      color: scheme.onSurfaceVariant,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                                Text(
                                  fmt(totalSen / 100.0),
                                  style: SpendWiseTheme.tabular(
                                    theme.textTheme.titleMedium!.copyWith(
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            const Divider(),
                            const SizedBox(height: 6),
                            if (transfers.isEmpty)
                              Text(
                                l10n.groupsAllSettled,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: SpendWiseStatus.onTrack.color(context),
                                  fontWeight: FontWeight.w700,
                                ),
                              )
                            else
                              for (final tr in transfers)
                                Padding(
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 4),
                                  child: Wrap(
                                    alignment: WrapAlignment.spaceBetween,
                                    crossAxisAlignment:
                                        WrapCrossAlignment.center,
                                    spacing: 8,
                                    runSpacing: 6,
                                    children: [
                                      Text(
                                        '${l10n.groupsOwes(tr.fromName, tr.toName)} · ${fmt(tr.amount)}',
                                        style: SpendWiseTheme.tabular(
                                          TextStyle(
                                            fontWeight: FontWeight.w700,
                                            color: scheme.onSurface,
                                          ),
                                        ),
                                      ),
                                      Wrap(
                                        spacing: 4,
                                        crossAxisAlignment:
                                            WrapCrossAlignment.center,
                                        children: [
                                          IconButton(
                                            visualDensity:
                                                VisualDensity.compact,
                                            tooltip: l10n.groupsReminderCopied,
                                            onPressed: () async {
                                              final msg =
                                                  l10n.groupsReminderCopied;
                                              await Clipboard.setData(
                                                ClipboardData(
                                                  text: l10n.groupsReminderText(
                                                    tr.fromName,
                                                    group.name,
                                                    fmt(tr.amount),
                                                    tr.toName,
                                                  ),
                                                ),
                                              );
                                              if (context.mounted) {
                                                _showSnack(context, msg);
                                              }
                                            },
                                            icon: const Icon(
                                              Icons.copy_rounded,
                                              size: 18,
                                            ),
                                          ),
                                          FilledButton.tonal(
                                            style: FilledButton.styleFrom(
                                              visualDensity:
                                                  VisualDensity.compact,
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                horizontal: 10,
                                              ),
                                            ),
                                            onPressed: () =>
                                                _confirmSettleTransfer(
                                              context,
                                              group,
                                              tr,
                                              fmt(tr.amount),
                                            ),
                                            child: Text(l10n.groupsSettleNow),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),

                      // Shared Expenses List
                      SectionHeader(title: l10n.groupsSharedExpensesTitle),
                      if (expenses.isEmpty)
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: SpendWiseTheme.elevatedCard(context),
                          child: Text(
                            l10n.groupsNoExpenses,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        )
                      else
                        for (final exp in expenses) ...[
                          _SharedExpenseCard(
                            expense: exp,
                            myUid: user.uid,
                            canManage:
                                !exp.isSettlement &&
                                    (exp.paidByUid == user.uid || isOwner),
                            onToggleSettled: (settled) =>
                                groupVm.toggleShareSettled(
                              groupId: group.id,
                              expenseId: exp.id,
                              memberUid: user.uid,
                              settled: settled,
                            ),
                            onEdit: () => _openExpenseDialog(
                              context,
                              group,
                              editing: exp,
                            ),
                            onDelete: () =>
                                _confirmDeleteExpense(context, group, exp),
                          ),
                          const SizedBox(height: 10),
                        ],
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MemberBreakdownCard extends StatelessWidget {
  final Map<String, double> paidTotals;
  final double total;
  final Map<String, GroupMember> members;
  final List<Color> palette;
  final String Function(double) formatAmount;

  const _MemberBreakdownCard({
    required this.paidTotals,
    required this.total,
    required this.members,
    required this.palette,
    required this.formatAmount,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final entries = paidTotals.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: SpendWiseTheme.elevatedCard(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: SizedBox(
              height: 12,
              child: Row(
                children: [
                  for (int i = 0; i < entries.length; i++)
                    Expanded(
                      flex: ((entries[i].value / total) * 1000)
                          .round()
                          .clamp(1, 1000),
                      child: Container(
                        color: palette[i % palette.length],
                      ),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 12,
            runSpacing: 6,
            children: [
              for (int i = 0; i < entries.length; i++)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 10,
                      height: 10,
                      decoration: BoxDecoration(
                        color: palette[i % palette.length],
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        '${members[entries[i].key]?.name ?? entries[i].key}: '
                        '${formatAmount(entries[i].value)} '
                        '(${((entries[i].value / total) * 100).round()}%)',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: SpendWiseTheme.tabular(
                          theme.textTheme.bodySmall!.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SharedExpenseCard extends StatelessWidget {
  final SharedExpense expense;
  final String myUid;
  final bool canManage;
  final ValueChanged<bool> onToggleSettled;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _SharedExpenseCard({
    required this.expense,
    required this.myUid,
    required this.canManage,
    required this.onToggleSettled,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final myShare = expense.shares[myUid];
    String fmt(double v) =>
        SpendWiseFormatters.formatMoney(v, currencyCode: expense.currencyCode);

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: SpendWiseTheme.elevatedCard(context),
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
                      expense.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      l10n.groupsPaidBy(expense.paidByName),
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              Text(
                fmt(expense.totalAmount),
                style: SpendWiseTheme.tabular(
                  theme.textTheme.titleSmall!.copyWith(
                    fontWeight: FontWeight.w800,
                    color: expense.isSettlement
                        ? SpendWiseStatus.onTrack.color(context)
                        : null,
                  ),
                ),
              ),
            ],
          ),
          if (expense.isSettlement) ...[
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerLeft,
              child: StatusBadge(
                label: l10n.groupsSettled,
                icon: Icons.verified_rounded,
                color: SpendWiseStatus.onTrack.color(context),
              ),
            ),
          ] else if (myShare != null || canManage) ...[
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              crossAxisAlignment: WrapCrossAlignment.center,
              alignment: WrapAlignment.spaceBetween,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    if (myShare != null)
                      Text(
                        l10n.groupsMyShare(fmt(myShare.amount)),
                        style: SpendWiseTheme.tabular(
                          theme.textTheme.bodySmall!.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    if (myShare != null && myShare.syncedToPersonal)
                      StatusBadge(
                        label: l10n.groupsAlreadySynced,
                        icon: Icons.check_circle_rounded,
                        color: SpendWiseStatus.onTrack.color(context),
                      ),
                    if (myShare != null && expense.paidByUid != myUid)
                      FilterChip(
                        visualDensity: VisualDensity.compact,
                        label: Text(
                          myShare.settled
                              ? l10n.groupsSettled
                              : l10n.groupsMarkSettled,
                        ),
                        selected: myShare.settled,
                        onSelected: onToggleSettled,
                      ),
                  ],
                ),
                if (canManage)
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        visualDensity: VisualDensity.compact,
                        tooltip: l10n.groupsEditExpense,
                        onPressed: onEdit,
                        icon: const Icon(Icons.edit_rounded, size: 18),
                      ),
                      IconButton(
                        visualDensity: VisualDensity.compact,
                        tooltip: l10n.commonDelete,
                        color: scheme.error,
                        onPressed: onDelete,
                        icon: const Icon(Icons.delete_outline_rounded, size: 18),
                      ),
                    ],
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _EditGroupDialog extends StatefulWidget {
  final SpendGroup group;
  final GroupViewModel groupVm;

  const _EditGroupDialog({
    required this.group,
    required this.groupVm,
  });

  @override
  State<_EditGroupDialog> createState() => _EditGroupDialogState();
}

class _EditGroupDialogState extends State<_EditGroupDialog> {
  late final TextEditingController _nameCtrl =
      TextEditingController(text: widget.group.name);
  late final TextEditingController _budgetCtrl = TextEditingController(
    text: widget.group.monthlyBudget != null
        ? widget.group.monthlyBudget!.toStringAsFixed(
            widget.group.currencyCode == 'JPY' ? 0 : 2,
          )
        : '',
  );
  late String _currency = widget.group.currencyCode;
  bool _saving = false;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _budgetCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving) return;
    final name = _nameCtrl.text.trim();
    if (name.isEmpty) return;
    final rawBudget = _budgetCtrl.text.trim();
    final parsedBudget =
        rawBudget.isEmpty ? null : double.tryParse(rawBudget);
    setState(() => _saving = true);
    final updated = await widget.groupVm.updateGroupDetails(
      group: widget.group,
      name: name,
      currencyCode: _currency,
      monthlyBudget: (parsedBudget != null && parsedBudget > 0)
          ? parsedBudget
          : null,
      clearMonthlyBudget: parsedBudget == null || parsedBudget <= 0,
    );
    if (mounted) Navigator.of(context).pop(updated);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AlertDialog(
      scrollable: true,
      title: Text(l10n.groupsEditGroup),
      content: SizedBox(
        width: 340,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: _nameCtrl,
              enabled: !_saving,
              maxLength: 36,
              decoration: InputDecoration(labelText: l10n.groupsNameLabel),
            ),
            const SizedBox(height: 10),
            DropdownButtonFormField<String>(
              initialValue: _currency,
              decoration: InputDecoration(labelText: l10n.profileBaseCurrency),
              items: [
                for (final cfg in CurrencyCatalog.supported)
                  DropdownMenuItem(value: cfg.code, child: Text(cfg.code)),
              ],
              onChanged: _saving
                  ? null
                  : (v) {
                      if (v != null) setState(() => _currency = v);
                    },
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _budgetCtrl,
              enabled: !_saving,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,2}')),
              ],
              decoration: InputDecoration(
                labelText: l10n.groupsMonthlyBudgetLabel,
                hintText: l10n.groupsMonthlyBudgetHint,
                prefixText:
                    SpendWiseFormatters.currencyPrefix(currencyCode: _currency),
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.of(context).pop(),
          child: Text(l10n.commonCancel),
        ),
        FilledButton(
          onPressed: _saving ? null : _save,
          child: Text(l10n.commonSave),
        ),
      ],
    );
  }
}

class _InviteFriendDialog extends StatefulWidget {
  final SpendGroup group;
  final UserProfile fromUser;
  final GroupViewModel groupVm;
  final String Function(BuildContext, Object) errorLocalizer;

  const _InviteFriendDialog({
    required this.group,
    required this.fromUser,
    required this.groupVm,
    required this.errorLocalizer,
  });

  @override
  State<_InviteFriendDialog> createState() => _InviteFriendDialogState();
}

class _InviteFriendDialogState extends State<_InviteFriendDialog> {
  final _emailCtrl = TextEditingController();
  DirectoryUser? _found;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _emailCtrl.dispose();
    super.dispose();
  }

  Future<void> _lookup() async {
    final l10n = context.l10n;
    final email = _emailCtrl.text.trim().toLowerCase();
    if (email.isEmpty) return;
    setState(() {
      _busy = true;
      _error = null;
      _found = null;
    });
    try {
      final res = await widget.groupVm.lookupRegisteredFriend(email);
      if (!mounted) return;
      setState(() {
        _busy = false;
        _found = res;
        if (res == null) _error = l10n.groupsFriendNotFound;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = widget.errorLocalizer(context, e);
      });
    }
  }

  Future<void> _send() async {
    final target = _found;
    if (target == null || _busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.groupVm.inviteFriendByEmail(
        group: widget.group,
        fromUser: widget.fromUser,
        toUser: target,
      );
      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = widget.errorLocalizer(context, e);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AlertDialog(
      scrollable: true,
      title: Text(l10n.groupsInviteFriend),
      content: SizedBox(
        width: 340,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: _emailCtrl,
              enabled: !_busy,
              autofocus: true,
              keyboardType: TextInputType.emailAddress,
              decoration: InputDecoration(
                labelText: l10n.groupsFriendEmailLabel,
                hintText: l10n.groupsFriendEmailHint,
                errorText: _error,
              ),
              onSubmitted: (_) => _lookup(),
            ),
            if (_found != null) ...[
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.primaryContainer,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  l10n.groupsFriendFound(_found!.name),
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _busy ? null : () => Navigator.of(context).pop(false),
          child: Text(l10n.commonCancel),
        ),
        if (_found == null)
          FilledButton(
            onPressed: _busy ? null : _lookup,
            child: Text(l10n.groupsCodeLookup),
          )
        else
          FilledButton(
            onPressed: _busy ? null : _send,
            child: Text(l10n.groupsSendInvite),
          ),
      ],
    );
  }
}

class _AddSharedExpenseDialog extends StatefulWidget {
  final SpendGroup group;
  final UserProfile paidBy;
  final GroupViewModel groupVm;
  final SharedExpense? editingExpense;

  const _AddSharedExpenseDialog({
    required this.group,
    required this.paidBy,
    required this.groupVm,
    this.editingExpense,
  });

  @override
  State<_AddSharedExpenseDialog> createState() =>
      _AddSharedExpenseDialogState();
}

class _AddSharedExpenseDialogState extends State<_AddSharedExpenseDialog> {
  late final TextEditingController _titleCtrl =
      TextEditingController(text: widget.editingExpense?.title ?? '');
  late final TextEditingController _amountCtrl = TextEditingController(
    text: widget.editingExpense != null
        ? widget.editingExpense!.totalAmount.toStringAsFixed(
            widget.group.currencyCode == 'JPY' ? 0 : 2,
          )
        : '',
  );
  late final Set<String> _selectedUids = widget.editingExpense != null
      ? widget.editingExpense!.shares.keys
          .where((id) => widget.group.members.containsKey(id))
          .toSet()
      : widget.group.members.keys.toSet();
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    if (_selectedUids.isEmpty) {
      _selectedUids.addAll(widget.group.members.keys);
    }
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _amountCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving) return;
    final amount = (double.tryParse(_amountCtrl.text.trim()) ?? 0.0)
        .clamp(0.0, FinanceViewModel.maxTransactionAmount);
    if (amount <= 0 || _selectedUids.isEmpty) {
      setState(() => _error = context.l10n.splitterZeroWarning);
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });

    final totalSen = (amount * 100).round();
    final uids = _selectedUids.toList();
    final baseSen = totalSen ~/ uids.length;
    final remSen = totalSen % uids.length;
    final shares = <String, double>{
      for (int i = 0; i < uids.length; i++)
        uids[i]: (baseSen + (i < remSen ? 1 : 0)) / 100.0,
    };

    final editing = widget.editingExpense;
    final SharedExpense saved;
    if (editing != null) {
      saved = await widget.groupVm.editSharedExpense(
        existing: editing,
        group: widget.group,
        title: _titleCtrl.text.trim(),
        totalAmount: totalSen / 100.0,
        shareAmountsByUid: shares,
      );
    } else {
      saved = await widget.groupVm.addSharedExpense(
        group: widget.group,
        paidBy: widget.paidBy,
        title: _titleCtrl.text.trim(),
        totalAmount: totalSen / 100.0,
        currencyCode: widget.group.currencyCode,
        shareAmountsByUid: shares,
      );
    }
    if (mounted) Navigator.of(context).pop(saved);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final isEdit = widget.editingExpense != null;
    return AlertDialog(
      scrollable: true,
      title: Text(isEdit ? l10n.groupsEditExpense : l10n.groupsAddExpense),
      content: SizedBox(
        width: 340,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: _titleCtrl,
              enabled: !_saving,
              autofocus: true,
              maxLength: 48,
              decoration: InputDecoration(
                labelText: l10n.groupsExpenseTitleLabel,
                counterText: '',
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _amountCtrl,
              enabled: !_saving,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,2}')),
              ],
              decoration: InputDecoration(
                labelText:
                    '${l10n.groupsExpenseAmountLabel} (${widget.group.currencyCode})',
                prefixText: SpendWiseFormatters.currencyPrefix(
                  currencyCode: widget.group.currencyCode,
                ),
                errorText: _error,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              l10n.groupsSplitAmong,
              style: Theme.of(context).textTheme.labelLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final m in widget.group.members.values)
                  FilterChip(
                    label: Text(m.name),
                    selected: _selectedUids.contains(m.uid),
                    onSelected: (sel) {
                      setState(() {
                        if (sel) {
                          _selectedUids.add(m.uid);
                        } else if (_selectedUids.length > 1) {
                          _selectedUids.remove(m.uid);
                        }
                      });
                    },
                  ),
              ],
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.of(context).pop(),
          child: Text(l10n.commonCancel),
        ),
        FilledButton(
          onPressed: _saving ? null : _save,
          child: Text(l10n.commonSave),
        ),
      ],
    );
  }
}
