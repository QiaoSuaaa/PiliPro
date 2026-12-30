import 'dart:typed_data';

import 'package:PiliPlus/common/style.dart';
import 'package:PiliPlus/common/widgets/sliver/sliver_constrained_cross_axis.dart';
import 'package:PiliPlus/models/common/video/vertical_video_layout.dart';
import 'package:PiliPlus/models/common/video/video_layout_profile.dart';
import 'package:PiliPlus/pages/video/widgets/video_layout.dart';
import 'package:PiliPlus/pages/video/widgets/video_layout_constraints.dart';
import 'package:PiliPlus/pages/video/widgets/video_layout_sheet.dart';
import 'package:PiliPlus/plugin/pl_player/models/video_fit_type.dart';
import 'package:PiliPlus/utils/global_data.dart';
import 'package:PiliPlus/utils/storage.dart';
import 'package:PiliPlus/utils/storage_pref.dart';
import 'package:PiliPlus/utils/waterfall.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';
import 'package:material_ui/material_ui.dart';

/// 用于测试 DynMixin.buildPage 单列宽度行为的最小宿主类。
class _DynMixinHost with DynMixin {}

/// 验证 PC 端竖屏视频布局切换规则与单列动态页宽屏约束。
void main() {
  setUpAll(() async {
    GStorage.setting = await Hive.openBox(
      'desktop_layout_test',
      bytes: Uint8List(0),
    );
  });

  tearDownAll(() => GStorage.setting.close());

  group('defineVideoLayoutType 竖屏视频布局映射', () {
    const pcWide = BoxConstraints.tightFor(width: 1440, height: 900);

    test('桌面宽屏播放竖屏视频时按设置项切换三种布局', () {
      expect(
        defineVideoLayoutType(
          pcWide,
          horizontalScreen: true,
          isVertical: true,
          verticalVideoLayout: VerticalVideoLayout.leftFullHeight,
        ),
        VideoLayoutType.SV,
      );
      expect(
        defineVideoLayoutType(
          pcWide,
          horizontalScreen: true,
          isVertical: true,
          verticalVideoLayout: VerticalVideoLayout.centerThreeColumn,
        ),
        VideoLayoutType.HLV,
      );
      expect(
        defineVideoLayoutType(
          pcWide,
          horizontalScreen: true,
          isVertical: true,
          verticalVideoLayout: VerticalVideoLayout.standard,
        ),
        VideoLayoutType.HLH,
      );
    });

    test('横屏视频与手机竖屏行为不受竖屏视频设置影响', () {
      expect(
        defineVideoLayoutType(
          pcWide,
          horizontalScreen: true,
          isVertical: false,
          verticalVideoLayout: VerticalVideoLayout.leftFullHeight,
        ),
        VideoLayoutType.HLH,
      );
      expect(
        defineVideoLayoutType(
          const BoxConstraints.tightFor(width: 390, height: 844),
          horizontalScreen: false,
          isVertical: true,
          verticalVideoLayout: VerticalVideoLayout.leftFullHeight,
        ),
        VideoLayoutType.V,
      );
    });
  });

  group('VideoLayout 左侧全高竖屏（SV）尺寸与保护', () {
    testWidgets('1440x900 宽屏下左侧占满高度且右侧留出宽敞面板', (tester) async {
      tester.view.physicalSize = const Size(1440, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        const Directionality(
          textDirection: TextDirection.ltr,
          child: Center(
            child: SizedBox(
              width: 1440,
              height: 900,
              child: VideoLayout(
                layoutType: VideoLayoutType.SV,
                appBar: null,
                player: ColoredBox(key: Key('player'), color: Colors.black),
                body: ColoredBox(key: Key('body'), color: Colors.white),
                intro: null,
                padding: EdgeInsets.zero,
                isPortrait: false,
                isFullScreen: false,
              ),
            ),
          ),
        ),
      );
      expect(tester.takeException(), isNull);
      final playerSize = tester.getSize(find.byKey(const Key('player')));
      final bodySize = tester.getSize(find.byKey(const Key('body')));
      expect(playerSize.height, 900);
      expect(playerSize.width, closeTo(900 / Style.aspectRatio16x9, 1.0));
      expect(bodySize.width, closeTo(1440 - playerSize.width, 1.0));
    });

    testWidgets('760x800 偏窄横屏下右侧面板至少保留 380dp 宽', (tester) async {
      tester.view.physicalSize = const Size(760, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        const Directionality(
          textDirection: TextDirection.ltr,
          child: Center(
            child: SizedBox(
              width: 760,
              height: 800,
              child: VideoLayout(
                layoutType: VideoLayoutType.SV,
                appBar: null,
                player: ColoredBox(key: Key('player'), color: Colors.black),
                body: ColoredBox(key: Key('body'), color: Colors.white),
                intro: null,
                padding: EdgeInsets.zero,
                isPortrait: false,
                isFullScreen: false,
              ),
            ),
          ),
        ),
      );
      expect(tester.takeException(), isNull);
      final bodySize = tester.getSize(find.byKey(const Key('body')));
      expect(bodySize.width, greaterThanOrEqualTo(380.0));
    });
  });

  group('DynMixin 单列动态宽屏宽度约束', () {
    test('关闭瀑布流时单列最大宽度放宽至至少 680dp', () {
      final host = _DynMixinHost();
      final prev = GlobalData().dynamicsWaterfallFlow;
      addTearDown(() => GlobalData().dynamicsWaterfallFlow = prev);

      GlobalData().dynamicsWaterfallFlow = false;
      final wrapped = host.buildPage(const SliverToBoxAdapter());
      expect(wrapped, isA<CenteredSliverConstrainedCrossAxis>());
      final constrained = wrapped as CenteredSliverConstrainedCrossAxis;
      expect(constrained.maxExtent, greaterThanOrEqualTo(680.0));
    });
  });

  group('VideoLayoutProfile 自定义排版、占比与镜像', () {
    test('横竖屏独立持久化配置与序列化还原', () async {
      const portrait = VideoLayoutProfile(
        style: VideoLayoutStyle.rightFullHeight,
        widthRatio: 0.50,
        videoFit: VideoFitType.cover,
      );
      const landscape = VideoLayoutProfile(
        style: VideoLayoutStyle.rightSplit,
        widthRatio: 0.62,
        videoFit: VideoFitType.ratio_16x9,
      );

      await Pref.saveVideoLayoutProfile(portrait, isVerticalVideo: true);
      await Pref.saveVideoLayoutProfile(landscape, isVerticalVideo: false);

      expect(Pref.videoLayoutProfileFor(isVerticalVideo: true), portrait);
      expect(Pref.videoLayoutProfileFor(isVerticalVideo: false), landscape);

      await Pref.resetVideoLayoutProfile(isVerticalVideo: true);
      await Pref.resetVideoLayoutProfile(isVerticalVideo: false);
    });

    test('defineVideoLayoutType 按横竖屏自定义配置映射布局类型', () {
      const pcWide = BoxConstraints.tightFor(width: 1440, height: 900);
      expect(
        defineVideoLayoutType(
          pcWide,
          horizontalScreen: true,
          isVertical: true,
          layoutProfile: const VideoLayoutProfile(
            style: VideoLayoutStyle.rightFullHeight,
            widthRatio: 0.50,
          ),
        ),
        VideoLayoutType.SV,
      );
      expect(
        defineVideoLayoutType(
          pcWide,
          horizontalScreen: true,
          isVertical: false,
          layoutProfile: const VideoLayoutProfile(
            style: VideoLayoutStyle.leftFullHeight,
            widthRatio: 0.60,
          ),
        ),
        VideoLayoutType.SH,
      );
      expect(
        defineVideoLayoutType(
          pcWide,
          horizontalScreen: true,
          isVertical: false,
          layoutProfile: const VideoLayoutProfile(
            style: VideoLayoutStyle.rightSplit,
            widthRatio: 0.65,
          ),
        ),
        VideoLayoutType.HLH,
      );
    });

    testWidgets('50% 自定义宽度占比与左右镜像（右侧全高）位置校验', (tester) async {
      tester.view.physicalSize = const Size(1440, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        const Directionality(
          textDirection: TextDirection.ltr,
          child: Center(
            child: SizedBox(
              width: 1440,
              height: 900,
              child: VideoLayout(
                layoutType: VideoLayoutType.SV,
                appBar: null,
                player: ColoredBox(key: Key('player'), color: Colors.black),
                body: ColoredBox(key: Key('body'), color: Colors.white),
                intro: null,
                padding: EdgeInsets.zero,
                isPortrait: false,
                isFullScreen: false,
                playerWidthRatio: 0.50,
                mirrorHorizontal: true,
              ),
            ),
          ),
        ),
      );

      expect(tester.takeException(), isNull);
      final playerRect = tester.getRect(find.byKey(const Key('player')));
      final bodyRect = tester.getRect(find.byKey(const Key('body')));
      expect(playerRect.width, closeTo(720.0, 1.0));
      expect(bodyRect.width, closeTo(720.0, 1.0));
      expect(bodyRect.left, closeTo(0.0, 1.0));
      expect(playerRect.left, closeTo(720.0, 1.0));
    });

    testWidgets('VideoLayoutSheet 面板可正常渲染并切换方向与占比', (tester) async {
      tester.view.physicalSize = const Size(480, 720);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: Center(
              child: SizedBox(
                width: 420,
                child: VideoLayoutSheet(
                  initialIsVertical: true,
                  currentVideoIsVertical: true,
                ),
              ),
            ),
          ),
        ),
      );

      expect(tester.takeException(), isNull);
      expect(find.text('视频布局与排版'), findsOneWidget);
      expect(find.text('50% 一半'), findsOneWidget);

      await tester.tap(find.text('右侧全高'));
      await tester.pumpAndSettle();
      expect(
        Pref.videoLayoutProfileFor(isVerticalVideo: true).style,
        VideoLayoutStyle.rightFullHeight,
      );

      await Pref.resetVideoLayoutProfile(isVerticalVideo: true);
    });
  });
}
