import 'dart:convert';
import 'dart:typed_data';

import 'package:PiliPlus/grpc/bilibili/im/type.pb.dart' show Msg, MsgType;
import 'package:PiliPlus/models/model_avatar.dart';
import 'package:PiliPlus/models/model_owner.dart';
import 'package:PiliPlus/models/search/result.dart';
import 'package:PiliPlus/models_new/fav/fav_detail/cnt_info.dart';
import 'package:PiliPlus/models_new/fav/fav_detail/media.dart';
import 'package:PiliPlus/pages/fav_create/view.dart';
import 'package:PiliPlus/pages/fav_detail/controller.dart';
import 'package:PiliPlus/pages/fav_detail/widget/fav_video_card.dart';
import 'package:PiliPlus/pages/search_panel/article/widgets/item.dart';
import 'package:PiliPlus/pages/search_panel/live/widgets/item.dart';
import 'package:PiliPlus/pages/search_panel/pgc/widgets/item.dart';
import 'package:PiliPlus/pages/search_panel/user/widgets/item.dart';
import 'package:PiliPlus/pages/whisper_detail/widget/chat_item.dart';
import 'package:PiliPlus/utils/storage.dart';
import 'package:PiliPlus/utils/theme_utils.dart';
import 'package:fixnum/fixnum.dart' show Int64;
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:hive_ce/hive.dart';
import 'package:material_ui/material_ui.dart';

/// 模拟收藏夹控制器，用于验证卡片点击、多选与取消收藏回调。
class _FakeFavController extends Fake implements BaseFavController {
  @override
  final enableMultiSelect = false.obs;

  @override
  bool get isOwner => true;

  @override
  int get mediaId => 1001;

  int? viewedId;
  int? canceledId;

  /// 记录本地多选状态切换。
  @override
  void onSelect(FavDetailItemModel item) => item.checked = !item.checked;

  /// 记录视频点击回调，不发起路由跳转。
  @override
  void onViewFav(FavDetailItemModel item, int? index) => viewedId = item.id;

  /// 记录取消收藏回调，不发起网络请求。
  @override
  Future<void> onCancelFav(int index, int id, int type) async {
    canceledId = id;
  }
}

/// 在指定宽度、字号倍率与深浅色主题下包裹待测组件。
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
          size: Size(width, 800),
          textScaler: TextScaler.linear(scale),
        ),
        child: SizedBox(width: width, child: child),
      ),
    ),
  );
}

/// 离线验证第一批核心页面的卡片排版、窄屏大字号防溢出与交互回调。
void main() {
  setUpAll(() async {
    GStorage.setting = await Hive.openBox('core_pages_ui', bytes: Uint8List(0));
  });
  tearDown(Get.reset);
  tearDownAll(() => GStorage.setting.close());

  for (final (width, scale, dark) in [
    (320.0, 2.0, true),
    (375.0, 1.0, false),
    (800.0, 1.25, true),
  ]) {
    testWidgets('宽度 $width 搜索结果各类卡片无溢出', (tester) async {
      await tester.pumpWidget(
        _wrapPage(
          SingleChildScrollView(
            child: Column(
              children: [
                SearchPgcItem(
                  item: SearchPgcItemModel(
                    seasonId: 101,
                    seasonTypeName: '番剧',
                    cover: '',
                    title: const [
                      (isEm: true, text: '测试番剧'),
                      (isEm: false, text: ' 超长标题用于验证窄屏和大字号折行表现'),
                    ],
                    mediaScore: const {'score': 9.8},
                    areas: '日本',
                    pubtime: 1700000000,
                    styles: '科幻/热血/奇幻',
                    indexShow: '全24话',
                  ),
                ),
                SearchUserItem(
                  item: SearchUserItemModel(
                    mid: 202,
                    uname: '一个名字非常非常长的认证UP主账号名称测试',
                    upic: '',
                    level: 6,
                    fans: 123456,
                    videos: 88,
                    officialVerify: BaseOfficialVerify.fromJson({
                      'type': 0,
                      'desc': 'bilibili 知名科技区高能创作认证机构与个人',
                    }),
                  ),
                ),
                SizedBox(
                  height: 220 + 60 * scale,
                  width: width > 360 ? 220 : width - 24,
                  child: LiveItem(
                    liveItem: SearchLiveItemModel(
                      roomid: 303,
                      cover: '',
                      title: const [
                        (isEm: true, text: '直播中'),
                        (isEm: false, text: ' 超长直播间标题测试与双行截断效果'),
                      ],
                      uname: '超长主播昵称验证省略号截断',
                      cateName: '虚拟主播综合娱乐分区',
                      online: 98765,
                    ),
                  ),
                ),
                SearchArticleItem(
                  item: SearchArticleItemModel(
                    id: 404,
                    title: const [
                      (isEm: true, text: '专栏'),
                      (isEm: false, text: ' 有封面与自适应媒体行的长标题测试'),
                    ],
                    imageUrls: const [''],
                    pubTime: 1700000000,
                    view: 1200,
                    reply: 35,
                  ),
                ),
                SearchArticleItem(
                  item: SearchArticleItemModel(
                    id: 405,
                    title: const [
                      (isEm: false, text: '无封面专栏卡片测试与统计显示'),
                    ],
                    imageUrls: const [],
                    pubTime: 1700000000,
                    view: 86,
                    reply: 4,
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
      expect(find.text('评分 9.8'), findsOneWidget);
      expect(find.textContaining('粉丝：'), findsOneWidget);
      expect(find.textContaining('围观'), findsOneWidget);
      expect(find.text('1200浏览 · 35评论'), findsOneWidget);
    });

    testWidgets('宽度 $width 收藏视频卡片布局、多选与取消收藏', (tester) async {
      final ctr = _FakeFavController();
      final item = FavDetailItemModel(
        id: 77,
        type: 2,
        title: '收藏夹长标题视频条目验证自适应列宽与按钮不遮挡',
        cover: '',
        duration: 365,
        favTime: 1700000000,
        upper: Owner(mid: 1, name: '长昵称创作者'),
        cntInfo: CntInfo(play: 54321, danmaku: 321),
      );
      await tester.pumpWidget(
        _wrapPage(
          SizedBox(
            height: 120,
            child: FavVideoCardH(item: item, index: 0, ctr: ctr),
          ),
          width,
          scale,
          dark,
        ),
      );
      expect(tester.takeException(), isNull);
      await tester.tap(find.byType(FavVideoCardH));
      expect(ctr.viewedId, 77);
      await tester.tap(find.byTooltip('取消收藏'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('确定取消'));
      await tester.pumpAndSettle();
      expect(ctr.canceledId, 77);
      await tester.longPress(find.byType(FavVideoCardH));
      expect(ctr.enableMultiSelect.value && item.checked, isTrue);
      expect(tester.takeException(), isNull);
    });

    testWidgets('宽度 $width 私信气泡双向样式与长按回调', (tester) async {
      var longPressed = false;
      final selfMsg = Msg(
        msgType: MsgType.EN_MSG_TYPE_TEXT.value,
        content: jsonEncode({'content': '这是一条自己发出的较长私信消息用于检验圆角气泡排版'}),
        timestamp: Int64(1700000000),
      );
      final peerMsg = Msg(
        msgType: MsgType.EN_MSG_TYPE_TEXT.value,
        msgSource: 8,
        content: jsonEncode({'content': '收到，这是一条带自动回复标记的对方私信消息'}),
        timestamp: Int64(1700000120),
      );
      await tester.pumpWidget(
        _wrapPage(
          SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Column(
              children: [
                ChatItem(
                  item: selfMsg,
                  eInfos: null,
                  onLongPress: () => longPressed = true,
                  onSecondaryTapUp: null,
                  isOwner: true,
                ),
                ChatItem(
                  item: peerMsg,
                  eInfos: null,
                  onLongPress: () {},
                  onSecondaryTapUp: null,
                  isOwner: false,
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
      expect(find.text('此条消息为自动回复'), findsOneWidget);
      final bubbleBox = tester.getRect(
        find.descendant(
          of: find.byType(ChatItem).first,
          matching: find.byType(Container),
        ),
      );
      await tester.longPressAt(bubbleBox.topLeft + const Offset(4, 4));
      expect(longPressed, isTrue);
    });

    testWidgets('宽度 $width 创建收藏夹分组卡片表单与开关交互', (tester) async {
      await tester.pumpWidget(
        _wrapPage(const CreateFavPage(), width, scale, dark),
      );
      expect(tester.takeException(), isNull);
      expect(find.text('创建'), findsOneWidget);
      expect(find.text('封面'), findsOneWidget);
      expect(find.text('公开'), findsOneWidget);
      final sw = find.byType(Switch);
      expect(tester.widget<Switch>(sw).value, isFalse);
      await tester.tap(sw);
      await tester.pump();
      expect(tester.widget<Switch>(sw).value, isTrue);
      expect(tester.takeException(), isNull);
    });
  }
}
