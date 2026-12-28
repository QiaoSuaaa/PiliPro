import 'package:PiliPlus/common/assets.dart';
import 'package:PiliPlus/common/widgets/flutter/list_tile.dart';
import 'package:PiliPlus/common/widgets/flutter/refresh_indicator.dart';
import 'package:PiliPlus/common/widgets/loading_widget/http_error.dart';
import 'package:PiliPlus/common/widgets/loading_widget/loading_widget.dart';
import 'package:PiliPlus/common/widgets/scaffold/simple_scaffold.dart';
import 'package:PiliPlus/common/widgets/sliver/sliver_constrained_cross_axis.dart';
import 'package:PiliPlus/common/widgets/sliver/trending_header.dart';
import 'package:PiliPlus/common/widgets/view_sliver_safe_area.dart';
import 'package:PiliPlus/http/loading_state.dart';
import 'package:PiliPlus/models_new/search/search_trending/list.dart';
import 'package:PiliPlus/pages/search_trending/controller.dart';
import 'package:PiliPlus/utils/color_utils.dart';
import 'package:PiliPlus/utils/extension/get_ext.dart';
import 'package:PiliPlus/utils/extension/num_ext.dart';
import 'package:PiliPlus/utils/image_utils.dart';
import 'package:cached_network_image_ce/cached_network_image.dart';
import 'package:flutter/services.dart' show SystemUiOverlayStyle;
import 'package:get/get.dart';
import 'package:material_ui/material_ui.dart' hide ListTile;
import 'package:piliplus_share/resize_image/image.dart';

const _kMaxExtent = 640.0;
const _kHeaderRatio = 1125 / 528;

class SearchTrendingPage extends StatefulWidget {
  const SearchTrendingPage({super.key});

  @override
  State<SearchTrendingPage> createState() => _SearchTrendingPageState();
}

class _SearchTrendingPageState extends State<SearchTrendingPage> {
  final _controller = Get.putOrFind(SearchTrendingController.new);

  bool _isCentered = false;
  void _callback(bool isCentered) {
    if (_isCentered == isCentered) return;
    _isCentered = isCentered;
    WidgetsBinding.instance.addPostFrameCallback((_) => _scrollRatio.refresh());
  }

  final RxDouble _scrollRatio = 0.0.obs;

  late ColorScheme colorScheme;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    colorScheme = ColorScheme.of(context);
  }

  /// 构建热搜榜页面整体结构。
  @override
  Widget build(BuildContext context) {
    return SimpleScaffold(
      extendBodyBehindAppBar: true,
      appBar: Obx(
        () {
          final scrollRatio = _scrollRatio.value;
          final flag = _isCentered || scrollRatio >= 0.5;
          return AppBar(
            title: Opacity(
              opacity: scrollRatio,
              child: Text(
                'bilibili热搜',
                style: flag ? null : const TextStyle(color: Colors.white),
              ),
            ),
            backgroundColor: colorScheme.surface.withValues(alpha: scrollRatio),
            foregroundColor: flag ? null : Colors.white,
            systemOverlayStyle: flag
                ? null
                : const SystemUiOverlayStyle(
                    statusBarBrightness: .dark,
                    statusBarIconBrightness: .light,
                  ),
            shape: scrollRatio == 1
                ? Border(
                    bottom: BorderSide(
                      color: colorScheme.outlineVariant.withValues(alpha: 0.5),
                      width: 0.5,
                    ),
                  )
                : null,
          );
        },
      ),
      body: refreshIndicator(
        onRefresh: _controller.onRefresh,
        child: CustomScrollView(
          slivers: [
            CenteredSliverConstrainedCrossAxis(
              callback: _callback,
              maxExtent: _kMaxExtent,
              sliver: ViewSliverSafeArea.all(
                sliver: SliverMainAxisGroup(
                  slivers: [
                    Builder(
                      builder: (context) => TrendingHeader(
                        offset:
                            kToolbarHeight +
                            MediaQuery.viewPaddingOf(context).top,
                        onScrollRatioChanged: _scrollRatio.call,
                        child: AspectRatio(
                          aspectRatio: _kHeaderRatio,
                          child: ResizedImage.asset(
                            filterQuality: .low,
                            Assets.trendingBanner,
                            gaplessPlayback: true,
                          ),
                        ),
                      ),
                    ),
                    Obx(() => _buildBody(_controller.loadingState.value)),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// 构建热搜榜列表主体与加载/错误状态。
  Widget _buildBody(LoadingState<List<SearchTrendingItemModel>?> loadingState) {
    switch (loadingState) {
      case Loading _:
        return linearLoading;
      case Success(:final response):
        if (response != null && response.isNotEmpty) {
          final titleStyle = Theme.of(context).textTheme.titleSmall?.copyWith(
            color: colorScheme.onSurface,
            height: 1.3,
          );
          final divider = Divider(
            height: 1,
            indent: 52,
            endIndent: 12,
            color: colorScheme.outlineVariant.withValues(alpha: 0.45),
          );
          return SliverList.separated(
            itemCount: response.length,
            itemBuilder: (context, index) {
              final item = response[index];
              final isTop = index < _controller.topCount;
              return ListTile(
                contentPadding: const .symmetric(horizontal: 14, vertical: 2),
                minVerticalPadding: 10,
                horizontalTitleGap: 10,
                onTap: () => Get.toNamed(
                  '/searchResult',
                  parameters: {'keyword': item.keyword},
                ),
                leading: SizedBox(
                  width: 28,
                  child: Center(
                    child: isTop
                        ? const Icon(
                            size: 18,
                            Icons.vertical_align_top_rounded,
                            color: Color(0xFFd1403e),
                          )
                        : Text(
                            '${index + 1 - _controller.topCount}',
                            style: TextStyle(
                              fontWeight: .w700,
                              color: ColourUtils.index2Color(
                                index - _controller.topCount,
                                colorScheme.onSurfaceVariant,
                              ),
                              fontSize: 16,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                  ),
                ),
                title: Row(
                  children: [
                    Flexible(
                      child: Text(
                        item.showName,
                        maxLines: 1,
                        overflow: .ellipsis,
                        style: titleStyle,
                      ),
                    ),
                    if (item.icon?.isNotEmpty == true) ...[
                      const SizedBox(width: 6),
                      CachedNetworkImage(
                        height: 16,
                        isCacheWidth: false,
                        gaplessPlayback: true,
                        imageUrl: ImageUtils.thumbnailUrl(item.icon!),
                      ),
                    ] else if (item.showLiveIcon == true) ...[
                      const SizedBox(width: 6),
                      Image.asset(
                        Assets.livingRect,
                        width: 51,
                        height: 16,
                        cacheHeight: 16.cacheSize(context),
                      ),
                    ],
                  ],
                ),
              );
            },
            separatorBuilder: (context, index) => divider,
          );
        }
        return HttpError(onReload: _controller.onReload);
      case Error(:final errMsg):
        return HttpError(
          errMsg: errMsg,
          onReload: _controller.onReload,
        );
    }
  }
}
