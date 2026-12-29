import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/network/api_client.dart';
import '../../core/state/consumer_store.dart';
import '../../core/widgets/consumer_ui.dart';

String? _passwordProblem(String value) {
  if (value.runes.length < 8 ||
      !RegExp(r'[A-Za-z]').hasMatch(value) ||
      !RegExp(r'\d').hasMatch(value)) {
    return 'Use at least 8 characters, including a letter and a number.';
  }
  if (utf8.encode(value).length > 72) return 'Choose a shorter password.';
  return null;
}

bool _validEmail(String email) =>
    RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(email.trim());

String _maskedEmail(String email) {
  final parts = email.split('@');
  if (parts.length != 2 || parts.first.isEmpty) return email;
  final local = parts.first;
  return '${local[0]}***${local.length > 1 ? local[local.length - 1] : ''}@${parts.last}';
}

class _PasswordHeader extends StatelessWidget {
  final String title;
  final VoidCallback onBack;

  const _PasswordHeader(this.title, this.onBack);

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 2),
    child: Row(
      children: [
        IconButton(
          tooltip: 'Back',
          onPressed: onBack,
          icon: const Icon(Icons.arrow_back_rounded, color: ink),
        ),
        const SizedBox(width: 2),
        Expanded(child: Text(title, style: type(20, weight: FontWeight.w800))),
      ],
    ),
  );
}

class _PasswordField extends StatefulWidget {
  final String label;
  final TextEditingController controller;
  final bool enabled;
  final String? helper;
  final String? error;
  final Iterable<String>? autofillHints;
  final ValueChanged<String> onChanged;

  const _PasswordField({
    required this.label,
    required this.controller,
    required this.enabled,
    required this.onChanged,
    this.helper,
    this.error,
    this.autofillHints,
  });

  @override
  State<_PasswordField> createState() => _PasswordFieldState();
}

class _PasswordFieldState extends State<_PasswordField> {
  bool visible = false;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 16),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(widget.label, style: type(14, weight: FontWeight.w700)),
        const SizedBox(height: 5),
        TextField(
          controller: widget.controller,
          onChanged: widget.onChanged,
          enabled: widget.enabled,
          obscureText: !visible,
          autocorrect: false,
          enableSuggestions: false,
          textInputAction: TextInputAction.next,
          autofillHints: widget.autofillHints ?? const [AutofillHints.newPassword],
          style: type(15),
          decoration: InputDecoration(
            prefixIcon: const Icon(Icons.lock_outline_rounded, size: 19),
            suffixIcon: IconButton(
              tooltip: visible ? 'Hide password' : 'Show password',
              onPressed: widget.enabled ? () => setState(() => visible = !visible) : null,
              icon: Icon(
                visible ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                size: 20,
              ),
            ),
            errorText: widget.error,
          ),
        ),
        if (widget.helper != null) ...[
          const SizedBox(height: 4),
          Text(widget.helper!, style: type(12, color: muted)),
        ],
      ],
    ),
  );
}

class _OtpBoxes extends StatelessWidget {
  final TextEditingController controller;
  final bool enabled;
  final ValueChanged<String> onChanged;

  const _OtpBoxes({
    required this.controller,
    required this.enabled,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: controller,
    builder: (context, _) {
      final value = controller.text;
      return Semantics(
        label: 'Six-digit email code',
        textField: true,
        child: SizedBox(
          height: 52,
          child: Stack(
            children: [
              Row(
                children: [
                  for (var i = 0; i < 6; i++) ...[
                    if (i > 0) const SizedBox(width: 7),
                    Expanded(
                      child: Container(
                        height: 50,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: surfaceColor,
                          border: Border.all(
                            color: enabled && i == value.length ? orange : line,
                            width: enabled && i == value.length ? 1.5 : 1,
                          ),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          i < value.length ? value[i] : '',
                          style: type(20, weight: FontWeight.w600),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
              Positioned.fill(
                child: Opacity(
                  opacity: 0.01,
                  child: TextField(
                    controller: controller,
                    enabled: enabled,
                    onChanged: onChanged,
                    keyboardType: TextInputType.number,
                    textInputAction: TextInputAction.done,
                    autofillHints: const [AutofillHints.oneTimeCode],
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                      LengthLimitingTextInputFormatter(6),
                    ],
                    decoration: const InputDecoration(
                      border: InputBorder.none,
                      counterText: '',
                    ),
                    maxLength: 6,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}

class ChangePasswordForm extends StatefulWidget {
  final ConsumerStore store;
  final VoidCallback onBack;
  final VoidCallback onForgot;

  const ChangePasswordForm({
    super.key,
    required this.store,
    required this.onBack,
    required this.onForgot,
  });

  @override
  State<ChangePasswordForm> createState() => _ChangePasswordFormState();
}

class _ChangePasswordFormState extends State<ChangePasswordForm> {
  final current = TextEditingController();
  final password = TextEditingController();
  final confirmation = TextEditingController();
  bool busy = false;
  String? error;

  bool get ready =>
      !busy &&
      current.text.isNotEmpty &&
      _passwordProblem(password.text) == null &&
      confirmation.text.isNotEmpty &&
      confirmation.text == password.text &&
      current.text != password.text;

  @override
  void dispose() {
    current.dispose();
    password.dispose();
    confirmation.dispose();
    super.dispose();
  }

  Future<void> submit() async {
    if (!ready) return;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await widget.store.changePassword(current.text, password.text, confirmation.text);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Password updated successfully.')),
      );
      widget.onBack();
    } on ApiException catch (exception) {
      if (mounted) setState(() => error = exception.message);
    } catch (_) {
      if (mounted) setState(() => error = 'Could not update your password. Try again.');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      _PasswordHeader('Change password', widget.onBack),
      Text('Update your account password.', style: type(13, color: muted)),
      const SizedBox(height: 18),
      _PasswordField(
        label: 'Current password',
        controller: current,
        enabled: !busy,
        autofillHints: const [AutofillHints.password],
        onChanged: (_) => setState(() {}),
      ),
      Align(
        alignment: Alignment.centerRight,
        child: TextButton(
          onPressed: busy ? null : widget.onForgot,
          child: Text('Forgot current password?', style: type(13, color: orange)),
        ),
      ),
      const SizedBox(height: 8),
      _PasswordField(
        label: 'New password',
        controller: password,
        enabled: !busy,
        onChanged: (_) => setState(() {}),
        helper: 'Use at least 8 characters, including a letter and a number.',
        error: password.text.isNotEmpty ? _passwordProblem(password.text) : null,
      ),
      _PasswordField(
        label: 'Confirm new password',
        controller: confirmation,
        enabled: !busy,
        onChanged: (_) => setState(() {}),
        error: confirmation.text.isNotEmpty && confirmation.text != password.text
            ? 'Passwords do not match.'
            : null,
      ),
      if (error != null) Text(error!, style: type(13, color: soldOutColor)),
      Opacity(
        opacity: ready || busy ? 1 : 0.55,
        child: Primary(busy ? 'Updating password…' : 'Update password', ready ? submit : null),
      ),
    ],
  );
}

class ForgotPasswordPanel extends StatefulWidget {
  final ConsumerStore store;
  final String initialEmail;
  final VoidCallback? onBack;

  const ForgotPasswordPanel({
    super.key,
    required this.store,
    this.initialEmail = '',
    this.onBack,
  });

  @override
  State<ForgotPasswordPanel> createState() => _ForgotPasswordPanelState();
}

class _ForgotPasswordPanelState extends State<ForgotPasswordPanel> {
  late final email = TextEditingController(text: widget.initialEmail.trim());
  final code = TextEditingController();
  final password = TextEditingController();
  final confirmation = TextEditingController();
  Timer? timer;
  Timer? expiryTimer;
  int resendIn = 0;
  DateTime? expiresAt;
  bool codeStage = false;
  bool busy = false;
  bool resetting = false;
  String? error;
  String? message;

  bool get expired => expiresAt != null && DateTime.now().isAfter(expiresAt!);
  bool get ready =>
      !busy &&
      codeStage &&
      !expired &&
      RegExp(r'^\d{6}$').hasMatch(code.text) &&
      _passwordProblem(password.text) == null &&
      confirmation.text.isNotEmpty &&
      confirmation.text == password.text;

  @override
  void initState() {
    super.initState();
    codeStage = _validEmail(email.text);
    if (codeStage) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) unawaited(sendCode());
      });
    }
  }

  @override
  void dispose() {
    timer?.cancel();
    expiryTimer?.cancel();
    email.dispose();
    code.dispose();
    password.dispose();
    confirmation.dispose();
    super.dispose();
  }

  void startTimer() {
    timer?.cancel();
    setState(() => resendIn = 60);
    timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      setState(() {
        if (resendIn > 0) resendIn--;
      });
      if (resendIn == 0) timer.cancel();
    });
  }

  Future<void> sendCode() async {
    if (busy || !_validEmail(email.text) || resendIn > 0) return;
    setState(() {
      busy = true;
      error = null;
      message = null;
      codeStage = true;
    });
    try {
      await widget.store.api.request(
        'forgot-password',
        method: 'POST',
        data: {'email': email.text.trim()},
      );
      if (!mounted) return;
      code.clear();
      setState(() {
        expiresAt = DateTime.now().add(const Duration(minutes: 10));
        message = 'The code expires in 10 minutes. Check your Spam or Junk folder.';
      });
      expiryTimer?.cancel();
      expiryTimer = Timer(const Duration(minutes: 10), () {
        if (mounted) setState(() => message = 'Code expired. Request a new one.');
      });
      startTimer();
    } on ApiException catch (exception) {
      if (mounted) setState(() => error = exception.message);
    } catch (_) {
      if (mounted) setState(() => error = 'Could not send a code. Check your connection and try again.');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> submit() async {
    if (!ready) return;
    setState(() {
      busy = true;
      resetting = true;
      error = null;
    });
    try {
      await widget.store.api.request(
        'reset-password',
        method: 'POST',
        data: {
          'email': email.text.trim(),
          'token': code.text,
          'password': password.text,
          'password_confirmation': confirmation.text,
        },
      );
      if (widget.store.signedIn) await widget.store.expireSession();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Password reset. Sign in with your new password.')),
      );
      Navigator.of(context).pop();
    } on ApiException catch (exception) {
      if (mounted) setState(() => error = exception.message);
    } catch (_) {
      if (mounted) setState(() => error = 'Could not reset your password. Try again.');
    } finally {
      if (mounted) setState(() { busy = false; resetting = false; });
    }
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      _PasswordHeader('Forgot password', widget.onBack ?? () => Navigator.of(context).pop()),
      Text(
        'We’ll send a 6-digit code to your email to reset your password.',
        style: type(13, color: muted),
      ),
      const SizedBox(height: 8),
      const Note(
        'If you sign in with Google, return to Login and choose Continue with Google. Email password recovery is for accounts with a password.',
      ),
      const SizedBox(height: 12),
      if (!codeStage) ...[
        Text('Email address', style: type(14, weight: FontWeight.w700)),
        const SizedBox(height: 5),
        TextField(
          controller: email,
          onChanged: (_) => setState(() {}),
          keyboardType: TextInputType.emailAddress,
          autofillHints: const [AutofillHints.email],
          decoration: const InputDecoration(
            prefixIcon: Icon(Icons.mail_outline_rounded),
            hintText: 'Enter your email',
          ),
        ),
        Primary(busy ? 'Sending code…' : 'Send code', !busy && _validEmail(email.text) ? sendCode : null),
      ] else ...[
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: orangeLight,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Row(
            children: [
              const Icon(Icons.mail_outline_rounded, color: orange, size: 20),
              const SizedBox(width: 9),
              Text(_maskedEmail(email.text), style: type(14, weight: FontWeight.w700)),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Text('6-digit email code', style: type(14, weight: FontWeight.w700)),
        const SizedBox(height: 7),
        _OtpBoxes(controller: code, enabled: !busy, onChanged: (_) => setState(() {})),
        Align(
          alignment: Alignment.centerRight,
          child: TextButton(
            onPressed: busy || resendIn > 0 ? null : sendCode,
            child: Text(
              resendIn > 0 ? 'Resend code in ${resendIn}s' : 'Resend code',
              style: type(13, color: orange),
            ),
          ),
        ),
        if (expired)
          Text('Code expired. Request a new one.', style: type(12, color: soldOutColor)),
        if (message != null) Text(message!, style: type(12, color: muted)),
        const SizedBox(height: 14),
        _PasswordField(
          label: 'New password',
          controller: password,
          enabled: !busy,
          onChanged: (_) => setState(() {}),
          helper: 'Use at least 8 characters, including a letter and a number.',
          error: password.text.isNotEmpty ? _passwordProblem(password.text) : null,
        ),
        _PasswordField(
          label: 'Confirm new password',
          controller: confirmation,
          enabled: !busy,
          onChanged: (_) => setState(() {}),
          error: confirmation.text.isNotEmpty && confirmation.text != password.text
              ? 'Passwords do not match.'
              : null,
        ),
        if (error != null) Text(error!, style: type(13, color: soldOutColor)),
        Opacity(
          opacity: ready || resetting ? 1 : 0.55,
          child: Primary(resetting ? 'Resetting password…' : 'Reset password', ready ? submit : null),
        ),
      ],
    ],
  );
}
