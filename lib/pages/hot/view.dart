import 'dart:math' as math;

import 'package:PiliPlus/common/skeleton/video_card_h.dart';
import 'package:PiliPlus/common/style.dart';
import 'package:PiliPlus/common/widgets/flutter/refresh_indicator.dart';
import 'package:PiliPlus/common/widgets/loading_widget/http_error.dart';
import 'package:PiliPlus/common/widgets/scaffold/simple_scaffold.dart';
import 'package:PiliPlus/common/widgets/video_card/video_card_h.dart';
import 'package:PiliPlus/common/widgets/view_safe_area.dart';
import 'package:PiliPlus/http/loading_state.dart';
import 'package:PiliPlus/models/common/home_tab_type.dart';
import 'package:PiliPlus/models/model_hot_video_item.dart';
import 'package:PiliPlus/pages/home/controller.dart';
import 'package:PiliPlus/pages/hot/controller.dart';
import 'package:PiliPlus/pages/rank/view.dart';
import 'package:PiliPlus/utils/grid.dart';
import 'package:PiliPlus/utils/storage_pref.dart';
import 'package:get/get.dart';
import 'package:material_ui/material_ui.dart';

class HotPage extends StatefulWidget {
  const HotPage({super.key});

  /// 保留热门列表的滚动状态。
  @override
  State<HotPage> createState() => _HotPageState();
}

class _HotPageState extends State<HotPage> with AutomaticKeepAliveClientMixin {
  final HotController controller = Get.put(HotController());

  /// 切换首页标签时保持页面存活。
  @override
  bool get wantKeepAlive => true;

  /// 优先切换到已有分区标签，未配置时单独打开排行榜。
  void _openRank() {
    try {
      final homeController = Get.find<HomeController>();
      final index = homeController.tabs.indexOf(HomeTabType.rank);
      if (index != -1) {
        homeController.tabController.animateTo(index);
      } else {
        Get.to(
          SimpleScaffold(
            appBar: AppBar(title: const Text('排行榜')),
            body: const ViewSafeArea.horizontal(child: RankPage()),
          ),
        );
      }
    } catch (_) {}
  }

  /// 将整块入口作为点击区域，窄屏下允许文字换行。
  Widget _buildEntranceItem(IconData icon, String title, VoidCallback onTap) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Expanded(
      child: InkWell(
        borderRadius: Style.cardRadius,
        onTap: onTap,
        child: Padding(
          padding: const .symmetric(vertical: 10, horizontal: 4),
          child: Column(
            spacing: 6,
            mainAxisSize: .min,
            children: [
              DecoratedBox(
                decoration: BoxDecoration(
                  color: colors.primary.withValues(alpha: 0.10),
                  borderRadius: Style.mdRadius,
                ),
                child: Padding(
                  padding: const .all(7),
                  child: Icon(icon, color: colors.primary, size: 22),
                ),
              ),
              Text(
                title,
                textAlign: .center,
                style: theme.textTheme.labelLarge?.copyWith(
                  fontSize: 13,
                  color: colors.onSurface,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// 沿用推荐页的背景分层和用户选择的纯黑模式。
  @override
  Widget build(BuildContext context) {
    super.build(context);
    final colors = ColorScheme.of(context);
    final dark = colors.brightness == .dark;
    final cardColor =
        CardTheme.of(context).color ??
        (dark ? colors.surfaceContainer : colors.surface);
    return ColoredBox(
      color: dark && Pref.isPureBlackTheme
          ? colors.surface
          : colors.surfaceContainerLow,
      child: refreshIndicator(
        key: controller.refreshKey,
        onRefresh: controller.onRefresh,
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          controller: controller.scrollController,
          slivers: [
            if (Pref.showHotRcmd)
              SliverToBoxAdapter(
                child: Card(
                  color: cardColor,
                  margin: const .fromLTRB(
                    Style.safeSpace,
                    10,
                    Style.safeSpace,
                    0,
                  ),
                  child: Row(
                    children: [
                      _buildEntranceItem(
                        Icons.leaderboard_rounded,
                        '排行榜',
                        _openRank,
                      ),
                      _buildEntranceItem(
                        Icons.calendar_month_rounded,
                        '每周必看',
                        () => Get.toNamed('/popularSeries'),
                      ),
                      _buildEntranceItem(
                        Icons.workspace_premium_rounded,
                        '入站必刷',
                        () => Get.toNamed('/popularPrecious'),
                      ),
                    ],
                  ),
                ),
              ),
            SliverPadding(
              padding: const .fromLTRB(
                Style.safeSpace,
                10,
                Style.safeSpace,
                100,
              ),
              sliver: Obx(
                () => _buildBody(controller.loadingState.value, cardColor),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// 加载时和加载完成后共用网格尺寸，空数据与错误仍提供重试入口。
  Widget _buildBody(
    LoadingState<List<HotVideoItemModel>?> loadingState,
    Color cardColor,
  ) {
    return switch (loadingState) {
      Loading() => _buildGrid(null, cardColor),
      Success(:final response) =>
        response != null && response.isNotEmpty
            ? _buildGrid(response, cardColor)
            : HttpError(onReload: controller.onReload),
      Error(:final errMsg) => HttpError(
        errMsg: errMsg,
        onReload: controller.onReload,
      ),
    };
  }

  /// 按原始可用宽度计算列数，再从每列中分配封面、文字和菜单空间。
  Widget _buildGrid(List<HotVideoItemModel>? items, Color cardColor) {
    return SliverLayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.crossAxisExtent;
        final columns = math.max(
          1,
          ((width + 2 * Style.safeSpace) / (Grid.smallCardWidth * 2)).ceil(),
        );
        final tileWidth = (width - (columns - 1) * Style.safeSpace) / columns;
        final coverWidth = math.min(160.0, tileWidth * 0.43);
        final coverSize = Size(coverWidth, coverWidth / Style.aspectRatio);
        final textHeight = MediaQuery.textScalerOf(context).scale(80);
        return SliverGrid.builder(
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: columns,
            crossAxisSpacing: Style.safeSpace,
            mainAxisSpacing: Style.cardSpace,
            mainAxisExtent: math.max(100.0, textHeight) + 20,
          ),
          itemCount: items?.length ?? 10,
          itemBuilder: (context, index) {
            if (items != null && index == items.length - 1) {
              controller.onLoadMore();
            }
            return Card(
              color: cardColor,
              margin: EdgeInsets.zero,
              clipBehavior: Clip.antiAlias,
              child: Padding(
                padding: const .symmetric(vertical: 5),
                child: items == null
                    ? VideoCardHSkeleton(coverSize: coverSize)
                    : VideoCardH(
                        coverSize: coverSize,
                        trailingSpace: 32,
                        videoItem: items[index],
                        onRemove: () => controller.loadingState
                          ..value.data!.removeAt(index)
                          ..refresh(),
                      ),
              ),
            );
          },
        );
      },
    );
  }
}
