import 'dart:math';

import 'package:PiliPlus/common/style.dart';
import 'package:PiliPlus/common/widgets/badge.dart';
import 'package:PiliPlus/common/widgets/button/icon_button.dart';
import 'package:PiliPlus/common/widgets/dialog/dialog.dart';
import 'package:PiliPlus/common/widgets/flutter/refresh_indicator.dart';
import 'package:PiliPlus/common/widgets/image/image_save.dart';
import 'package:PiliPlus/common/widgets/image/network_img_layer.dart';
import 'package:PiliPlus/common/widgets/stat/stat.dart';
import 'package:PiliPlus/common/widgets/video_card/library_row.dart';
import 'package:PiliPlus/common/widgets/view_sliver_safe_area.dart';
import 'package:PiliPlus/models/common/badge_type.dart';
import 'package:PiliPlus/models/common/stat_type.dart';
import 'package:PiliPlus/models_new/media_list/media_list.dart';
import 'package:PiliPlus/models_new/video/video_detail/episode.dart';
import 'package:PiliPlus/pages/common/slide/common_slide_page.dart';
import 'package:PiliPlus/utils/duration_utils.dart';
import 'package:PiliPlus/utils/platform_utils.dart';
import 'package:PiliPlus/utils/scroll_offset_helper.dart';
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:get/get.dart';
import 'package:material_design_icons_flutter/material_design_icons_flutter.dart';
import 'package:material_ui/material_ui.dart';

class MediaListPanel extends CommonSlidePage {
  const MediaListPanel({
    super.key,
    required this.mediaList,
    required this.onChangeEpisode,
    this.panelTitle,
    required this.bvid,
    required this.loadMoreMedia,
    required this.count,
    required this.desc,
    required this.onReverse,
    required this.loadPrevious,
    this.onDelete,
  });

  final RxList<MediaListItemModel> mediaList;
  final ValueChanged<BaseEpisodeItem> onChangeEpisode;
  final String? panelTitle;
  final String bvid;
  final VoidCallback loadMoreMedia;
  final int? count;
  final bool desc;
  final VoidCallback onReverse;
  final RefreshCallback? loadPrevious;
  final void Function(MediaListItemModel item, int index)? onDelete;

  @override
  State<MediaListPanel> createState() => _MediaListPanelState();
}

class _MediaListPanelState extends State<MediaListPanel>
    with SingleTickerProviderStateMixin, CommonSlideMixin, ScrollOffsetMixin {
  @override
  final scrollController = ScrollController();
  @override
  late final int itemIndex;
  @override
  int get itemCount => widget.mediaList.length;

  @override
  void initState() {
    super.initState();
    final bvid = widget.bvid;
    itemIndex = max(
      0,
      widget.mediaList.indexWhere((item) => item.bvid == bvid),
    );
    if (itemIndex > 0) {
      WidgetsBinding.instance.addPostFrameCallback(jumpToCurrent);
    }
  }

  @override
  void dispose() {
    scrollController.dispose();
    super.dispose();
  }

  /// 构建播放列表抽屉顶栏与主体内容。
  @override
  Widget buildPage() {
    final colors = theme.colorScheme;
    return Material(
      color: colors.surface,
      child: Column(
        children: [
          Container(
            constraints: const BoxConstraints(minHeight: 48),
            padding: const .symmetric(vertical: 2),
            decoration: BoxDecoration(
              border: Border(
                bottom: BorderSide(
                  color: colors.outlineVariant.withValues(alpha: 0.45),
                  width: 0.5,
                ),
              ),
            ),
            child: Row(
              children: [
                const SizedBox(width: 16),
                Expanded(
                  child: Text(
                    widget.panelTitle ?? '稍后再看',
                    maxLines: 1,
                    overflow: .ellipsis,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: .w600,
                    ),
                  ),
                ),
                iconButton(
                  iconSize: 20,
                  tooltip: widget.desc ? '顺序播放' : '倒序播放',
                  icon: widget.desc
                      ? const Icon(MdiIcons.sortAscending)
                      : const Icon(MdiIcons.sortDescending),
                  onPressed: () {
                    Get.back();
                    widget.onReverse();
                  },
                ),
                iconButton(
                  iconSize: 20,
                  tooltip: '关闭',
                  icon: const Icon(Icons.close),
                  onPressed: Get.back,
                ),
                const SizedBox(width: 12),
              ],
            ),
          ),
          Expanded(child: enableSlide ? slideList() : buildList()),
        ],
      ),
    );
  }

  @override
  Widget buildList() {
    return widget.loadPrevious != null
        ? refreshIndicator(
            onRefresh: widget.loadPrevious!,
            child: _buildList(),
          )
        : _buildList();
  }

  Widget _buildList() {
    final showDelBtn = widget.onDelete != null && widget.mediaList.length > 1;
    return CustomScrollView(
      controller: scrollController,
      physics: const AlwaysScrollableScrollPhysics(),
      slivers: [
        ViewSliverSafeArea.bottom(
          minTop: 7,
          sliver: Obx(
            () => SliverFixedExtentList.builder(
              itemExtent: 112,
              itemCount: widget.mediaList.length,
              itemBuilder: (context, index) {
                if (index == widget.mediaList.length - 1 &&
                    (widget.count == null ||
                        widget.mediaList.length < widget.count!)) {
                  widget.loadMoreMedia();
                }
                final item = widget.mediaList[index];
                final isCurr = item.bvid == widget.bvid;
                return _buildItem(index, item, isCurr, showDelBtn);
              },
            ),
          ),
        ),
      ],
    );
  }

  /// 构建单个播放列表视频项，接入自适应媒体行并高亮当前播放项。
  Widget _buildItem(
    int index,
    MediaListItemModel item,
    bool isCurr,
    bool showDelBtn,
  ) {
    final colors = theme.colorScheme;
    void onLongPress() => imageSaveDialog(
      title: item.title,
      cover: item.cover,
      aid: item.aid,
      bvid: item.bvid,
    );
    return Padding(
      padding: const EdgeInsets.only(bottom: 2),
      child: SizedBox(
        height: 110,
        child: Material(
          color: isCurr
              ? colors.primary.withValues(alpha: 0.08)
              : Colors.transparent,
          child: InkWell(
            onTap: () {
              if (item.type != 2) {
                SmartDialog.showToast('不支持播放该类型视频');
                return;
              }
              Get.back();
              widget.onChangeEpisode(item);
            },
            onLongPress: onLongPress,
            onSecondaryTap: PlatformUtils.isMobile ? null : onLongPress,
            child: LibraryRow(
              cover: Stack(
                clipBehavior: Clip.none,
                children: [
                  NetworkImgLayer(
                    src: item.cover,
                    width: 160,
                    height: 100,
                  ),
                  if (item.badge?.isNotEmpty == true)
                    PBadge(
                      text: item.badge,
                      right: 6.0,
                      top: 6.0,
                      type: switch (item.badge) {
                        '充电专属' => PBadgeType.error,
                        _ => PBadgeType.primary,
                      },
                    ),
                  PBadge(
                    text: DurationUtils.formatDuration(
                      item.duration,
                    ),
                    right: 6.0,
                    bottom: 6.0,
                    type: PBadgeType.gray,
                  ),
                ],
              ),
              content: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Flexible(
                          child: Text(
                            item.title!,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.titleSmall?.copyWith(
                              height: 1.3,
                              fontWeight: isCurr ? .w600 : null,
                              color: isCurr ? colors.primary : colors.onSurface,
                            ),
                          ),
                        ),
                        if (item.type == 24 &&
                            item.intro?.isNotEmpty == true) ...[
                          const SizedBox(height: 2),
                          Text(
                            item.intro!,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: colors.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              item.upper!.name!,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: colors.onSurfaceVariant,
                              ),
                            ),
                            if (item.type == 2) ...[
                              const SizedBox(height: 2),
                              FittedBox(
                                fit: .scaleDown,
                                alignment: .centerLeft,
                                child: Row(
                                  spacing: 8,
                                  children: [
                                    StatWidget(
                                      type: StatType.play,
                                      value: item.cntInfo!.play,
                                    ),
                                    StatWidget(
                                      type: StatType.danmaku,
                                      value: item.cntInfo!.danmaku,
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      if (showDelBtn && !isCurr)
                        SizedBox(
                          width: 32,
                          height: 32,
                          child: IconButton(
                            tooltip: '移除',
                            padding: EdgeInsets.zero,
                            style: Style.buttonStyle,
                            onPressed: () => showConfirmDialog(
                              context: context,
                              title: const Text('确定移除该视频？'),
                              onConfirm: () => widget.onDelete!(item, index),
                            ),
                            onLongPress: () => widget.onDelete!(item, index),
                            icon: Icon(
                              Icons.close_rounded,
                              size: 18,
                              color: colors.onSurfaceVariant,
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
