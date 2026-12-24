part of '../main.dart';

// ============================================================================
// BAGGIT MATERIAL 3 EXPRESSIVE TOKENS & THEME
// ============================================================================
class BaggitMotion {
  static const Duration spatialFast = Duration(milliseconds: 280);
  static const Duration spatialMedium = Duration(milliseconds: 420);
  static const Duration effectsFast = Duration(milliseconds: 180);
  static const Curve spatialSpring = Curves.easeOutBack;
  static const Curve effectsSpring = Curves.easeOutCubic;
}

class BaggitShapes {
  static const double outerRadius = 24.0;
  static const double innerRadius = 6.0;
  static const double sheetRadius = 28.0;
  static const double dialogRadius = 28.0;
  static const double inputRadius = 18.0;

  static OutlinedBorder get pill => const StadiumBorder();
  static RoundedRectangleBorder card({double radius = outerRadius}) =>
      RoundedRectangleBorder(borderRadius: BorderRadius.circular(radius));

  static BorderRadius groupedBorder(int index, int count) {
    if (count <= 1) {
      return BorderRadius.circular(outerRadius);
    }
    if (index == 0) {
      return const BorderRadius.vertical(
        top: Radius.circular(outerRadius),
        bottom: Radius.circular(innerRadius),
      );
    }
    if (index == count - 1) {
      return const BorderRadius.vertical(
        top: Radius.circular(innerRadius),
        bottom: Radius.circular(outerRadius),
      );
    }
    return BorderRadius.circular(innerRadius);
  }
}

@immutable
class BaggitStatusColors extends ThemeExtension<BaggitStatusColors> {
  final Color online;
  final Color onlineContainer;
  final Color onOnlineContainer;
  final Color warning;
  final Color warningContainer;
  final Color onWarningContainer;
  final Color tracking;
  final Color trackingContainer;
  final Color onTrackingContainer;
  final Color critical;
  final Color criticalContainer;
  final Color onCriticalContainer;

  const BaggitStatusColors({
    required this.online,
    required this.onlineContainer,
    required this.onOnlineContainer,
    required this.warning,
    required this.warningContainer,
    required this.onWarningContainer,
    required this.tracking,
    required this.trackingContainer,
    required this.onTrackingContainer,
    required this.critical,
    required this.criticalContainer,
    required this.onCriticalContainer,
  });

  static const light = BaggitStatusColors(
    online: Color(0xFF059669),
    onlineContainer: Color(0xFFD1FAE5),
    onOnlineContainer: Color(0xFF064E3B),
    warning: Color(0xFFD97706),
    warningContainer: Color(0xFFFEF3C7),
    onWarningContainer: Color(0xFF78350F),
    tracking: Color(0xFF0284C7),
    trackingContainer: Color(0xFFE0F2FE),
    onTrackingContainer: Color(0xFF0C4A6E),
    critical: Color(0xFFDC2626),
    criticalContainer: Color(0xFFFEE2E2),
    onCriticalContainer: Color(0xFF7F1D1D),
  );

  static const dark = BaggitStatusColors(
    online: Color(0xFF34D399),
    onlineContainer: Color(0xFF064E3B),
    onOnlineContainer: Color(0xFFA7F3D0),
    warning: Color(0xFFFBBF24),
    warningContainer: Color(0xFF78350F),
    onWarningContainer: Color(0xFFFDE68A),
    tracking: Color(0xFF38BDF8),
    trackingContainer: Color(0xFF0C4A6E),
    onTrackingContainer: Color(0xFFBAE6FD),
    critical: Color(0xFFF87171),
    criticalContainer: Color(0xFF7F1D1D),
    onCriticalContainer: Color(0xFFFECACA),
  );

  @override
  BaggitStatusColors copyWith({
    Color? online,
    Color? onlineContainer,
    Color? onOnlineContainer,
    Color? warning,
    Color? warningContainer,
    Color? onWarningContainer,
    Color? tracking,
    Color? trackingContainer,
    Color? onTrackingContainer,
    Color? critical,
    Color? criticalContainer,
    Color? onCriticalContainer,
  }) {
    return BaggitStatusColors(
      online: online ?? this.online,
      onlineContainer: onlineContainer ?? this.onlineContainer,
      onOnlineContainer: onOnlineContainer ?? this.onOnlineContainer,
      warning: warning ?? this.warning,
      warningContainer: warningContainer ?? this.warningContainer,
      onWarningContainer: onWarningContainer ?? this.onWarningContainer,
      tracking: tracking ?? this.tracking,
      trackingContainer: trackingContainer ?? this.trackingContainer,
      onTrackingContainer: onTrackingContainer ?? this.onTrackingContainer,
      critical: critical ?? this.critical,
      criticalContainer: criticalContainer ?? this.criticalContainer,
      onCriticalContainer: onCriticalContainer ?? this.onCriticalContainer,
    );
  }

  @override
  BaggitStatusColors lerp(ThemeExtension<BaggitStatusColors>? other, double t) {
    if (other is! BaggitStatusColors) return this;
    return BaggitStatusColors(
      online: Color.lerp(online, other.online, t)!,
      onlineContainer: Color.lerp(onlineContainer, other.onlineContainer, t)!,
      onOnlineContainer: Color.lerp(onOnlineContainer, other.onOnlineContainer, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      warningContainer: Color.lerp(warningContainer, other.warningContainer, t)!,
      onWarningContainer: Color.lerp(onWarningContainer, other.onWarningContainer, t)!,
      tracking: Color.lerp(tracking, other.tracking, t)!,
      trackingContainer: Color.lerp(trackingContainer, other.trackingContainer, t)!,
      onTrackingContainer: Color.lerp(onTrackingContainer, other.onTrackingContainer, t)!,
      critical: Color.lerp(critical, other.critical, t)!,
      criticalContainer: Color.lerp(criticalContainer, other.criticalContainer, t)!,
      onCriticalContainer: Color.lerp(onCriticalContainer, other.onCriticalContainer, t)!,
    );
  }
}

extension BaggitThemeContext on BuildContext {
  BaggitStatusColors get statusColors =>
      Theme.of(this).extension<BaggitStatusColors>() ??
      (Theme.of(this).brightness == Brightness.dark
          ? BaggitStatusColors.dark
          : BaggitStatusColors.light);
}

ThemeData buildBaggitExpressiveTheme({
  required Brightness brightness,
  bool useDynamicColor = false,
  ColorScheme? dynamicColorScheme,
}) {
  const seed = Color(0xFF1E3A8A);
  final ColorScheme scheme = (useDynamicColor && dynamicColorScheme != null)
      ? dynamicColorScheme.harmonized()
      : ColorScheme.fromSeed(
          seedColor: seed,
          brightness: brightness,
          dynamicSchemeVariant: useDynamicColor
              ? DynamicSchemeVariant.expressive
              : DynamicSchemeVariant.vibrant,
        );
  final isDark = brightness == Brightness.dark;
  final status = isDark ? BaggitStatusColors.dark : BaggitStatusColors.light;

  return ThemeData(
    useMaterial3: true,
    brightness: brightness,
    colorScheme: scheme,
    scaffoldBackgroundColor: scheme.surfaceContainerLowest,
    extensions: [status],
    textTheme: _buildExpressiveTextTheme(scheme),
    appBarTheme: AppBarTheme(
      elevation: 0,
      scrolledUnderElevation: 1,
      backgroundColor: scheme.surfaceContainerLowest,
      foregroundColor: scheme.onSurface,
      centerTitle: true,
      titleTextStyle: TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.w800,
        letterSpacing: -0.2,
        color: scheme.onSurface,
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      elevation: 0,
      backgroundColor: scheme.surfaceContainerLow,
      indicatorColor: scheme.primaryContainer,
      indicatorShape: const StadiumBorder(),
      height: 76,
      labelTextStyle: WidgetStateProperty.resolveWith((states) {
        final selected = states.contains(WidgetState.selected);
        return TextStyle(
          fontSize: 12,
          fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
          color: selected ? scheme.onSurface : scheme.onSurfaceVariant,
        );
      }),
      iconTheme: WidgetStateProperty.resolveWith((states) {
        final selected = states.contains(WidgetState.selected);
        return IconThemeData(
          size: 24,
          color: selected ? scheme.onPrimaryContainer : scheme.onSurfaceVariant,
        );
      }),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: scheme.surfaceContainerHigh,
      contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(BaggitShapes.inputRadius),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(BaggitShapes.inputRadius),
        borderSide: BorderSide(color: scheme.outlineVariant.withValues(alpha: 0.4)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(BaggitShapes.inputRadius),
        borderSide: BorderSide(color: scheme.primary, width: 2),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(BaggitShapes.inputRadius),
        borderSide: BorderSide(color: scheme.error, width: 1.5),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size.fromHeight(56),
        shape: const StadiumBorder(),
        textStyle: const TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.1,
        ),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size.fromHeight(50),
        shape: const StadiumBorder(),
        side: BorderSide(color: scheme.outlineVariant),
        textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
      ),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: scheme.surfaceContainerHigh,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(BaggitShapes.dialogRadius),
      ),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: scheme.surfaceContainerLow,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(BaggitShapes.sheetRadius),
        ),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
    ),
    chipTheme: ChipThemeData(
      shape: const StadiumBorder(),
      labelStyle: TextStyle(
        fontSize: 12.5,
        fontWeight: FontWeight.w700,
        color: scheme.onSurface,
      ),
    ),
  );
}

TextTheme _buildExpressiveTextTheme(ColorScheme scheme) {
  return TextTheme(
    displayLarge: TextStyle(
      fontSize: 48,
      fontWeight: FontWeight.w900,
      letterSpacing: -1.2,
      color: scheme.onSurface,
    ),
    displaySmall: TextStyle(
      fontSize: 32,
      fontWeight: FontWeight.w900,
      letterSpacing: -0.6,
      color: scheme.onSurface,
    ),
    headlineMedium: TextStyle(
      fontSize: 26,
      fontWeight: FontWeight.w800,
      letterSpacing: -0.4,
      color: scheme.onSurface,
    ),
    headlineSmall: TextStyle(
      fontSize: 22,
      fontWeight: FontWeight.w800,
      letterSpacing: -0.3,
      color: scheme.onSurface,
    ),
    titleMedium: TextStyle(
      fontSize: 16,
      fontWeight: FontWeight.w700,
      color: scheme.onSurface,
    ),
    bodyMedium: TextStyle(
      fontSize: 14,
      fontWeight: FontWeight.w500,
      color: scheme.onSurface,
    ),
    bodySmall: TextStyle(
      fontSize: 12.5,
      fontWeight: FontWeight.w500,
      color: scheme.onSurfaceVariant,
    ),
    labelLarge: TextStyle(
      fontSize: 13.5,
      fontWeight: FontWeight.w800,
      color: scheme.onSurface,
    ),
    labelMedium: TextStyle(
      fontSize: 12,
      fontWeight: FontWeight.w700,
      color: scheme.onSurfaceVariant,
    ),
  );
}
