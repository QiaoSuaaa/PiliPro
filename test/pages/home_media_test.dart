import 'dart:typed_data';

import 'package:PiliPlus/common/widgets/pair.dart';
import 'package:PiliPlus/http/loading_state.dart';
import 'package:PiliPlus/models/common/home_tab_type.dart';
import 'package:PiliPlus/models_new/fav/fav_pgc/list.dart';
import 'package:PiliPlus/models_new/live/live_feed_index/card_data_list_item.dart';
import 'package:PiliPlus/models_new/live/live_feed_index/card_list.dart';
import 'package:PiliPlus/models_new/live/live_second_list/tag.dart';
import 'package:PiliPlus/models_new/pgc/pgc_index_result/list.dart';
import 'package:PiliPlus/models_new/pgc/pgc_timeline/result.dart';
import 'package:PiliPlus/pages/live/controller.dart';
import 'package:PiliPlus/pages/live/view.dart';
import 'package:PiliPlus/pages/live/widgets/live_item_app.dart';
import 'package:PiliPlus/pages/pgc/controller.dart';
import 'package:PiliPlus/pages/pgc/view.dart';
import 'package:PiliPlus/pages/pgc/widgets/pgc_card_v_timeline.dart';
import 'package:PiliPlus/pages/pgc_index/widgets/pgc_card_v_pgc_index.dart';
import 'package:PiliPlus/services/account_service.dart';
import 'package:PiliPlus/utils/storage.dart';
import 'package:PiliPlus/utils/storage_key.dart';
import 'package:PiliPlus/utils/theme_utils.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:hive_ce/hive.dart';
import 'package:material_ui/material_ui.dart';

class _Account extends GetxService implements AccountService {
  @override
  final face = ''.obs;
  @override
  final isLogin = false.obs;
}

class _Pgc extends PgcController {
  _Pgc({required super.tabType});

  /// 使用本地推荐列表，不请求分页接口。
  @override
  Future<void> queryData([bool isRefresh = true]) async {}

  /// 保留测试指定的观看进度。
  @override
  Future<void> queryPgcFollow([bool isRefresh = true]) async {}

  /// 由测试指定今天和下一天的节目。
  @override
  Future<void> queryPgcTimeline() async {}
}

class _Live extends LiveController {
  /// 测试保留分区和标签切换逻辑，仅替换网络请求。
  @override
  Future<void> queryData([bool isRefresh = true]) async {}
}

/// 使用不同宽度、字号和主题渲染真实页面。
Widget _page(Widget child, double width, double scale, bool dark) {
  return MaterialApp(
    theme: ThemeUtils.getThemeData(
      colorScheme: dark ? const ColorScheme.dark() : const ColorScheme.light(),
      isDynamic: false,
      isDark: dark,
    ),
    home: Scaffold(
      body: MediaQuery(
        data: MediaQueryData(textScaler: TextScaler.linear(scale)),
        child: SizedBox(width: width, height: 600, child: child),
      ),
    ),
  );
}

/// 构造两天的播出安排，验证切换后的剧集信息。
TimelineResult _day(int day) => TimelineResult.fromJson({
  'date': '12-$day',
  'is_today': day == 25 ? 1 : 0,
  'day_of_week': day == 25 ? 5 : 6,
  'episodes': [
    {
      'title': '今日新番 $day',
      'follow': 1,
      'pub_time': '18:30',
      'pub_index': '第 $day 话',
    },
  ],
});

/// 检查三页在窄屏、大字号和宽屏下的布局和交互。
void main() {
  setUpAll(() async {
    GStorage.setting = await Hive.openBox('media_test', bytes: Uint8List(0));
  });
  setUp(() {
    Get.put<AccountService>(_Account());
  });
  tearDown(() async {
    Get.reset();
    await GStorage.setting.clear();
  });
  tearDownAll(() => GStorage.setting.close());

  for (final (width, scale, dark) in [
    (320.0, 2.0, true),
    (360.0, 0.85, false),
    (375.0, 1.0, false),
    (800.0, 1.25, true),
  ]) {
    for (final type in [HomeTabType.bangumi, HomeTabType.cinema]) {
      testWidgets('${type.label} 宽度 $width 保留追看进度和推荐', (tester) async {
        if (width == 320) {
          await GStorage.setting.put(SettingBoxKey.isPureBlackTheme, true);
        }
        final account = Get.find<AccountService>();
        account.isLogin.value = true;
        final ctr = Get.put<PgcController>(_Pgc(tabType: type), tag: type.name);
        ctr.followCount.value = 1234;
        ctr.followState.value = Success([
          FavPgcItemModel(
            title: '这是一个很长的追剧标题',
            progress: '看到第八集',
            isFinish: 0,
            renewalTime: '每周五十八点三十分更新',
          ),
        ]);
        ctr.timelineState.value = Success([_day(25), _day(26)]);
        ctr.loadingState.value = Success([
          PgcIndexItem.fromJson({
            'title': '推荐影片',
            'index_show': '更新至第十二集',
            'order': '1234.5 万次播放',
            'badge': '会员专享',
          }),
        ]);
        await tester.pumpWidget(
          _page(PgcPage(tabType: type), width, scale, dark),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.text('看到第八集'), findsOneWidget);
        // 追看记录和时间表可能占满首屏，先滚动到按需构建的推荐区。
        ctr.scrollController.jumpTo(
          ctr.scrollController.position.maxScrollExtent,
        );
        await tester.pumpAndSettle();
        final recommendation = find.byType(PgcCardVPgcIndex);
        expect(recommendation, findsOneWidget);
        await tester.ensureVisible(recommendation);
        await tester.pumpAndSettle();
        expect(recommendation.hitTestable(), findsOneWidget);
        ctr.scrollController.jumpTo(0);
        await tester.pumpAndSettle();
        if (type == HomeTabType.bangumi) {
          expect(find.text('最近追番 1234'), findsOneWidget);
          expect(find.text('追番时间表'), findsOneWidget);
          expect(find.text('第 25 话'), findsOneWidget);
          await tester.ensureVisible(find.text('12-26 周六'));
          await tester.pumpAndSettle();
          await tester.tap(find.text('12-26 周六'));
          await tester.pumpAndSettle();
          expect(find.text('第 26 话'), findsOneWidget);
        } else {
          expect(find.text('最近追剧 1234'), findsOneWidget);
          expect(find.byType(PgcCardVTimeline), findsNothing);
          expect(find.text('追番时间表'), findsNothing);
        }
        account.isLogin.value = false;
        await tester.pumpAndSettle();
        expect(find.text('看到第八集'), findsNothing);
        expect(find.text('推荐影片'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('直播宽度 $width 保留关注、首帧、分区和排序', (tester) async {
      final ctr = Get.put<LiveController>(_Live());
      ctr.topState.value = Pair(
        first: LiveCardList.fromJson({
          'card_data': {
            'my_idol_v1': {
              'extra_info': {'total_count': 123},
              'list': [
                {'uname': '已关注的主播', 'roomid': 1},
              ],
            },
          },
        }),
        second: LiveCardList.fromJson({
          'card_data': {
            'area_entrance_v3': {
              'list': [
                {'title': '音乐', 'area_v2_id': 5, 'area_v2_parent_id': 2},
              ],
            },
          },
        }),
      );
      final room = CardLiveItem.fromJson({
        'title': '这是一个很长的直播间标题用来测试换行',
        'uname': '这是一个很长的主播名称',
        'area_name': '这是一个很长的直播分区名',
        'watched_show': {'text_large': '1234.5万人看过'},
        'feedback': [
          {'title': '反馈', 'subtitle': '选择原因', 'reasons': []},
        ],
      });
      ctr.loadingState.value = Success(List.filled(24, room));
      await tester.pumpWidget(_page(const LivePage(), width, scale, dark));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('123人正在直播'), findsOneWidget);
      expect(find.byTooltip('直播反馈'), findsWidgets);
      await tester.tap(find.byTooltip('切换首帧'));
      await tester.pumpAndSettle();
      final card = tester.widget<LiveCardVApp>(find.byType(LiveCardVApp).first);
      expect(card.showFirstFrame, isTrue);
      await tester.ensureVisible(find.text('音乐'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('音乐'));
      await tester.pumpAndSettle();
      expect(ctr.areaId, 5);
      ctr.newTags = [
        LiveSecondTag.fromJson({'name': '综合', 'sort_type': 'default'}),
        LiveSecondTag.fromJson({'name': '人气', 'sort_type': 'hot'}),
      ];
      ctr.loadingState.refresh();
      await tester.pumpAndSettle();
      ctr.scrollController.jumpTo(250);
      await tester.pumpAndSettle();
      await tester.tap(find.text('人气'));
      await tester.pumpAndSettle();
      expect(ctr.sortType, 'hot');
      expect(find.byTooltip('全部标签').hitTestable(), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
