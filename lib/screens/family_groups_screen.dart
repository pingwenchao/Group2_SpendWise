import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../data/remote/group_sync_backend.dart';
import '../l10n/l10n_extensions.dart';
import '../models/group_models.dart';
import '../models/user_profile.dart';
import '../theme/spendwise_theme.dart';
import '../viewmodels/finance_viewmodel.dart';
import '../viewmodels/group_viewmodel.dart';
import '../viewmodels/settings_viewmodel.dart';
import '../widgets/empty_state_card.dart';
import '../widgets/ios_components.dart';
import '../widgets/section_header.dart';
import 'group_detail_screen.dart';

/// Lists pending friend invites and joined Family/Roommate/Friend circles.
class FamilyGroupsScreen extends StatelessWidget {
  final UserProfile user;
  final VoidCallback? onOpenPlans;

  const FamilyGroupsScreen({
    super.key,
    required this.user,
    this.onOpenPlans,
  });

  String _groupTypeLabel(BuildContext context, GroupType type) {
    final l10n = context.l10n;
    return switch (type) {
      GroupType.family => l10n.groupsTypeFamily,
      GroupType.roommates => l10n.groupsTypeRoommates,
      GroupType.friends => l10n.groupsTypeFriends,
    };
  }

  IconData _groupTypeIcon(GroupType type) => switch (type) {
        GroupType.family => Icons.family_restroom_rounded,
        GroupType.roommates => Icons.home_work_rounded,
        GroupType.friends => Icons.groups_rounded,
      };

  String _localizeGroupError(BuildContext context, Object e) {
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

  Future<void> _openCreateDialog(BuildContext context) async {
    final settingsVm = context.read<SettingsViewModel>();
    final groupVm = context.read<GroupViewModel>();
    final created = await showDialog<SpendGroup>(
      context: context,
      builder: (_) => _CreateGroupDialog(
        user: user,
        defaultCurrency: settingsVm.currencyCode,
        groupVm: groupVm,
        errorLocalizer: (ctx, err) => _localizeGroupError(ctx, err),
      ),
    );
    if (created != null && context.mounted) {
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => GroupDetailScreen(
            groupId: created.id,
            user: user,
            onOpenPlans: onOpenPlans,
          ),
        ),
      );
    }
  }

  Future<void> _openJoinByCodeDialog(BuildContext context) async {
    final groupVm = context.read<GroupViewModel>();
    final joined = await showDialog<SpendGroup>(
      context: context,
      builder: (_) => _JoinByCodeDialog(
        user: user,
        groupVm: groupVm,
        errorLocalizer: (ctx, err) => _localizeGroupError(ctx, err),
      ),
    );
    if (joined != null && context.mounted) {
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => GroupDetailScreen(
            groupId: joined.id,
            user: user,
            onOpenPlans: onOpenPlans,
          ),
        ),
      );
    }
  }

  Future<void> _respondInvite(
    BuildContext context,
    GroupInvite invite, {
    required bool accept,
  }) async {
    final groupVm = context.read<GroupViewModel>();
    final financeVm = context.read<FinanceViewModel>();
    final settingsVm = context.read<SettingsViewModel>();
    try {
      final joined = await groupVm.respondToInvite(
        invite: invite,
        user: user,
        accept: accept,
      );
      if (joined != null && settingsVm.autoSyncGroupShares) {
        await groupVm.syncPendingSharesForGroup(
          groupId: joined.id,
          user: user,
          financeVm: financeVm,
          settingsVm: settingsVm,
        );
      }
      if (joined != null && context.mounted) {
        await Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => GroupDetailScreen(
              groupId: joined.id,
              user: user,
              onOpenPlans: onOpenPlans,
            ),
          ),
        );
      }
    } catch (e) {
      if (!context.mounted) return;
      _showSnack(context, _localizeGroupError(context, e));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final groupVm = context.watch<GroupViewModel>();
    final invites = groupVm.incomingInvites;
    final groups = groupVm.groups;

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.groupsTitle),
        actions: [
          AppleHeaderIconButton(
            icon: Icons.refresh_rounded,
            tooltip: l10n.profileRefresh,
            onPressed: groupVm.isLoading ? null : groupVm.refresh,
          ),
          const SizedBox(width: 14),
        ],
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
              32,
            ),
            children: [
              Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 640),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (groupVm.isLoading) ...[
                        const LinearProgressIndicator(),
                        const SizedBox(height: 12),
                      ],
                      // Primary actions
                      Wrap(
                        spacing: 10,
                        runSpacing: 10,
                        children: [
                          FilledButton.icon(
                            onPressed: () => _openCreateDialog(context),
                            icon: const Icon(Icons.add_rounded, size: 20),
                            label: Text(l10n.groupsCreateBtn),
                          ),
                          OutlinedButton.icon(
                            onPressed: () => _openJoinByCodeDialog(context),
                            icon: const Icon(Icons.pin_rounded, size: 19),
                            label: Text(l10n.groupsJoinCodeBtn),
                          ),
                        ],
                      ),
                      // Pending invites
                      if (invites.isNotEmpty) ...[
                        const SizedBox(height: 18),
                        SectionHeader(
                          title: l10n.groupsPendingInvites(invites.length),
                        ),
                        for (final inv in invites) ...[
                          Container(
                            margin: const EdgeInsets.only(bottom: 10),
                            padding: const EdgeInsets.all(14),
                            decoration: SpendWiseTheme.elevatedCard(context),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Row(
                                  children: [
                                    Container(
                                      width: 40,
                                      height: 40,
                                      decoration: BoxDecoration(
                                        color: scheme.primaryContainer,
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      child: Icon(
                                        _groupTypeIcon(inv.groupType),
                                        color: scheme.onPrimaryContainer,
                                        size: 20,
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            inv.groupName,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: theme.textTheme.titleSmall
                                                ?.copyWith(
                                              fontWeight: FontWeight.w800,
                                            ),
                                          ),
                                          Text(
                                            l10n.groupsInviteFrom(inv.fromName),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: theme.textTheme.bodySmall
                                                ?.copyWith(
                                              color: scheme.onSurfaceVariant,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 10),
                                Wrap(
                                  alignment: WrapAlignment.end,
                                  spacing: 8,
                                  runSpacing: 8,
                                  children: [
                                    OutlinedButton(
                                      onPressed: () => _respondInvite(
                                        context,
                                        inv,
                                        accept: false,
                                      ),
                                      child: Text(l10n.groupsDecline),
                                    ),
                                    FilledButton(
                                      onPressed: () => _respondInvite(
                                        context,
                                        inv,
                                        accept: true,
                                      ),
                                      child: Text(l10n.groupsAccept),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ],
                      ],
                      const SizedBox(height: 16),
                      if (groups.isEmpty)
                        EmptyStateCard(
                          icon: Icons.group_add_rounded,
                          title: l10n.groupsEmptyTitle,
                          subtitle: l10n.groupsEmptySubtitle,
                          actionLabel: l10n.groupsCreateBtn,
                          onAction: () => _openCreateDialog(context),
                        )
                      else
                        for (final g in groups) ...[
                          _GroupListCard(
                            group: g,
                            typeLabel: _groupTypeLabel(context, g.type),
                            typeIcon: _groupTypeIcon(g.type),
                            unsyncedCount:
                                groupVm.pendingSyncCountForGroup(g.id, user.uid),
                            onTap: () {
                              Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) => GroupDetailScreen(
                                    groupId: g.id,
                                    user: user,
                                    onOpenPlans: onOpenPlans,
                                  ),
                                ),
                              );
                            },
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

class _GroupListCard extends StatelessWidget {
  final SpendGroup group;
  final String typeLabel;
  final IconData typeIcon;
  final int unsyncedCount;
  final VoidCallback onTap;

  const _GroupListCard({
    required this.group,
    required this.typeLabel,
    required this.typeIcon,
    required this.unsyncedCount,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Container(
      decoration: SpendWiseTheme.elevatedCard(context),
      clipBehavior: Clip.antiAlias,
      child: Material(
        type: MaterialType.transparency,
        child: ListTile(
          onTap: onTap,
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          leading: Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              gradient: SpendWiseTheme.heroGradient,
              borderRadius: BorderRadius.circular(13),
            ),
            child: Icon(typeIcon, color: Colors.white, size: 22),
          ),
          title: Text(
            group.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
          ),
          subtitle: Wrap(
            spacing: 6,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                '$typeLabel · ${l10n.groupsMemberCount(group.members.length)} · ${group.currencyCode}',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
              if (unsyncedCount > 0)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                  decoration: BoxDecoration(
                    color: SpendWiseStatus.nearLimit
                        .color(context)
                        .withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    l10n.groupsUnsyncedBadge(unsyncedCount),
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: SpendWiseStatus.nearLimit.color(context),
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
            ],
          ),
          trailing: const Icon(Icons.chevron_right_rounded),
        ),
      ),
    );
  }
}

class _CreateGroupDialog extends StatefulWidget {
  final UserProfile user;
  final String defaultCurrency;
  final GroupViewModel groupVm;
  final String Function(BuildContext, Object) errorLocalizer;

  const _CreateGroupDialog({
    required this.user,
    required this.defaultCurrency,
    required this.groupVm,
    required this.errorLocalizer,
  });

  @override
  State<_CreateGroupDialog> createState() => _CreateGroupDialogState();
}

class _CreateGroupDialogState extends State<_CreateGroupDialog> {
  final _nameCtrl = TextEditingController();
  GroupType _type = GroupType.family;
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _nameCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_saving) return;
    final name = _nameCtrl.text.trim();
    if (name.isEmpty) {
      setState(() => _error = context.l10n.groupsNameLabel);
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final created = await widget.groupVm.createGroup(
        user: widget.user,
        name: name,
        type: _type,
        currencyCode: widget.defaultCurrency,
      );
      if (mounted) Navigator.of(context).pop(created);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = widget.errorLocalizer(context, e);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AlertDialog(
      scrollable: true,
      title: Text(l10n.groupsCreateBtn),
      content: SizedBox(
        width: 340,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: _nameCtrl,
              enabled: !_saving,
              autofocus: true,
              maxLength: 36,
              decoration: InputDecoration(
                labelText: l10n.groupsNameLabel,
                hintText: l10n.groupsNameHint,
                errorText: _error,
              ),
              onSubmitted: (_) => _submit(),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                ChoiceChip(
                  label: Text(l10n.groupsTypeFamily),
                  selected: _type == GroupType.family,
                  onSelected: (_) => setState(() => _type = GroupType.family),
                ),
                ChoiceChip(
                  label: Text(l10n.groupsTypeRoommates),
                  selected: _type == GroupType.roommates,
                  onSelected: (_) =>
                      setState(() => _type = GroupType.roommates),
                ),
                ChoiceChip(
                  label: Text(l10n.groupsTypeFriends),
                  selected: _type == GroupType.friends,
                  onSelected: (_) => setState(() => _type = GroupType.friends),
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
          onPressed: _saving ? null : _submit,
          child: Text(l10n.commonSave),
        ),
      ],
    );
  }
}

class _JoinByCodeDialog extends StatefulWidget {
  final UserProfile user;
  final GroupViewModel groupVm;
  final String Function(BuildContext, Object) errorLocalizer;

  const _JoinByCodeDialog({
    required this.user,
    required this.groupVm,
    required this.errorLocalizer,
  });

  @override
  State<_JoinByCodeDialog> createState() => _JoinByCodeDialogState();
}

class _JoinByCodeDialogState extends State<_JoinByCodeDialog> {
  final _codeCtrl = TextEditingController();
  GroupCodePreview? _preview;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _codeCtrl.dispose();
    super.dispose();
  }

  Future<void> _lookup() async {
    final l10n = context.l10n;
    final code = _codeCtrl.text.trim().toUpperCase();
    if (code.length < 4) return;
    setState(() {
      _busy = true;
      _error = null;
      _preview = null;
    });
    try {
      final result = await widget.groupVm.previewGroupByCode(code);
      if (!mounted) return;
      setState(() {
        _busy = false;
        _preview = result;
        if (result == null) _error = l10n.groupsCodeNotFound;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = widget.errorLocalizer(context, e);
      });
    }
  }

  Future<void> _confirmJoin() async {
    final preview = _preview;
    if (preview == null || _busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final joined = await widget.groupVm.joinGroupByCode(
        user: widget.user,
        code: preview.inviteCode,
      );
      if (mounted) Navigator.of(context).pop(joined);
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
      title: Text(l10n.groupsJoinCodeBtn),
      content: SizedBox(
        width: 340,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: _codeCtrl,
              enabled: !_busy,
              autofocus: true,
              textCapitalization: TextCapitalization.characters,
              maxLength: 8,
              decoration: InputDecoration(
                labelText: l10n.groupsCodeLabel,
                hintText: l10n.groupsCodeHint,
                errorText: _error,
              ),
              onSubmitted: (_) => _lookup(),
            ),
            if (_preview != null) ...[
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.primaryContainer,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.groupsConfirmJoin(_preview!.groupName),
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 2),
                    Text(l10n.groupsOwnerLabel(_preview!.ownerName)),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _busy ? null : () => Navigator.of(context).pop(),
          child: Text(l10n.commonCancel),
        ),
        if (_preview == null)
          FilledButton(
            onPressed: _busy ? null : _lookup,
            child: Text(l10n.groupsCodeLookup),
          )
        else
          FilledButton(
            onPressed: _busy ? null : _confirmJoin,
            child: Text(l10n.groupsJoinBtn),
          ),
      ],
    );
  }
}
