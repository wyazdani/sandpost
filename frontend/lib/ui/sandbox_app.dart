import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:sandbox/constants/sandbox_colors.dart';
import 'package:sandbox/constants/sandbox_text_style.dart';
import 'package:sandbox/data-layer/providers/_providers.dart';
import 'package:sandbox/data-layer/providers/account_provider.dart';
import 'package:sandbox/data-layer/providers/messages_provider.dart';
import 'package:sandbox/data-layer/services/_network_service.dart';
import 'package:sandbox/data-layer/services/local_storage_service.dart';
import 'package:sandbox/ui/routing/sandbox_navigator_key.dart';
import 'package:sandbox/ui/routing/sandbox_router.dart';
import 'package:sandbox/ui/screens/login_screen.dart';

class SandboxApp extends StatefulWidget {
  const SandboxApp({super.key});

  @override
  State<SandboxApp> createState() => _SandboxAppState();
}

class _SandboxAppState extends State<SandboxApp> with WidgetsBindingObserver {
  bool _handlingUnauthorized = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    NetworkService.onUnauthorized = _handleUnauthorized;
  }

  @override
  void dispose() {
    NetworkService.onUnauthorized = null;
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  /// The server rejected the saved credentials (401): forget them, reset the
  /// inbox and send the user back to the login screen with an explanation.
  Future<void> _handleUnauthorized() async {
    if (_handlingUnauthorized) {
      return;
    }

    final String currentPath = sandboxRouter.routerDelegate.currentConfiguration.uri.path;
    if (currentPath == LoginScreen.routePath) {
      return;
    }

    _handlingUnauthorized = true;

    try {
      // Drop focus and let a frame render BEFORE leaving the inbox. Navigating
      // away with a focused text field makes Flutter's SelectionArea clear its
      // selection while its children are still unregistering, which throws
      // "Concurrent modification during iteration" (selectable_region.dart).
      FocusManager.instance.primaryFocus?.unfocus();
      await WidgetsBinding.instance.endOfFrame;

      await LocalStorageService.clear();

      final BuildContext? navigatorContext = sandboxNavigatorKey.currentContext;
      if (navigatorContext != null && navigatorContext.mounted) {
        navigatorContext.read<MessagesProvider>().clear();
        navigatorContext.read<AccountProvider>()
          ..clear()
          ..setError('Your session has expired. Please log in again.');
      }

      sandboxRouter.goNamed(LoginScreen.routeName);
    } finally {
      _handlingUnauthorized = false;
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {}

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: providers,
      child: MaterialApp.router(
        title: 'Sandpost',
        debugShowCheckedModeBanner: false,
        localizationsDelegates: context.localizationDelegates,
        supportedLocales: context.supportedLocales,
        locale: context.locale,
        theme: ThemeData(
          colorSchemeSeed: SandboxColors.black,
        ).copyWith(
          textSelectionTheme: TextSelectionThemeData(
            cursorColor: SandboxColors.blue,
            selectionColor: SandboxColors.blue.withOpacity(0.25),
          ),
          textTheme: const TextTheme(
            displayLarge: SandboxTextStyle.displayLarge,
            displayMedium: SandboxTextStyle.displayMedium,
            displaySmall: SandboxTextStyle.displaySmall,
            headlineLarge: SandboxTextStyle.headingLarge,
            headlineMedium: SandboxTextStyle.headingMedium,
            headlineSmall: SandboxTextStyle.headingSmall,
            titleLarge: SandboxTextStyle.titleLarge,
            titleMedium: SandboxTextStyle.titleMedium,
            titleSmall: SandboxTextStyle.titleSmall,
            bodyLarge: SandboxTextStyle.bodyLarge,
            bodyMedium: SandboxTextStyle.bodyMedium,
            bodySmall: SandboxTextStyle.bodySmall,
            labelLarge: SandboxTextStyle.labelLarge,
            labelMedium: SandboxTextStyle.labelMedium,
            labelSmall: SandboxTextStyle.labelSmall,
          ),
        ),
        routerConfig: sandboxRouter,
      ),
    );
  }
}
