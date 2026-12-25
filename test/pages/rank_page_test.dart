import 'dart:typed_data';
import 'dart:ui' show SemanticsRole;

import 'package:PiliPlus/common/skeleton/video_card_h.dart';
import 'package:PiliPlus/common/style.dart';
import 'package:PiliPlus/common/widgets/flutter/vertical_tabs.dart';
import 'package:PiliPlus/common/widgets/stat/stat.dart';
import 'package:PiliPlus/common/widgets/video_card/video_card_h.dart';
import 'package:PiliPlus/common/widgets/video_popup_menu.dart';
import 'package:PiliPlus/http/loading_state.dart';
import 'package:PiliPlus/models/common/rank_type.dart';
import 'package:PiliPlus/models/model_hot_video_item.dart';
import 'package:PiliPlus/models_new/pgc/pgc_rank/pgc_rank_item_model.dart';
import 'package:PiliPlus/pages/main/controller.dart';
import 'package:PiliPlus/pages/rank/controller.dart';
import 'package:PiliPlus/pages/rank/view.dart';
import 'package:PiliPlus/pages/rank/zone/controller.dart';
import 'package:PiliPlus/pages/rank/zone/widget/pgc_rank_item.dart';
import 'package:PiliPlus/utils/storage.dart';
import 'package:PiliPlus/utils/storage_key.dart';
import 'package:PiliPlus/utils/theme_utils.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:hive_ce/hive.dart';
import 'package:material_ui/material_ui.dart';

class _MainController extends GetxController implements MainController {
  /// 只提供分类栏滚动定位需要的导航信息。
  @override
  bool get useBottomNav => false;

  /// 其它主页面功能不参与分区测试。
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _ZoneController extends ZoneController {
  /// 由测试提供两种榜单数据，不访问网络。
  @override
  Future<void> queryData([bool isRefresh = true]) async {}
}

/// 构造带长标题和大播放量的普通视频。
HotVideoItemModel _video(int index) => HotVideoItemModel.fromJson({
  'title': '分区视频 $index 的长标题用于测试窄屏排版',
  'duration': 1234,
  'pubdate': 1700000000,
  'owner': {'mid': 1, 'name': '测试作者'},
  'stat': {'view': 12345678, 'danmaku': 12345},
});

/// 验证分类切换、点击回顶和不同类型的榜单布局。
void main() {
  setUpAll(() async {
    GStorage.setting = await Hive.openBox('rank_test', bytes: Uint8List(0));
  });
  tearDown(() async {
    Get.reset();
    await GStorage.setting.clear();
  });
  tearDownAll(() => GStorage.setting.close());

  for (final (width, scale, dark, pureBlack) in [
    (320.0, 2.0, true, true),
    (375.0, 1.0, false, false),
    (560.0, 1.4, true, false),
    (800.0, 1.0, false, false),
  ]) {
    testWidgets('分区宽度 $width、字号倍率 $scale 切换视频与番剧榜单', (tester) async {
      Get.put<MainController>(_MainController());
      final videos = Get.put<ZoneController>(_ZoneController(), tag: '0null');
      final anime = Get.put<ZoneController>(_ZoneController(), tag: 'null1');
      if (pureBlack) {
        await GStorage.setting.put(SettingBoxKey.isPureBlackTheme, true);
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
          home: Scaffold(
            body: MediaQuery(
              data: MediaQueryData(textScaler: TextScaler.linear(scale)),
              child: SizedBox(
                width: width,
                height: 560,
                child: const RankPage(),
              ),
            ),
          ),
        ),
      );
      expect(tester.takeException(), isNull);
      expect(find.byType(VerticalTab), findsNWidgets(RankType.values.length));
      final selected = find.byWidgetPredicate(
        (widget) =>
            widget is Semantics &&
            widget.properties.role == SemanticsRole.tab &&
            widget.properties.selected == true,
      );
      expect(
        find.descendant(of: selected, matching: find.text('全站')),
        findsOneWidget,
      );
      final skeleton = find.byType(VideoCardHSkeleton).first;
      final bounds = tester.getRect(skeleton);
      videos.loadingState.value = Success(List.generate(20, _video));
      await tester.pump();
      final cards = find.byType(VideoCardH);
      expect(tester.getRect(cards.first), bounds);
      expect(tester.getRect(cards.at(1)).top == bounds.top, width >= 560);
      final stats = find.descendant(
        of: cards.first,
        matching: find.byType(StatWidget),
      );
      final menu = find.byType(VideoPopupMenu).first;
      expect(
        tester.getRect(stats.last).right,
        lessThanOrEqualTo(tester.getRect(menu).left),
      );
      tester.widget<VideoPopupMenu>(menu).onRemove!();
      await tester.pump();
      expect(videos.loadingState.value.data, hasLength(19));
      videos.scrollController.jumpTo(180);
      await tester.pump();
      await tester.tap(find.text('全站'));
      await tester.pumpAndSettle();
      expect(videos.scrollController.offset, 0);

      anime.loadingState.value = Success([
        PgcRankItemModel.fromJson({
          'title': '一部名字很长的番剧',
          'new_ep': {'index_show': '更新至第十二集'},
          'stat': {'view': 12345678, 'follow': 654321},
        }),
      ]);
      await tester.tap(find.text('番剧'));
      await tester.pumpAndSettle();
      expect(
        Get.find<RankController>().tabController.index,
        RankType.anime.index,
      );
      expect(
        find.descendant(of: selected, matching: find.text('番剧')),
        findsOneWidget,
      );
      final poster = tester.widget<PgcRankItem>(find.byType(PgcRankItem));
      expect(
        poster.coverSize.aspectRatio,
        closeTo(Style.aspectRatio3x4, 0.001),
      );
      expect(find.text('更新至第十二集'), findsOneWidget);
      expect(find.byType(StatWidget), findsNWidgets(2));
      expect(tester.takeException(), isNull);
    });
  }
}
