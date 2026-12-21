import 'package:flutter/material.dart';

abstract final class ConsumerColors {
  static const backgroundColor = Color(0xffF4F7F3);
  static const surface = Color(0xffFFFFFF);
  static const primary = Color(0xffA9340A);
  static const price = Color(0xffB4380D);
  static const lightOrange = Color(0xffFFF1E7);
  static const orangeBorder = Color(0xffF0B58F);

  static const mainText = Color(0xff202522);
  static const secondaryText = Color(0xff68716B);
  static const whiteButtonText = Color(0xffFFFFFF);
  static const divider = Color(0xffD9E0DA);

  static const available = Color(0xff216B43);
  static const availableBackground = Color(0xffE7F2E8);
  static const limited = Color(0xffA56B00);
  static const limitedBackground = Color(0xffFFF2D6);
  static const soldOut = Color(0xffB42318);
  static const soldOutBackground = Color(0xffFDE8E7);
  static const lowestPrice = Color(0xff216B43);
  static const lowestPriceBackground = Color(0xffE7F2E8);

  static const shadow = Color(0x14202522);

  // Compatibility names used by existing presentation widgets.
  static const orange = primary;
  static const ink = mainText;
  static const muted = secondaryText;
  static const line = divider;
  static const orangeLight = lightOrange;
  static const cream = backgroundColor;
  static const green = available;
  static const amber = limited;
  static const red = soldOut;
  static const action = LinearGradient(
    colors: [primary, primary],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );
  static const background = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [backgroundColor, backgroundColor, backgroundColor, surface],
    stops: [0, .16, .42, 1],
  );
}

ThemeData consumerTheme() {
  final border = OutlineInputBorder(
    borderRadius: BorderRadius.circular(13),
    borderSide: const BorderSide(color: ConsumerColors.divider),
  );
  return ThemeData(
    useMaterial3: true,
    fontFamily: 'Roboto',
    colorScheme: ColorScheme.fromSeed(
      seedColor: ConsumerColors.primary,
    ).copyWith(
      primary: ConsumerColors.primary,
      onPrimary: ConsumerColors.whiteButtonText,
      secondary: ConsumerColors.price,
      onSecondary: ConsumerColors.whiteButtonText,
      surface: ConsumerColors.surface,
      onSurface: ConsumerColors.mainText,
      onSurfaceVariant: ConsumerColors.secondaryText,
      error: ConsumerColors.soldOut,
      onError: ConsumerColors.whiteButtonText,
      primaryFixed: ConsumerColors.lightOrange,
      primaryFixedDim: ConsumerColors.orangeBorder,
      onPrimaryFixed: ConsumerColors.primary,
      onPrimaryFixedVariant: ConsumerColors.mainText,
      secondaryFixed: ConsumerColors.lightOrange,
      secondaryFixedDim: ConsumerColors.orangeBorder,
      onSecondaryFixed: ConsumerColors.primary,
      onSecondaryFixedVariant: ConsumerColors.mainText,
      tertiaryFixed: ConsumerColors.limitedBackground,
      tertiaryFixedDim: ConsumerColors.limited,
      onTertiaryFixed: ConsumerColors.limited,
      onTertiaryFixedVariant: ConsumerColors.mainText,
      primaryContainer: ConsumerColors.lightOrange,
      onPrimaryContainer: ConsumerColors.primary,
      secondaryContainer: ConsumerColors.lightOrange,
      onSecondaryContainer: ConsumerColors.primary,
      tertiary: ConsumerColors.limited,
      onTertiary: ConsumerColors.whiteButtonText,
      tertiaryContainer: ConsumerColors.limitedBackground,
      onTertiaryContainer: ConsumerColors.limited,
      errorContainer: ConsumerColors.soldOutBackground,
      onErrorContainer: ConsumerColors.soldOut,
      surfaceTint: Colors.transparent,
      surfaceDim: ConsumerColors.backgroundColor,
      surfaceBright: ConsumerColors.surface,
      surfaceContainerLowest: ConsumerColors.surface,
      surfaceContainerLow: ConsumerColors.backgroundColor,
      surfaceContainer: ConsumerColors.backgroundColor,
      surfaceContainerHigh: ConsumerColors.lightOrange,
      surfaceContainerHighest: ConsumerColors.backgroundColor,
      inverseSurface: ConsumerColors.mainText,
      onInverseSurface: ConsumerColors.whiteButtonText,
      inversePrimary: ConsumerColors.lightOrange,
      shadow: ConsumerColors.shadow,
      outline: ConsumerColors.divider,
      outlineVariant: ConsumerColors.divider,
    ),
    scaffoldBackgroundColor: ConsumerColors.backgroundColor,
    textTheme: const TextTheme(
      headlineLarge: TextStyle(
        fontSize: 30,
        height: 1.08,
        fontWeight: FontWeight.w700,
        letterSpacing: -1,
      ),
      headlineMedium: TextStyle(
        fontSize: 25,
        height: 1.12,
        fontWeight: FontWeight.w700,
        letterSpacing: -1,
      ),
      headlineSmall: TextStyle(
        fontSize: 23,
        height: 1.12,
        fontWeight: FontWeight.w700,
        letterSpacing: -1,
      ),
      titleLarge: TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.w700,
        letterSpacing: -.3,
      ),
      titleMedium: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
      titleSmall: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
      bodyLarge: TextStyle(fontSize: 13, height: 1.5),
      bodyMedium: TextStyle(fontSize: 13, height: 1.5),
      bodySmall: TextStyle(
        fontSize: 12,
        height: 1.5,
        color: ConsumerColors.muted,
      ),
      labelLarge: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
      labelMedium: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
      labelSmall: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
    ),
    navigationBarTheme: NavigationBarThemeData(
      height: 62,
      backgroundColor: ConsumerColors.surface,
      elevation: 0,
      indicatorColor: ConsumerColors.lightOrange,
      labelTextStyle: WidgetStateProperty.resolveWith(
        (states) => TextStyle(
          fontSize: 12,
          fontWeight: states.contains(WidgetState.selected)
              ? FontWeight.w700
              : FontWeight.w500,
          color: states.contains(WidgetState.selected)
              ? ConsumerColors.primary
              : ConsumerColors.secondaryText,
        ),
      ),
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: ConsumerColors.backgroundColor,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleSpacing: 0,
      toolbarHeight: 52,
      titleTextStyle: TextStyle(
        fontFamily: 'Roboto',
        fontSize: 20,
        fontWeight: FontWeight.w700,
        color: ConsumerColors.ink,
        letterSpacing: -1,
      ),
    ),
    progressIndicatorTheme: const ProgressIndicatorThemeData(
      color: ConsumerColors.primary,
      linearTrackColor: ConsumerColors.lightOrange,
    ),
    inputDecorationTheme: InputDecorationTheme(
      isDense: true,
      prefixIconConstraints: const BoxConstraints(minWidth: 40, minHeight: 40),
      suffixIconConstraints: const BoxConstraints(minWidth: 40, minHeight: 40),
      filled: true,
      fillColor: ConsumerColors.surface,
      border: border,
      enabledBorder: border,
      focusedBorder: border.copyWith(
        borderSide: const BorderSide(color: ConsumerColors.orange, width: 1.5),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
      labelStyle: const TextStyle(fontSize: 12, color: ConsumerColors.muted),
      errorMaxLines: 3,
    ),
    cardTheme: CardThemeData(
      elevation: 0,
      shadowColor: ConsumerColors.shadow,
      color: ConsumerColors.surface,
      surfaceTintColor: Colors.transparent,
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: ConsumerColors.line),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(48, 48),
        backgroundColor: ConsumerColors.primary,
        foregroundColor: ConsumerColors.whiteButtonText,
        disabledBackgroundColor: ConsumerColors.divider,
        disabledForegroundColor: ConsumerColors.secondaryText,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(48, 48),
        foregroundColor: ConsumerColors.mainText,
        disabledForegroundColor: ConsumerColors.secondaryText,
        disabledBackgroundColor: ConsumerColors.backgroundColor,
        backgroundColor: ConsumerColors.surface,
        side: const BorderSide(color: ConsumerColors.line),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: ConsumerColors.surface,
      selectedColor: ConsumerColors.primary,
      disabledColor: ConsumerColors.backgroundColor,
      side: const BorderSide(color: ConsumerColors.line),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(99)),
      labelStyle: const TextStyle(
        fontSize: 12,
        color: ConsumerColors.mainText,
      ),
      secondaryLabelStyle: const TextStyle(
        fontSize: 12,
        color: ConsumerColors.whiteButtonText,
      ),
      showCheckmark: false,
      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 5),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: ConsumerColors.primary,
        disabledForegroundColor: ConsumerColors.secondaryText,
      ),
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.all(ConsumerColors.surface),
      trackColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected)
            ? ConsumerColors.primary
            : ConsumerColors.divider,
      ),
      trackOutlineColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected)
            ? ConsumerColors.primary
            : ConsumerColors.divider,
      ),
    ),
    checkboxTheme: CheckboxThemeData(
      fillColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected)
            ? ConsumerColors.primary
            : ConsumerColors.surface,
      ),
      checkColor: WidgetStateProperty.all(ConsumerColors.whiteButtonText),
    ),
    radioTheme: RadioThemeData(
      fillColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected)
            ? ConsumerColors.primary
            : ConsumerColors.secondaryText,
      ),
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: ButtonStyle(
        backgroundColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected)
              ? ConsumerColors.primary
              : ConsumerColors.surface,
        ),
        foregroundColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected)
              ? ConsumerColors.whiteButtonText
              : ConsumerColors.secondaryText,
        ),
        textStyle: const WidgetStatePropertyAll(
          TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
        ),
      ),
    ),
    listTileTheme: const ListTileThemeData(
      contentPadding: EdgeInsets.symmetric(horizontal: 14, vertical: 4),
      iconColor: ConsumerColors.primary,
      titleTextStyle: TextStyle(
        fontFamily: 'Roboto',
        fontSize: 14,
        fontWeight: FontWeight.w600,
        color: ConsumerColors.ink,
      ),
      subtitleTextStyle: TextStyle(
        fontFamily: 'Roboto',
        fontSize: 12,
        height: 1.5,
        color: ConsumerColors.muted,
      ),
    ),
    dividerTheme: const DividerThemeData(
      color: ConsumerColors.line,
      thickness: 1,
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: ConsumerColors.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: ConsumerColors.surface,
      showDragHandle: true,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: ConsumerColors.ink,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    ),
  );
}
