import 'package:flutter/material.dart';

import 'models/models.dart';
import 'screens/app_shell.dart';
import 'screens/emergency_details_screen.dart';
import 'screens/login_screen.dart';
import 'screens/unlock_screen.dart';
import 'services/app_services.dart';
import 'services/biometric_service.dart';
import 'theme/carealert_theme.dart';
import 'theme/theme_controller.dart';
import 'widgets/idle_logout.dart';

final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await AppServices.init();
  AppServices.notifications.staffIdLookup = AppServices.session.currentStaffId;
  runApp(const CareAlertApp());
}

class CareAlertApp extends StatefulWidget {
  const CareAlertApp({
    super.key,
    this.skipInit = false,
    this.authenticator,
  });

  /// Widget tests can skip Firebase and plugin startup.
  final bool skipInit;
  final BiometricAuthenticator? authenticator;

  @override
  State<CareAlertApp> createState() => _CareAlertAppState();
}

class _CareAlertAppState extends State<CareAlertApp> {
  bool _loading = true;
  bool _locked = false;
  Staff? _staff;
  late final BiometricAuthenticator _authenticator;

  @override
  void initState() {
    super.initState();
    _authenticator = widget.authenticator ?? DeviceBiometricAuthenticator();
    _boot();
  }

  Future<void> _boot() async {
    if (!widget.skipInit && !AppServices.ready) {
      await AppServices.init();
    }
    AppServices.notifications.staffIdLookup = AppServices.session.currentStaffId;
    AppServices.notifications.onTap = _openEmergency;
    await ThemeController.load(AppServices.settings.darkModeEnabled);
    await _restoreSession(lockIfNeeded: !widget.skipInit);
    AppServices.notifications.openPendingIfAny();
  }

  Future<void> _restoreSession({required bool lockIfNeeded}) async {
    final staff = await AppServices.auth.currentStaff();
    var locked = false;
    if (staff != null && lockIfNeeded) {
      locked = await BiometricGate.shouldLock(
        hasSession: true,
        enabled: await AppServices.settings.biometricUnlockEnabled(),
        authenticator: _authenticator,
      );
    }
    if (!mounted) return;
    setState(() {
      _staff = staff;
      _locked = locked;
      _loading = false;
    });
  }

  Future<void> _onLoggedIn() async {
    await _restoreSession(lockIfNeeded: false);
    AppServices.notifications.openPendingIfAny();
  }

  void _onUnlocked() {
    setState(() => _locked = false);
    AppServices.notifications.openPendingIfAny();
  }

  Future<void> _usePassword() async {
    final staff = _staff;
    if (staff != null) {
      await AppServices.notifications.removeTokenOnLogout(staff.id);
    }
    await AppServices.auth.logout();
    if (!mounted) return;
    setState(() {
      _staff = null;
      _locked = false;
    });
  }

  void _onLogout() {
    setState(() {
      _staff = null;
      _locked = false;
    });
  }

  Future<void> _onIdleLogout() async {
    final staff = _staff;
    if (staff == null) return;
    await AppServices.notifications.removeTokenOnLogout(staff.id);
    await AppServices.auth.logout();
    if (!mounted) return;
    _onLogout();
  }

  void _openEmergency(String incidentId) {
    if (_staff == null || _locked) {
      // Keep the id so the emergency page opens after login or unlock.
      AppServices.notifications.pendingIncidentId = incidentId;
      return;
    }
    navigatorKey.currentState?.push(
      MaterialPageRoute(
        builder: (_) => EmergencyDetailsScreen(incidentId: incidentId),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    Widget home;
    if (_loading) {
      home = const Scaffold(body: Center(child: CircularProgressIndicator()));
    } else if (_staff == null) {
      home = LoginScreen(onLoggedIn: _onLoggedIn);
    } else if (_locked) {
      home = UnlockScreen(
        authenticator: _authenticator,
        onUnlocked: _onUnlocked,
        onUsePassword: _usePassword,
      );
    } else {
      home = IdleLogout(
        onIdle: _onIdleLogout,
        child: AppShell(staff: _staff!, onLogout: _onLogout),
      );
    }

    return ValueListenableBuilder<ThemeMode>(
      valueListenable: ThemeController.mode,
      builder: (context, themeMode, _) {
        return MaterialApp(
          title: 'CareAlert',
          navigatorKey: navigatorKey,
          debugShowCheckedModeBanner: false,
          theme: CareAlertTheme.light(),
          darkTheme: CareAlertTheme.dark(),
          themeMode: themeMode,
          home: home,
        );
      },
    );
  }
}
