import 'package:PiliPlus/common/style.dart';
import 'package:PiliPlus/common/widgets/button/icon_button.dart';
import 'package:PiliPlus/common/widgets/image/network_img_layer.dart';
import 'package:PiliPlus/common/widgets/personal_tab_bar.dart';
import 'package:PiliPlus/common/widgets/scaffold/simple_scaffold.dart';
import 'package:PiliPlus/common/widgets/scroll_physics.dart' show tabBarView;
import 'package:PiliPlus/common/widgets/view_safe_area.dart';
import 'package:PiliPlus/common/widgets/view_sliver_safe_area.dart';
import 'package:PiliPlus/http/loading_state.dart';
import 'package:PiliPlus/models/common/image_type.dart';
import 'package:PiliPlus/models_new/live/live_area_list/area_item.dart';
import 'package:PiliPlus/pages/live_area_detail/child/controller.dart';
import 'package:PiliPlus/pages/live_area_detail/child/view.dart';
import 'package:PiliPlus/pages/live_area_detail/controller.dart';
import 'package:PiliPlus/pages/live_search/view.dart';
import 'package:get/get.dart';
import 'package:material_design_icons_flutter/material_design_icons_flutter.dart';
import 'package:material_ui/material_ui.dart';

class LiveAreaDetailPage extends StatefulWidget {
  const LiveAreaDetailPage({
    super.key,
    required this.areaId,
    required this.parentAreaId,
    required this.parentName,
  });

  final dynamic areaId;
  final dynamic parentAreaId;
  final String parentName;

  @override
  State<LiveAreaDetailPage> createState() => _LiveAreaDetailPageState();
}

class _LiveAreaDetailPageState extends State<LiveAreaDetailPage> {
  late final LiveAreaDetailController _controller;

  late ThemeData theme;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    theme = Theme.of(context);
  }

  @override
  void initState() {
    super.initState();
    _controller = Get.put(
      LiveAreaDetailController(widget.areaId?.toString(), widget.parentAreaId),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SimpleScaffold(
      appBar: AppBar(
        title: Text(widget.parentName),
        actions: [
          IconButton(
            onPressed: () => Get.to(const LiveSearchPage()),
            icon: const Icon(Icons.search),
          ),
          const SizedBox(width: 16),
        ],
      ),
      body: ViewSafeArea.horizontal(
        child: Obx(() => _buildBody(_controller.loadingState.value)),
      ),
    );
  }

  /// 构建直播分区详情主体与子分区标签切换栏。
  Widget _buildBody(LoadingState<List<AreaItem>?> loadingState) {
    return switch (loadingState) {
      Loading() => const SizedBox.shrink(),
      Success(:final response) =>
        response != null && response.isNotEmpty
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: PersonalTabBar(
                          controller: _controller.tabController,
                          tabs: response
                              .map((e) => Tab(text: e.name ?? ''))
                              .toList(),
                          onTap: (index) {
                            try {
                              if (!_controller.tabController!.indexIsChanging) {
                                final item = response[index];
                                Get.find<LiveAreaChildController>(
                                  tag: '${item.id}${item.parentId}',
                                ).animateToTop();
                              }
                            } catch (_) {}
                          },
                        ),
                      ),
                      iconButton(
                        iconSize: 20,
                        tooltip:
                            '切换${_controller.showFirstFrame ? '封面' : '首帧'}',
                        icon: _controller.showFirstFrame
                            ? const Icon(MdiIcons.alphaFBox)
                            : const Icon(MdiIcons.image),
                        onPressed: () {
                          _controller.showFirstFrame =
                              !_controller.showFirstFrame;
                          setState(() {});
                        },
                      ),
                      iconButton(
                        iconSize: 20,
                        tooltip: '显示菜单',
                        icon: const Icon(Icons.menu),
                        onPressed: () => _showTags(response),
                      ),
                      const SizedBox(width: 4),
                    ],
                  ),
                  Divider(
                    height: 0.5,
                    thickness: 0.5,
                    color: theme.colorScheme.outlineVariant.withValues(
                      alpha: 0.45,
                    ),
                  ),
                  Expanded(
                    child: tabBarView(
                      controller: _controller.tabController,
                      children: response
                          .map(
                            (e) => LiveAreaChildPage(
                              areaId: e.id,
                              parentAreaId: e.parentId,
                              showFirstFrame: _controller.showFirstFrame,
                            ),
                          )
                          .toList(),
                    ),
                  ),
                ],
              )
            : LiveAreaChildPage(
                areaId: widget.areaId,
                parentAreaId: widget.parentAreaId,
                showFirstFrame: _controller.showFirstFrame,
              ),
      Error() => LiveAreaChildPage(
        areaId: widget.areaId,
        parentAreaId: widget.parentAreaId,
        showFirstFrame: _controller.showFirstFrame,
      ),
    };
  }

  /// 构建分区网格菜单中的单个分区图标项，带圆角点击水波纹反馈。
  Widget _tagItem({
    required ThemeData theme,
    required AreaItem item,
    required VoidCallback onTap,
  }) {
    return InkWell(
      borderRadius: Style.mdRadius,
      onTap: onTap,
      child: Padding(
        padding: const .symmetric(horizontal: 4, vertical: 6),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            NetworkImgLayer(
              width: 45,
              height: 45,
              src: item.pic,
              type: ImageType.emote,
            ),
            const SizedBox(height: 6),
            Text(
              item.name!,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.labelSmall?.copyWith(
                color: theme.colorScheme.onSurface,
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showTags(List<AreaItem> list) {
    showModalBottomSheet(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      builder: (_) {
        return DraggableScrollableSheet(
          minChildSize: 0,
          maxChildSize: 1,
          initialChildSize: 1,
          snap: true,
          expand: false,
          snapSizes: const [1],
          builder: (_, scrollController) {
            return Column(
              children: [
                AppBar(
                  centerTitle: true,
                  backgroundColor: Colors.transparent,
                  automaticallyImplyLeading: false,
                  title: Text(widget.parentName),
                  actions: [
                    IconButton(
                      onPressed: Get.back,
                      icon: const Icon(Icons.clear),
                    ),
                    const SizedBox(width: 12),
                  ],
                ),
                Expanded(
                  child: CustomScrollView(
                    controller: scrollController,
                    slivers: [
                      ViewSliverSafeArea.bottom(
                        minTop: 12,
                        sliver: SliverGrid.builder(
                          itemCount: list.length,
                          gridDelegate:
                              const SliverGridDelegateWithMaxCrossAxisExtent(
                                maxCrossAxisExtent: 100,
                                mainAxisSpacing: 10,
                                crossAxisSpacing: 10,
                                mainAxisExtent: 80,
                              ),
                          itemBuilder: (_, index) {
                            return _tagItem(
                              theme: theme,
                              item: list[index],
                              onTap: () {
                                Get.back();
                                _controller.tabController?.index = index;
                              },
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }
}
