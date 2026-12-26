import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../l10n/generated/app_localizations.dart';
import '../l10n/l10n_extensions.dart';
import '../theme/spendwise_theme.dart';
import '../widgets/ios_components.dart';

/// Sign in / register gateway.
///
/// The screen only talks to the outside through callbacks, so it compiles and
/// can be tested without Firebase or any ViewModel. `lib/app.dart` connects it
/// to the real authentication logic.
class AuthScreen extends StatefulWidget {
  final bool isFirebaseBacked;
  final bool isLoading;
  final String? errorMessage;
  final Future<bool> Function(String email, String password) onSignIn;
  final Future<bool> Function(String name, String email, String password)
      onRegister;
  final Future<bool> Function()? onLocalDemoSignIn;
  final Future<bool> Function(String email)? onSendPasswordReset;
  final VoidCallback? onClearError;
  final VoidCallback? onToggleTheme;
  final bool isDarkMode;

  const AuthScreen({
    super.key,
    required this.isFirebaseBacked,
    this.isLoading = false,
    this.errorMessage,
    required this.onSignIn,
    required this.onRegister,
    this.onLocalDemoSignIn,
    this.onSendPasswordReset,
    this.onClearError,
    this.onToggleTheme,
    this.isDarkMode = false,
  });

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  bool _isRegister = false;
  bool _obscurePassword = true;
  bool _isSubmitting = false;

  /// Set when an action fails, in case the parent gives no error message.
  bool _lastActionFailed = false;

  bool get _isBusy => widget.isLoading || _isSubmitting;

  String? _visibleError(AppLocalizations l10n) =>
      widget.errorMessage ??
      (_lastActionFailed ? l10n.commonGenericError : null);

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _clearError() {
    if (_lastActionFailed) setState(() => _lastActionFailed = false);
    if (widget.errorMessage != null) widget.onClearError?.call();
  }

  void _switchMode(bool isRegister) {
    if (isRegister == _isRegister) return;
    _clearError();
    setState(() => _isRegister = isRegister);
  }

  Future<void> _run(Future<bool> Function() action) async {
    if (_isBusy) return;
    FocusScope.of(context).unfocus();
    _clearError();
    setState(() => _isSubmitting = true);

    var succeeded = false;
    try {
      succeeded = await action();
    } catch (error) {
      debugPrint('AuthScreen action failed: $error');
    }

    if (succeeded) TextInput.finishAutofillContext();
    if (!mounted) return;
    setState(() {
      _isSubmitting = false;
      _lastActionFailed = !succeeded;
    });
  }

  void _submit() {
    if (_isBusy || !(_formKey.currentState?.validate() ?? false)) return;
    final email = _emailController.text.trim();
    final password = _passwordController.text;
    _run(
      () => _isRegister
          ? widget.onRegister(_nameController.text.trim(), email, password)
          : widget.onSignIn(email, password),
    );
  }

  Future<void> _openPasswordReset() async {
    _clearError();
    final l10n = context.l10n;
    final sentTo = await showDialog<String>(
      context: context,
      builder: (_) => _PasswordResetDialog(
        initialEmail: _emailController.text.trim(),
        isFirebaseBacked: widget.isFirebaseBacked,
        onSend: widget.onSendPasswordReset!,
      ),
    );
    if (sentTo == null || !mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          widget.isFirebaseBacked
              ? l10n.authResetSentCloud(sentTo)
              : l10n.authResetSentLocal,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final navBarColor =
        widget.isDarkMode ? SpendWiseTheme.darkCanvas : Colors.white;
    final navIconBrightness =
        widget.isDarkMode ? Brightness.light : Brightness.dark;
    final overlay = (widget.isDarkMode
            ? SystemUiOverlayStyle.light
            : SystemUiOverlayStyle.dark)
        .copyWith(
      statusBarColor: Colors.transparent,
      systemNavigationBarColor: navBarColor,
      systemNavigationBarDividerColor: Colors.transparent,
      systemNavigationBarIconBrightness: navIconBrightness,
    );

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: overlay,
      child: DecoratedBox(
        decoration: SpendWiseTheme.authAtmosphereDecoration(context),
        child: Scaffold(
          backgroundColor: Colors.transparent,
          body: SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) => SingleChildScrollView(
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                padding: const EdgeInsets.fromLTRB(22, 8, 22, 24),
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    minHeight: (constraints.maxHeight - 32).clamp(0.0, 2000.0),
                  ),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 420),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (widget.onToggleTheme != null)
                            Align(
                              alignment: Alignment.centerRight,
                              child: AppleHeaderIconButton(
                                icon: widget.isDarkMode
                                    ? Icons.light_mode_rounded
                                    : Icons.dark_mode_rounded,
                                tooltip: widget.isDarkMode
                                    ? context.l10n.commonLightMode
                                    : context.l10n.commonDarkMode,
                                surfaceColor: widget.isDarkMode
                                    ? Colors.white.withValues(alpha: 0.10)
                                    : Colors.white.withValues(alpha: 0.80),
                                onPressed: widget.onToggleTheme!,
                              ),
                            ),
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 20),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                _BrandHeader(
                                  isFirebaseBacked: widget.isFirebaseBacked,
                                  isDarkMode: widget.isDarkMode,
                                  onToggleTheme: null,
                                ),
                                const SizedBox(height: 24),
                                _buildFormCard(context),
                              ],
                            ),
                          ),
                          const _PrivacyNote(),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFormCard(BuildContext context) {
    final l10n = context.l10n;
    final error = _visibleError(l10n);
    final showLocalPreview =
        !widget.isFirebaseBacked && widget.onLocalDemoSignIn != null;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      decoration: BoxDecoration(
        color: isDark
            ? SpendWiseTheme.darkCard.withValues(alpha: 0.90)
            : Colors.white.withValues(alpha: 0.86),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: isDark
              ? SpendWiseTheme.darkOutline
              : Colors.white.withValues(alpha: 0.92),
          width: 1,
        ),
        boxShadow: isDark
            ? null
            : const [
                BoxShadow(
                  color: Color(0x1400A86B),
                  blurRadius: 28,
                  offset: Offset(0, 12),
                ),
              ],
      ),
      child: Material(
        type: MaterialType.transparency,
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Form(
            key: _formKey,
            autovalidateMode: AutovalidateMode.onUserInteraction,
            child: AutofillGroup(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _ModeSwitcher(
                    isRegister: _isRegister,
                    onChanged: _isBusy ? null : _switchMode,
                  ),
                  const SizedBox(height: 20),
                  if (error != null) ...[
                    _ErrorBanner(message: error, onDismiss: _clearError),
                    const SizedBox(height: 16),
                  ],
                  _buildNameField(l10n),
                  _buildEmailField(l10n),
                  const SizedBox(height: 14),
                  _buildPasswordField(l10n),
                  if (!_isRegister && widget.onSendPasswordReset != null)
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton(
                        onPressed: _isBusy ? null : _openPasswordReset,
                        child: Text(l10n.authForgotPassword),
                      ),
                    )
                  else
                    const SizedBox(height: 20),
                  _buildSubmitButton(l10n),
                  if (showLocalPreview) ...[
                    const SizedBox(height: 10),
                    TextButton.icon(
                      style: TextButton.styleFrom(
                        backgroundColor: SpendWiseTheme.tonalFill(context),
                        foregroundColor:
                            Theme.of(context).colorScheme.onSurface,
                        minimumSize:
                            const Size(SpendWiseTheme.minTouchTarget, 48),
                      ),
                      onPressed: _isBusy
                          ? null
                          : () => _run(widget.onLocalDemoSignIn!),
                      icon: const Icon(Icons.phone_android_rounded, size: 18),
                      label: Text(l10n.authContinueLocalPreview),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildNameField(AppLocalizations l10n) {
    return AnimatedSize(
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
      alignment: Alignment.topCenter,
      child: !_isRegister
          ? const SizedBox(width: double.infinity)
          : Padding(
              // Leaves room for the floating label inside the clipped area.
              padding: const EdgeInsets.only(bottom: 14),
              child: TextFormField(
                controller: _nameController,
                enabled: !_isBusy,
                maxLength: 40,
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.next,
                autofillHints: const [AutofillHints.name],
                decoration: InputDecoration(
                  labelText: l10n.authFullName,
                  prefixIcon: const Icon(Icons.person_outline_rounded),
                  counterText: '',
                ),
                validator: (v) => _AuthValidators.name(v, l10n),
                onChanged: (_) => _clearError(),
              ),
            ),
    );
  }

  Widget _buildEmailField(AppLocalizations l10n) {
    return TextFormField(
      // A new key per mode drops old validation errors but keeps the text.
      key: ValueKey('email_$_isRegister'),
      controller: _emailController,
      enabled: !_isBusy,
      keyboardType: TextInputType.emailAddress,
      textInputAction: TextInputAction.next,
      autocorrect: false,
      autofillHints: const [AutofillHints.email],
      decoration: InputDecoration(
        labelText: l10n.authEmail,
        hintText: l10n.authEmailHint,
        prefixIcon: const Icon(Icons.mail_outline_rounded),
      ),
      validator: (v) => _AuthValidators.email(v, l10n),
      onChanged: (_) => _clearError(),
    );
  }

  Widget _buildPasswordField(AppLocalizations l10n) {
    final toggleLabel =
        _obscurePassword ? l10n.authShowPassword : l10n.authHidePassword;

    return TextFormField(
      key: ValueKey('password_$_isRegister'),
      controller: _passwordController,
      enabled: !_isBusy,
      obscureText: _obscurePassword,
      enableSuggestions: false,
      autocorrect: false,
      textInputAction: TextInputAction.done,
      autofillHints: [
        _isRegister ? AutofillHints.newPassword : AutofillHints.password,
      ],
      decoration: InputDecoration(
        labelText: l10n.authPassword,
        helperText: _isRegister ? l10n.authPasswordHelper : null,
        prefixIcon: const Icon(Icons.lock_outline_rounded),
        suffixIcon: IconButton(
          tooltip: toggleLabel,
          onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
          icon: Icon(
            _obscurePassword
                ? Icons.visibility_outlined
                : Icons.visibility_off_outlined,
            semanticLabel: toggleLabel,
          ),
        ),
      ),
      validator: (v) => _isRegister
          ? _AuthValidators.newPassword(v, l10n)
          : _AuthValidators.currentPassword(v, l10n),
      onChanged: (_) => _clearError(),
      onFieldSubmitted: (_) => _submit(),
    );
  }

  Widget _buildSubmitButton(AppLocalizations l10n) {
    final label = _isRegister ? l10n.authCreateAccount : l10n.authSignIn;

    return MintGradientButton(
      onPressed: _isBusy ? null : _submit,
      child: _isBusy
          ? SizedBox.square(
              dimension: 20,
              child: CircularProgressIndicator(
                strokeWidth: 2.2,
                color: Colors.white,
                semanticsLabel: l10n.commonLoading,
              ),
            )
          : Text(label),
    );
  }
}

/// Form rules shared by the main form and the reset dialog.
class _AuthValidators {
  _AuthValidators._();

  static final RegExp _emailPattern =
      RegExp(r'^[^\s@]+@[^\s@.]+(\.[^\s@.]+)+$');

  static String? name(String? value, AppLocalizations l10n) {
    final name = value?.trim() ?? '';
    if (name.isEmpty) return l10n.authErrNameEmpty;
    if (name.length < 2) return l10n.authErrNameShort;
    return null;
  }

  static String? email(String? value, AppLocalizations l10n) {
    final email = value?.trim() ?? '';
    if (email.isEmpty) return l10n.authErrEmailEmpty;
    if (!_emailPattern.hasMatch(email)) {
      return l10n.authErrEmailInvalid;
    }
    return null;
  }

  static String? currentPassword(String? value, AppLocalizations l10n) =>
      (value ?? '').isEmpty ? l10n.authErrPasswordEmpty : null;

  static String? newPassword(String? value, AppLocalizations l10n) {
    final password = value ?? '';
    if (password.isEmpty) return l10n.authErrPasswordCreate;
    // Firebase Authentication rejects anything shorter than 6 characters.
    if (password.length < 6) return l10n.authErrPasswordShort;
    return null;
  }
}

/// Sunlit minimal brand identity with glowing mint squircle halo.
class _BrandHeader extends StatelessWidget {
  final bool isFirebaseBacked;
  final bool isDarkMode;
  final VoidCallback? onToggleTheme;

  const _BrandHeader({
    required this.isFirebaseBacked,
    required this.isDarkMode,
    required this.onToggleTheme,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;

    return Column(
      children: [
        Stack(
          alignment: Alignment.center,
          children: [
            Container(
              width: 92,
              height: 92,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    const Color(0xFF10B981)
                        .withValues(alpha: isDarkMode ? 0.28 : 0.22),
                    const Color(0x0010B981),
                  ],
                ),
              ),
            ),
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                gradient: SpendWiseTheme.primaryGradient,
                borderRadius: BorderRadius.circular(20),
                boxShadow: SpendWiseTheme.primaryCtaShadow,
              ),
              child: const Icon(
                Icons.account_balance_wallet_rounded,
                color: Colors.white,
                size: 30,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Semantics(
          header: true,
          child: Text(
            'SpendWise',
            style: TextStyle(
              color: scheme.onSurface,
              fontSize: 28,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.8,
            ),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          l10n.appTagline,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: scheme.onSurfaceVariant,
            fontSize: 13.5,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 12),
        _ConnectionPill(isFirebaseBacked: isFirebaseBacked),
      ],
    );
  }
}

class _ConnectionPill extends StatelessWidget {
  final bool isFirebaseBacked;

  const _ConnectionPill({required this.isFirebaseBacked});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: SpendWiseTheme.mintSoft(context),
        borderRadius: BorderRadius.circular(SpendWiseTheme.pillRadius),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            isFirebaseBacked
                ? Icons.cloud_done_rounded
                : Icons.phonelink_lock_rounded,
            color: scheme.primary,
            size: 14,
          ),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              isFirebaseBacked
                  ? context.l10n.authCloudReady
                  : context.l10n.authLocalPreviewBadge,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: scheme.primary,
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Sliding two-option control for Sign In / Register.
class _ModeSwitcher extends StatelessWidget {
  final bool isRegister;
  final ValueChanged<bool>? onChanged;

  const _ModeSwitcher({required this.isRegister, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final thumbColor = isDark ? const Color(0xFF3A3A3C) : Colors.white;

    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: SpendWiseTheme.tonalFill(context),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Stack(
        children: [
          Positioned.fill(
            child: AnimatedAlign(
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOutCubic,
              alignment:
                  isRegister ? Alignment.centerRight : Alignment.centerLeft,
              child: FractionallySizedBox(
                widthFactor: 0.5,
                heightFactor: 1,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: thumbColor,
                    borderRadius: BorderRadius.circular(9.5),
                    boxShadow: isDark ? null : SpendWiseTheme.thumbShadow,
                  ),
                ),
              ),
            ),
          ),
          Row(
            children: [
              _buildSegment(
                theme,
                label: context.l10n.authSignIn,
                value: false,
              ),
              _buildSegment(
                theme,
                label: context.l10n.authRegister,
                value: true,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSegment(
    ThemeData theme, {
    required String label,
    required bool value,
  }) {
    final isSelected = value == isRegister;
    final scheme = theme.colorScheme;

    return Expanded(
      child: MergeSemantics(
        child: Semantics(
          button: true,
          selected: isSelected,
          inMutuallyExclusiveGroup: true,
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: onChanged == null ? null : () => onChanged!(value),
            child: Container(
              constraints: const BoxConstraints(
                minHeight: SpendWiseTheme.minTouchTarget,
              ),
              alignment: Alignment.center,
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: isSelected
                      ? scheme.onSurface
                      : scheme.onSurfaceVariant,
                  fontSize: 14,
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ErrorBanner extends StatelessWidget {
  final String message;
  final VoidCallback? onDismiss;

  const _ErrorBanner({required this.message, this.onDismiss});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Semantics(
      container: true,
      liveRegion: true,
      child: Container(
        constraints: const BoxConstraints(
          minHeight: SpendWiseTheme.minTouchTarget,
        ),
        padding: EdgeInsets.fromLTRB(14, 0, onDismiss == null ? 14 : 0, 0),
        decoration: BoxDecoration(
          color: scheme.errorContainer,
          borderRadius: BorderRadius.circular(SpendWiseTheme.controlRadius),
        ),
        child: Row(
          children: [
            Icon(
              Icons.error_outline_rounded,
              color: scheme.onErrorContainer,
              size: 20,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 10),
                child: Text(
                  message,
                  style: TextStyle(
                    color: scheme.onErrorContainer,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    height: 1.35,
                  ),
                ),
              ),
            ),
            if (onDismiss != null)
              IconButton(
                tooltip: context.l10n.authDismissError,
                onPressed: onDismiss,
                color: scheme.onErrorContainer,
                icon: Icon(
                  Icons.close_rounded,
                  size: 20,
                  semanticLabel: context.l10n.authDismissError,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _PrivacyNote extends StatelessWidget {
  const _PrivacyNote();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Text(
        context.l10n.authPrivacyNote,
        textAlign: TextAlign.center,
        style: TextStyle(
          color: Theme.of(context).colorScheme.onSurfaceVariant,
          fontSize: 12,
          height: 1.45,
        ),
      ),
    );
  }
}

/// Closes with the email address once the reset request succeeds.
class _PasswordResetDialog extends StatefulWidget {
  final String initialEmail;
  final bool isFirebaseBacked;
  final Future<bool> Function(String email) onSend;

  const _PasswordResetDialog({
    required this.initialEmail,
    required this.isFirebaseBacked,
    required this.onSend,
  });

  @override
  State<_PasswordResetDialog> createState() => _PasswordResetDialogState();
}

class _PasswordResetDialogState extends State<_PasswordResetDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _emailController =
      TextEditingController(text: widget.initialEmail);
  bool _isSending = false;
  bool _hasFailed = false;

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (_isSending || !(_formKey.currentState?.validate() ?? false)) return;
    final email = _emailController.text.trim();
    setState(() {
      _isSending = true;
      _hasFailed = false;
    });

    var succeeded = false;
    try {
      succeeded = await widget.onSend(email);
    } catch (error) {
      debugPrint('Password reset failed: $error');
    }

    if (!mounted) return;
    if (succeeded) {
      Navigator.of(context).pop(email);
      return;
    }
    setState(() {
      _isSending = false;
      _hasFailed = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AlertDialog(
      scrollable: true,
      title: Text(l10n.authResetPasswordTitle),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              widget.isFirebaseBacked
                  ? l10n.authResetPasswordCloudMsg
                  : l10n.authResetPasswordLocalMsg,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _emailController,
              enabled: !_isSending,
              autofocus: true,
              keyboardType: TextInputType.emailAddress,
              autocorrect: false,
              decoration: InputDecoration(
                labelText: l10n.authAccountEmailLabel,
                prefixIcon: const Icon(Icons.mail_outline_rounded),
              ),
              validator: (v) => _AuthValidators.email(v, l10n),
              onFieldSubmitted: (_) => _send(),
            ),
            if (_hasFailed) ...[
              const SizedBox(height: 12),
              const _ErrorBanner(
                message: 'Could not send the reset email. Check the address '
                    'and your connection, then try again.',
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isSending ? null : () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _isSending ? null : _send,
          child: _isSending
              ? const SizedBox.square(
                  dimension: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.5,
                    semanticsLabel: 'Sending',
                  ),
                )
              : const Text('Send Link'),
        ),
      ],
    );
  }
}
