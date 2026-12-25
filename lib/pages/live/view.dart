import 'dart:math' show max;

import 'package:PiliPlus/common/skeleton/video_card_v.dart';
import 'package:PiliPlus/common/sliver_single_child_delegate.dart';
import 'package:PiliPlus/common/style.dart';
import 'package:PiliPlus/common/widgets/button/icon_button.dart';
import 'package:PiliPlus/common/widgets/button/more_btn.dart';
import 'package:PiliPlus/common/widgets/flutter/refresh_indicator.dart';
import 'package:PiliPlus/common/widgets/image/network_img_layer.dart';
import 'package:PiliPlus/common/widgets/loading_widget/http_error.dart';
import 'package:PiliPlus/common/widgets/pair.dart';
import 'package:PiliPlus/common/widgets/sliver/sliver_pinned_header.dart';
import 'package:PiliPlus/http/loading_state.dart';
import 'package:PiliPlus/models_new/live/live_feed_index/card_data_list_item.dart';
import 'package:PiliPlus/models_new/live/live_feed_index/card_list.dart';
import 'package:PiliPlus/pages/live/controller.dart';
import 'package:PiliPlus/pages/live/widgets/live_item_app.dart';
import 'package:PiliPlus/pages/live/widgets/sliver_pinned_header.dart';
import 'package:PiliPlus/pages/live_area/view.dart';
import 'package:PiliPlus/pages/live_follow/view.dart';
import 'package:PiliPlus/pages/search/widgets/search_text.dart';
import 'package:PiliPlus/utils/extension/theme_ext.dart';
import 'package:PiliPlus/utils/grid.dart';
import 'package:PiliPlus/utils/page_utils.dart';
import 'package:PiliPlus/utils/platform_utils.dart';
import 'package:PiliPlus/utils/storage_pref.dart';
import 'package:PiliPlus/utils/theme_utils.dart';
import 'package:get/get.dart';
import 'package:material_design_icons_flutter/material_design_icons_flutter.dart';
import 'package:material_ui/material_ui.dart';

class LivePage extends StatefulWidget {
  const LivePage({super.key});

  /// 创建直播首页状态。
  @override
  State<LivePage> createState() => _LivePageState();
}

class _LivePageState extends State<LivePage>
    with AutomaticKeepAliveClientMixin {
  final LiveController controller = Get.put(LiveController());
  late TextScaler textScaler;
  late ColorScheme colorScheme;

  /// 返回直播页时保留当前分区和列表位置。
  @override
  bool get wantKeepAlive => true;

  /// 吸顶区域和列表使用同一背景，避免滚动时透出卡片。
  Color get _background => colorScheme.isDark && Pref.isPureBlackTheme
      ? colorScheme.surface
      : colorScheme.surfaceContainerLow;

  /// 响应主题和系统字号变化。
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    textScaler = MediaQuery.textScalerOf(context);
    colorScheme = ColorScheme.of(context);
  }

  /// 保留原有滚动、刷新和底部导航留白。
  @override
  Widget build(BuildContext context) {
    super.build(context);
    return Container(
      color: _background,
      padding: const .symmetric(horizontal: Style.safeSpace),
      child: refreshIndicator(
        key: controller.refreshKey,
        onRefresh: controller.onRefresh,
        child: CustomScrollView(
          controller: controller.scrollController,
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            Obx(() => _buildTop(controller.topState.value)),
            Obx(() => _buildBody(controller.loadingState.value)),
            const SliverPadding(padding: .only(bottom: 100)),
          ],
        ),
      ),
    );
  }

  /// 关注区收起后，固定栏高度包含分区按钮及上下留白。
  Widget _buildTop(Pair<LiveCardList?, LiveCardList?> data) {
    final list = data.second?.cardData?.areaEntranceV3?.list;
    if (list == null) return const SliverToBoxAdapter();

    final areaHeight = max(44.0, 30 + textScaler.scale(14));
    final area = _buildLiveArea(list, areaHeight);

    final follow = data.first;
    if (follow != null) {
      return LiveSliverPinnedHeader(
        areaHeight: areaHeight + 16,
        backgroundColor: _background,
        callback: controller.onTopHeightChanged,
        child: Column(
          children: [..._buildFollowList(follow), area],
        ),
      );
    }

    controller.onTopHeightChanged(0.0);
    return SliverPinnedHeader(
      backgroundColor: _background,
      child: area,
    );
  }

  /// 分区与排序标签共用选中状态和文字配色。
  Widget _filterChip({
    required String text,
    required bool selected,
    required double fontSize,
    required VoidCallback onTap,
  }) {
    return Semantics(
      selected: selected,
      button: true,
      child: SearchText(
        text: text,
        height: 1,
        fontSize: fontSize,
        padding: const .symmetric(horizontal: 14, vertical: 15),
        bgColor: selected ? colorScheme.primaryContainer : colorScheme.surface,
        textColor: selected
            ? colorScheme.onPrimaryContainer
            : colorScheme.onSurfaceVariant,
        onTap: (_) => onTap(),
      ),
    );
  }

  /// 分类可以横滑，首帧、赛事和全部标签按钮固定在右侧。
  Widget _buildLiveArea(List<CardLiveItem> list, double areaHeight) {
    return Padding(
      padding: const .symmetric(vertical: 8.0),
      child: Row(
        children: [
          Expanded(
            child: SizedBox(
              height: areaHeight,
              child: Obx(() {
                final areaIndex = controller.areaIndex.value;
                return ListView.separated(
                  scrollDirection: .horizontal,
                  padding: const .only(right: 8),
                  physics: const AlwaysScrollableScrollPhysics(),
                  separatorBuilder: (_, _) => const SizedBox(width: 8),
                  itemBuilder: (context, index) {
                    final isFirst = index == 0;
                    late final item = list[index - 1];
                    final isCurr = index == areaIndex;
                    return _filterChip(
                      fontSize: 14,
                      text: isFirst ? '推荐' : item.title!,
                      selected: isCurr,
                      onTap: () => controller.onSelectArea(
                        index,
                        isFirst ? null : item,
                      ),
                    );
                  },
                  itemCount: list.length + 1,
                );
              }),
            ),
          ),
          iconButton(
            size: 44,
            iconSize: 21,
            iconColor: colorScheme.primary,
            tooltip: '切换${controller.showFirstFrame ? '封面' : '首帧'}',
            icon: controller.showFirstFrame
                ? const Icon(MdiIcons.alphaFBox)
                : const Icon(MdiIcons.image),
            onPressed: () {
              controller.showFirstFrame = !controller.showFirstFrame;
              setState(() {});
            },
          ),
          iconButton(
            size: 44,
            iconSize: 21,
            iconColor: colorScheme.onSurfaceVariant,
            tooltip: '游戏赛事',
            icon: const Icon(Icons.sports_esports_outlined),
            onPressed: () => Get.toNamed(
              '/webview',
              parameters: {
                'uaType': 'mob',
                'url':
                    'https://www.bilibili.com/h5/match/data/home?navhide=1&${ThemeUtils.themeUrl(colorScheme.isDark)}',
              },
            ),
          ),
          iconButton(
            size: 44,
            iconSize: 21,
            iconColor: colorScheme.onSurfaceVariant,
            tooltip: '全部标签',
            icon: const Icon(Icons.grid_view_rounded),
            onPressed: () => Get.to(const LiveAreaPage()),
          ),
        ],
      ),
    );
  }

  /// 加载占位与直播卡片共用列宽和按实际字号计算的文字高度。
  SliverGridDelegateWithExtentAndRatio get gridDelegate =>
      SliverGridDelegateWithExtentAndRatio(
        mainAxisSpacing: Style.cardSpace,
        crossAxisSpacing: Style.cardSpace,
        maxCrossAxisExtent: Grid.smallCardWidth,
        childAspectRatio: Style.aspectRatio,
        mainAxisExtent: max(
          90.0,
          textScaler.scale(14) * 2.8 + textScaler.scale(12) * 1.3 + 32,
        ),
      );

  /// 支持推荐和分区两种数据结构，保留原有分页与重试。
  Widget _buildBody(LoadingState<List?> loadingState) {
    return switch (loadingState) {
      Loading() => SliverPadding(
        padding: const .only(top: Style.cardSpace),
        sliver: SliverGrid(
          gridDelegate: gridDelegate,
          delegate: const SliverSingleChildDelegate(
            child: VideoCardVSkeleton(),
            count: 10,
          ),
        ),
      ),
      Success(:final response) => SliverMainAxisGroup(
        slivers: [
          if (controller.newTags case final newTags? when newTags.isNotEmpty)
            SliverPinnedHeader(
              backgroundColor: _background,
              child: SizedBox(
                height: 38.0 + textScaler.scale(13),
                child: Obx(() {
                  final tagIndex = controller.tagIndex.value;
                  return ListView.separated(
                    scrollDirection: .horizontal,
                    padding: const .only(bottom: 8),
                    separatorBuilder: (_, _) => const SizedBox(width: 8),
                    physics: const AlwaysScrollableScrollPhysics(),
                    itemBuilder: (context, index) {
                      final item = newTags[index];
                      final isCurr = index == tagIndex;
                      return _filterChip(
                        fontSize: 13,
                        text: item.name!,
                        selected: isCurr,
                        onTap: () =>
                            controller.onSelectTag(index, item.sortType),
                      );
                    },
                    itemCount: newTags.length,
                  );
                }),
              ),
            ),
          response != null && response.isNotEmpty
              ? SliverGrid.builder(
                  gridDelegate: gridDelegate,
                  itemBuilder: (context, index) {
                    if (index == response.length - 1) {
                      controller.onLoadMore();
                    }
                    final item = response[index];
                    if (item is LiveCardList) {
                      return LiveCardVApp(
                        item: item.cardData!.smallCardV1!,
                        showFirstFrame: controller.showFirstFrame,
                      );
                    }
                    return LiveCardVApp(
                      item: item,
                      showFirstFrame: controller.showFirstFrame,
                    );
                  },
                  itemCount: response.length,
                )
              : HttpError(onReload: controller.onReload),
        ],
      ),
      Error(:final errMsg) => HttpError(
        errMsg: errMsg,
        onReload: controller.onReload,
      ),
    };
  }

  /// 关注人数允许换行，为右侧查看更多保留点击空间。
  Iterable<Widget> _buildFollowList(LiveCardList item) sync* {
    final totalCount = item.cardData?.myIdolV1?.extraInfo?.totalCount ?? 0;
    final list = item.cardData?.myIdolV1?.list;
    final hasFollow = list != null && list.isNotEmpty;
    yield Padding(
      padding: hasFollow
          ? const .symmetric(vertical: 8.0)
          : const .only(top: 8),
      child: Row(
        mainAxisAlignment: .spaceBetween,
        children: [
          Expanded(
            child: Wrap(
              spacing: 8,
              crossAxisAlignment: .center,
              children: [
                Text(
                  '我的关注',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: .w600,
                  ),
                ),
                Text(
                  '$totalCount人正在直播',
                  style: TextStyle(
                    fontSize: 12,
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          moreTextButton(
            onTap: () => Get.to(const LiveFollowPage()),
            padding: const .symmetric(vertical: 10),
            color: colorScheme.primary,
          ),
        ],
      ),
    );
    if (hasFollow) {
      yield _buildFollowBody(list, totalCount);
    }
  }

  /// 主播头像和名称随字号留出高度，保留长按和右键入口。
  Widget _buildFollowBody(
    List<CardLiveItem> followList,
    int totalCount,
  ) {
    final listLength = followList.length;
    return SizedBox(
      height: 64.0 + textScaler.scale(12) * 1.25,
      child: CustomScrollView(
        scrollDirection: Axis.horizontal,
        controller: controller.followController,
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          SliverFixedExtentList.builder(
            itemExtent: 70,
            itemCount: totalCount > listLength ? listLength + 1 : listLength,
            itemBuilder: (context, index) {
              if (index == listLength) {
                return Align(
                  alignment: const Alignment(0, -0.3),
                  child: GestureDetector(
                    onTap: () => Get.to(const LiveFollowPage()),
                    child: Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        shape: .circle,
                        color: colorScheme.surfaceContainer,
                      ),
                      child: Icon(
                        Icons.keyboard_arrow_right,
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                );
              }
              final item = followList[index];
              return Padding(
                padding: const .only(right: 5),
                child: SizedBox(
                  width: 65,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => PageUtils.toLiveRoom(item.roomid),
                    onLongPress: () {
                      Feedback.forLongPress(context);
                      Get.toNamed('/member?mid=${item.uid}');
                    },
                    onSecondaryTap: PlatformUtils.isMobile
                        ? null
                        : () => Get.toNamed('/member?mid=${item.uid}'),
                    child: Column(
                      spacing: 6,
                      mainAxisSize: .min,
                      children: [
                        Container(
                          padding: const .all(2),
                          decoration: BoxDecoration(
                            border: Border.all(
                              width: 1.5,
                              color: colorScheme.primary,
                              strokeAlign: BorderSide.strokeAlignInside,
                            ),
                            shape: .circle,
                          ),
                          child: NetworkImgLayer(
                            type: .avatar,
                            width: 45,
                            height: 45,
                            src: item.face,
                          ),
                        ),
                        Text(
                          item.uname!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12,
                            height: 1.25,
                            color: colorScheme.onSurface,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}
