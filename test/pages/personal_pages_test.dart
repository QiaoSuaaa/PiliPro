import 'dart:typed_data';

import 'package:PiliPlus/common/widgets/personal_tab_bar.dart';
import 'package:PiliPlus/common/widgets/progress_bar/video_progress_indicator.dart';
import 'package:PiliPlus/models_new/download/bili_download_entry_info.dart';
import 'package:PiliPlus/models_new/fav/fav_folder/list.dart';
import 'package:PiliPlus/models_new/follow/list.dart';
import 'package:PiliPlus/models_new/history/history.dart';
import 'package:PiliPlus/models_new/history/list.dart';
import 'package:PiliPlus/models_new/later/list.dart';
import 'package:PiliPlus/models_new/space/space/card.dart';
import 'package:PiliPlus/models_new/space/space/images.dart';
import 'package:PiliPlus/pages/common/multi_select/base.dart';
import 'package:PiliPlus/pages/download/detail/widgets/item.dart';
import 'package:PiliPlus/pages/fav/video/widgets/item.dart';
import 'package:PiliPlus/pages/follow/widgets/follow_item.dart';
import 'package:PiliPlus/pages/history/widgets/item.dart';
import 'package:PiliPlus/pages/later/controller.dart';
import 'package:PiliPlus/pages/later/widgets/video_card_h_later.dart';
import 'package:PiliPlus/pages/member/widget/user_info_card.dart';
import 'package:PiliPlus/pages/whisper/controller.dart';
import 'package:PiliPlus/pages/whisper/view.dart';
import 'package:PiliPlus/services/download/download_service.dart';
import 'package:PiliPlus/utils/storage.dart';
import 'package:PiliPlus/utils/theme_utils.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:hive_ce/hive.dart';
import 'package:material_ui/material_ui.dart';

class _Selection extends Fake implements MultiSelectBase<HistoryItemModel> {
  @override
  final enableMultiSelect = false.obs;

  /// 只记录本地选择状态。
  @override
  void onSelect(HistoryItemModel item) => item.checked = !item.checked;
}

class _Later extends Fake implements BaseLaterController {
  @override
  final enableMultiSelect = false.obs;
  int? removed;

  /// 验证按钮传递的视频编号，不执行移除请求。
  @override
  void toViewDel(BuildContext context, int index, int aid) => removed = aid;
}

class _Download extends Fake implements DownloadService {
  @override
  final curDownload = Rxn<BiliDownloadEntryInfo>();
}

class _Messages extends WhisperController {
  /// 保留真实分类，关闭消息列表请求。
  @override
  Future<void> queryData([bool isRefresh = true]) async {}

  /// 未读数由测试指定。
  @override
  Future<void> queryMsgFeedUnread() async {}
}

/// 在固定列宽下模拟系统主题和字号。
Widget _page(Widget child, double width, double scale, bool dark) {
  return MaterialApp(
    theme: ThemeUtils.getThemeData(
      colorScheme: dark ? const ColorScheme.dark() : const ColorScheme.light(),
      isDynamic: false,
      isDark: dark,
    ),
    home: Scaffold(
      body: MediaQuery(
        data: MediaQueryData(
          size: Size(width, 600),
          textScaler: TextScaler.linear(scale),
        ),
        child: SizedBox(width: width, child: child),
      ),
    ),
  );
}

/// 用本地数据验证个人内容页，不连接账号或下载服务。
void main() {
  setUpAll(() async {
    GStorage.setting = await Hive.openBox('personal_ui', bytes: Uint8List(0));
  });
  tearDown(Get.reset);
  tearDownAll(() => GStorage.setting.close());

  for (final (width, scale, dark) in [
    (320.0, 2.0, true),
    (375.0, 1.0, false),
    (800.0, 1.25, true),
  ]) {
    testWidgets('宽度 $width 分类切换和重复点击', (tester) async {
      final controller = TabController(length: 2, vsync: tester);
      addTearDown(controller.dispose);
      final taps = <int>[];
      await tester.pumpWidget(
        _page(
          PersonalTabBar(
            controller: controller,
            scrollable: false,
            tabs: const [
              Tab(text: '全部(500)'),
              Tab(text: '未看完(120)'),
            ],
            onTap: taps.add,
          ),
          width,
          scale,
          dark,
        ),
      );
      final tab = find.text('未看完(120)');
      await tester.ensureVisible(tab);
      await tester.tap(tab);
      await tester.pumpAndSettle();
      await tester.tap(tab);
      expect(taps, [1, 1]);
      expect(controller.index, 1);
      expect(tester.takeException(), isNull);
    });

    testWidgets('宽度 $width 历史进度、多选、稍后再看和收藏操作', (tester) async {
      final history = HistoryItemModel(
        history: History(business: 'pgc'),
        title: '长标题的观看记录和正在播放的剧集',
        showTitle: '第十集 一段很长的剧集简介',
        videos: 2,
        viewAt: 1700000000,
        authorName: '很长的作者名字',
        duration: 200,
        progress: 100,
      );
      final selection = _Selection();
      final later = _Later();
      var opened = false;
      var saved = false;
      await tester.pumpWidget(
        _page(
          Column(
            children: [
              SizedBox(
                height: 110,
                child: HistoryItem(
                  ctr: selection,
                  item: history,
                  onDelete: (_, _) => fail('未点击删除'),
                ),
              ),
              SizedBox(
                height: 110,
                child: VideoCardHLater(
                  ctr: later,
                  index: 0,
                  videoItem: LaterItemModel.fromJson({
                    'aid': 42,
                    'title': '稍后再看的长标题',
                    'duration': 100,
                    'owner': {'name': '作者'},
                    'stat': {'view': 888888, 'danmaku': 999999},
                  }),
                  onViewLater: (_) => fail('未点击播放'),
                ),
              ),
              SizedBox(
                height: 110,
                child: FavVideoItem(
                  heroTag: '本地',
                  item: FavFolderInfo(
                    title: '收藏夹的长标题测试',
                    intro: '用长简介验证布局和操作区域',
                    mediaCount: 124,
                    attr: dark ? 3 : 2,
                  ),
                  onTap: () => opened = true,
                  onLongPress: () => saved = true,
                ),
              ),
            ],
          ),
          width,
          scale,
          dark,
        ),
      );
      expect(tester.takeException(), isNull);
      expect(find.byType(VideoProgressIndicator), findsOneWidget);
      await tester.longPress(find.byType(HistoryItem));
      expect(selection.enableMultiSelect.value && history.checked, isTrue);
      await tester.tap(find.byTooltip('移除'));
      expect(later.removed, 42);
      expect(find.text(dark ? '私密' : '公开'), findsOneWidget);
      expect(find.text('124个内容'), findsOneWidget);
      await tester.tap(find.byType(FavVideoItem));
      await tester.longPress(find.byType(FavVideoItem));
      expect(opened && saved, isTrue);
    });

    testWidgets('宽度 $width 关注条目与下载进度', (tester) async {
      final download = _Download();
      final entry = BiliDownloadEntryInfo(
        avid: 1,
        bvid: '',
        cover: '',
        title: '超长标题的离线视频',
        isCompleted: false,
        totalBytes: 40000000,
        downloadedBytes: 10000000,
        guessedTotalBytes: 40000000,
        totalTimeMilli: 100000,
        danmakuCount: 0,
        preferedVideoQuality: 80,
      )..entryDirPath = 'test/nonexistent';
      int? selected;
      await tester.pumpWidget(
        _page(
          Column(
            children: [
              FollowItem(
                isOwner: true,
                item: FollowItemModel(
                  mid: 123,
                  uname: '一个有很长名字的用户',
                  sign: '测试很长的个人签名',
                  face: '',
                  attribute: 2,
                ),
                onSelect: (user) => selected = user.mid,
              ),
              SizedBox(
                height: 110,
                child: DetailItem(
                  entry: entry,
                  downloadService: download,
                  showTitle: true,
                  isCurr: true,
                  controller: _Selection(),
                ),
              ),
            ],
          ),
          width,
          scale,
          dark,
        ),
      );
      expect(tester.takeException(), isNull);
      expect(find.text('已关注'), findsOneWidget);
      await tester.tap(find.text('一个有很长名字的用户'));
      expect(selected, 123);
      final bar = find.byType(LinearProgressIndicator);
      expect(tester.widget<LinearProgressIndicator>(bar).value, 0.25);
      download.curDownload.value = entry
        ..status = .pause
        ..downloadedBytes = 20000000;
      await tester.pump();
      expect(tester.widget<LinearProgressIndicator>(bar).value, 0.5);
      expect(find.text(entry.status.message), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('宽度 $width 消息分类与未读角标', (tester) async {
      final ctr = Get.put<WhisperController>(_Messages());
      ctr.unreadCounts[0] = 17;
      await tester.pumpWidget(_page(const WhisperPage(), width, scale, dark));
      expect(tester.takeException(), isNull);
      for (final item in ctr.msgFeedTopItems) {
        expect(find.text(item.name).hitTestable(), findsOneWidget);
      }
      expect(find.text('17'), findsOneWidget);
      ctr.unreadCounts[0] = 0;
      await tester.pump();
      expect(find.text('17'), findsNothing);
    });
  }

  testWidgets('横屏个人空间保留私信与关注入口', (tester) async {
    var followed = false;
    await tester.pumpWidget(
      _page(
        UserInfoCard(
          isOwner: false,
          card: SpaceCard.fromJson({
            'mid': '123',
            'name': '测试用户',
            'face': '',
            'fans': 1234567,
            'attention': 42,
            'sign': '个人签名',
            'level_info': {'current_level': 4},
          }),
          images: SpaceImages(),
          relation: 0,
          onFollow: () => followed = true,
          headerControllerBuilder: PageController.new,
          showLiveMedalWall: () {},
          charges: null,
          chargeCount: null,
          guards: null,
          guardCount: null,
          hasMedal: false,
        ),
        800,
        1.5,
        true,
      ),
    );
    expect(tester.takeException(), isNull);
    expect(find.text('测试用户'), findsOneWidget);
    expect(find.byTooltip('私信'), findsOneWidget);
    await tester.tap(find.byType(FilledButton));
    expect(followed, isTrue);
  });
}
