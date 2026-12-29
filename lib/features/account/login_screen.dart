import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../app/consumer_theme.dart';

import '../../core/network/api_client.dart';
import '../../core/network/google_identity.dart';
import '../../core/state/consumer_store.dart';
import '../../core/widgets/consumer_ui.dart';
import 'account_screens.dart';
import 'password_forms.dart';

class LoginScreen extends StatefulWidget {
  final ConsumerStore store;
  final VoidCallback onGuest;
  const LoginScreen({super.key, required this.store, required this.onGuest});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final email = TextEditingController();
  final password = TextEditingController();
  final name = TextEditingController();
  final code = TextEditingController();
  bool signingUp = false;
  bool verifying = false;
  bool passwordVisible = false;
  bool remember = true;
  bool busy = false;

  @override
  void dispose() {
    email.dispose();
    password.dispose();
    name.dispose();
    code.dispose();
    super.dispose();
  }

  void showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message, style: type(13, color: surfaceColor)),
          behavior: SnackBarBehavior.floating,
          backgroundColor: ConsumerColors.mainText,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(15),
          ),
        ),
      );
  }

  String? validate() {
    if (signingUp && name.text.trim().length < 2) {
      return 'Enter your full name.';
    }
    if (validateEmail(email.text) != null) {
      return 'Enter a valid email address.';
    }
    if (password.text.isEmpty) return 'Enter your password.';
    if (signingUp && password.text.length < 8) {
      return 'Password must contain at least 8 characters.';
    }
    if (signingUp &&
        (!RegExp(r'[A-Za-z]').hasMatch(password.text) ||
            !RegExp(r'\d').hasMatch(password.text))) {
      return 'Use a password with letters and numbers.';
    }
    return null;
  }

  Future<void> submit({bool resend = false}) async {
    if (busy) return;
    final validation = validate();
    if (validation != null) {
      showMessage(validation);
      return;
    }
    if (verifying && !resend && !RegExp(r'^\d{6}$').hasMatch(code.text)) {
      showMessage('Enter the 6-digit code.');
      return;
    }

    setState(() => busy = true);
    final data = {
      if (signingUp) 'name': name.text.trim(),
      'email': email.text.trim(),
      'password': password.text,
      if (signingUp) 'password_confirmation': password.text,
    };
    try {
      if (signingUp && (!verifying || resend)) {
        await widget.store.api.request('register', method: 'POST', data: data);
        if (!mounted) return;
        code.clear();
        setState(() => verifying = true);
        if (resend) showMessage('A new code has been sent.');
      } else {
        await widget.store.authenticate(
          signingUp ? 'register/verify' : 'login',
          {...data, if (verifying) 'code': code.text},
          persistSession: remember,
        );
      }
    } on ApiException catch (e) {
      showMessage(e.message);
    } catch (_) {
      showMessage('Unable to complete your request. Please try again.');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> signInWithGoogle() async {
    if (busy) return;

    setState(() => busy = true);
    try {
      final credential = await ConsumerGoogleIdentity.authenticate();
      try {
        await widget.store.authenticate('google', {
          'id_token': credential.idToken,
        }, persistSession: remember);
      } on ApiException catch (e) {
        if (e.status != 409 ||
            e.message !=
                'Email verification is required to link this Google account.') {
          rethrow;
        }
        await verifyGoogleEmailLink(credential.idToken, credential.email);
      }
    } on GoogleSignInException catch (e) {
      debugPrint('Google error code: ${e.code}');
      if (e.code != GoogleSignInExceptionCode.canceled) {
        showMessage('Google sign-in could not be completed. Try again.');
      }
    } on ApiException catch (e) {
      showMessage(e.message);
    } catch (e, stackTrace) {
      debugPrint('Unexpected Google sign-in error: ${e.runtimeType}');
      debugPrintStack(stackTrace: stackTrace);
      showMessage('Google sign-in could not be completed. Try again.');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> verifyGoogleEmailLink(String idToken, String googleEmail) async {
    await widget.store.api.request(
      'google/link/request',
      method: 'POST',
      data: {'id_token': idToken},
    );
    if (!mounted) return;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: false,
      backgroundColor: ConsumerColors.surface,
      constraints: const BoxConstraints(maxWidth: 520),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (_) => _GoogleEmailVerificationSheet(
        email: googleEmail,
        onResend: () async {
          await widget.store.api.request(
            'google/link/request',
            method: 'POST',
            data: {'id_token': idToken},
          );
        },
        onVerify: (verificationCode) => widget.store.authenticate(
          'google/link/verify',
          {'id_token': idToken, 'code': verificationCode},
          persistSession: remember,
        ),
      ),
    );
  }

  void setMode(bool create) => setState(() {
    signingUp = create;
    verifying = false;
    code.clear();
    passwordVisible = false;
  });

  Future<void> forgotPassword() => sheet(
    context,
    ForgotPasswordPanel(store: widget.store, initialEmail: email.text.trim()),
  );

  static const _accent = ConsumerColors.primary;
  static const _surface = ConsumerColors.surface;
  static const _text = ConsumerColors.mainText;
  static const _secondaryActionText = TextStyle(fontSize: 15);

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: _surface,
    body: Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
        child: LayoutBuilder(
          builder: (context, constraints) => SingleChildScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: constraints.maxHeight),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  hero(),
                  SafeArea(
                    top: false,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(18, 12, 18, 16),
                      child: AutofillGroup(child: panel()),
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

  Widget hero() {
    final top = MediaQuery.paddingOf(context).top;
    final minHeight =
        (MediaQuery.sizeOf(context).height * .30).clamp(172.0, 245.0) + top;
    return ConstrainedBox(
      constraints: BoxConstraints(minHeight: minHeight),
      child: Stack(
        fit: StackFit.passthrough,
        children: [
          Positioned.fill(
            child: Image.asset(
              'assets/images/consumer-hero.png',
              fit: BoxFit.cover,
              alignment: const Alignment(.48, 0),
              excludeFromSemantics: true,
            ),
          ),
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    ConsumerColors.lightOrange,
                    ConsumerColors.lightOrange.withValues(alpha: .96),
                    ConsumerColors.lightOrange.withValues(alpha: .5),
                    ConsumerColors.lightOrange.withValues(alpha: 0),
                  ],
                  stops: [0, .20, .53, .80],
                ),
              ),
            ),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(18, top + 14, 18, 26),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: Row(
                    children: [
                      Container(
                        width: 32,
                        height: 32,
                        padding: const EdgeInsets.all(7),
                        decoration: BoxDecoration(
                          color: ConsumerColors.primary,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: SvgPicture.asset(
                          'assets/icons/market-brand.svg',
                          key: const ValueKey('login-market-logo'),
                          theme: const SvgTheme(
                            currentColor: ConsumerColors.whiteButtonText,
                          ),
                          excludeFromSemantics: true,
                        ),
                      ),
                      const SizedBox(width: 9),
                      const Flexible(
                        child: Text.rich(
                          TextSpan(
                            children: [
                              TextSpan(text: 'Palengke '),
                              TextSpan(
                                text: 'IQ',
                                style: TextStyle(color: _accent),
                              ),
                            ],
                          ),
                          style: TextStyle(
                            color: _text,
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -.7,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const Padding(
                  padding: EdgeInsets.only(top: 16, right: 37),
                  child: Text.rich(
                    TextSpan(
                      children: [
                        TextSpan(text: 'A fresh start.\nA '),
                        TextSpan(
                          text: 'smarter',
                          style: TextStyle(
                            fontFamily: 'Georgia',
                            fontStyle: FontStyle.italic,
                            fontWeight: FontWeight.w400,
                            color: ConsumerColors.price,
                          ),
                        ),
                        TextSpan(text: ' market.'),
                      ],
                    ),
                    style: TextStyle(
                      color: ConsumerColors.mainText,
                      fontSize: 27,
                      height: 1.12,
                      fontWeight: FontWeight.w600,
                      letterSpacing: -1,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: -1,
            child: Container(
              height: 19,
              decoration: const BoxDecoration(
                color: _surface,
                borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget panel() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text(
        verifying
            ? 'Verify your email'
            : signingUp
            ? 'Create account'
            : 'Welcome back',
        style: const TextStyle(
          color: _text,
          fontSize: 29,
          fontWeight: FontWeight.w800,
          letterSpacing: -.7,
        ),
      ),
      const SizedBox(height: 12),
      if (verifying) ...[
        Text(
          'Enter the 6-digit code sent to ${email.text.trim()}. It expires after 10 minutes.',
          style: const TextStyle(fontSize: 16, height: 1.4),
        ),
        const SizedBox(height: 12),
        loginField(
          label: 'Verification code',
          controller: code,
          icon: Icons.pin_outlined,
          hint: '6-digit code',
          keyboardType: TextInputType.number,
          autofillHints: const [AutofillHints.oneTimeCode],
          inputFormatters: [
            FilteringTextInputFormatter.digitsOnly,
            LengthLimitingTextInputFormatter(6),
          ],
          onSubmitted: (_) => submit(),
        ),
        const SizedBox(height: 12),
        submitButton(),
        TextButton(
          onPressed: busy ? null : () => submit(resend: true),
          style: TextButton.styleFrom(textStyle: _secondaryActionText),
          child: const Text('Resend code'),
        ),
        TextButton(
          onPressed: busy ? null : () => setMode(true),
          style: TextButton.styleFrom(textStyle: _secondaryActionText),
          child: const Text('Back to account details'),
        ),
      ] else ...[
        if (signingUp) ...[
          loginField(
            label: 'Full name',
            controller: name,
            icon: Icons.person_outline,
            hint: 'Your full name',
            action: TextInputAction.next,
            autofillHints: const [AutofillHints.name],
          ),
          const SizedBox(height: 16),
        ],
        loginField(
          label: 'Email address',
          controller: email,
          icon: Icons.mail_outline,
          hint: 'Enter your email',
          keyboardType: TextInputType.emailAddress,
          action: TextInputAction.next,
          autofillHints: const [AutofillHints.email],
        ),
        const SizedBox(height: 10),
        loginField(
          label: 'Password',
          controller: password,
          icon: Icons.lock_outline,
          hint: signingUp ? 'At least 8 characters' : 'Enter your password',
          obscure: !passwordVisible,
          action: TextInputAction.done,
          autofillHints: [
            signingUp ? AutofillHints.newPassword : AutofillHints.password,
          ],
          onSubmitted: (_) => submit(),
          suffix: IconButton(
            onPressed: busy
                ? null
                : () => setState(() => passwordVisible = !passwordVisible),
            tooltip: passwordVisible ? 'Hide password' : 'Show password',
            icon: Icon(
              passwordVisible
                  ? Icons.visibility_off_outlined
                  : Icons.visibility_outlined,
              size: 20,
              color: ConsumerColors.secondaryText,
            ),
          ),
        ),
        const SizedBox(height: 4),
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            TextButton(
              onPressed: busy
                  ? null
                  : () => setState(() => remember = !remember),
              style: TextButton.styleFrom(
                foregroundColor: _text,
                padding: EdgeInsets.zero,
                minimumSize: const Size(40, 36),
                alignment: Alignment.centerLeft,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    remember ? Icons.check_box : Icons.check_box_outline_blank,
                    color: remember ? _accent : _text,
                    size: 21,
                    semanticLabel: remember ? 'Checked' : 'Unchecked',
                  ),
                  const SizedBox(width: 7),
                  const Flexible(
                    child: Text(
                      'Keep me signed in',
                      style: _secondaryActionText,
                    ),
                  ),
                ],
              ),
            ),
            if (!signingUp)
              TextButton(
                onPressed: busy ? null : forgotPassword,
                style: TextButton.styleFrom(
                  foregroundColor: _accent,
                  minimumSize: const Size(48, 48),
                ),
                child: const Text(
                  'Forgot password?',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
                ),
              ),
          ],
        ),
        const SizedBox(height: 8),
        submitButton(),
        const SizedBox(height: 12),
        if (!signingUp) ...[
          const Row(
            children: [
              Expanded(child: Divider()),
              Padding(
                padding: EdgeInsets.symmetric(horizontal: 8),
                child: Text('or', style: TextStyle(fontSize: 15)),
              ),
              Expanded(child: Divider()),
            ],
          ),
          const SizedBox(height: 6),
          OutlinedButton(
            onPressed: busy ? null : signInWithGoogle,
            style: OutlinedButton.styleFrom(
              minimumSize: const Size.fromHeight(40),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(9),
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                SvgPicture.asset(
                  'assets/icons/google-sign-in.svg',
                  width: 19,
                  height: 19,
                  excludeFromSemantics: true,
                ),
                const SizedBox(width: 10),
                const Flexible(
                  child: Text(
                    'Continue with Google',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
          ),
        ],
        TextButton(
          onPressed: busy ? null : () => setMode(!signingUp),
          style: TextButton.styleFrom(textStyle: _secondaryActionText),
          child: signingUp
              ? const Text('Back to sign in')
              : const Text.rich(
                  TextSpan(
                    style: TextStyle(color: _text),
                    children: [
                      TextSpan(text: 'New to Palengke IQ? '),
                      TextSpan(
                        text: 'Create account',
                        style: TextStyle(
                          color: _accent,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                  textAlign: TextAlign.center,
                ),
        ),
        TextButton(
          onPressed: busy ? null : widget.onGuest,
          style: TextButton.styleFrom(
            foregroundColor: _text,
            textStyle: _secondaryActionText,
          ),
          child: const Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Flexible(
                child: Text('Continue as guest', textAlign: TextAlign.center),
              ),
              SizedBox(width: 8),
              Icon(Icons.arrow_forward_rounded, size: 16),
            ],
          ),
        ),
      ],
    ],
  );

  Widget loginField({
    required String label,
    required TextEditingController controller,
    required IconData icon,
    required String hint,
    bool obscure = false,
    TextInputType? keyboardType,
    TextInputAction? action,
    ValueChanged<String>? onSubmitted,
    Iterable<String>? autofillHints,
    Widget? suffix,
    List<TextInputFormatter>? inputFormatters,
  }) {
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(9),
      borderSide: const BorderSide(color: ConsumerColors.divider),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            color: ConsumerColors.mainText,
            fontSize: 15,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 7),
        TextField(
          controller: controller,
          inputFormatters: inputFormatters,
          enabled: !busy,
          obscureText: obscure,
          autocorrect: false,
          enableSuggestions: controller == name,
          keyboardType: keyboardType,
          textInputAction: action,
          autofillHints: autofillHints,
          onSubmitted: onSubmitted,
          style: const TextStyle(fontSize: 16, color: _text),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: const TextStyle(
              fontSize: 16,
              color: ConsumerColors.secondaryText,
            ),
            prefixIcon: Icon(
              icon,
              size: 19,
              color: ConsumerColors.secondaryText,
            ),
            suffixIcon: suffix,
            filled: true,
            fillColor: surfaceColor,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 10,
            ),
            border: border,
            enabledBorder: border,
            focusedBorder: border.copyWith(
              borderSide: const BorderSide(color: _accent, width: 1.5),
            ),
          ),
        ),
      ],
    );
  }

  Widget submitButton() => FilledButton(
    onPressed: busy ? null : submit,
    style: FilledButton.styleFrom(
      minimumSize: const Size.fromHeight(42),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
    ),
    child: busy
        ? const SizedBox(
            width: 18,
            height: 18,
            child: CircularProgressIndicator(strokeWidth: 2, color: _accent),
          )
        : Text(
            verifying
                ? 'Verify and create account'
                : signingUp
                ? 'Create account'
                : 'Sign in',
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
          ),
  );
}

class _GoogleEmailVerificationSheet extends StatefulWidget {
  const _GoogleEmailVerificationSheet({
    required this.email,
    required this.onResend,
    required this.onVerify,
  });

  final String email;
  final Future<void> Function() onResend;
  final Future<void> Function(String code) onVerify;

  @override
  State<_GoogleEmailVerificationSheet> createState() =>
      _GoogleEmailVerificationSheetState();
}

class _GoogleEmailVerificationSheetState
    extends State<_GoogleEmailVerificationSheet> {
  static const _resendWait = 60;
  final _digits = List.generate(6, (_) => TextEditingController());
  final _focusNodes = List.generate(6, (_) => FocusNode());
  Timer? _resendTimer;
  int _secondsUntilResend = _resendWait;
  bool _verifying = false;
  bool _resending = false;
  String? _error;

  String get _code => _digits.map((field) => field.text).join();

  @override
  void initState() {
    super.initState();
    _runTimer();
  }

  @override
  void dispose() {
    _resendTimer?.cancel();
    for (final controller in _digits) {
      controller.dispose();
    }
    for (final node in _focusNodes) {
      node.dispose();
    }
    super.dispose();
  }

  String _maskedEmail(String value) {
    final at = value.lastIndexOf('@');
    if (at <= 0 || at == value.length - 1) return 'your email address';
    final local = value.substring(0, at);
    final masked = local.length > 1
        ? '${local[0]}***${local[local.length - 1]}'
        : '${local[0]}***';
    return '$masked${value.substring(at)}';
  }

  void _runTimer() {
    _resendTimer?.cancel();
    if (_secondsUntilResend <= 0) return;
    _resendTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      setState(() {
        if (_secondsUntilResend > 0) _secondsUntilResend--;
      });
      if (_secondsUntilResend == 0) timer.cancel();
    });
  }

  void _startTimer([int seconds = _resendWait]) {
    _resendTimer?.cancel();
    setState(() => _secondsUntilResend = seconds);
    _runTimer();
  }

  void _changeDigit(int index, String value) {
    final digits = value.replaceAll(RegExp(r'\D'), '');
    if (digits.length > 1) {
      final chars = digits.split('');
      for (var i = 0; i < _digits.length; i++) {
        _digits[i].text = i < chars.length ? chars[i] : '';
      }
      if (chars.length >= _digits.length) {
        FocusScope.of(context).unfocus();
      } else {
        final next = chars.length.clamp(0, _focusNodes.length - 1).toInt();
        _focusNodes[next].requestFocus();
      }
    } else {
      _digits[index].text = digits;
      if (digits.isNotEmpty && index < _focusNodes.length - 1) {
        _focusNodes[index + 1].requestFocus();
      } else if (digits.isEmpty && index > 0) {
        _focusNodes[index - 1].requestFocus();
      }
    }
    setState(() => _error = null);
  }

  Future<void> _verify() async {
    if (_verifying || _resending) return;
    if (!RegExp(r'^\d{6}$').hasMatch(_code)) {
      setState(() => _error = 'Enter all 6 digits to continue.');
      return;
    }
    setState(() {
      _verifying = true;
      _error = null;
    });
    try {
      await widget.onVerify(_code);
      if (mounted) Navigator.of(context).pop();
    } on ApiException catch (exception) {
      if (mounted) setState(() => _error = exception.message);
    } catch (_) {
      if (mounted) {
        setState(
          () => _error =
              'Could not verify the code. Check your connection and try again.',
        );
      }
    } finally {
      if (mounted) setState(() => _verifying = false);
    }
  }

  Future<void> _resend() async {
    if (_resending || _verifying || _secondsUntilResend > 0) return;
    setState(() {
      _resending = true;
      _error = null;
    });
    try {
      await widget.onResend();
      if (!mounted) return;
      for (final field in _digits) {
        field.clear();
      }
      _focusNodes.first.requestFocus();
      _startTimer();
    } on ApiException catch (exception) {
      final match = RegExp(r'(\d+)\s+seconds?').firstMatch(exception.message);
      final wait = int.tryParse(match?.group(1) ?? '');
      if (mounted) {
        if (wait != null && wait > 0) _startTimer(wait);
        setState(() => _error = exception.message);
      }
    } catch (_) {
      if (mounted) {
        setState(
          () => _error =
              'Could not resend the code. Check your connection and try again.',
        );
      }
    } finally {
      if (mounted) setState(() => _resending = false);
    }
  }

  Widget _digitBox(int index) => Expanded(
    child: Padding(
      padding: EdgeInsets.only(right: index == 5 ? 0 : 8),
      child: AnimatedBuilder(
        animation: _focusNodes[index],
        builder: (context, _) => Container(
          height: 62,
          decoration: BoxDecoration(
            color: ConsumerColors.surface,
            borderRadius: BorderRadius.circular(13),
            border: Border.all(
              color:
                  _focusNodes[index].hasFocus || (index == 0 && _code.isEmpty)
                  ? ConsumerColors.primary
                  : ConsumerColors.divider,
              width:
                  _focusNodes[index].hasFocus || (index == 0 && _code.isEmpty)
                  ? 1.7
                  : 1.2,
            ),
          ),
          child: TextField(
            controller: _digits[index],
            focusNode: _focusNodes[index],
            keyboardType: TextInputType.number,
            textInputAction: index == 5
                ? TextInputAction.done
                : TextInputAction.next,
            textAlign: TextAlign.center,
            autofillHints: index == 0
                ? const [AutofillHints.oneTimeCode]
                : null,
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(6),
            ],
            style: const TextStyle(
              color: ConsumerColors.mainText,
              fontSize: 23,
              fontWeight: FontWeight.w500,
            ),
            decoration: const InputDecoration(
              counterText: '',
              border: InputBorder.none,
              enabledBorder: InputBorder.none,
              focusedBorder: InputBorder.none,
              contentPadding: EdgeInsets.zero,
              filled: false,
            ),
            onChanged: (value) => _changeDigit(index, value),
            onSubmitted: index == 5 ? (_) => unawaited(_verify()) : null,
          ),
        ),
      ),
    ),
  );

  Widget _resendButton() => TextButton(
    onPressed: _secondsUntilResend == 0 && !_resending && !_verifying
        ? _resend
        : null,
    style: TextButton.styleFrom(
      foregroundColor: ConsumerColors.primary,
      disabledForegroundColor: ConsumerColors.secondaryText,
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
      minimumSize: const Size(0, 44),
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
    ),
    child: Text(
      _resending
          ? 'Sending…'
          : _secondsUntilResend > 0
          ? 'Resend code in ${_secondsUntilResend}s'
          : 'Resend code',
      maxLines: 1,
      style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
    ),
  );

  Widget _cancelButton() => TextButton(
    onPressed: _verifying || _resending
        ? null
        : () => Navigator.of(context).pop(),
    style: TextButton.styleFrom(
      foregroundColor: ConsumerColors.primary,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      minimumSize: const Size(48, 44),
    ),
    child: const Text('Cancel', style: TextStyle(fontSize: 15)),
  );

  Widget _verifyButton({bool expand = false}) => SizedBox(
    width: expand ? double.infinity : null,
    child: FilledButton(
      onPressed: _verifying || _resending ? null : _verify,
      style: FilledButton.styleFrom(
        minimumSize: const Size(0, 50),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      child: _verifying
          ? const SizedBox(
              width: 19,
              height: 19,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: ConsumerColors.whiteButtonText,
              ),
            )
          : const Text(
              'Verify and continue',
              maxLines: 1,
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
            ),
    ),
  );

  Widget _actions({required bool compact}) {
    if (compact) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(child: _resendButton()),
              const SizedBox(
                height: 24,
                child: VerticalDivider(color: ConsumerColors.divider, width: 1),
              ),
              _cancelButton(),
            ],
          ),
          const SizedBox(height: 8),
          _verifyButton(expand: true),
        ],
      );
    }
    return Row(
      children: [
        Expanded(flex: 3, child: _resendButton()),
        const SizedBox(
          height: 24,
          child: VerticalDivider(color: ConsumerColors.divider, width: 1),
        ),
        _cancelButton(),
        const SizedBox(width: 8),
        Expanded(flex: 4, child: _verifyButton(expand: true)),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final compact = MediaQuery.sizeOf(context).width < 460;
    return SafeArea(
      top: false,
      child: AnimatedPadding(
        duration: const Duration(milliseconds: 180),
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 26, 24, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'Verify your email',
                  style: TextStyle(
                    color: ConsumerColors.mainText,
                    fontSize: 30,
                    height: 1.1,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -.9,
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Enter the 6-digit code sent to',
                  style: TextStyle(
                    color: ConsumerColors.mainText,
                    fontSize: 19,
                    height: 1.25,
                  ),
                ),
                const SizedBox(height: 2),
                Row(
                  children: [
                    const Icon(
                      Icons.mail_outline_rounded,
                      color: ConsumerColors.mainText,
                      size: 23,
                    ),
                    const SizedBox(width: 10),
                    Flexible(
                      child: Text(
                        _maskedEmail(widget.email),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: ConsumerColors.mainText,
                          fontSize: 19,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 28),
                Row(children: List.generate(6, _digitBox)),
                const SizedBox(height: 18),
                Row(
                  children: [
                    const Icon(
                      Icons.schedule_rounded,
                      color: ConsumerColors.secondaryText,
                      size: 21,
                    ),
                    const SizedBox(width: 7),
                    Expanded(
                      child: Text.rich(
                        TextSpan(
                          style: const TextStyle(
                            color: ConsumerColors.mainText,
                            fontSize: 16,
                            height: 1.3,
                          ),
                          children: [
                            const TextSpan(text: 'The code expires in '),
                            const TextSpan(
                              text: '10 minutes.',
                              style: TextStyle(
                                color: ConsumerColors.price,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 13,
                  ),
                  decoration: BoxDecoration(
                    color: ConsumerColors.lightOrange,
                    borderRadius: BorderRadius.circular(13),
                  ),
                  child: const Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.info_outline_rounded,
                        color: ConsumerColors.primary,
                        size: 24,
                      ),
                      SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'Didn’t receive the code? Check your Spam or Junk folder in your email.',
                          style: TextStyle(
                            color: ConsumerColors.mainText,
                            fontSize: 15,
                            height: 1.35,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                if (_error != null) ...[
                  const SizedBox(height: 12),
                  Text(
                    _error!,
                    style: const TextStyle(
                      color: ConsumerColors.soldOut,
                      fontSize: 13,
                      height: 1.35,
                    ),
                  ),
                ],
                const SizedBox(height: 24),
                _actions(compact: compact),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
