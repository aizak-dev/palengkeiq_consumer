import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/models/market.dart';
import '../../core/network/api_client.dart';
import '../../core/state/consumer_store.dart';
import '../../core/widgets/consumer_ui.dart';
import '../market/vendor_screen.dart';
import '../market/market_widgets.dart';
import 'password_forms.dart';

class AccountScreen extends StatelessWidget {
  final ConsumerStore store;
  final VoidCallback onFavorites;
  final VoidCallback? onGuestSignIn;
  final Future<void> Function()? onGuestSignOut;

  const AccountScreen({
    super.key,
    required this.store,
    required this.onFavorites,
    this.onGuestSignIn,
    this.onGuestSignOut,
  });

  @override
  Widget build(BuildContext context) {
    final s = store;

    return ListView(
      key: const PageStorageKey('account-scroll'),
      padding: consumerPageInsets,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Account',
                style: type(22, weight: FontWeight.w800, height: 1.1),
              ),
            ),
            IconButton(
              tooltip: 'Open notifications',
              onPressed: () => NotificationsPanel.open(
                context,
                s,
                onSignIn: onGuestSignIn,
              ),
              icon: const Icon(
                Icons.notifications_none_rounded,
                size: 21,
                color: muted,
              ),
            ),
            IconButton(
              tooltip: s.signedIn ? 'Sign out' : 'Exit guest mode',
              onPressed: () {
                if (s.signedIn) {
                  attempt(context, s.signOut);
                } else if (onGuestSignOut != null) {
                  attempt(context, onGuestSignOut!);
                }
              },
              icon: const Icon(
                Icons.logout_rounded,
                size: 21,
                color: muted,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Center(
          child: Column(
            children: [
              accountAvatar(s),
              const SizedBox(height: 6),
              Wrap(
                alignment: WrapAlignment.center,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 6,
                children: [
                  Text(
                    s.signedIn ? value(s.user?['name'], 'Consumer') : 'Guest consumer',
                    textAlign: TextAlign.center,
                    style: type(21, weight: FontWeight.w800),
                  ),
                  if (s.signedIn)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                      decoration: BoxDecoration(
                        color: availableBackground,
                        borderRadius: BorderRadius.circular(99),
                      ),
                      child: Text(
                        'Active',
                        style: type(12, color: availableColor, weight: FontWeight.w700),
                      ),
                    ),
                ],
              ),
              Text(
                s.signedIn
                    ? value(s.user?['email'], 'Email not provided')
                    : 'Sign in to save vendors',
                textAlign: TextAlign.center,
                style: type(14, color: muted),
              ),
              const SizedBox(height: 4),
              FilledButton.icon(
                onPressed: s.signedIn
                    ? () => sheet(context, ProfilePanel(store: s))
                    : onGuestSignIn,
                style: FilledButton.styleFrom(
                  backgroundColor: orange,
                  foregroundColor: surfaceColor,
                  shape: const StadiumBorder(),
                  minimumSize: const Size(0, 40),
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                ),
                icon: Icon(
                  s.signedIn ? Icons.edit_outlined : Icons.login_rounded,
                  size: 18,
                ),
                label: Text(
                  s.signedIn ? 'Edit profile' : 'Sign in',
                  style: type(14, color: surfaceColor, weight: FontWeight.w700),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        accountSection('My activity', [
          setting('heart', 'Saved vendors', null, onFavorites),
          setting(
            'clock',
            'Recently viewed vendors',
            null,
            () => sheet(
              context,
              _RecentlyViewedVendors(store: s),
                          ),
          ),
          setting(
            'check',
            'My reports',
            null,
            () => sheet(
              context,
              ReportsPanel(store: s, onSignIn: onGuestSignIn),
                          ),
            divider: false,
          ),
        ]),
        const SizedBox(height: 12),
        accountSection('Settings', [
          setting(
            'bell',
            'Notifications',
            null,
            () => NotificationsPanel.open(
              context,
              s,
              onSignIn: onGuestSignIn,
            ),
          ),
          setting(
            'lock',
            'Password & security',
            null,
            () {
              if (s.signedIn) {
                sheet(context, PasswordSecurityPanel(store: s));
              } else if (onGuestSignIn != null) {
                onGuestSignIn!();
              } else {
                sheet(context, AuthPanel(store: s));
              }
            },
          ),
          setting(
            'shield',
            'Privacy and local data',
            null,
            () => sheet(context, PrivacyPanel(store: s)),
            divider: false,
          ),
        ]),
        const SizedBox(height: 12),
        accountSection('About', [
          setting(
            'shield',
            'About Palengke IQ',
            'Prices are for reference. Buy and negotiate at the stall.',
            () => sheet(context, const AboutPanel()),
            divider: false,
          ),
        ]),
      ],
    );
  }

  Widget accountSection(String title, List<Widget> rows) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text(title, style: type(16, weight: FontWeight.w800)),
      const SizedBox(height: 6),
      Panel(padding: 4, radius: 14, child: Column(children: rows)),
    ],
  );

  Widget accountAvatar(ConsumerStore s) {
    const fallback = DefaultProfileAvatar(size: 84);
    final encoded = s.user?['photo_base64'];
    if (encoded is String && encoded.isNotEmpty) {
      try {
        return ClipOval(
          child: Image.memory(
            base64Decode(encoded),
            width: 84,
            height: 84,
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) => fallback,
          ),
        );
      } on FormatException {
        return fallback;
      }
    }
    return fallback;
  }

  Widget setting(
    String icon,
    String title,
    String? subtitle,
    VoidCallback tap, {
    bool divider = true,
  }) => Column(
    children: [
      Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: tap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
            child: Row(
              children: [
                Container(
                  width: 34,
                  height: 34,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: orangeLight,
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: Glyph(icon, size: 20),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: type(13, weight: FontWeight.w800),
                      ),
                      if (subtitle != null) ...[
                        const SizedBox(height: 1),
                        Text(subtitle, style: type(12, color: muted)),
                      ],
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right_rounded, size: 19, color: muted),
              ],
            ),
          ),
        ),
      ),
      if (divider) const Divider(height: 1, indent: 48, endIndent: 0),
    ],
  );
}

class _RecentlyViewedVendors extends StatelessWidget {
  final ConsumerStore store;

  const _RecentlyViewedVendors({required this.store});

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: store,
    builder: (context, _) {
      final vendors = store.recent.map(store.vendor).whereType<Vendor>();
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Heading.page('Recently viewed vendors'),
          const SizedBox(height: 14),
          if (vendors.isEmpty)
            const Empty(
              'No recently viewed vendors',
              'Open a vendor profile to see it here.',
            ),
          for (final vendor in vendors) _vendorCard(context, vendor),
        ],
      );
    },
  );

  Widget _vendorCard(BuildContext context, Vendor vendor) {
    final stall = vendor.stallNumber;
    final details = [
      ?optionalValue(vendor.data['category']),
      if (stall.isNotEmpty)
        stall.toLowerCase().startsWith('stall ') ? stall : 'Stall $stall',
    ].join(' · ');

    return Panel(
      padding: 0,
      radius: 14,
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        leading: Container(
          width: 48,
          height: 48,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: orangeLight,
            borderRadius: BorderRadius.circular(10),
          ),
          child: const Glyph('stall', size: 29),
        ),
        title: Text(vendor.name, style: type(17, weight: FontWeight.w800)),
        subtitle: details.isEmpty ? null : Text(details, style: type(14, color: muted)),
        trailing: const Icon(Icons.chevron_right_rounded, color: ink),
        onTap: () => openVendor(context, store, vendor),
      ),
    );
  }
}

class DefaultProfileAvatar extends StatelessWidget {
  final double size;

  const DefaultProfileAvatar({super.key, required this.size});

  @override
  Widget build(BuildContext context) => Icon(
    Icons.account_circle,
    size: size,
    color: muted,
  );
}

class AuthPanel extends StatefulWidget {
  final ConsumerStore store;
  final String initialMode;
  final String? initialEmail;
  const AuthPanel({
    super.key,
    required this.store,
    this.initialMode = 'login',
    this.initialEmail,
  });
  @override
  State<AuthPanel> createState() => _AuthPanelState();
}

class _AuthPanelState extends State<AuthPanel> {
  late String mode = widget.initialMode;
  bool busy = false;
  bool verifyingRegistration = false;
  String? error, message;
  final key = GlobalKey<FormState>();
  final name = TextEditingController(),
      email = TextEditingController(),
      password = TextEditingController(),
      confirm = TextEditingController(),
      token = TextEditingController();

  @override
  void initState() {
    super.initState();
    email.text = widget.initialEmail ?? '';
  }

  @override
  void dispose() {
    for (final c in [name, email, password, confirm, token]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> submit({bool resend = false}) async {
    if (busy || (!resend && !key.currentState!.validate())) return;
    setState(() {
      busy = true;
      error = null;
      message = null;
    });
    try {
      final data = {
        'name': name.text.trim(),
        'email': email.text.trim(),
        'password': password.text,
        'password_confirmation': confirm.text,
        'token': token.text.trim(),
      };
      if (mode == 'register' && (!verifyingRegistration || resend)) {
        await widget.store.api.request('register', method: 'POST', data: data);
        if (mounted) {
          token.clear();
          setState(() {
            verifyingRegistration = true;
            message = 'Check your email for a 6-digit code. It expires in 10 minutes.';
          });
        }
      } else if (mode == 'login' || mode == 'register') {
        await widget.store.authenticate(
          mode == 'register' ? 'register/verify' : 'login',
          {...data, if (verifyingRegistration) 'code': token.text.trim()},
        );
        if (mounted) Navigator.pop(context);
      } else {
        final result = await widget.store.api.request(
          mode,
          method: 'POST',
          data: data,
        );
        if (mode == 'reset-password' && widget.store.signedIn) {
          await widget.store.expireSession();
        }
        if (mounted) {
          setState(() {
            if (mode == 'reset-password') {
              mode = 'login';
              password.clear();
              confirm.clear();
              token.clear();
            }
            message = value(result['message'], 'Request completed.');
          });
        }
      }
    } on ApiException catch (e) {
      if (mounted) setState(() => error = e.message);
    } catch (_) {
      if (mounted) setState(() => error = 'Unable to complete your request. Please try again.');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Form(
    key: key,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Heading(
          'Optional consumer account',
          switch (mode) {
            'register' => 'Create consumer account',
            'forgot-password' => 'Password recovery',
            'reset-password' => 'Reset password',
            _ => 'Save favorites and preferences',
          },
          copy: 'You do not need an account to browse commodities, compare posted prices, or locate stalls.',
        ),
        const SizedBox(height: 16),
        if (mode == 'register' && !verifyingRegistration)
          field('Full name', name, validator: validateName),
        if (!verifyingRegistration)
          field('Email address', email, validator: validateEmail, email: true),
        if (verifyingRegistration)
          field(
            '6-digit verification code',
            token,
            validator: (value) => RegExp(r'^\d{6}$').hasMatch(value?.trim() ?? '')
                ? null
                : 'Enter the 6-digit code',
          ),
        if (mode == 'reset-password')
          field(
            'Recovery token from email',
            token,
            validator: (v) => v == null || v.trim().isEmpty
                ? 'Enter the recovery token'
                : null,
          ),
        if (mode != 'forgot-password')
          field(
            'Password',
            password,
            secret: true,
            validator: (v) {
              if (v == null || v.isEmpty) return 'Enter your password';
              if (mode != 'login' &&
                  (v.length < 8 ||
                      !RegExp(r'[A-Za-z]').hasMatch(v) ||
                      !RegExp(r'\d').hasMatch(v))) {
                return 'Use at least 8 characters with letters and numbers';
              }
              return null;
            },
          ),
        if (mode == 'register' || mode == 'reset-password')
          field(
            'Confirm password',
            confirm,
            secret: true,
            validator: (v) =>
                v != password.text ? 'Passwords do not match' : null,
          ),
        if (error != null) Text(error!, style: type(11, color: soldOutColor)),
        if (message != null) Note(message!),
        Primary(
          busy
              ? 'Please wait…'
              : switch (mode) {
                  'register' => 'Create account',
                  'forgot-password' => 'Request recovery email',
                  'reset-password' => 'Reset password',
                  _ => 'Sign in',
                },
          busy ? null : submit,
        ),
        Wrap(
          alignment: WrapAlignment.center,
          children: [
            for (final item in [
              ('login', 'Sign in'),
              ('register', 'Create account'),
            ])
              if (item.$1 != mode)
                TextButton(
                  onPressed: busy
                      ? null
                      : () => setState(() {
                          mode = item.$1;
                          error = null;
                          message = null;
                        }),
                  child: Text(item.$2),
                ),
            if (mode == 'login')
              TextButton(
                onPressed: busy
                    ? null
                    : () => sheet(
                        context,
                        ForgotPasswordPanel(
                          store: widget.store,
                          initialEmail: email.text.trim(),
                        ),
                                              ),
                child: const Text('Forgot password?'),
              ),
          ],
        ),
        if (mode == 'forgot-password')
          const Note(
            'Recovery email requires the server mail service. Request confirmation does not confirm email delivery.',
          ),
      ],
    ),
  );
}

String? validateName(String? v) => v == null || v.trim().length < 2
    ? 'Enter your name (at least 2 characters)'
    : v.trim().length > 255
    ? 'Name is too long'
    : null;
String? validateEmail(String? v) =>
    v == null || !RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(v.trim())
    ? 'Enter a valid email address'
    : v.length > 255
    ? 'Email is too long'
    : null;
Widget field(
  String label,
  TextEditingController controller, {
  String? Function(String?)? validator,
  bool secret = false,
  bool email = false,
  int lines = 1,
}) => Padding(
  padding: const EdgeInsets.only(bottom: 12),
  child: TextFormField(
    controller: controller,
    validator: validator,
    obscureText: secret,
    maxLines: lines,
    keyboardType: email
        ? TextInputType.emailAddress
        : lines > 1
        ? TextInputType.multiline
        : TextInputType.text,
    autocorrect: !secret,
    enableSuggestions: !secret,
    style: type(12),
    decoration: InputDecoration(labelText: label, labelStyle: type(11)),
  ),
);

class ProfilePanel extends StatefulWidget {
  final ConsumerStore store;
  const ProfilePanel({super.key, required this.store});
  @override
  State<ProfilePanel> createState() => _ProfilePanelState();
}

class _ProfilePanelState extends State<ProfilePanel> {
  final key = GlobalKey<FormState>();
  late final TextEditingController name, email;
  String? photo;
  bool busy = false;
  String? error;
  @override
  void initState() {
    super.initState();
    final profile = widget.store.user;
    name = TextEditingController(text: profile?['name'] ?? '');
    email = TextEditingController(text: profile?['email'] ?? '');
    photo = profile?['photo_base64'];
  }

  @override
  void dispose() {
    name.dispose();
    email.dispose();
    super.dispose();
  }

  Future<void> pick() async {
    try {
      final file = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 1024,
        maxHeight: 1024,
        imageQuality: 80,
      );
      if (file == null) return;
      final bytes = await file.readAsBytes();
      if (bytes.length > 2 * 1024 * 1024) {
        throw Exception('Choose a photo smaller than 2 MB.');
      }
      if (mounted) setState(() => photo = base64Encode(bytes));
    } catch (e) {
      if (mounted) setState(() => error = 'Photo selection failed: $e');
    }
  }

  Future<void> save() async {
    if (busy || !key.currentState!.validate()) return;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await widget.store.saveProfile({
        'name': name.text.trim(),
        'photo_base64': photo,
      });
      if (mounted) Navigator.pop(context);
    } catch (_) {
      if (mounted) {
        setState(() => error = 'We could not save your profile. Please try again.');
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final image = photo;
    final fallback = CircleAvatar(
      radius: 36,
      backgroundColor: orangeLight,
      child: const Glyph('user', size: 44),
    );
    return Form(
      key: key,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _ProfileSheetHeader('Edit profile'),
          Center(
            child: Column(
              children: [
                Stack(
                  alignment: Alignment.bottomRight,
                  children: [
                    if (image == null)
                      fallback
                    else
                      ClipOval(
                        child: Image.memory(
                          base64Decode(image),
                          width: 72,
                          height: 72,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => fallback,
                        ),
                      ),
                    const CircleAvatar(
                      radius: 13,
                      backgroundColor: orange,
                      child: Icon(Icons.photo_camera_outlined, size: 15, color: surfaceColor),
                    ),
                  ],
                ),
                Wrap(
                  alignment: WrapAlignment.center,
                  children: [
                    TextButton(
                      onPressed: busy ? null : pick,
                      child: Text(photo == null ? 'Choose photo' : 'Replace photo'),
                    ),
                    if (photo != null)
                      TextButton(
                        onPressed: busy ? null : () => setState(() => photo = null),
                        child: const Text('Remove photo'),
                      ),
                  ],
                ),
              ],
            ),
          ),
          _ProfileField(
            label: 'Full name',
            controller: name,
            icon: Icons.person_outline_rounded,
            enabled: !busy,
            validator: validateName,
          ),
          const SizedBox(height: 10),
          _ProfileField(
            label: 'Email address',
            controller: email,
            icon: Icons.mail_outline_rounded,
            enabled: !busy,
            readOnly: true,
            suffixIcon: Icons.lock_outline_rounded,
            keyboardType: TextInputType.emailAddress,
          ),
          if (widget.store.user?['google_connected'] == true)
            Padding(
              padding: const EdgeInsets.only(top: 7),
              child: Row(
                children: [
                  SvgPicture.asset(
                    'assets/icons/google-sign-in.svg',
                    width: 15,
                    height: 15,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      'Connected to your Google account.',
                      style: type(11, color: muted),
                    ),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 14),
          if (error != null) ...[
            const SizedBox(height: 8),
            Text(error!, style: type(13, color: soldOutColor)),
          ],
          Primary(
            busy ? 'Saving…' : 'Save changes',
            busy ? null : save,
            solid: true,
          ),
        ],
      ),
    );
  }
}

class _ProfileSheetHeader extends StatelessWidget {
  final String title;

  const _ProfileSheetHeader(this.title);

  @override
  Widget build(BuildContext context) =>
      Text(title, style: type(20, weight: FontWeight.w800));
}

class _ProfileField extends StatelessWidget {
  final String label;
  final TextEditingController controller;
  final IconData icon;
  final bool enabled;
  final bool readOnly;
  final IconData? suffixIcon;
  final TextInputType? keyboardType;
  final FormFieldValidator<String>? validator;

  const _ProfileField({
    required this.label,
    required this.controller,
    required this.icon,
    required this.enabled,
    this.readOnly = false,
    this.suffixIcon,
    this.keyboardType,
    this.validator,
  });

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text(label, style: type(14, weight: FontWeight.w700)),
      const SizedBox(height: 4),
      TextFormField(
        controller: controller,
        enabled: enabled,
        readOnly: readOnly,
        keyboardType: keyboardType,
        validator: validator,
        style: type(15),
        decoration: InputDecoration(
          prefixIcon: Icon(icon, size: 19),
          suffixIcon: suffixIcon == null
              ? null
              : Icon(suffixIcon, size: 17, color: muted),
          filled: readOnly,
          fillColor: readOnly ? cream : null,
        ),
      ),
    ],
  );
}

class PasswordSecurityPanel extends StatefulWidget {
  final ConsumerStore store;

  const PasswordSecurityPanel({super.key, required this.store});

  @override
  State<PasswordSecurityPanel> createState() => _PasswordSecurityPanelState();
}

class _PasswordSecurityPanelState extends State<PasswordSecurityPanel> {
  bool changingPassword = false;
  bool recoveringPassword = false;

  @override
  Widget build(BuildContext context) {
    if (changingPassword) {
      return ChangePasswordForm(
        store: widget.store,
        onBack: () => setState(() => changingPassword = false),
        onForgot: () => setState(() {
          changingPassword = false;
          recoveringPassword = true;
        }),
      );
    }
    if (recoveringPassword) {
      return ForgotPasswordPanel(
        store: widget.store,
        initialEmail: value(widget.store.user?['email'], ''),
        onBack: () => setState(() {
          recoveringPassword = false;
          changingPassword = true;
        }),
      );
    }

    final profile = widget.store.user ?? const <String, dynamic>{};
    final hasPassword = profile['has_password'] == true;
    final googleConnected = profile['google_connected'] == true;
    final googleEmail = profile['google_email'];
    final email = googleEmail is String && googleEmail.isNotEmpty
        ? googleEmail
        : value(profile['email'], '');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _ProfileSheetHeader('Password & security'),
        const SizedBox(height: 14),
        if (hasPassword) ...[
          Text('Password', style: type(16, weight: FontWeight.w800)),
          const SizedBox(height: 8),
          Panel(
            padding: 14,
            radius: 14,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Container(
                      width: 42,
                      height: 42,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: orangeLight,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.lock_outline_rounded,
                        color: orange,
                        size: 22,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Password is set', style: type(15, weight: FontWeight.w700)),
                          const SizedBox(height: 2),
                          Text(
                            'Use your current password to update it.',
                            style: type(13, color: muted),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                OutlinedButton(
                  onPressed: () => setState(() => changingPassword = true),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: orange,
                    minimumSize: const Size.fromHeight(44),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(11),
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        'Change password',
                        style: type(14, color: orange, weight: FontWeight.w700),
                      ),
                      const SizedBox(width: 6),
                      const Icon(Icons.chevron_right_rounded, size: 19),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ] else if (googleConnected)
          Panel(
            padding: 14,
            radius: 14,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.info_outline_rounded, color: orange, size: 21),
                const SizedBox(width: 9),
                Expanded(
                  child: Text(
                    'This account uses Google sign-in. Continue with Google to access your account.',
                    style: type(13, color: muted),
                  ),
                ),
              ],
            ),
          ),
        const SizedBox(height: 18),
        Text('Sign-in methods', style: type(16, weight: FontWeight.w800)),
        const SizedBox(height: 8),
        Panel(
          padding: 14,
          radius: 14,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 42,
                height: 42,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: orangeLight,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.account_circle_outlined,
                  color: orange,
                  size: 23,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Google account', style: type(15, weight: FontWeight.w700)),
                    const SizedBox(height: 2),
                    Text(
                      googleConnected ? email : 'Not connected',
                      style: type(13, color: muted),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                decoration: BoxDecoration(
                  color: googleConnected ? availableBackground : orangeLight,
                  borderRadius: BorderRadius.circular(99),
                ),
                child: Text(
                  googleConnected ? 'Connected' : 'Not connected',
                  style: type(
                    12,
                    color: googleConnected ? availableColor : muted,
                    weight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

String _notificationTime(dynamic raw) {
  final parsed = raw is DateTime ? raw : DateTime.tryParse('$raw');
  if (parsed == null) return value(raw, 'Time unavailable');
  final date = parsed.toLocal();
  const months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];
  final hour = date.hour % 12 == 0 ? 12 : date.hour % 12;
  final suffix = date.hour >= 12 ? 'PM' : 'AM';
  return '${months[date.month - 1]} ${date.day}, ${date.year} · $hour:${date.minute.toString().padLeft(2, '0')} $suffix';
}

class NotificationsPanel extends StatelessWidget {
  final ConsumerStore store;
  final VoidCallback? onSignIn;

  const NotificationsPanel({
    super.key,
    required this.store,
    this.onSignIn,
  });

  static Future<void> open(
    BuildContext context,
    ConsumerStore store, {
    VoidCallback? onSignIn,
  }) {
    if (store.signedIn) unawaited(store.refreshNotifications());
    return sheet<void>(
      context,
      NotificationsPanel(store: store, onSignIn: onSignIn),
          );
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: store,
    builder: (context, _) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Notifications', style: type(22, weight: FontWeight.w800)),
        Text(
          store.signedIn
              ? 'Market notices and updates from saved vendors.'
              : 'Sign in to receive updates from your saved vendors.',
          style: type(14, color: muted),
        ),
        const SizedBox(height: 14),
        if (store.signedIn) ...[
          Row(
            children: [
              Expanded(
                child: Text(
                  '${store.notifications.length} notification${store.notifications.length == 1 ? '' : 's'}',
                  style: type(13, color: muted, weight: FontWeight.w600),
                ),
              ),
              if (store.notifications.isNotEmpty)
                FilledButton.icon(
                  onPressed: () => attempt(context, () => store.readNotifications()),
                  style: FilledButton.styleFrom(
                    backgroundColor: orange,
                    foregroundColor: surfaceColor,
                    minimumSize: const Size(0, 36),
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(99),
                    ),
                  ),
                  icon: const Icon(Icons.done_rounded, size: 16),
                  label: Text(
                    'Mark all as read',
                    style: type(12, color: surfaceColor, weight: FontWeight.w700),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),
        ],
        if (!store.signedIn)
          Panel(
            padding: 16,
            radius: 14,
            child: Column(
              children: [
                const CircleAvatar(
                  radius: 28,
                  backgroundColor: orangeLight,
                  child: Glyph('bell', size: 30),
                ),
                const SizedBox(height: 8),
                Text(
                  'Sign in to see notifications',
                  textAlign: TextAlign.center,
                  style: type(17, weight: FontWeight.w800),
                ),
                Text(
                  'Price and availability updates from saved vendors will appear here.',
                  textAlign: TextAlign.center,
                  style: type(13, color: muted),
                ),
                if (onSignIn != null) ...[
                  const SizedBox(height: 12),
                  Primary('Sign in', () {
                    Navigator.pop(context);
                    onSignIn!();
                  }),
                ],
              ],
            ),
          )
        else if (store.notifications.isEmpty && store.notificationsLoading)
          Panel(
            padding: 18,
            radius: 14,
            child: Column(
              children: [
                const SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(strokeWidth: 2.5),
                ),
                const SizedBox(height: 10),
                Text('Loading notifications...', style: type(14, color: muted)),
              ],
            ),
          )
        else if (store.notifications.isEmpty && store.notificationsError != null)
          Panel(
            padding: 16,
            radius: 14,
            child: Column(
              children: [
                const CircleAvatar(
                  radius: 28,
                  backgroundColor: orangeLight,
                  child: Icon(Icons.wifi_off_rounded, color: orange),
                ),
                const SizedBox(height: 8),
                Text(
                  'Could not load notifications',
                  textAlign: TextAlign.center,
                  style: type(17, weight: FontWeight.w800),
                ),
                Text(
                  store.notificationsError!,
                  textAlign: TextAlign.center,
                  style: type(13, color: muted),
                ),
                const SizedBox(height: 8),
                TextButton(
                  onPressed: () => unawaited(store.refreshNotifications()),
                  child: const Text('Retry'),
                ),
              ],
            ),
          )
        else if (store.notifications.isEmpty)
          Panel(
            padding: 16,
            radius: 14,
            child: Column(
              children: [
                const CircleAvatar(
                  radius: 28,
                  backgroundColor: orangeLight,
                  child: Glyph('bell', size: 30),
                ),
                const SizedBox(height: 8),
                Text(
                  'No notifications yet',
                  textAlign: TextAlign.center,
                  style: type(17, weight: FontWeight.w800),
                ),
                Text(
                  'Price and availability updates from saved vendors will appear here.',
                  textAlign: TextAlign.center,
                  style: type(13, color: muted),
                ),
              ],
            ),
          ),
        if (store.signedIn &&
            store.notifications.isNotEmpty &&
            store.notificationsLoading)
          const LinearProgressIndicator(minHeight: 2),
        if (store.signedIn &&
            store.notifications.isNotEmpty &&
            store.notificationsError != null)
          Panel(
            padding: 10,
            radius: 12,
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'Could not refresh notifications. Showing saved updates.',
                    style: type(12, color: muted),
                  ),
                ),
                TextButton(
                  onPressed: () => unawaited(store.refreshNotifications()),
                  child: const Text('Retry'),
                ),
              ],
            ),
          ),
        if (store.signedIn)
          for (final n in store.notifications)
            _notificationCard(context, n),
        const SizedBox(height: 20),
        Text('Notification preferences', style: type(16, weight: FontWeight.w800)),
        const SizedBox(height: 8),
        Panel(
          padding: 8,
          radius: 14,
          child: Column(
            children: [
              _preference(context, 'vendor', 'Favorite-vendor updates', Icons.favorite_border_rounded),
              const Divider(height: 1, color: line),
              _preference(context, 'price', 'Posted-price changes', Icons.sell_outlined),
              const Divider(height: 1, color: line),
              _preference(context, 'availability', 'Availability changes', Icons.inventory_2_outlined),
            ],
          ),
        ),
      ],
    ),
  );

  Widget _notificationCard(BuildContext context, Json notification) {
    final unread = notification['read_at'] == null;
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: unread ? orangeLight : surfaceColor,
        border: Border.all(color: line),
        borderRadius: BorderRadius.circular(13),
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(13),
        child: InkWell(
          borderRadius: BorderRadius.circular(13),
          onTap: () => attempt(context, () async {
            await store.readNotifications('${notification['id']}');
            if (!context.mounted) return;
            final vendor = store.vendor('${notification['vendor_id']}');
            final commodity = store.commodity('${notification['commodity_id']}');
            if (commodity != null) {
              openCommodity(context, store, commodity);
            } else if (vendor != null) {
              openVendor(context, store, vendor);
            } else {
              await sheet(
                context,
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Heading('Notification', value(notification['title'])),
                    Note(value(notification['message'], 'No additional details.')),
                  ],
                ),
              );
            }
          }),
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 38,
                  height: 38,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: unread ? surfaceColor : cream,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Glyph('bell', size: 20, color: unread ? orange : muted),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              value(notification['title'], 'Market update'),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: type(
                                14,
                                weight: unread ? FontWeight.w700 : FontWeight.w600,
                              ),
                            ),
                          ),
                          if (unread) ...[
                            const SizedBox(width: 8),
                            Container(
                              width: 7,
                              height: 7,
                              decoration: const BoxDecoration(
                                color: orange,
                                shape: BoxShape.circle,
                              ),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 3),
                      Text(
                        value(notification['message'], ''),
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: type(13, color: muted, height: 1.3),
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          const Icon(Icons.calendar_today_rounded, size: 12, color: muted),
                          const SizedBox(width: 5),
                          Text(
                            _notificationTime(notification['created_at']),
                            style: type(11, color: muted, weight: FontWeight.w500),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _preference(BuildContext context, String key, String title, IconData icon) =>
      SwitchListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 4),
        title: Text(title, style: type(14, weight: FontWeight.w600)),
        secondary: Container(
          width: 36,
          height: 36,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: orangeLight,
            borderRadius: BorderRadius.circular(9),
          ),
          child: Icon(icon, size: 21, color: orange),
        ),
        activeTrackColor: orange,
        activeThumbColor: surfaceColor,
        value: store.preferences[key] == true,
        onChanged: (value) =>
            attempt(context, () => store.setPreference(key, value)),
      );
}

class ReportPanel extends StatefulWidget {
  final ConsumerStore store;
  final Offer offer;
  final Commodity commodity;

  const ReportPanel({
    super.key,
    required this.store,
    required this.offer,
    required this.commodity,
  });

  @override
  State<ReportPanel> createState() => _ReportPanelState();
}

class _ReportPanelState extends State<ReportPanel> {
  static const reportTypes = [
    'Price Discrepancy',
    'Incorrect Commodity Image',
  ];
  final formKey = GlobalKey<FormState>();
  final actualPrice = TextEditingController();
  final description = TextEditingController();
  String reportType = reportTypes.first;
  String? error, reference;
  bool busy = false;
  bool descriptionFocused = false;
  late final String requestId = ConsumerStore.activityKey();

  bool get hasVendorImage => widget.offer.vendorImageAttachmentId != null;

  String get vendorName =>
      widget.store.vendor(widget.offer.vendorId)?.name ??
      value(widget.offer.data['business_name'], 'Vendor unavailable');

  String get stallLocation {
    final listingStall = widget.offer.data['stall_location'];
    final vendor = widget.store.vendor(widget.offer.vendorId);
    final vendorStall = vendor?.stall;
    final block = optionalValue(listingStall is Map ? listingStall['block'] : null) ??
        optionalValue(vendorStall?['block']);
    final stall = optionalValue(listingStall is Map ? listingStall['stall_number'] : null) ??
        optionalValue(vendorStall?['stall_number']);

    String? withPrefix(String? value, String prefix) {
      if (value == null) return null;
      return value.toLowerCase().startsWith('${prefix.toLowerCase()} ')
          ? value
          : '$prefix $value';
    }

    final parts = [withPrefix(block, 'Block'), withPrefix(stall, 'Stall')]
        .whereType<String>();
    return parts.isEmpty ? vendor?.location ?? 'Not provided' : parts.join(' · ');
  }

  InputDecoration _reportFieldDecoration({String? hint}) {
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(10),
      borderSide: const BorderSide(color: line, width: 1.25),
    );
    return InputDecoration(
      hintText: hint,
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      border: border,
      enabledBorder: border,
      disabledBorder: border,
      focusedBorder: border.copyWith(
        borderSide: const BorderSide(color: orange, width: 1.8),
      ),
      errorBorder: border.copyWith(
        borderSide: const BorderSide(color: soldOutColor, width: 1.4),
      ),
      focusedErrorBorder: border.copyWith(
        borderSide: const BorderSide(color: soldOutColor, width: 1.8),
      ),
    );
  }

  @override
  void dispose() {
    actualPrice.dispose();
    description.dispose();
    super.dispose();
  }

  Widget _reportAction(String label, VoidCallback? onPressed) => Padding(
    padding: const EdgeInsets.only(top: 14),
    child: FilledButton(
      onPressed: onPressed,
      style: FilledButton.styleFrom(
        backgroundColor: orange,
        foregroundColor: surfaceColor,
        minimumSize: const Size(0, 48),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        textStyle: type(16, weight: FontWeight.w800),
      ),
      child: Text(label),
    ),
  );

  String? validateDescription(String? value) {
    final text = value?.trim() ?? '';
    if (text.length < 10) return 'Describe the concern in at least 10 characters.';
    if (text.length > 2000) return 'Use at most 2000 characters.';
    return null;
  }

  String? validateActualPrice(String? value) {
    final parsed = double.tryParse((value ?? '').trim());
    if (parsed == null || !parsed.isFinite || parsed <= 0) {
      return 'Enter a valid price greater than zero.';
    }
    if (parsed > 9999999999.99) return 'Enter a lower price.';
    return null;
  }

  Future<void> submit() async {
    if (busy || reference != null || !widget.store.signedIn) return;
    if (reportType == 'Incorrect Commodity Image' && !hasVendorImage) {
      setState(() => error = 'This listing has no vendor-uploaded image to report.');
      return;
    }
    if (!formKey.currentState!.validate()) return;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final created = await widget.store.submitReport(
        offer: widget.offer,
        reportType: reportType,
        description: description.text.trim(),
        requestId: requestId,
        consumerReportedPrice: reportType == 'Price Discrepancy'
            ? double.parse(actualPrice.text.trim())
            : null,
        vendorImageAttachmentId: reportType == 'Incorrect Commodity Image'
            ? widget.offer.vendorImageAttachmentId
            : null,
      );
      if (!mounted) return;
      setState(() => reference = value(
        created['reference_id'],
        'CR-${created['id']}',
      ));
    } on ApiException catch (e) {
      if (!mounted) return;
      final message = switch (e.status) {
        401 => 'Your session expired. Sign in again to submit this report.',
        404 => 'This listing or its vendor image is no longer available.',
        409 when e.message.toLowerCase().contains('changed') =>
          'This listing changed after you opened it. Close this form, reopen the listing, and confirm the updated information before reporting.',
        409 => 'A report for this listing and concern has already been submitted.',
        >= 500 => 'We could not submit your report right now. Please check your connection and try again.',
        _ => e.message,
      };
      setState(() => error = message);
    } catch (_) {
      if (mounted) {
        setState(() => error = 'We could not submit your report right now. Please check your connection and try again.');
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final basis = widget.offer.sellingBasis(widget.commodity);
    final imageId = widget.offer.vendorImageAttachmentId;
    return Form(
      key: formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text('Report listing', style: type(22, weight: FontWeight.w800)),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: orangeLight,
              borderRadius: BorderRadius.circular(15),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    SizedBox(
                      width: 100,
                      child: CommodityVisual(
                        commodity: widget.commodity,
                        height: 72,
                        radius: 10,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(widget.commodity.name, style: type(17, weight: FontWeight.w800)),
                          const SizedBox(height: 3),
                          Text(vendorName, style: type(14, weight: FontWeight.w600)),
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              const Icon(Icons.location_on, size: 15, color: orange),
                              const SizedBox(width: 4),
                              Expanded(child: Text(stallLocation, style: type(13))),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const Divider(height: 18),
                Row(
                  children: [
                    Text('Posted price', style: type(14, weight: FontWeight.w600)),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text.rich(
                        TextSpan(
                          children: [
                            TextSpan(
                              text: widget.offer.money,
                              style: type(19, color: priceColor, weight: FontWeight.w800),
                            ),
                            TextSpan(text: ' / $basis', style: type(13, weight: FontWeight.w700)),
                          ],
                        ),
                        textAlign: TextAlign.end,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          if (reference != null) ...[
            const Heading('Report submitted', 'Report submitted'),
            const Note(
              'Your report has been successfully submitted to the vendor.',
            ),
            Text('Reference ID: $reference', style: type(14, weight: FontWeight.w700)),
            const StatusBadge('Submitted'),
          ] else if (!widget.store.signedIn) ...[
            const Note('Sign in to submit a report.'),
            _reportAction(
              'Sign in',
              () => sheet(context, AuthPanel(store: widget.store)).then((_) {
                if (mounted) setState(() {});
              }),
            ),
          ] else ...[
            Text('Report reason', style: type(15, weight: FontWeight.w800)),
            const SizedBox(height: 5),
            DropdownButtonFormField<String>(
              isExpanded: true,
              initialValue: reportType,
              decoration: _reportFieldDecoration(),
              items: [
                DropdownMenuItem(
                  value: reportTypes.first,
                  child: Text(
                    'Price Discrepancy',
                    style: type(15),
                  ),
                ),
                DropdownMenuItem(
                  value: reportTypes.last,
                  enabled: hasVendorImage,
                  child: Text(
                    hasVendorImage
                        ? 'Incorrect Commodity Image'
                        : 'Incorrect Commodity Image (unavailable)',
                    style: type(15),
                  ),
                ),
              ],
              onChanged: busy
                  ? null
                  : (value) {
                      if (value != null) setState(() => reportType = value);
                    },
            ),
            if (reportType == 'Price Discrepancy') ...[
              const SizedBox(height: 12),
              Text('Actual selling price', style: type(15, weight: FontWeight.w800)),
              const SizedBox(height: 3),
              Text('How much did the vendor quote for $basis?', style: type(12, color: muted)),
              const SizedBox(height: 7),
              TextFormField(
                controller: actualPrice,
                enabled: !busy,
                style: type(14),
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: _reportFieldDecoration(hint: '0.00').copyWith(
                  prefixIcon: Center(
                    widthFactor: 1,
                    child: Text('₱', style: type(14, weight: FontWeight.w700)),
                  ),
                  prefixIconConstraints: const BoxConstraints(minWidth: 34),
                ),
                validator: validateActualPrice,
              ),
            ],
            if (reportType == 'Incorrect Commodity Image') ...[
              const SizedBox(height: 12),
              Text('Vendor-uploaded image being reported', style: type(16, weight: FontWeight.w700)),
              const SizedBox(height: 8),
              if (imageId != null)
                _ListingVendorImagePreview(
                  store: widget.store,
                  offer: widget.offer,
                )
              else
                const Note('This listing has no vendor-uploaded image to report.'),
            ],
            const SizedBox(height: 14),
            Text('Description', style: type(15, weight: FontWeight.w800)),
            const SizedBox(height: 5),
            Focus(
              canRequestFocus: false,
              onFocusChange: (focused) {
                if (mounted) setState(() => descriptionFocused = focused);
              },
              child: TextFormField(
                controller: description,
                enabled: !busy,
                style: type(15),
                minLines: 3,
                maxLines: 5,
                maxLength: 2000,
                decoration: _reportFieldDecoration(
                  hint: descriptionFocused ? null : 'Describe what happened at the stall.',
                ),
                validator: validateDescription,
              ),
            ),
            if (error != null) ...[
              const SizedBox(height: 8),
              Text(error!, style: type(15, color: soldOutColor)),
            ],
            _reportAction(
              busy ? 'Submitting…' : 'Submit report',
              busy ? null : submit,
            ),
          ],
        ],
      ),
    );
  }
}

class _ListingVendorImagePreview extends StatelessWidget {
  final ConsumerStore store;
  final Offer offer;
  const _ListingVendorImagePreview({
    required this.store,
    required this.offer,
  });

  @override
  Widget build(BuildContext context) => FutureBuilder<Uint8List>(
    future: store.listingVendorImage(offer),
    builder: (context, snapshot) {
      if (snapshot.hasError) {
        return const Note('The vendor-uploaded image could not be loaded.');
      }
      if (!snapshot.hasData) {
        return const Padding(
          padding: EdgeInsets.all(16),
          child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
        );
      }
      return ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: Image.memory(
          snapshot.data!,
          height: 160,
          fit: BoxFit.contain,
        ),
      );
    },
  );
}

class _ReportInfoRow extends StatelessWidget {
  final String label;
  final String value;
  final double valueSize;
  final Color valueColor;
  const _ReportInfoRow(
    this.label,
    this.value, {
    this.valueSize = 14,
    this.valueColor = ink,
  });

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 5),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: Text(label, style: type(14, color: muted))),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.right,
            style: type(valueSize, color: valueColor, weight: FontWeight.w700),
          ),
        ),
      ],
    ),
  );
}

class ReportsPanel extends StatefulWidget {
  final ConsumerStore store;
  final VoidCallback? onSignIn;

  const ReportsPanel({
    super.key,
    required this.store,
    this.onSignIn,
  });

  @override
  State<ReportsPanel> createState() => _ReportsPanelState();
}

class _ReportsPanelState extends State<ReportsPanel> {
  late Future<List<Json>> records = _load();

  Future<List<Json>> _load() => widget.store.consumerReports();

  List<Json> _sorted(List<Json> values) {
    final result = [...values];
    result.sort((a, b) {
      final left = DateTime.tryParse('${a['created_at'] ?? a['reported_at']}');
      final right = DateTime.tryParse('${b['created_at'] ?? b['reported_at']}');
      if (left == null || right == null) return 0;
      return right.compareTo(left);
    });
    return result;
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Row(
        children: [
          Expanded(
            child: Text('My Reports', style: type(22, weight: FontWeight.w800)),
          ),
        ],
      ),
      if (!widget.store.signedIn) ...[
        const Note('Sign in to view your report history.'),
        Primary(
          'Sign in',
          widget.onSignIn == null
              ? null
              : () {
                  Navigator.pop(context);
                  widget.onSignIn!();
                },
        ),
      ] else ...[
        const SizedBox(height: 8),
        FutureBuilder<List<Json>>(
          future: records,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Note('Your reports could not be loaded. Check your connection and retry.'),
                  TextButton(
                    onPressed: () => setState(() => records = _load()),
                    child: const Text('Retry'),
                  ),
                ],
              );
            }
            if (!snapshot.hasData) {
              return const Padding(
                padding: EdgeInsets.all(24),
                child: Center(child: CircularProgressIndicator()),
              );
            }
            final visible = _sorted(snapshot.data!);
            if (visible.isEmpty) {
              return const Empty('No reports yet', 'Reports you submit about a specific listing will appear here.');
            }
            return Column(
              children: [
                for (final report in visible)
                  _reportCard(context, report),
              ],
            );
          },
        ),
      ],
    ],
  );

  Widget _reportCard(BuildContext context, Json report) => Panel(
    margin: const EdgeInsets.only(bottom: 10),
    padding: 14,
    radius: 14,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Container(
              width: 44,
              height: 44,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: orangeLight,
                borderRadius: BorderRadius.circular(9),
              ),
              child: const Icon(Icons.description_outlined, size: 25, color: orange),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    value(report['commodity_name'], 'Commodity unavailable'),
                    style: type(17, weight: FontWeight.w800),
                  ),
                  Text(
                    value(report['vendor_name'], 'Vendor unavailable'),
                    style: type(14, color: muted),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Text(
          value(report['report_type'], value(report['reason'])),
          style: type(15, weight: FontWeight.w700),
        ),
        Text(
          _reportDate(report['created_at'] ?? report['reported_at']),
          style: type(14, color: muted),
        ),
        const SizedBox(height: 6),
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 10,
          children: [
            StatusBadge(value(report['status'], 'Status unavailable')),
            TextButton.icon(
              onPressed: () => sheet(
                context,
                ConsumerReportDetailsPanel(
                  store: widget.store,
                  reportId: '${report['id']}',
                ),
              ),
              style: TextButton.styleFrom(
                foregroundColor: orange,
                textStyle: type(14, weight: FontWeight.w700),
                padding: EdgeInsets.zero,
              ),
              iconAlignment: IconAlignment.end,
              icon: const Icon(Icons.chevron_right_rounded, size: 19),
              label: const Text('View details'),
            ),
          ],
        ),
      ],
    ),
  );
}

class ConsumerReportDetailsPanel extends StatefulWidget {
  final ConsumerStore store;
  final String reportId;
  const ConsumerReportDetailsPanel({
    super.key,
    required this.store,
    required this.reportId,
  });

  @override
  State<ConsumerReportDetailsPanel> createState() =>
      _ConsumerReportDetailsPanelState();
}

class _ConsumerReportDetailsPanelState extends State<ConsumerReportDetailsPanel> {
  late Future<Json> report = _load();

  Future<Json> _load() async {
    final response = await widget.store.consumerReport(widget.reportId);
    final data = response['report'];
    if (data is! Map) throw ApiException(0, 'The report details were unavailable.');
    return data.cast<String, dynamic>();
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<Json>(
    future: report,
    builder: (context, snapshot) {
      if (snapshot.hasError) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Heading('Consumer report', 'Report details'),
            const Note('Report details could not be loaded. Check your connection and retry.'),
            TextButton(
              onPressed: () => setState(() => report = _load()),
              child: const Text('Retry'),
            ),
          ],
        );
      }
      if (!snapshot.hasData) {
        return const Padding(
          padding: EdgeInsets.all(24),
          child: Center(child: CircularProgressIndicator()),
        );
      }
      final r = snapshot.data!;
      final reportType = value(r['report_type'], value(r['reason']));
      final commodity = value(r['commodity_name'], 'Commodity unavailable');
      final vendor = value(r['vendor_name'], 'Vendor unavailable');
      final status = value(r['status']);
      final posted = _reportNumber(r['posted_price_at_report']);
      final actual = _reportNumber(r['consumer_reported_price']);
      final difference = posted == null || actual == null ? null : actual - posted;
      final specification = value(r['selling_specification'], 'Not recorded');
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Report details', style: type(22, weight: FontWeight.w800)),
          const SizedBox(height: 14),
          Row(
            children: [
              Container(
                width: 50,
                height: 54,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: orangeLight,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(
                  Icons.description_outlined,
                  color: orange,
                  size: 28,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      commodity,
                      style: type(17, weight: FontWeight.w700),
                    ),
                    Text(vendor, style: type(14, color: muted)),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              StatusBadge(status),
            ],
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 5),
            decoration: BoxDecoration(
              color: surfaceColor,
              border: Border.all(color: line),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Column(
              children: [
                _ReportInfoRow('Reference ID', value(r['reference_id'], 'CR-${r['id']}')),
                const Divider(height: 1, color: line),
                _ReportInfoRow('Selling specification', specification),
                const Divider(height: 1, color: line),
                _ReportInfoRow('Report type', reportType),
                const Divider(height: 1, color: line),
                _ReportInfoRow(
                  'Date submitted',
                  _reportDate(r['created_at'] ?? r['reported_at']),
                  valueSize: 13,
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          Text('Description', style: type(17, weight: FontWeight.w700)),
          const SizedBox(height: 8),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: orangeLight,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Text(
              value(r['description'], 'No description provided.'),
              style: type(14),
            ),
          ),
          if (reportType == 'Price Discrepancy') ...[
            const SizedBox(height: 18),
            Text('Price discrepancy details', style: type(17, weight: FontWeight.w700)),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
              decoration: BoxDecoration(
                color: surfaceColor,
                border: Border.all(color: line),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Column(
                children: [
                  _ReportInfoRow(
                    'Original posted price',
                    _reportMoney(posted),
                    valueSize: 14,
                    valueColor: priceColor,
                  ),
                  const Divider(height: 1, color: line),
                  _ReportInfoRow(
                    'Reported actual price',
                    _reportMoney(actual),
                    valueSize: 14,
                    valueColor: priceColor,
                  ),
                  const Divider(height: 1, color: line),
                  _ReportInfoRow(
                    'Price difference',
                    difference == null
                        ? 'Not recorded'
                        : '${difference >= 0 ? '+' : '−'}${_reportMoney(difference.abs())}',
                    valueSize: 14,
                    valueColor: priceColor,
                  ),
                ],
              ),
            ),
          ],
          if (reportType == 'Incorrect Commodity Image' && r['has_original_image'] == true) ...[
            const SizedBox(height: 18),
            Text('Original reported image', style: type(17, weight: FontWeight.w700)),
            const SizedBox(height: 8),
            _ReportAssetPreview(
              store: widget.store,
              reportId: widget.reportId,
              asset: 'image',
            ),
          ],
          if (r['evidence_available'] == true) ...[
            const SizedBox(height: 18),
            Text('Supporting evidence', style: type(17, weight: FontWeight.w700)),
            const SizedBox(height: 8),
            _ReportAssetPreview(
              store: widget.store,
              reportId: widget.reportId,
              asset: 'evidence',
            ),
          ],
        ],
      );
    },
  );
}

class _ReportAssetPreview extends StatelessWidget {
  final ConsumerStore store;
  final String reportId;
  final String asset;
  const _ReportAssetPreview({
    required this.store,
    required this.reportId,
    required this.asset,
  });

  @override
  Widget build(BuildContext context) => FutureBuilder<Uint8List>(
    future: store.consumerReportAsset(reportId, asset: asset),
    builder: (context, snapshot) {
      if (snapshot.hasError) {
        return const Note('This image is not available right now.');
      }
      if (!snapshot.hasData) {
        return const Padding(
          padding: EdgeInsets.all(16),
          child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
        );
      }
      return ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: Image.memory(
          snapshot.data!,
          height: 200,
          fit: BoxFit.contain,
        ),
      );
    },
  );
}

double? _reportNumber(dynamic value) =>
    value == null ? null : double.tryParse('$value');

String _reportMoney(double? amount) =>
    amount == null || !amount.isFinite ? 'Not recorded' : '₱${amount.toStringAsFixed(2)}';

String _reportDate(dynamic value) {
  final date = value == null ? null : DateTime.tryParse('$value');
  if (date == null) return 'Date unavailable';
  final local = date.toLocal();
  final time = local.hour % 12 == 0 ? 12 : local.hour % 12;
  final suffix = local.hour >= 12 ? 'PM' : 'AM';
  return '${local.day.toString().padLeft(2, '0')}/${local.month.toString().padLeft(2, '0')}/${local.year} · $time:${local.minute.toString().padLeft(2, '0')} $suffix';
}


class AboutPanel extends StatelessWidget {
  const AboutPanel({super.key});

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Row(
        children: [
          Container(
            width: 42,
            height: 42,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: orangeLight,
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(Icons.info_outline_rounded, color: orange, size: 23),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text('About Palengke IQ', style: type(22, weight: FontWeight.w800)),
          ),
        ],
      ),
      const SizedBox(height: 14),
      Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: orangeLight,
          border: Border.all(color: orangeBorder),
          borderRadius: BorderRadius.circular(15),
        ),
        child: Row(
          children: [
            Container(
              width: 58,
              height: 58,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: surfaceColor,
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Glyph('stall', size: 38),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text.rich(
                    TextSpan(
                      children: [
                        const TextSpan(text: 'Palengke '),
                        TextSpan(text: 'IQ', style: TextStyle(color: orange)),
                      ],
                    ),
                    style: type(22, weight: FontWeight.w800),
                  ),
                  Text(
                    'Market information at your fingertips',
                    style: type(12, color: muted, weight: FontWeight.w500),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      const SizedBox(height: 14),
      Text(
        'Palengke IQ helps you browse participating market commodities, compare posted prices, check availability, and locate stalls at Calapan City Public Market.',
        style: type(15, height: 1.45),
      ),
      const SizedBox(height: 14),
      Container(
        padding: const EdgeInsets.all(13),
        decoration: BoxDecoration(
          color: orangeLight,
          border: Border.all(color: orangeBorder),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(Icons.info_outline_rounded, color: orange, size: 22),
            const SizedBox(width: 9),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Important reminder', style: type(15, color: orange, weight: FontWeight.w800)),
                  const SizedBox(height: 3),
                  Text(
                    'Posted prices and availability may change. Confirm the final price and availability directly with the vendor. Orders, reservations, payments, and deliveries are not handled in the app.',
                    style: type(13, color: muted, height: 1.4),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    ],
  );
}

class _PrivacyInfoCard extends StatelessWidget {
  final String title;
  final String copy;
  final IconData icon;

  const _PrivacyInfoCard({
    required this.title,
    required this.copy,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(13),
    decoration: BoxDecoration(
      color: surfaceColor,
      border: Border.all(color: line),
      borderRadius: BorderRadius.circular(14),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 46,
          height: 46,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: orangeLight,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: orange, size: 24),
        ),
        const SizedBox(width: 11),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: type(15, weight: FontWeight.w800)),
              const SizedBox(height: 3),
              Text(copy, style: type(13, color: muted, height: 1.4)),
            ],
          ),
        ),
      ],
    ),
  );
}

class PrivacyPanel extends StatelessWidget {
  final ConsumerStore store;
  const PrivacyPanel({super.key, required this.store});

  Future<void> _clearLocalData(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Clear local data?'),
        content: const Text(
          'This clears local viewing history and preferences. Your account, saved vendors, and submitted reports will remain.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Clear'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await store.clearLocal();
      if (context.mounted) Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Row(
        children: [
          Container(
            width: 42,
            height: 42,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: orangeLight,
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Glyph('shield', size: 23),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text('Privacy and local data', style: type(22, weight: FontWeight.w800)),
          ),
        ],
      ),
      const SizedBox(height: 14),
      const _PrivacyInfoCard(
        title: 'Your privacy',
        copy: 'Your information is used to manage your Palengke IQ account. Passwords are not stored in the app, and session tokens use protected device storage.',
        icon: Icons.shield_outlined,
      ),
      const SizedBox(height: 9),
      const _PrivacyInfoCard(
        title: 'Local data',
        copy: 'Recently viewed vendors and device preferences stay on this device. Account favorites, profile details, and submitted reports are saved to your account.',
        icon: Icons.storage_outlined,
      ),
      const SizedBox(height: 10),
      Text(
        'Clear local history and preferences without deleting your account, saved vendors, or reports.',
        style: type(13, color: muted),
      ),
      const SizedBox(height: 4),
      SizedBox(
        width: double.infinity,
        child: FilledButton.icon(
          onPressed: () => attempt(context, () => _clearLocalData(context)),
          style: FilledButton.styleFrom(
            backgroundColor: orange,
            foregroundColor: whiteText,
            minimumSize: const Size.fromHeight(50),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          ),
          icon: const Icon(Icons.delete_outline_rounded, size: 21),
          label: Text(
            'Clear local data',
            style: type(15, color: whiteText, weight: FontWeight.w700),
          ),
        ),
      ),
    ],
  );
}
