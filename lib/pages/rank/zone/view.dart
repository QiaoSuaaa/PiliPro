import 'dart:math' as math;

import 'package:PiliPlus/common/skeleton/video_card_h.dart';
import 'package:PiliPlus/common/style.dart';
import 'package:PiliPlus/common/widgets/flutter/refresh_indicator.dart';
import 'package:PiliPlus/common/widgets/loading_widget/http_error.dart';
import 'package:PiliPlus/common/widgets/video_card/video_card_h.dart';
import 'package:PiliPlus/http/loading_state.dart';
import 'package:PiliPlus/models/model_hot_video_item.dart';
import 'package:PiliPlus/pages/rank/zone/controller.dart';
import 'package:PiliPlus/pages/rank/zone/widget/pgc_rank_item.dart';
import 'package:PiliPlus/utils/grid.dart';
import 'package:PiliPlus/utils/storage_pref.dart';
import 'package:get/get.dart';
import 'package:material_ui/material_ui.dart';

class ZonePage extends StatefulWidget {
  const ZonePage({super.key, this.rid, this.seasonType});

  final int? rid;
  final int? seasonType;

  /// 每个分区独立保存榜单状态。
  @override
  State<ZonePage> createState() => _ZonePageState();
}

class _ZonePageState extends State<ZonePage>
    with AutomaticKeepAliveClientMixin {
  late final ZoneController controller;

  /// 沿用分区编号和剧集类型对应的控制器。
  @override
  void initState() {
    controller = Get.put(
      ZoneController(rid: widget.rid, seasonType: widget.seasonType),
      tag: '${widget.rid}${widget.seasonType}',
    );
    super.initState();
  }

  /// 切换分类时保留列表的滚动位置。
  @override
  bool get wantKeepAlive => true;

  /// 榜单和推荐页使用相同的背景层次，纯黑模式保留黑底。
  @override
  Widget build(BuildContext context) {
    super.build(context);
    final colors = ColorScheme.of(context);
    final dark = colors.brightness == .dark;
    return ColoredBox(
      color: dark && Pref.isPureBlackTheme
          ? colors.surface
          : colors.surfaceContainerLow,
      child: refreshIndicator(
        key: controller.refreshKey,
        onRefresh: controller.onRefresh,
        child: CustomScrollView(
          controller: controller.scrollController,
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverPadding(
              padding: const .fromLTRB(
                Style.cardSpace,
                10,
                Style.cardSpace,
                100,
              ),
              sliver: Obx(() => _buildBody(controller.loadingState.value)),
            ),
          ],
        ),
      ),
    );
  }

  /// 骨架和真实内容共用相同的网格，保留空列表与失败重试。
  Widget _buildBody(LoadingState<List<dynamic>?> loadingState) {
    return switch (loadingState) {
      Loading() => _buildGrid(null),
      Success(:final response) =>
        response != null && response.isNotEmpty
            ? _buildGrid(response)
            : HttpError(onReload: controller.onReload),
      Error(:final errMsg) => HttpError(
        errMsg: errMsg,
        onReload: controller.onReload,
      ),
    };
  }

  /// 用侧栏以外的空间计算列宽，给窄屏的标题和菜单留出位置。
  Widget _buildGrid(List<dynamic>? items) {
    return SliverLayoutBuilder(
      builder: (context, constraints) {
        final colors = ColorScheme.of(context);
        final cardColor =
            CardTheme.of(context).color ??
            (colors.brightness == .dark
                ? colors.surfaceContainer
                : colors.surface);
        final width = constraints.crossAxisExtent;
        final columns = math.max(
          1,
          ((width + 2 * Style.cardSpace) / (Grid.smallCardWidth * 2)).ceil(),
        );
        final tileWidth = (width - (columns - 1) * Style.cardSpace) / columns;
        final poster = widget.seasonType != null;
        final ratio = poster ? Style.aspectRatio3x4 : Style.aspectRatio;
        final coverWidth = math.min(100 * ratio, tileWidth * 0.40);
        final coverSize = Size(coverWidth, coverWidth / ratio);
        final scaler = MediaQuery.textScalerOf(context);
        // 两行标题、两行辅助信息及行间距分别按实际字号计算。
        final textHeight = scaler.scale(14) * 2.8 + scaler.scale(12) * 3 + 4;
        return SliverGrid.builder(
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: columns,
            crossAxisSpacing: Style.cardSpace,
            mainAxisSpacing: Style.cardSpace,
            mainAxisExtent: math.max(100.0, textHeight) + 20,
          ),
          itemCount: items?.length ?? 10,
          itemBuilder: (context, index) => Card(
            color: cardColor,
            margin: EdgeInsets.zero,
            clipBehavior: Clip.antiAlias,
            child: Padding(
              padding: const .symmetric(vertical: 5),
              child: items == null
                  ? VideoCardHSkeleton(coverSize: coverSize)
                  : _buildItem(items[index], index, coverSize),
            ),
          ),
        );
      },
    );
  }

  /// 普通视频沿用更多菜单和移除回调，剧集沿用海报卡片。
  Widget _buildItem(dynamic item, int index, Size coverSize) {
    if (item is HotVideoItemModel) {
      return VideoCardH(
        coverSize: coverSize,
        trailingSpace: 32,
        videoItem: item,
        onRemove: () => controller.loadingState
          ..value.data!.removeAt(index)
          ..refresh(),
      );
    }
    return PgcRankItem(item: item, coverSize: coverSize);
  }
}
