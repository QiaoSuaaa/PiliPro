import 'package:PiliPlus/common/widgets/button/icon_button.dart';
import 'package:PiliPlus/common/widgets/image/network_img_layer.dart';
import 'package:PiliPlus/common/widgets/select_mask.dart';
import 'package:PiliPlus/common/widgets/stat/stat.dart';
import 'package:PiliPlus/common/widgets/video_card/library_row.dart';
import 'package:PiliPlus/http/search.dart';
import 'package:PiliPlus/models/common/stat_type.dart';
import 'package:PiliPlus/models_new/later/list.dart';
import 'package:PiliPlus/pages/later/controller.dart';
import 'package:PiliPlus/utils/page_utils.dart';
import 'package:PiliPlus/utils/platform_utils.dart';
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:material_ui/material_ui.dart';

// 视频卡片 - 水平布局
class VideoCardHLater extends StatelessWidget {
  const VideoCardHLater({
    super.key,
    required this.ctr,
    required this.index,
    required this.videoItem,
    required this.onViewLater,
  });
  final int index;
  final BaseLaterController ctr;
  final LaterItemModel videoItem;
  final ValueChanged<int> onViewLater;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final enableMultiSelect = ctr.enableMultiSelect.value;

    final onLongPress = enableMultiSelect
        ? null
        : () => ctr
            ..enableMultiSelect.value = true
            ..onSelect(videoItem);

    return Material(
      type: MaterialType.transparency,
      child: InkWell(
        onLongPress: onLongPress,
        onSecondaryTap: PlatformUtils.isMobile ? null : onLongPress,
        onTap: enableMultiSelect
            ? () => ctr.onSelect(videoItem)
            : () => onPushLater(videoItem, onViewLater: onViewLater),
        child: LibraryRow(
          cover: Stack(
            clipBehavior: Clip.none,
            children: [
              NetworkImgLayer(
                width: 160,
                height: 100,
                src: videoItem.pic,
                isCacheWidth: videoItem.dimension?.isCacheWidth ?? true,
              ),
              ?videoItem.label,
              ...videoItem.progressIndicator(theme.colorScheme),
              Positioned.fill(
                child: selectMask(theme.colorScheme, videoItem.checked),
              ),
            ],
          ),
          content: content(context, theme),
        ),
      ),
    );
  }

  /// 普通视频和番剧共用标题区，播放统计与移除按钮分开布局。
  Widget content(BuildContext context, ThemeData theme) {
    final isPgc = videoItem.isPgc == true && videoItem.bangumi != null;
    return Column(
      crossAxisAlignment: .start,
      children: [
        Expanded(
          child: Text(
            isPgc ? videoItem.bangumi!.season!.title! : videoItem.title!,
            style: theme.textTheme.titleSmall?.copyWith(height: 1.35),
            maxLines: 2,
            overflow: .ellipsis,
          ),
        ),
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: .start,
                spacing: 4,
                children: [
                  Text(
                    isPgc ? videoItem.subtitle! : videoItem.owner!.name!,
                    maxLines: 1,
                    overflow: .ellipsis,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  FittedBox(
                    fit: .scaleDown,
                    child: Row(
                      spacing: 8,
                      children: [
                        StatWidget(
                          type: StatType.play,
                          value: videoItem.stat?.view,
                        ),
                        if (!isPgc)
                          StatWidget(
                            type: StatType.danmaku,
                            value: videoItem.stat?.danmaku,
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            iconButton(
              tooltip: '移除',
              size: 44,
              onPressed: () => ctr.toViewDel(context, index, videoItem.aid!),
              icon: const Icon(Icons.clear),
              iconColor: theme.colorScheme.onSurfaceVariant,
            ),
          ],
        ),
      ],
    );
  }
}

Future<void> onPushLater(
  LaterItemModel item, {
  ValueChanged<int>? onViewLater,
}) async {
  if (item.isPugv ?? false) {
    PageUtils.viewPugv(seasonId: item.aid);
    return;
  }
  if (item.isPgc ?? false) {
    if (item.bangumi?.epId != null) {
      PageUtils.viewPgc(epId: item.bangumi!.epId, viewLater: true);
    } else if (item.redirectUrl?.isNotEmpty == true) {
      PageUtils.viewPgcFromUri(item.redirectUrl!, viewLater: true);
    }
    return;
  }
  try {
    final cid =
        item.cid ??
        await SearchHttp.ab2c(
          aid: item.aid,
          bvid: item.bvid,
        );
    if (cid != null) {
      if (onViewLater != null) {
        onViewLater(cid);
      } else {
        await PageUtils.toVideoPage(
          bvid: item.bvid,
          cid: cid,
          cover: item.pic,
          title: item.title,
          dimension: item.dimension,
          extraArguments: const {'viewLater': true},
        );
      }
    }
  } catch (err) {
    SmartDialog.showToast(err.toString());
  }
}
