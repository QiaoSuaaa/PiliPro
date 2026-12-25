import 'dart:typed_data';

import 'package:PiliPlus/models/common/theme/theme_color_type.dart';
import 'package:PiliPlus/utils/storage.dart';
import 'package:PiliPlus/utils/storage_key.dart';
import 'package:PiliPlus/utils/storage_pref.dart';
import 'package:PiliPlus/utils/theme_utils.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';
import 'package:material_ui/material_ui.dart';

/// 用内存设置验证默认配色及用户主题优先级，不访问实际账号或磁盘。
void main() {
  setUpAll(() async {
    GStorage.setting = await Hive.openBox('theme_test', bytes: Uint8List(0));
  });
  tearDown(() async {
    await GStorage.setting.clear();
  });
  tearDownAll(() => GStorage.setting.close());

  test('未设置时使用樱花粉，亮暗模式都保证卡片辅助文字清晰', () {
    expect(Pref.customColor, sakuraThemeIndex);
    final seed = colorThemeTypes[Pref.customColor].color;
    for (final brightness in Brightness.values) {
      final dark = brightness == Brightness.dark;
      final theme = ThemeUtils.getThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: seed,
          brightness: brightness,
        ),
        isDynamic: false,
        isDark: dark,
      );
      final colors = theme.colorScheme;
      final card = dark ? colors.surfaceContainer : colors.surface;
      final text = colors.onSurfaceVariant.computeLuminance() + 0.05;
      final background = card.computeLuminance() + 0.05;
      expect(
        dark ? text / background : background / text,
        greaterThanOrEqualTo(4.5),
      );
      expect(colors.surfaceContainerLow, isNot(card));
    }
  });

  test('动态取色与已保存的绿色均保留原始色板', () async {
    final colors = ColorScheme.fromSeed(seedColor: colorThemeTypes.first.color);
    final dynamicTheme = ThemeUtils.getThemeData(
      colorScheme: colors,
      isDynamic: true,
    );
    expect(dynamicTheme.colorScheme, colors);
    await GStorage.setting.put(SettingBoxKey.customColor, 0);
    expect(Pref.customColor, 0);
    final savedTheme = ThemeUtils.getThemeData(
      colorScheme: colors,
      isDynamic: false,
    );
    expect(savedTheme.colorScheme, colors);
  });

  test('纯黑模式保留黑底和卡片层次', () async {
    await GStorage.setting.put(SettingBoxKey.isPureBlackTheme, true);
    final theme = ThemeUtils.getThemeData(
      colorScheme: const ColorScheme.dark(),
      isDynamic: false,
      isDark: true,
    );
    expect(theme.colorScheme.surface, Colors.black);
    expect(theme.scaffoldBackgroundColor, Colors.black);
    expect(theme.cardTheme.color, isNot(Colors.black));
  });
}
