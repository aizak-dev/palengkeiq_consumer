import 'package:flutter/material.dart';

import 'consumer_theme.dart';

import '../core/state/consumer_store.dart';
import '../core/widgets/consumer_ui.dart';
import '../features/account/consumer_intro.dart';
import '../features/account/login_screen.dart';
import '../features/dashboard/dashboard_shell.dart';

class ConsumerApp extends StatefulWidget {
  final ConsumerStore store;
  const ConsumerApp({super.key, required this.store});
  @override
  State<ConsumerApp> createState() => _ConsumerAppState();
}

class _ConsumerAppState extends State<ConsumerApp> {
  bool browsingAsGuest = false;
  bool wasSignedIn = false;
  bool showStartupIntro = true;

  @override
  void initState() {
    super.initState();
    wasSignedIn = widget.store.signedIn;
    widget.store.addListener(sessionChanged);
  }

  void sessionChanged() {
    final signedIn = widget.store.signedIn;
    if (wasSignedIn && !signedIn && browsingAsGuest) {
      setState(() => browsingAsGuest = false);
    }
    wasSignedIn = signedIn;
  }

  void openLogin() => setState(() => browsingAsGuest = false);

  Future<void> exitGuestMode() async {
    try {
      await widget.store.signOut();
    } finally {
      if (mounted) setState(() => browsingAsGuest = false);
    }
  }

  @override
  void dispose() {
    widget.store.removeListener(sessionChanged);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'PalengkeIQ',
    debugShowCheckedModeBanner: false,
    theme: consumerTheme(),
    home: ListenableBuilder(
      listenable: widget.store,
      builder: (context, _) {
        final store = widget.store;
        if (!store.initialized) {
          return const Scaffold(
            backgroundColor: ConsumerColors.backgroundColor,
            body: Center(child: CircularProgressIndicator(color: orange)),
          );
        }
        if (store.signedIn ||
            store.api.token != null ||
            MediaQuery.disableAnimationsOf(context)) {
          showStartupIntro = false;
        }
        if (!store.signedIn && !browsingAsGuest) {
          if (showStartupIntro) {
            return ConsumerIntro(
              onContinue: () => setState(() => showStartupIntro = false),
            );
          }
          return LoginScreen(
            store: store,
            onGuest: () => setState(() => browsingAsGuest = true),
          );
        }
        return DashboardShell(
          store: store,
          onGuestSignIn: openLogin,
          onGuestSignOut: exitGuestMode,
        );
      },
    ),
  );
}
