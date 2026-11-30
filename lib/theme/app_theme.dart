import 'package:flutter/material.dart';

/// Colores tomados del oso de la pantalla de inicio.
class BearColors {
  BearColors._();

  // Pelaje (de claro a oscuro)
  static const furLight = Color(0xFFE4F0F6); // base clara del rostro
  static const furMid = Color(0xFFC4DCE6); // tono medio
  static const furShadow = Color(0xFFB2CEDB); // sombra suave
  static const furDeep = Color(0xFFA3C0CF); // sombra profunda

  // Azul profundo derivado del pelaje, para botones y textos destacados
  static const blue = Color(0xFF3D6F8A);
  static const blueDark = Color(0xFF26506A);

  // Rasgos faciales: tinta cálida para textos
  static const ink = Color(0xFF524950);
  static const inkSoft = Color(0xFF6C626A);

  // Bufanda: acento para las acciones importantes
  static const scarf = Color(0xFFB0445A);
  static const scarfLight = Color(0xFFC95B6E);
  static const scarfDark = Color(0xFF96354B);
  static const scarfDeep = Color(0xFF782438);
}

/// Paleta y temas (claro / oscuro) de la app.
class AppTheme {
  AppTheme._();

  /// Fondo del oso en el login (igual al del archivo Rive).
  static const Color pastelBlue = Color(0xFFA9CCE3);

  /// Fondo del oso en modo oscuro.
  static const Color pastelBlueDeep = Color(0xFF6E9CBF);

  static final BorderRadius radius = BorderRadius.circular(16);

  static const String font = 'Nunito';

  static const _light = ColorScheme(
    brightness: Brightness.light,
    primary: BearColors.blue,
    onPrimary: Colors.white,
    primaryContainer: BearColors.furMid,
    onPrimaryContainer: Color(0xFF1C3A4B),
    secondary: BearColors.scarf,
    onSecondary: Colors.white,
    secondaryContainer: Color(0xFFF7DDE2),
    onSecondaryContainer: BearColors.scarfDeep,
    tertiary: BearColors.inkSoft,
    onTertiary: Colors.white,
    error: Color(0xFFC62828),
    onError: Colors.white,
    errorContainer: Color(0xFFFDE3E3),
    onErrorContainer: Color(0xFF8C1D1D),
    surface: Color(0xFFF3F8FB),
    onSurface: BearColors.ink,
    onSurfaceVariant: BearColors.inkSoft,
    surfaceContainerLowest: Colors.white,
    surfaceContainerLow: Color(0xFFF3F8FB),
    surfaceContainer: Color(0xFFECF4F8),
    surfaceContainerHigh: Color(0xFFE4F0F6),
    surfaceContainerHighest: Color(0xFFD7E8F0),
    outline: BearColors.furDeep,
    outlineVariant: BearColors.furMid,
    shadow: Color(0xFF1C3A4B),
    inverseSurface: BearColors.ink,
    onInverseSurface: Colors.white,
    inversePrimary: BearColors.furMid,
  );

  static const _dark = ColorScheme(
    brightness: Brightness.dark,
    primary: BearColors.furShadow,
    onPrimary: Color(0xFF14303F),
    primaryContainer: Color(0xFF2E5468),
    onPrimaryContainer: BearColors.furLight,
    secondary: Color(0xFFE8899A),
    onSecondary: Color(0xFF4A1220),
    secondaryContainer: BearColors.scarfDeep,
    onSecondaryContainer: Color(0xFFFFD9DF),
    tertiary: Color(0xFFCFC4CC),
    onTertiary: Color(0xFF2E272C),
    error: Color(0xFFFF8A80),
    onError: Color(0xFF5C0F0F),
    errorContainer: Color(0xFF7A1E1E),
    onErrorContainer: Color(0xFFFFDAD6),
    surface: Color(0xFF131C23),
    onSurface: BearColors.furLight,
    onSurfaceVariant: BearColors.furShadow,
    surfaceContainerLowest: Color(0xFF0F171D),
    surfaceContainerLow: Color(0xFF18232B),
    surfaceContainer: Color(0xFF1C2932),
    surfaceContainerHigh: Color(0xFF22313B),
    surfaceContainerHighest: Color(0xFF2A3B46),
    outline: Color(0xFF5E7684),
    outlineVariant: Color(0xFF344854),
    shadow: Colors.black,
    inverseSurface: BearColors.furLight,
    onInverseSurface: BearColors.ink,
    inversePrimary: BearColors.blue,
  );

  static ThemeData light() => _build(_light);
  static ThemeData dark() => _build(_dark);

  static ThemeData _build(ColorScheme scheme) {
    final isDark = scheme.brightness == Brightness.dark;
    final background = isDark ? scheme.surface : BearColors.furLight;
    // Tarjetas blancas en claro; un poco más claras que el fondo en oscuro
    final cardColor = isDark
        ? scheme.surfaceContainer
        : scheme.surfaceContainerLowest;

    final base = ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      fontFamily: font,
    );
    final text = base.textTheme.apply(
      bodyColor: scheme.onSurface,
      displayColor: scheme.onSurface,
    );

    return base.copyWith(
      scaffoldBackgroundColor: background,
      textTheme: text.copyWith(
        headlineSmall: text.headlineSmall?.copyWith(
          fontWeight: FontWeight.w800,
        ),
        titleLarge: text.titleLarge?.copyWith(fontWeight: FontWeight.w800),
        titleMedium: text.titleMedium?.copyWith(fontWeight: FontWeight.w700),
        titleSmall: text.titleSmall?.copyWith(fontWeight: FontWeight.w700),
        labelLarge: text.labelLarge?.copyWith(fontWeight: FontWeight.w700),
      ),
      appBarTheme: AppBarTheme(
        centerTitle: false,
        elevation: 0,
        scrolledUnderElevation: 0,
        backgroundColor: background,
        surfaceTintColor: Colors.transparent,
        foregroundColor: scheme.onSurface,
        titleTextStyle: TextStyle(
          fontFamily: font,
          fontSize: 24,
          fontWeight: FontWeight.w900,
          color: scheme.onSurface,
        ),
      ),
      cardTheme: CardThemeData(
        elevation: isDark ? 0 : 1.5,
        margin: EdgeInsets.zero,
        color: cardColor,
        surfaceTintColor: Colors.transparent,
        shadowColor: scheme.shadow.withValues(alpha: isDark ? 0.4 : 0.14),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: cardColor,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 16,
        ),
        prefixIconColor: scheme.primary,
        hintStyle: TextStyle(color: scheme.onSurfaceVariant),
        border: OutlineInputBorder(
          borderRadius: radius,
          borderSide: BorderSide(color: scheme.outlineVariant),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: radius,
          borderSide: BorderSide(
            color: isDark ? scheme.outlineVariant : Colors.transparent,
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: radius,
          borderSide: BorderSide(color: scheme.primary, width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: radius,
          borderSide: BorderSide(color: scheme.error),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: radius,
          borderSide: BorderSide(color: scheme.error, width: 2),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size.fromHeight(54),
          shape: RoundedRectangleBorder(borderRadius: radius),
          textStyle: const TextStyle(
            fontFamily: font,
            fontSize: 16,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          shape: RoundedRectangleBorder(borderRadius: radius),
          textStyle: const TextStyle(
            fontFamily: font,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          textStyle: const TextStyle(
            fontFamily: font,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: BearColors.scarf,
        foregroundColor: Colors.white,
        elevation: 3,
        highlightElevation: 6,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        extendedTextStyle: const TextStyle(
          fontFamily: font,
          fontSize: 16,
          fontWeight: FontWeight.w800,
        ),
      ),
      // Chips: blancos; el seleccionado en azul con texto blanco
      chipTheme: ChipThemeData(
        backgroundColor: cardColor,
        selectedColor: scheme.primary,
        disabledColor: scheme.surfaceContainerHighest,
        side: BorderSide.none,
        shape: const StadiumBorder(),
        showCheckmark: false,
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        iconTheme: IconThemeData(color: scheme.primary, size: 18),
        labelStyle: TextStyle(
          fontFamily: font,
          fontWeight: FontWeight.w700,
          color: scheme.onSurface,
        ),
        // Texto del chip seleccionado
        secondaryLabelStyle: TextStyle(
          fontFamily: font,
          fontWeight: FontWeight.w800,
          color: scheme.onPrimary,
        ),
        secondarySelectedColor: scheme.primary,
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          minimumSize: const WidgetStatePropertyAll(Size.fromHeight(50)),
          side: WidgetStatePropertyAll(
            BorderSide(color: scheme.outlineVariant),
          ),
          backgroundColor: WidgetStateProperty.resolveWith(
            (s) =>
                s.contains(WidgetState.selected) ? scheme.primary : cardColor,
          ),
          foregroundColor: WidgetStateProperty.resolveWith(
            (s) => s.contains(WidgetState.selected)
                ? scheme.onPrimary
                : scheme.onSurface,
          ),
          iconColor: WidgetStateProperty.resolveWith(
            (s) => s.contains(WidgetState.selected)
                ? scheme.onPrimary
                : scheme.primary,
          ),
          textStyle: const WidgetStatePropertyAll(
            TextStyle(fontFamily: font, fontWeight: FontWeight.w800),
          ),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        height: 72,
        elevation: 0,
        backgroundColor: cardColor,
        surfaceTintColor: Colors.transparent,
        indicatorColor: scheme.primaryContainer,
        iconTheme: WidgetStateProperty.resolveWith(
          (s) => IconThemeData(
            color: s.contains(WidgetState.selected)
                ? scheme.onPrimaryContainer
                : scheme.onSurfaceVariant,
          ),
        ),
        labelTextStyle: WidgetStateProperty.resolveWith(
          (s) => TextStyle(
            fontFamily: font,
            fontSize: 12,
            fontWeight: s.contains(WidgetState.selected)
                ? FontWeight.w800
                : FontWeight.w600,
            color: s.contains(WidgetState.selected)
                ? scheme.onSurface
                : scheme.onSurfaceVariant,
          ),
        ),
      ),
      badgeTheme: const BadgeThemeData(
        backgroundColor: BearColors.scarf,
        textColor: Colors.white,
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: isDark ? scheme.surfaceContainerLow : background,
        surfaceTintColor: Colors.transparent,
        dragHandleColor: scheme.outline,
        showDragHandle: true,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: cardColor,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
        titleTextStyle: TextStyle(
          fontFamily: font,
          fontSize: 20,
          fontWeight: FontWeight.w800,
          color: scheme.onSurface,
        ),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: cardColor,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: scheme.inverseSurface,
        contentTextStyle: TextStyle(
          fontFamily: font,
          fontWeight: FontWeight.w600,
          color: scheme.onInverseSurface,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      dividerTheme: DividerThemeData(
        color: scheme.outlineVariant.withValues(alpha: 0.6),
        space: 1,
      ),
      listTileTheme: ListTileThemeData(iconColor: scheme.primary),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: scheme.primary,
        linearTrackColor: scheme.primaryContainer,
      ),
    );
  }

  /// Degradado azul del pelaje para encabezados
  static LinearGradient heroGradient(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: isDark
          ? const [Color(0xFF2E5468), Color(0xFF1C3A4B)]
          : const [BearColors.blue, Color(0xFF5E91AB)],
    );
  }

  /// Degradado de la bufanda para lo más importante (ventas, cobrar)
  static LinearGradient accentGradient(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: isDark
          ? const [BearColors.scarfDark, BearColors.scarfDeep]
          : const [BearColors.scarfLight, BearColors.scarfDark],
    );
  }

  /// Sombra suave y azulada para elementos que flotan
  static List<BoxShadow> softShadow(BuildContext context, {Color? color}) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return [
      BoxShadow(
        color: (color ?? Theme.of(context).colorScheme.shadow).withValues(
          alpha: isDark ? 0.35 : 0.18,
        ),
        blurRadius: 18,
        offset: const Offset(0, 8),
      ),
    ];
  }

  /// Naranja para el aviso "Poco stock" (funciona en claro y oscuro).
  static Color warning(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark
      ? const Color(0xFFFFB74D)
      : const Color(0xFFE65100);

  /// Verde para éxito y cambio (funciona en claro y oscuro).
  static Color success(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark
      ? const Color(0xFF81C784)
      : const Color(0xFF2E7D32);
}
