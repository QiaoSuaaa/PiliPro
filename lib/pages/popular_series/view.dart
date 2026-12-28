import 'dart:math';

import 'package:PiliPlus/common/style.dart';
import 'package:PiliPlus/common/widgets/flutter/refresh_indicator.dart';
import 'package:PiliPlus/common/widgets/loading_widget/http_error.dart';
import 'package:PiliPlus/common/widgets/scaffold/simple_scaffold.dart';
import 'package:PiliPlus/common/widgets/scroll_physics.dart'
    show ReloadScrollPhysics;
import 'package:PiliPlus/common/widgets/sliver/sliver_floating_header.dart';
import 'package:PiliPlus/common/widgets/video_card/video_card_h.dart';
import 'package:PiliPlus/common/widgets/view_safe_area.dart';
import 'package:PiliPlus/common/widgets/view_sliver_safe_area.dart';
import 'package:PiliPlus/http/loading_state.dart';
import 'package:PiliPlus/models/common/video/source_type.dart';
import 'package:PiliPlus/models/model_hot_video_item.dart';
import 'package:PiliPlus/models_new/popular/popular_series_one/config.dart';
import 'package:PiliPlus/pages/common/play_all_btn_mixin.dart';
import 'package:PiliPlus/pages/popular_series/controller.dart';
import 'package:PiliPlus/utils/device_utils.dart';
import 'package:PiliPlus/utils/grid.dart';
import 'package:PiliPlus/utils/page_utils.dart';
import 'package:PiliPlus/utils/scroll_offset_helper.dart'
    show calcItemCenteredOffset;
import 'package:get/get.dart';
import 'package:material_ui/material_ui.dart';

class PopularSeriesPage extends StatefulWidget {
  const PopularSeriesPage({super.key});

  @override
  State<PopularSeriesPage> createState() => _PopularSeriesPageState();
}

class _PopularSeriesPageState extends State<PopularSeriesPage>
    with GridMixin, PlayAllBtnMixin {
  final _controller = Get.put(PopularSeriesController());

  late ColorScheme colorScheme;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    colorScheme = ColorScheme.of(context);
  }

  /// 构建每周必看页，补充顶栏细底边。
  @override
  Widget build(BuildContext context) {
    return SimpleScaffold(
      appBar: AppBar(
        title: Obx(() {
          final config = _controller.config.value;
          if (config != null) {
            return Text(config.name!);
          }
          return const Text('每周必看');
        }),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(0.5),
          child: Divider(
            height: 0.5,
            thickness: 0.5,
            color: colorScheme.outlineVariant.withValues(alpha: 0.45),
          ),
        ),
      ),
      body: refreshIndicator(
        onRefresh: _controller.onRefresh,
        child: CustomScrollView(
          physics: ReloadScrollPhysics(controller: _controller),
          slivers: [
            ViewSliverSafeArea.all(
              sliver: Obx(() => _buildBody(_controller.loadingState.value)),
            ),
          ],
        ),
      ),
      fab: ViewSafeArea.fab(
        minRight: kFloatingActionButtonMargin,
        minBottom: kFloatingActionButtonMargin,
        child: Obx(() {
          if (_controller.loadingState.value case Success(:final response)) {
            return playAllBtn(() => toVideoPage(response!.first));
          }
          return const SizedBox.shrink();
        }),
      ),
    );
  }

  void toVideoPage(
    HotVideoItemModel item, {
    int index = 0,
    bool isPlayAll = true,
  }) {
    final config = _controller.config.value;
    PageUtils.toVideoPage(
      bvid: item.bvid,
      cid: item.cid!,
      dimension: item.dimension,
      title: item.title,
      cover: item.cover,
      extraArguments: isPlayAll
          ? {
              'sourceType': SourceType.playlist,
              'favTitle': '每周必看 ${config?.label ?? ''}',
              'mediaId': config?.mediaId,
              'desc': true,
              'oid': item.aid,
              'isContinuePlaying': index != 0,
            }
          : null,
    );
  }

  Widget _buildBody(LoadingState<List<HotVideoItemModel>?> value) {
    switch (value) {
      case Loading _:
        return gridSkeleton;
      case Success<List<HotVideoItemModel>?>(:final response):
        Widget sliver;
        if (response != null && response.isNotEmpty) {
          sliver = SliverGrid.builder(
            gridDelegate: gridDelegate,
            itemCount: response.length,
            itemBuilder: (context, index) {
              final item = response[index];
              return VideoCardH(
                videoItem: item,
                onTap: () =>
                    toVideoPage(item, index: index, isPlayAll: isPlayAll.value),
              );
            },
          );
        } else {
          sliver = HttpError(onReload: _controller.onReload);
        }
        if (_controller.config.value case final config?) {
          sliver = SliverMainAxisGroup(
            slivers: [
              _buildSeriesList(config),
              sliver,
            ],
          );
        }
        return sliver;
      case Error(:final errMsg):
        return HttpError(
          errMsg: errMsg,
          onReload: _controller.onReload,
        );
    }
  }

  /// 构建期数选择悬浮栏，采用胶囊按钮样式并防止窄屏大字号溢出。
  Widget _buildSeriesList(PopularSeriesConfig config) {
    Widget child = Material(
      color: colorScheme.surfaceContainerHigh,
      borderRadius: Style.dialogRadius,
      clipBehavior: .antiAlias,
      child: InkWell(
        onTap: _showSeriesList,
        child: Padding(
          padding: const .symmetric(horizontal: 12, vertical: 6),
          child: Row(
            mainAxisSize: .min,
            spacing: 2,
            children: [
              Text(
                config.label!,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: .w500,
                  color: colorScheme.onSurface,
                ),
              ),
              Icon(
                size: 18,
                Icons.keyboard_arrow_down_rounded,
                color: colorScheme.onSurfaceVariant,
              ),
            ],
          ),
        ),
      ),
    );
    if (_controller.reminder case final reminder?) {
      child = Row(
        spacing: 12,
        children: [
          child,
          Expanded(
            child: Text(
              reminder,
              maxLines: 1,
              overflow: .ellipsis,
              style: TextStyle(
                fontSize: 12,
                color: colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        ],
      );
    }
    return SliverFloatingHeaderWidget(
      backgroundColor: colorScheme.surface,
      child: Padding(
        padding: const .fromLTRB(12, 6, 12, 8),
        child: child,
      ),
    );
  }

  void _showSeriesList() {
    const kItemExtent = 44.0;
    const kPadding = 12.0;
    final number = _controller.number;
    final seriesList = _controller.seriesList!;
    final size = DeviceUtils.size;
    final padding = MediaQuery.viewPaddingOf(context);
    final width = min(
      min(
        size.width - padding.horizontal - 80,
        size.height - padding.vertical - 48,
      ),
      525.0,
    );
    final currIndex = seriesList.indexWhere((e) => e.number == number);
    final controller = ScrollController();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final position = controller.position;
      final offset = calcItemCenteredOffset(
        index: currIndex,
        itemCount: seriesList.length,
        extent: kItemExtent,
        viewportDimension: position.viewportDimension,
        padding: kPadding,
      );
      position.jumpTo(offset);
    });
    showDialog(
      context: context,
      builder: (context) => Dialog(
        clipBehavior: .hardEdge,
        child: SizedBox.square(
          dimension: width,
          child: ListView.builder(
            controller: controller,
            padding: const .symmetric(vertical: kPadding),
            itemCount: seriesList.length,
            itemExtent: kItemExtent,
            itemBuilder: (context, index) {
              final item = seriesList[index];
              final isCurr = index == currIndex;
              return ListTile(
                dense: true,
                minTileHeight: kItemExtent,
                enabled: !isCurr,
                onTap: () {
                  Get.back();
                  _controller
                    ..number = item.number!
                    ..onReload();
                },
                title: Text(
                  item.name!,
                  style: const TextStyle(fontSize: 14),
                ),
                trailing: isCurr ? const Icon(Icons.check, size: 20) : null,
                contentPadding: const .symmetric(horizontal: 16),
              );
            },
          ),
        ),
      ),
    ).whenComplete(controller.dispose);
  }
}
