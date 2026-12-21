import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../app/consumer_theme.dart';

import '../../core/network/api_client.dart';
import '../../core/state/consumer_store.dart';
import '../../core/widgets/consumer_ui.dart';
import 'account_screens.dart';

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
  bool signingUp = false;
  bool passwordVisible = false;
  bool remember = false;
  bool busy = false;

  @override
  void dispose() {
    email.dispose();
    password.dispose();
    name.dispose();
    super.dispose();
  }

  void showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message, style: type(9, color: surfaceColor)),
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
    if (password.text.length < 8) {
      return 'Password must contain at least 8 characters.';
    }
    if (signingUp &&
        (!RegExp(r'[A-Za-z]').hasMatch(password.text) ||
            !RegExp(r'\d').hasMatch(password.text))) {
      return 'Use a password with letters and numbers.';
    }
    return null;
  }

  Future<void> submit() async {
    if (busy) return;
    final validation = validate();
    if (validation != null) {
      showMessage(validation);
      return;
    }
    setState(() => busy = true);
    try {
      await widget.store.authenticate(signingUp ? 'register' : 'login', {
        if (signingUp) 'name': name.text.trim(),
        'email': email.text.trim(),
        'password': password.text,
        if (signingUp) 'password_confirmation': password.text,
      }, persistSession: remember);
    } on ApiException catch (e) {
      showMessage(e.message);
    } catch (_) {
      showMessage('Unable to sign in. Please try again.');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  void setMode(bool create) => setState(() {
    signingUp = create;
    passwordVisible = false;
  });

  Future<void> forgotPassword() => sheet(
    context,
    AuthPanel(store: widget.store, initialMode: 'forgot-password'),
  );


  static const _accent = ConsumerColors.primary;
  static const _surface = ConsumerColors.backgroundColor;
  static const _text = ConsumerColors.mainText;
  static const _secondary = ConsumerColors.secondaryText;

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
                      padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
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
    final textScale = MediaQuery.textScalerOf(context).scale(27) / 27;
    final height = (MediaQuery.sizeOf(context).height * .30)
        .clamp(224.0, 276.0) + top +
        (textScale - 1).clamp(0.0, 2.0) * 160;
    return SizedBox(
      height: height,
      child: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset(
            'assets/images/consumer-hero.png',
            fit: BoxFit.cover,
            alignment: const Alignment(.48, 0),
            excludeFromSemantics: true,
          ),
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  ConsumerColors.backgroundColor,
                  ConsumerColors.backgroundColor.withValues(alpha: .96),
                  ConsumerColors.backgroundColor.withValues(alpha: .5),
                  ConsumerColors.backgroundColor.withValues(alpha: 0),
                ],
                stops: [0, .20, .53, .80],
              ),
            ),
          ),
          Positioned(
            top: top + 22,
            left: 24,
            right: 24,
            child: Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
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
                    TextSpan(children: [
                      TextSpan(text: 'Palengke '),
                      TextSpan(
                        text: 'IQ',
                        style: TextStyle(color: _accent),
                      ),
                    ]),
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
          const Positioned(
            left: 24,
            right: 80,
            bottom: 36,
            child: Text.rich(
              TextSpan(children: [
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
              ]),
              style: TextStyle(
                color: ConsumerColors.mainText,
                fontSize: 27,
                height: 1.12,
                fontWeight: FontWeight.w600,
                letterSpacing: -1,
              ),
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
                borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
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
      Center(
        child: Container(
          width: 32,
          height: 3,
          decoration: BoxDecoration(
            color: ConsumerColors.divider,
            borderRadius: BorderRadius.circular(3),
          ),
        ),
      ),
      const SizedBox(height: 20),
      Text(
        signingUp ? 'Your market journey starts here.' : 'Good to see you.',
        style: const TextStyle(
          color: _text,
          fontSize: 29,
          height: 1.16,
          fontWeight: FontWeight.w700,
          letterSpacing: -1.1,
        ),
      ),
      const SizedBox(height: 8),
      Text(
        signingUp
            ? 'Create an account to save your favorite vendors and market updates.'
            : 'Sign in to plan your next market visit.',
        style: const TextStyle(
          color: _secondary,
          fontSize: 13,
          height: 1.65,
        ),
      ),
      const SizedBox(height: 24),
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
        hint: 'Your email address',
        keyboardType: TextInputType.emailAddress,
        action: TextInputAction.next,
        autofillHints: const [AutofillHints.email],
      ),
      const SizedBox(height: 16),
      loginField(
        label: 'Password',
        controller: password,
        icon: Icons.lock_outline,
        hint: signingUp ? 'At least 8 characters' : 'Your password',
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
            onPressed: busy ? null : () => setState(() => remember = !remember),
            style: TextButton.styleFrom(
              foregroundColor: _secondary,
              padding: EdgeInsets.zero,
              minimumSize: const Size(48, 48),
              alignment: Alignment.centerLeft,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  remember ? Icons.check_box : Icons.check_box_outline_blank,
                  color: remember ? _accent : _secondary,
                  size: 21,
                  semanticLabel: remember ? 'Checked' : 'Unchecked',
                ),
                const SizedBox(width: 7),
                const Flexible(
                  child: Text(
                    'Keep me signed in',
                    style: TextStyle(fontSize: 12),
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
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
              ),
            ),
        ],
      ),
      const SizedBox(height: 8),
      submitButton(),
      const SizedBox(height: 12),
      OutlinedButton(
        onPressed: busy ? null : () => setMode(!signingUp),
        style: OutlinedButton.styleFrom(
          foregroundColor: ConsumerColors.mainText,
          backgroundColor: surfaceColor,
          minimumSize: const Size.fromHeight(52),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
          side: const BorderSide(color: ConsumerColors.divider),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Flexible(
              child: Text(
                signingUp ? 'Back to sign in' : 'Create consumer account',
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
              ),
            ),
            const SizedBox(width: 10),
            const Icon(Icons.arrow_forward_rounded, size: 16),
          ],
        ),
      ),
      const SizedBox(height: 16),
      const Row(
        children: [
          Expanded(child: Divider(color: ConsumerColors.divider)),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 12),
            child: Text(
              'or explore first',
              style: TextStyle(color: _secondary, fontSize: 12),
            ),
          ),
          Expanded(child: Divider(color: ConsumerColors.divider)),
        ],
      ),
      TextButton(
        onPressed: busy ? null : widget.onGuest,
        style: TextButton.styleFrom(
          foregroundColor: _accent,
          minimumSize: const Size.fromHeight(48),
        ),
        child: const Text(
          'Continue browsing as guest',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
        ),
      ),
      const SizedBox(height: 8),
      const Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.info_outline, size: 15, color: _secondary),
          SizedBox(width: 8),
          Expanded(
            child: Text(
              'Compare posted prices and find stalls without an account. '
              'Sign in to save your favorite vendors.',
              style: TextStyle(color: _secondary, fontSize: 12, height: 1.6),
            ),
          ),
        ],
      ),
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
  }) {
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(color: ConsumerColors.divider),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text.rich(
          TextSpan(children: [
            TextSpan(text: label),
            const TextSpan(text: ' *', style: TextStyle(color: _accent)),
          ]),
          style: const TextStyle(
            color: ConsumerColors.mainText,
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 7),
        TextField(
          controller: controller,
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
            hintStyle: const TextStyle(fontSize: 16, color: ConsumerColors.secondaryText),
            prefixIcon: Icon(icon, size: 19, color: ConsumerColors.secondaryText),
            suffixIcon: suffix,
            filled: true,
            fillColor: surfaceColor,
            contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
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

  Widget submitButton() => DecoratedBox(
    decoration: BoxDecoration(
      gradient: const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [ConsumerColors.primary, ConsumerColors.primary],
      ),
      borderRadius: BorderRadius.circular(17),
      boxShadow: const [
        BoxShadow(
          color: ConsumerColors.shadow,
          blurRadius: 16,
          offset: Offset(0, 7),
        ),
      ],
    ),
    child: FilledButton(
      onPressed: busy ? null : submit,
      style: FilledButton.styleFrom(
        backgroundColor: Colors.transparent,
        disabledBackgroundColor: Colors.transparent,
        foregroundColor: surfaceColor,
        minimumSize: const Size.fromHeight(56),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(17)),
      ),
      child: busy
          ? const SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(strokeWidth: 2, color: surfaceColor),
            )
          : Row(
              children: [
                Expanded(
                  child: Text(
                    signingUp ? 'Create account' : 'Sign in',
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
                  ),
                ),
                const Icon(Icons.arrow_forward_rounded, size: 18),
              ],
            ),
    ),
  );
}
