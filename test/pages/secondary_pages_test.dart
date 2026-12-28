import 'dart:typed_data';

import 'package:PiliPlus/common/style.dart';
import 'package:PiliPlus/common/widgets/icon/custom_icons.dart';
import 'package:PiliPlus/common/widgets/personal_tab_bar.dart';
import 'package:PiliPlus/models_new/follow/list.dart';
import 'package:PiliPlus/models_new/space/space_opus/item.dart';
import 'package:PiliPlus/pages/follow_type/widgets/item.dart';
import 'package:PiliPlus/pages/member_opus/widgets/space_opus_item.dart';
import 'package:PiliPlus/pages/pgc_review/post/view.dart';
import 'package:PiliPlus/pages/setting/widgets/normal_item.dart';
import 'package:PiliPlus/pages/setting/widgets/popup_item.dart';
import 'package:PiliPlus/pages/setting/widgets/switch_item.dart';
import 'package:PiliPlus/pages/share/view.dart';
import 'package:PiliPlus/utils/storage.dart';
import 'package:PiliPlus/utils/theme_utils.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:hive_ce/hive.dart';
import 'package:material_ui/material_ui.dart';

/// 在指定宽度、字号倍率与深浅色主题下包裹待测二级页面组件。
Widget _wrapPage(Widget child, double width, double scale, bool dark) {
  return GetMaterialApp(
    theme: ThemeUtils.getThemeData(
      colorScheme: dark ? const ColorScheme.dark() : const ColorScheme.light(),
      isDynamic: false,
      isDark: dark,
    ),
    home: Scaffold(
      body: MediaQuery(
        data: MediaQueryData(
          size: Size(width, 900),
          textScaler: TextScaler.linear(scale),
        ),
        child: SizedBox(width: width, child: child),
      ),
    ),
  );
}

/// 离线验证设置基类、统一标签栏、用户/图文卡片与交互面板的样式与防溢出表现。
void main() {
  setUpAll(() async {
    GStorage.setting = await Hive.openBox(
      'secondary_pages_ui',
      bytes: Uint8List(0),
    );
  });
  tearDown(Get.reset);
  tearDownAll(() => GStorage.setting.close());

  for (final (width, scale, dark) in [
    (320.0, 2.0, true),
    (375.0, 1.0, false),
    (800.0, 1.25, true),
  ]) {
    testWidgets('宽度 $width 设置基础组件布局、交互与窄屏大字号无溢出', (tester) async {
      var normalTapped = false;
      var switchVal = false;
      var splitTapped = false;
      var selectedOption = '标准模式';

      await tester.pumpWidget(
        _wrapPage(
          SingleChildScrollView(
            child: Column(
              children: [
                NormalItem(
                  title: '一个用于验证窄屏大字号折行的设置项标题',
                  subtitle: '清晰高对比度的次要说明文案，确保深浅色下易于阅读',
                  onTap: (_, _) => normalTapped = true,
                ),
                SetSwitchItem(
                  title: '自动连播开关',
                  subtitle: '开启后自动播放下一个视频',
                  setKey: 'test_switch_$width',
                  onChanged: (v) => switchVal = v,
                ),
                SetSwitchItem(
                  title: '拆分型设置开关项',
                  subtitle: '左侧点击进入详情，右侧独立开关',
                  setKey: 'test_split_$width',
                  defaultVal: true,
                  isSplit: true,
                  onTap: (_) => splitTapped = true,
                ),
                PopupListTile<String>(
                  title: const Text('默认清晰度选择'),
                  descPosType: DescPosType.subtitle,
                  value: () => (selectedOption, selectedOption),
                  itemBuilder: (_) => const [
                    PopupMenuItem(value: '标准模式', child: Text('标准模式')),
                    PopupMenuItem(value: '极简模式', child: Text('极简模式')),
                  ],
                  onSelected: (value, refresh) {
                    selectedOption = value;
                    refresh();
                  },
                ),
                PopupListTile<String>(
                  title: const Text('标题同行超长设置名称'),
                  descPosType: DescPosType.title,
                  value: () => (selectedOption, '当前选中非常长的状态描述文本'),
                  itemBuilder: (_) => const [
                    PopupMenuItem(value: '标准模式', child: Text('标准模式')),
                  ],
                  onSelected: (_, _) {},
                ),
              ],
            ),
          ),
          width,
          scale,
          dark,
        ),
      );
      expect(tester.takeException(), isNull);
      await tester.tap(find.text('一个用于验证窄屏大字号折行的设置项标题'));
      expect(normalTapped, isTrue);

      await tester.tap(find.byType(Switch).first);
      await tester.pump();
      expect(switchVal, isTrue);

      await tester.tap(find.text('拆分型设置开关项'));
      expect(splitTapped, isTrue);
      expect(tester.takeException(), isNull);
    });

    testWidgets('宽度 $width PersonalTabBar 省略与传入 onTap 及大字号自适应滚动', (
      tester,
    ) async {
      int? tappedIndex;
      await tester.pumpWidget(
        _wrapPage(
          DefaultTabController(
            length: 3,
            child: Column(
              children: [
                const PersonalTabBar(
                  controller: null,
                  scrollable: false,
                  tabs: [
                    Tab(text: '关键词'),
                    Tab(text: '正则规则'),
                    Tab(text: '屏蔽用户'),
                  ],
                ),
                PersonalTabBar(
                  controller: null,
                  onTap: (i) => tappedIndex = i,
                  tabs: const [
                    Tab(text: '全部动态'),
                    Tab(text: '视频投稿'),
                    Tab(text: '图文专栏'),
                  ],
                ),
              ],
            ),
          ),
          width,
          scale,
          dark,
        ),
      );
      expect(tester.takeException(), isNull);
      final firstTabBar = tester.widget<TabBar>(find.byType(TabBar).first);
      expect(firstTabBar.isScrollable, scale * 14 > 18);

      await tester.tap(find.text('视频投稿'));
      await tester.pump();
      expect(tappedIndex, 1);
      expect(tester.takeException(), isNull);
    });

    testWidgets('宽度 $width 关注列表项与空间图文卡片样式及回调无溢出', (tester) async {
      var followTapped = false;
      await tester.pumpWidget(
        _wrapPage(
          SingleChildScrollView(
            child: Column(
              children: [
                FollowTypeItem(
                  item: FollowItemModel(
                    mid: 10086,
                    uname: '一个超长昵称的关注用户用于测试大字号不溢出',
                    face: '',
                    sign: '这是一段用于测试高对比度副标题显示与单行省略截断效果的个人签名内容',
                  ),
                  onTap: () => followTapped = true,
                ),
                SizedBox(
                  width: width > 360 ? 220 : width - 24,
                  child: SpaceOpusItem(
                    item: SpaceOpusItemModel.fromJson({
                      'opus_id': '9001',
                      'content': '无封面纯文字空间图文卡片内容，验证统一 14dp 圆角卡片样式与正文排版。',
                      'stat': {'like': '128'},
                    }),
                  ),
                ),
                SizedBox(
                  width: width > 360 ? 220 : width - 24,
                  child: SpaceOpusItem(
                    item: SpaceOpusItemModel.fromJson({
                      'opus_id': '9002',
                      'content': '带封面比例图文卡片验证圆角裁切与底部点赞渐变层。',
                      'cover': {'url': '', 'width': 400, 'height': 300},
                      'stat': {'like': '2.3万'},
                    }),
                  ),
                ),
              ],
            ),
          ),
          width,
          scale,
          dark,
        ),
      );
      expect(tester.takeException(), isNull);
      await tester.tap(find.byType(FollowTypeItem));
      expect(followTapped, isTrue);

      final card = tester.widget<Card>(find.byType(Card).first);
      final shape = card.shape as RoundedRectangleBorder;
      expect(shape.borderRadius, Style.cardRadius);
      expect(tester.takeException(), isNull);
    });

    testWidgets('宽度 $width 分享面板与番剧短评面板窄屏大字号无溢出及评分交互', (
      tester,
    ) async {
      await tester.pumpWidget(
        _wrapPage(
          SingleChildScrollView(
            child: Column(
              children: [
                SharePanel(
                  content: const {'title': '测试分享视频标题'},
                  userList: [
                    UserModel(
                      mid: 1,
                      name: '特别长的联系人昵称',
                      avatar: '',
                      selected: true,
                    ),
                    UserModel(mid: 2, name: '好友二号', avatar: ''),
                  ],
                ),
                const SizedBox(
                  height: 520,
                  child: PgcReviewPostPanel(
                    name: '一部标题非常非常长的热门番剧名称用于验证单行省略',
                    mediaId: 12345,
                  ),
                ),
              ],
            ),
          ),
          width,
          scale,
          dark,
        ),
      );
      expect(tester.takeException(), isNull);
      expect(find.text('分享给'), findsOneWidget);
      expect(find.text('发送'), findsOneWidget);
      expect(find.text('发布'), findsOneWidget);

      final publishFinder = find.widgetWithText(FilledButton, '发布');
      expect(tester.widget<FilledButton>(publishFinder).onPressed, isNull);

      await tester.tap(find.byIcon(CustomIcons.star_favorite_line).first);
      await tester.pump();
      expect(tester.widget<FilledButton>(publishFinder).onPressed, isNotNull);
      expect(tester.takeException(), isNull);
    });
  }
}
