import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../l10n/l10n_extensions.dart';
import '../models/user_profile.dart';
import '../theme/spendwise_theme.dart';
import '../widgets/ios_components.dart';
import '../widgets/status_badge.dart';
import '../widgets/user_avatar.dart';

/// Unified Account Basic Info & Avatar editor screen.
///
/// Allows editing:
/// - Avatar (camera/gallery compact Base64 photo, 8 curated preset avatars, or reset to initials)
/// - Display Name (synced to Auth, SQLite, Firestore, and group directory)
/// - Optional Bio / Tagline
/// - Quick access to Email Verification, Account UID copy, and Password Reset
class EditProfileScreen extends StatefulWidget {
  final UserProfile user;
  final bool isFirebaseBacked;
  final Future<bool> Function({
    required String name,
    String? bio,
    String? avatarPreset,
    String? avatarBase64,
    bool clearBio,
    bool clearAvatarPreset,
    bool clearAvatarBase64,
  }) onSave;
  final Future<String?> Function({required bool fromCamera})? onPickAvatarBase64;
  final Future<void> Function()? onSendEmailVerification;
  final Future<void> Function()? onReloadVerification;
  final Future<void> Function()? onSendPasswordReset;

  const EditProfileScreen({
    super.key,
    required this.user,
    this.isFirebaseBacked = false,
    required this.onSave,
    this.onPickAvatarBase64,
    this.onSendEmailVerification,
    this.onReloadVerification,
    this.onSendPasswordReset,
  });

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _bioController;

  String? _avatarPreset;
  String? _avatarBase64;
  bool _isSaving = false;
  bool _isPickingPhoto = false;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.user.name);
    _bioController = TextEditingController(text: widget.user.bio ?? '');
    _avatarPreset = widget.user.avatarPreset;
    _avatarBase64 = widget.user.avatarBase64;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _bioController.dispose();
    super.dispose();
  }

  void _showSnack(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _openAvatarSheet() async {
    if (_isPickingPhoto || _isSaving) return;
    final l10n = context.l10n;
    final action = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (sheetCtx) => SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.only(left: 8, bottom: 10),
                child: Text(
                  l10n.profileChangeAvatar,
                  style: Theme.of(sheetCtx).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                ),
              ),
              if (widget.onPickAvatarBase64 != null) ...[
                ListTile(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  leading: const AppleSettingsIconBadge(
                    icon: Icons.photo_camera_rounded,
                    color: SpendWiseTheme.brandTeal,
                  ),
                  title: Text(
                    l10n.profileAvatarCamera,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  onTap: () => Navigator.of(sheetCtx).pop('camera'),
                ),
                ListTile(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  leading: const AppleSettingsIconBadge(
                    icon: Icons.photo_library_rounded,
                    color: Color(0xFF007AFF),
                  ),
                  title: Text(
                    l10n.profileAvatarGallery,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  onTap: () => Navigator.of(sheetCtx).pop('gallery'),
                ),
              ],
              ListTile(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                leading: const AppleSettingsIconBadge(
                  icon: Icons.person_outline_rounded,
                  color: Color(0xFF636366),
                ),
                title: Text(
                  l10n.profileAvatarReset,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                onTap: () => Navigator.of(sheetCtx).pop('reset'),
              ),
            ],
          ),
        ),
      ),
    );

    if (action == null || !mounted) return;
    if (action == 'reset') {
      HapticFeedback.selectionClick();
      setState(() {
        _avatarPreset = null;
        _avatarBase64 = null;
      });
      return;
    }

    final picker = widget.onPickAvatarBase64;
    if (picker == null) return;
    setState(() => _isPickingPhoto = true);
    try {
      final encoded = await picker(fromCamera: action == 'camera');
      if (!mounted) return;
      if (encoded != null && encoded.isNotEmpty) {
        HapticFeedback.selectionClick();
        setState(() {
          _avatarBase64 = encoded;
          _avatarPreset = null;
        });
      }
    } catch (_) {
      _showSnack(l10n.profileAvatarTooLarge);
    } finally {
      if (mounted) setState(() => _isPickingPhoto = false);
    }
  }

  Future<void> _save() async {
    if (_isSaving || _isPickingPhoto) return;
    if (!(_formKey.currentState?.validate() ?? false)) return;
    FocusScope.of(context).unfocus();

    setState(() => _isSaving = true);
    final l10n = context.l10n;
    final trimmedName = _nameController.text.trim();
    final trimmedBio = _bioController.text.trim();

    try {
      final ok = await widget.onSave(
        name: trimmedName,
        bio: trimmedBio.isEmpty ? null : trimmedBio,
        clearBio: trimmedBio.isEmpty,
        avatarPreset: _avatarPreset,
        clearAvatarPreset: _avatarPreset == null,
        avatarBase64: _avatarBase64,
        clearAvatarBase64: _avatarBase64 == null,
      );
      if (!mounted) return;
      if (ok) {
        HapticFeedback.lightImpact();
        _showSnack(l10n.profileSavedMsg);
        Navigator.of(context).pop(true);
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final previewName = _nameController.text.trim().isNotEmpty
        ? _nameController.text.trim()
        : widget.user.name;

    return DecoratedBox(
      decoration: SpendWiseTheme.topMistDecoration(context),
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          title: Text(l10n.profileEditTitle),
        ),
        body: SafeArea(
          top: false,
          child: Form(
            key: _formKey,
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(
                SpendWiseTheme.pageHorizontalPadding,
                12,
                SpendWiseTheme.pageHorizontalPadding,
                28,
              ),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 560),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // 1. Centered Avatar Picker Stage
                      Center(
                        child: Semantics(
                          button: true,
                          label: l10n.profileChangeAvatar,
                          child: GestureDetector(
                            onTap: _openAvatarSheet,
                            child: Stack(
                              clipBehavior: Clip.none,
                              children: [
                                UserAvatar(
                                  name: previewName,
                                  avatarPreset: _avatarPreset,
                                  avatarBase64: _avatarBase64,
                                  size: 92,
                                  showBorder: true,
                                ),
                                Positioned(
                                  right: -2,
                                  bottom: -2,
                                  child: Container(
                                    width: 32,
                                    height: 32,
                                    decoration: BoxDecoration(
                                      gradient: SpendWiseTheme.primaryGradient,
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color: theme.cardColor,
                                        width: 2.5,
                                      ),
                                    ),
                                    child: _isPickingPhoto
                                        ? const Padding(
                                            padding: EdgeInsets.all(6),
                                            child: CircularProgressIndicator(
                                              strokeWidth: 2,
                                              color: Colors.white,
                                            ),
                                          )
                                        : const Icon(
                                            Icons.photo_camera_rounded,
                                            color: Colors.white,
                                            size: 15,
                                          ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Center(
                        child: TextButton(
                          onPressed: _openAvatarSheet,
                          child: Text(l10n.profileChangeAvatar),
                        ),
                      ),
                      const SizedBox(height: 6),

                      // 2. Curated Preset Avatar Strip
                      Padding(
                        padding: const EdgeInsets.only(left: 4, bottom: 8),
                        child: Text(
                          l10n.profileAvatarPresets,
                          style: theme.textTheme.labelMedium?.copyWith(
                            color: scheme.onSurfaceVariant,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 12,
                        ),
                        decoration: SpendWiseTheme.elevatedCard(context),
                        child: SizedBox(
                          height: 48,
                          child: ListView.separated(
                            scrollDirection: Axis.horizontal,
                            itemCount: AvatarPresetCatalog.presets.length,
                            separatorBuilder: (_, _) =>
                                const SizedBox(width: 10),
                            itemBuilder: (_, idx) {
                              final preset = AvatarPresetCatalog.presets[idx];
                              final selected = _avatarBase64 == null &&
                                  _avatarPreset == preset.id;
                              return Semantics(
                                button: true,
                                selected: selected,
                                label: 'Avatar preset ${preset.id}',
                                child: GestureDetector(
                                  onTap: () {
                                    HapticFeedback.selectionClick();
                                    setState(() {
                                      _avatarBase64 = null;
                                      _avatarPreset = preset.id;
                                    });
                                  },
                                  child: AnimatedContainer(
                                    duration: const Duration(milliseconds: 160),
                                    width: 44,
                                    height: 44,
                                    padding: EdgeInsets.all(selected ? 2.5 : 0),
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      border: selected
                                          ? Border.all(
                                              color: scheme.primary,
                                              width: 2.2,
                                            )
                                          : null,
                                    ),
                                    child: DecoratedBox(
                                      decoration: BoxDecoration(
                                        gradient: preset.gradient,
                                        shape: BoxShape.circle,
                                      ),
                                      child: Icon(
                                        preset.icon,
                                        color: Colors.white,
                                        size: 20,
                                      ),
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                      ),
                      const SizedBox(height: 18),

                      // 3. Basic Info Card (Name + Optional Bio)
                      Padding(
                        padding: const EdgeInsets.only(left: 4, bottom: 8),
                        child: Text(
                          l10n.profileBasicInfoSection,
                          style: theme.textTheme.labelMedium?.copyWith(
                            color: scheme.onSurfaceVariant,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: SpendWiseTheme.elevatedCard(context),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            TextFormField(
                              controller: _nameController,
                              enabled: !_isSaving,
                              maxLength: 40,
                              textCapitalization: TextCapitalization.words,
                              onChanged: (_) => setState(() {}),
                              decoration: InputDecoration(
                                labelText: l10n.authFullName,
                                prefixIcon:
                                    const Icon(Icons.person_outline_rounded),
                                counterText: '',
                              ),
                              validator: (raw) {
                                final v = (raw ?? '').trim();
                                if (v.isEmpty) return l10n.authErrNameEmpty;
                                if (v.length < 2) return l10n.authErrNameShort;
                                return null;
                              },
                            ),
                            const SizedBox(height: 14),
                            TextFormField(
                              controller: _bioController,
                              enabled: !_isSaving,
                              maxLength: 40,
                              textCapitalization: TextCapitalization.sentences,
                              decoration: InputDecoration(
                                labelText: l10n.profileBioLabel,
                                hintText: l10n.profileBioHint,
                                prefixIcon:
                                    const Icon(Icons.edit_note_rounded),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 18),

                      // 4. Account & Security Read-Only Card
                      Padding(
                        padding: const EdgeInsets.only(left: 4, bottom: 8),
                        child: Text(
                          l10n.settingsCatAccount,
                          style: theme.textTheme.labelMedium?.copyWith(
                            color: scheme.onSurfaceVariant,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      Container(
                        decoration: SpendWiseTheme.elevatedCard(context),
                        clipBehavior: Clip.antiAlias,
                        child: Material(
                          type: MaterialType.transparency,
                          child: Column(
                            children: [
                              ListTile(
                                leading: const AppleSettingsIconBadge(
                                  icon: Icons.mail_rounded,
                                  color: SpendWiseTheme.brandTeal,
                                ),
                                title: Text(
                                  widget.user.email,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                subtitle: Padding(
                                  padding: const EdgeInsets.only(top: 4),
                                  child: Align(
                                    alignment: Alignment.centerLeft,
                                    child: StatusBadge(
                                      label: widget.user.emailVerified
                                          ? l10n.profileEmailVerified
                                          : l10n.profileVerifyEmail,
                                      icon: widget.user.emailVerified
                                          ? Icons.verified_rounded
                                          : Icons.mark_email_unread_rounded,
                                      color: widget.user.emailVerified
                                          ? SpendWiseStatus.onTrack
                                              .color(context)
                                          : SpendWiseStatus.nearLimit
                                              .color(context),
                                    ),
                                  ),
                                ),
                              ),
                              if (!widget.user.emailVerified &&
                                  (widget.onSendEmailVerification != null ||
                                      widget.onReloadVerification != null))
                                Padding(
                                  padding:
                                      const EdgeInsets.fromLTRB(16, 0, 16, 12),
                                  child: Wrap(
                                    spacing: 8,
                                    runSpacing: 8,
                                    children: [
                                      if (widget.onSendEmailVerification !=
                                          null)
                                        FilledButton.tonal(
                                          onPressed:
                                              widget.onSendEmailVerification,
                                          child: Text(l10n.profileVerifyEmail),
                                        ),
                                      if (widget.onReloadVerification != null)
                                        OutlinedButton(
                                          onPressed:
                                              widget.onReloadVerification,
                                          child: Text(l10n.profileRefresh),
                                        ),
                                    ],
                                  ),
                                ),
                              const Divider(indent: 60, endIndent: 16),
                              ListTile(
                                onTap: () async {
                                  await Clipboard.setData(
                                    ClipboardData(text: widget.user.uid),
                                  );
                                  _showSnack(l10n.profileUidCopied);
                                },
                                leading: const AppleSettingsIconBadge(
                                  icon: Icons.badge_rounded,
                                  color: Color(0xFF5856D6),
                                ),
                                title: Text(
                                  l10n.profileCopyUid,
                                  style: const TextStyle(
                                    fontSize: 14.5,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                subtitle: Text(
                                  widget.user.uid,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                trailing: const Icon(
                                  Icons.copy_rounded,
                                  size: 18,
                                ),
                              ),
                              if (widget.onSendPasswordReset != null) ...[
                                const Divider(indent: 60, endIndent: 16),
                                ListTile(
                                  onTap: widget.onSendPasswordReset,
                                  leading: const AppleSettingsIconBadge(
                                    icon: Icons.lock_reset_rounded,
                                    color: Color(0xFFFF9500),
                                  ),
                                  title: Text(
                                    l10n.authForgotPassword,
                                    style: const TextStyle(
                                      fontSize: 14.5,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  trailing: const Icon(
                                    Icons.chevron_right_rounded,
                                    size: 20,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
        bottomNavigationBar: DecoratedBox(
          decoration: BoxDecoration(
            color: theme.cardColor,
            border: Border(
              top: BorderSide(
                color: theme.brightness == Brightness.dark
                    ? SpendWiseTheme.darkOutline
                    : SpendWiseTheme.lightOutline,
                width: 0.5,
              ),
            ),
          ),
          child: SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                SpendWiseTheme.pageHorizontalPadding,
                10,
                SpendWiseTheme.pageHorizontalPadding,
                12,
              ),
              child: MintGradientButton(
                onPressed: _isSaving || _isPickingPhoto ? null : _save,
                child: _isSaving
                    ? const SizedBox.square(
                        dimension: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.2,
                          color: Colors.white,
                        ),
                      )
                    : Text(l10n.commonSave),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
