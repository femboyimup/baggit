import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:dynamic_color/dynamic_color.dart';
import 'package:flutter/services.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:latlong2/latlong.dart' hide Path;
import 'package:permission_handler/permission_handler.dart';
import 'package:sensors_plus/sensors_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

part 'theme/baggit_theme.dart';
part 'widgets/expressive_widgets.dart';
part 'config_services.dart';
part 'models_managers.dart';
part 'auth_onboarding_screens.dart';
part 'tracking_screens.dart';
part 'settings_screen.dart';

final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await ThemeManager.instance.init();
  await AuthManager.instance.init();
  runApp(const BaggitApp());
}

// ============================================================================
// APP ROOT (MATERIAL 3 EXPRESSIVE + DYNAMIC COLOR)
// ============================================================================
class BaggitApp extends StatefulWidget {
  const BaggitApp({super.key});

  @override
  State<BaggitApp> createState() => _BaggitAppState();
}

class _BaggitAppState extends State<BaggitApp> {
  @override
  void initState() {
    super.initState();
    ThemeManager.instance.addListener(_rebuild);
  }

  @override
  void dispose() {
    ThemeManager.instance.removeListener(_rebuild);
    super.dispose();
  }

  void _rebuild() {
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return DynamicColorBuilder(
      builder: (ColorScheme? lightDynamic, ColorScheme? darkDynamic) {
        final useDynamic = ThemeManager.instance.useDynamicColor;
        final lightTheme = buildBaggitExpressiveTheme(
          brightness: Brightness.light,
          useDynamicColor: useDynamic,
          dynamicColorScheme: useDynamic ? lightDynamic : null,
        );
        final darkTheme = buildBaggitExpressiveTheme(
          brightness: Brightness.dark,
          useDynamicColor: useDynamic,
          dynamicColorScheme: useDynamic ? darkDynamic : null,
        );

        return MaterialApp(
          navigatorKey: navigatorKey,
          title: 'Baggit',
          debugShowCheckedModeBanner: false,
          themeMode: ThemeManager.instance.themeMode,
          theme: lightTheme,
          darkTheme: darkTheme,
          builder: (context, child) => MaterialUiCompatibilityBridge(
            child: child ?? const SizedBox.shrink(),
          ),
          home: const SplashScreenHandler(),
        );
      },
    );
  }
}

class SplashScreenHandler extends StatefulWidget {
  const SplashScreenHandler({super.key});

  @override
  State<SplashScreenHandler> createState() => _SplashScreenHandlerState();
}

class _SplashScreenHandlerState extends State<SplashScreenHandler> {
  @override
  void initState() {
    super.initState();
    _bootstrap();
  }

  Future<void> _bootstrap() async {
    await LuggageManager.instance.init();
    if (!mounted) return;
    setState(() {});
    if (AuthManager.instance.isLoggedIn && LuggageManager.instance.hasLuggage) {
      unawaited(SystemAlarmService.instance.requestNotificationPermission());
      unawaited(UserLocationManager.instance.initAndTrack());
      FirebaseGpsService.instance.startPolling();
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final Widget nextChild;
    if (!LuggageManager.instance.isLoaded) {
      nextChild = Scaffold(
        key: const ValueKey('splash_loading'),
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              BaggitShapeBadge(
                size: 84,
                color: cs.primaryContainer,
                iconColor: cs.onPrimaryContainer,
                icon: Icons.luggage_rounded,
                sides: 8,
              ),
              const SizedBox(height: 20),
              Text(
                'Baggit.',
                style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                      fontWeight: FontWeight.w900,
                      letterSpacing: -0.6,
                      color: cs.primary,
                    ),
              ),
              const SizedBox(height: 20),
              const BaggitExpressiveLoader(size: 36),
            ],
          ),
        ),
      );
    } else if (!AuthManager.instance.isLoggedIn) {
      nextChild = const LoginScreen(key: ValueKey('login_screen'));
    } else if (LuggageManager.instance.hasLuggage) {
      nextChild = const MainNavigationScaffold(key: ValueKey('main_nav'));
    } else {
      nextChild = const OnboardingScreen(key: ValueKey('onboarding'));
    }

    return AnimatedSwitcher(
      duration: BaggitMotion.spatialMedium,
      switchInCurve: BaggitMotion.spatialSpring,
      switchOutCurve: Curves.easeInCubic,
      child: nextChild,
    );
  }
}
