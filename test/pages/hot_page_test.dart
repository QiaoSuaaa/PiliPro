import 'dart:typed_data';

import 'package:PiliPlus/common/skeleton/video_card_h.dart';
import 'package:PiliPlus/common/widgets/stat/stat.dart';
import 'package:PiliPlus/common/widgets/video_card/video_card_h.dart';
import 'package:PiliPlus/common/widgets/video_popup_menu.dart';
import 'package:PiliPlus/http/loading_state.dart';
import 'package:PiliPlus/models/model_hot_video_item.dart';
import 'package:PiliPlus/pages/hot/controller.dart';
import 'package:PiliPlus/pages/hot/view.dart';
import 'package:PiliPlus/utils/storage.dart';
import 'package:PiliPlus/utils/storage_key.dart';
import 'package:PiliPlus/utils/theme_utils.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:hive_ce/hive.dart';
import 'package:material_ui/material_ui.dart';

class _HotController extends HotController {
  /// 测试自行切换加载状态，避免访问网络。
  @override
  Future<void> queryData([bool isRefresh = true]) async {}
}

/// 用长标题和大播放量检查热门卡片的可用空间。
HotVideoItemModel _video(int index) => HotVideoItemModel.fromJson({
  'title': '热门视频 $index 的长标题用于测试窄屏显示',
  'duration': 1234,
  'pubdate': 1700000000,
  'owner': {'mid': 1, 'name': '测试作者'},
  'stat': {'view': 12345678, 'danmaku': 12345},
});

/// 验证热门入口开关、加载占位、分栏和菜单回调。
void main() {
  setUpAll(() async {
    GStorage.setting = await Hive.openBox('hot_test', bytes: Uint8List(0));
  });
  tearDown(() async {
    Get.reset();
    await GStorage.setting.clear();
  });
  tearDownAll(() => GStorage.setting.close());

  for (final (width, scale, dark, entrances, columns) in [
    (375.0, 1.0, false, false, 1),
    (320.0, 2.0, true, true, 1),
    (482.0, 1.4, false, true, 2),
    (800.0, 1.0, true, false, 2),
  ]) {
    testWidgets('热门页宽度 $width、字号倍率 $scale 保持布局和移除操作', (tester) async {
      final controller = Get.put<HotController>(_HotController());
      if (entrances) {
        await GStorage.setting.put(SettingBoxKey.showHotRcmd, true);
      }
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeUtils.getThemeData(
            colorScheme: dark
                ? const ColorScheme.dark()
                : const ColorScheme.light(),
            isDynamic: false,
            isDark: dark,
          ),
          home: MediaQuery(
            data: MediaQueryData(textScaler: TextScaler.linear(scale)),
            child: Center(
              child: SizedBox(
                width: width,
                height: 580,
                child: const HotPage(),
              ),
            ),
          ),
        ),
      );
      expect(tester.takeException(), isNull);
      for (final title in ['排行榜', '每周必看', '入站必刷']) {
        expect(find.text(title), entrances ? findsOneWidget : findsNothing);
      }
      final skeleton = find.byType(VideoCardHSkeleton).first;
      final bounds = tester.getRect(skeleton);
      final cover = tester.widget<VideoCardHSkeleton>(skeleton).coverSize;
      controller.loadingState.value = Success(List.generate(2, _video));
      await tester.pump();
      expect(tester.takeException(), isNull);
      final cards = find.byType(VideoCardH);
      expect(cards, findsNWidgets(2));
      expect(tester.getRect(cards.first), bounds);
      expect(tester.widget<VideoCardH>(cards.first).coverSize, cover);
      expect(tester.getTopLeft(cards.last).dy == bounds.top, columns == 2);
      final menu = find.byType(VideoPopupMenu).first;
      final stats = find.descendant(
        of: cards.first,
        matching: find.byType(StatWidget),
      );
      expect(stats, findsNWidgets(2));
      expect(
        tester.getRect(stats.last).right,
        lessThanOrEqualTo(tester.getRect(menu).left),
      );
      tester.widget<VideoPopupMenu>(menu).onRemove!();
      await tester.pump();
      expect(cards, findsOneWidget);
      expect(find.textContaining('热门视频 1'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
