import 'dart:io' show Platform;

import 'package:PiliPlus/common/style.dart';
import 'package:PiliPlus/models/common/theme/theme_color_type.dart';
import 'package:PiliPlus/utils/extension/theme_ext.dart';
import 'package:PiliPlus/utils/font_utils.dart';
import 'package:PiliPlus/utils/storage_pref.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoThemeData;
import 'package:flutter/foundation.dart' show PlatformDispatcher;
import 'package:material_ui/material_ui.dart';

class ThemeExt extends ThemeExtension<ThemeExt> {
  final FontWeight bold;

  const ThemeExt({this.bold = .bold});

  @override
  ThemeExt copyWith({FontWeight? bold}) {
    return ThemeExt(bold: bold ?? this.bold);
  }

  @override
  ThemeExt lerp(ThemeExtension<ThemeExt>? other, double t) {
    if (other is! ThemeExt) return this;

    return ThemeExt(bold: bold);
  }
}

abstract final class ThemeUtils {
  static late ThemeData lightTheme;

  static late ThemeData darkTheme;

  static late ThemeMode themeMode;

  static ThemeData get theme {
    if (themeMode == .dark ||
        (themeMode == .system &&
            PlatformDispatcher.instance.platformBrightness == .dark)) {
      return darkTheme;
    }
    return lightTheme;
  }

  static bool get isDarkMode => theme.isDark;

  static String themeUrl(bool isDark) =>
      'native.theme=${isDark ? 2 : 1}&night=${isDark ? 1 : 0}';

  /// 用当前配色构造界面主题，保留系统取色和用户指定的字体。
  static ThemeData getThemeData({
    required ColorScheme colorScheme,
    required bool isDynamic,
    bool isDark = false,
  }) {
    final fontWeight = Pref.appFontWeight;
    final customFont = FontUtils.fontFamily;
    // TODO: remove in next flutter stable
    // https://github.com/flutter/flutter/issues/196630
    // On iOS, leaving fontFamily null resolves Material 3's 'CupertinoSystemText',
    // which CoreText does not recognize and falls back through Helvetica per CJK
    // character (~138x slower TextPainter.layout() on iOS 27.2.1, causing 80-220ms
    // flushLayout() stalls during scrolling). Defaulting to 'PingFang SC' with
    // native CJK fallbacks avoids CoreText fallback while preserving iOS typography.
    final fontFamily = customFont ?? (Platform.isIOS ? 'PingFang SC' : null);
    final fontFamilyFallback = Platform.isIOS
        ? (customFont != null
              ? const [
                  'PingFang SC',
                  'PingFang TC',
                  'PingFang HK',
                  '.AppleSystemUIFont',
                ]
              : const ['PingFang TC', 'PingFang HK', '.AppleSystemUIFont'])
        : null;
    final headingWeight = fontWeight == .normal ? FontWeight.w600 : fontWeight;
    // 樱花粉只在强调处出现，背景与卡片使用中性色分层。
    if (!isDynamic && Pref.customColor == sakuraThemeIndex) {
      colorScheme = colorScheme.copyWith(
        surface: isDark ? const Color(0xFF16171B) : Colors.white,
        surfaceContainerLow: isDark
            ? const Color(0xFF101115)
            : const Color(0xFFF4F5F8),
        surfaceContainer: isDark
            ? const Color(0xFF202126)
            : const Color(0xFFEFEFF3),
        onSurface: isDark ? const Color(0xFFF5F5F7) : const Color(0xFF191A20),
        onSurfaceVariant: isDark
            ? const Color(0xFFB1B3BD)
            : const Color(0xFF646774),
      );
    }
    final highlight = colorScheme.primary.withValues(
      alpha: isDark ? 0.16 : 0.10,
    );

    TextTheme? textTheme;
    if (fontWeight != .normal) {
      final textStyle = TextStyle(fontWeight: fontWeight);
      textTheme = TextTheme(
        displayLarge: textStyle,
        displayMedium: textStyle,
        displaySmall: textStyle,
        headlineLarge: textStyle,
        headlineMedium: textStyle,
        headlineSmall: textStyle,
        titleLarge: textStyle,
        titleMedium: textStyle,
        titleSmall: textStyle,
        bodyLarge: textStyle,
        bodyMedium: textStyle,
        bodySmall: textStyle,
        labelLarge: textStyle,
        labelMedium: textStyle,
        labelSmall: textStyle,
      );
    }

    final theme = ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      fontFamily: fontFamily,
      fontFamilyFallback: fontFamilyFallback,
      textTheme: textTheme,
      appBarTheme: AppBarTheme(
        elevation: 0,
        titleSpacing: 0,
        centerTitle: false,
        scrolledUnderElevation: 0,
        backgroundColor: colorScheme.surface,
        titleTextStyle: TextStyle(
          fontSize: 17,
          fontWeight: headingWeight,
          fontFamily: fontFamily,
          fontFamilyFallback: fontFamilyFallback,
          color: colorScheme.onSurface,
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        elevation: 0,
        backgroundColor: colorScheme.surface,
        surfaceTintColor: Colors.transparent,
        indicatorColor: highlight,
        iconTheme: WidgetStateProperty<IconThemeData>.fromMap({
          WidgetState.selected: IconThemeData(
            color: colorScheme.primary,
            size: 24,
          ),
          WidgetState.any: IconThemeData(
            color: colorScheme.onSurfaceVariant,
            size: 24,
          ),
        }),
        labelTextStyle: WidgetStateProperty<TextStyle>.fromMap({
          WidgetState.selected: TextStyle(
            fontFamily: fontFamily,
            fontSize: 12,
            fontWeight: headingWeight,
            color: colorScheme.primary,
          ),
          WidgetState.any: TextStyle(
            fontFamily: fontFamily,
            fontSize: 12,
            fontWeight: fontWeight,
            color: colorScheme.onSurfaceVariant,
          ),
        }),
      ),
      bottomNavigationBarTheme: BottomNavigationBarThemeData(
        elevation: 0,
        backgroundColor: colorScheme.surface,
        selectedItemColor: colorScheme.primary,
        unselectedItemColor: colorScheme.onSurfaceVariant,
      ),
      navigationRailTheme: NavigationRailThemeData(
        backgroundColor: colorScheme.surface,
        indicatorColor: highlight,
        selectedIconTheme: IconThemeData(color: colorScheme.primary),
        selectedLabelTextStyle: TextStyle(color: colorScheme.primary),
      ),
      snackBarTheme: SnackBarThemeData(
        elevation: 4,
        actionTextColor: colorScheme.primary,
        closeIconColor: colorScheme.secondary,
        backgroundColor: colorScheme.secondaryContainer,
        contentTextStyle: TextStyle(
          fontFamily: fontFamily,
          fontFamilyFallback: fontFamilyFallback,
          fontWeight: fontWeight,
          color: colorScheme.onSecondaryContainer,
        ),
      ),
      popupMenuTheme: PopupMenuThemeData(
        elevation: 4,
        color: isDark ? colorScheme.surfaceContainer : colorScheme.surface,
        shape: const RoundedRectangleBorder(borderRadius: Style.cardRadius),
        surfaceTintColor: Colors.transparent,
      ),
      // 统一关闭卡片阴影以消除高频列表光栅化开销，浅色模式改用极细描边维持层次。
      cardTheme: CardThemeData(
        elevation: 0,
        margin: EdgeInsets.zero,
        color: isDark ? colorScheme.surfaceContainer : colorScheme.surface,
        shape: RoundedRectangleBorder(
          borderRadius: Style.cardRadius,
          side: isDark
              ? BorderSide.none
              : BorderSide(
                  width: 0.5,
                  color: colorScheme.outlineVariant.withValues(alpha: 0.35),
                ),
        ),
        shadowColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
      ),
      progressIndicatorTheme: isDark
          ? ProgressIndicatorThemeData(
              // ignore: deprecated_member_use
              year2023: false,
              refreshBackgroundColor: colorScheme.onInverseSurface,
            )
          // ignore: deprecated_member_use
          : const ProgressIndicatorThemeData(year2023: false),
      dialogTheme: DialogThemeData(
        shape: const RoundedRectangleBorder(borderRadius: Style.dialogRadius),
        surfaceTintColor: Colors.transparent,
        titleTextStyle: TextStyle(
          fontSize: 18,
          fontWeight: headingWeight,
          fontFamily: fontFamily,
          fontFamilyFallback: fontFamilyFallback,
          color: colorScheme.onSurface,
        ),
        backgroundColor: colorScheme.surface,
        constraints: const BoxConstraints(minWidth: 280, maxWidth: 420),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: colorScheme.surface,
        shape: const RoundedRectangleBorder(
          borderRadius: Style.bottomSheetRadius,
        ),
      ),
      // ignore: deprecated_member_use
      sliderTheme: const SliderThemeData(year2023: false),
      tooltipTheme: TooltipThemeData(
        textStyle: TextStyle(
          fontSize: 14,
          color: Colors.white,
          fontFamily: fontFamily,
          fontFamilyFallback: fontFamilyFallback,
          fontWeight: fontWeight,
        ),
        decoration: const BoxDecoration(
          color: Color(0xEB292A30),
          borderRadius: Style.mdRadius,
        ),
      ),
      cupertinoOverrideTheme: CupertinoThemeData(
        selectionHandleColor: colorScheme.primary,
      ),
      switchTheme: const SwitchThemeData(
        padding: .zero,
        materialTapTargetSize: .shrinkWrap,
        thumbIcon: WidgetStateProperty<Icon?>.fromMap(
          <WidgetStatesConstraint, Icon?>{
            WidgetState.selected: Icon(Icons.done),
            WidgetState.any: null,
          },
        ),
      ),
      expansionTileTheme: const ExpansionTileThemeData(
        shape: Border(),
        collapsedShape: Border(),
      ),
      listTileTheme: const ListTileThemeData(controlAffinity: .leading),
      filledButtonTheme: const FilledButtonThemeData(
        style: ButtonStyle(
          shadowColor: WidgetStatePropertyAll(Colors.transparent),
        ),
      ),
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: ZoomPageTransitionsBuilder(),
        },
      ),
      extensions: [
        fontWeight == .normal ? const ThemeExt() : ThemeExt(bold: fontWeight),
      ],
    );
    if (isDark && Pref.isPureBlackTheme) {
      return darkenTheme(theme);
    }
    return theme;
  }

  /// 纯黑模式保持页面底色为黑色，卡片和弹层保留层次。
  static ThemeData darkenTheme(ThemeData theme) {
    final colorScheme = theme.colorScheme;
    final color = colorScheme.surfaceContainerHighest.darken(0.7);
    return theme.copyWith(
      canvasColor: Colors.black,
      scaffoldBackgroundColor: Colors.black,
      appBarTheme: theme.appBarTheme.copyWith(
        backgroundColor: Colors.black,
      ),
      cardTheme: theme.cardTheme.copyWith(
        color: colorScheme.surfaceContainer.darken(0.75),
      ),
      dialogTheme: theme.dialogTheme.copyWith(backgroundColor: color),
      bottomSheetTheme: theme.bottomSheetTheme.copyWith(
        backgroundColor: color,
      ),
      bottomNavigationBarTheme: theme.bottomNavigationBarTheme.copyWith(
        backgroundColor: color,
      ),
      navigationBarTheme: theme.navigationBarTheme.copyWith(
        backgroundColor: color,
      ),
      navigationRailTheme: theme.navigationRailTheme.copyWith(
        backgroundColor: Colors.black,
      ),
      popupMenuTheme: theme.popupMenuTheme.copyWith(color: color),
      colorScheme: colorScheme.copyWith(
        primary: colorScheme.primary.darken(0.1),
        onPrimary: colorScheme.onPrimary.darken(0.1),
        primaryContainer: colorScheme.primaryContainer.darken(0.1),
        onPrimaryContainer: colorScheme.onPrimaryContainer.darken(0.1),
        inversePrimary: colorScheme.inversePrimary.darken(0.1),
        secondary: colorScheme.secondary.darken(0.05),
        onSecondary: colorScheme.onSecondary.darken(0.05),
        secondaryContainer: colorScheme.secondaryContainer.darken(0.05),
        onSecondaryContainer: colorScheme.onSecondaryContainer.darken(0.05),
        error: colorScheme.error.darken(0.05),
        surface: Colors.black,
        onSurface: colorScheme.onSurface.darken(0.15),
        surfaceTint: colorScheme.surfaceTint.darken(),
        inverseSurface: colorScheme.inverseSurface.darken(),
        onInverseSurface: colorScheme.onInverseSurface.darken(),
        surfaceContainerLow: colorScheme.surfaceContainerLow.darken(),
        surfaceContainer: colorScheme.surfaceContainer.darken(),
        surfaceContainerHigh: colorScheme.surfaceContainerHigh.darken(),
        surfaceContainerHighest: colorScheme.surfaceContainerHighest.darken(
          0.4,
        ),
      ),
    );
  }
}
