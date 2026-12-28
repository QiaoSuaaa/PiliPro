import 'package:PiliPlus/common/widgets/badge.dart';
import 'package:PiliPlus/common/widgets/button/icon_button.dart';
import 'package:PiliPlus/common/widgets/image/image_save.dart';
import 'package:PiliPlus/common/widgets/image/network_img_layer.dart';
import 'package:PiliPlus/common/widgets/select_mask.dart';
import 'package:PiliPlus/common/widgets/stat/stat.dart';
import 'package:PiliPlus/common/widgets/video_card/library_row.dart';
import 'package:PiliPlus/grpc/bilibili/app/listener/v1.pbenum.dart'
    show PlaylistSource;
import 'package:PiliPlus/models/common/badge_type.dart';
import 'package:PiliPlus/models/common/stat_type.dart';
import 'package:PiliPlus/models_new/fav/fav_detail/media.dart';
import 'package:PiliPlus/pages/audio/view.dart';
import 'package:PiliPlus/pages/fav_detail/controller.dart';
import 'package:PiliPlus/utils/date_utils.dart';
import 'package:PiliPlus/utils/duration_utils.dart';
import 'package:PiliPlus/utils/page_utils.dart';
import 'package:PiliPlus/utils/platform_utils.dart';
import 'package:get/get.dart';
import 'package:material_ui/material_ui.dart';

// 收藏视频卡片 - 水平布局
class FavVideoCardH extends StatelessWidget {
  final FavDetailItemModel item;
  final int? index;
  final BaseFavController? ctr;

  const FavVideoCardH({
    super.key,
    required this.item,
    this.index,
    this.ctr,
  }) : assert(ctr == null || index != null);

  bool get isSort => ctr == null;

  void _onTap() {
    // 0/4/16/...: 正常；9: up自己删除；1: 其他原因删除
    if (const [1, 9].contains(item.attr)) {
      Get.toNamed('/member?mid=${item.upper?.mid}');
      return;
    }

    switch (item.type) {
      case 12:
        AudioPage.toAudioPage(
          oid: item.id!,
          itemType: 3,
          from: PlaylistSource.AUDIO_CARD,
        );
        break;
      case 24:
        PageUtils.viewPgc(
          seasonId: item.ogv!.seasonId,
          epId: item.id,
        );
        break;
      default:
        ctr!.onViewFav(item, index);
        break;
    }
  }

  /// 构建收藏夹视频卡片，接入自适应媒体行并分离取消收藏按钮避免遮挡。
  @override
  Widget build(BuildContext context) {
    final isOwner = !isSort && ctr!.isOwner;
    late final enableMultiSelect = ctr?.enableMultiSelect.value ?? false;
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    final onLongPress = isSort || enableMultiSelect
        ? null
        : isOwner && !enableMultiSelect
        ? () {
            ctr!
              ..enableMultiSelect.value = true
              ..onSelect(item);
          }
        : () => imageSaveDialog(
            title: item.title,
            cover: item.cover,
            bvid: item.bvid,
          );

    return Material(
      type: MaterialType.transparency,
      child: InkWell(
        onTap: isSort
            ? null
            : enableMultiSelect
            ? () => ctr!.onSelect(item)
            : _onTap,
        onLongPress: onLongPress,
        onSecondaryTap: PlatformUtils.isMobile ? null : onLongPress,
        child: LibraryRow(
          cover: Stack(
            clipBehavior: Clip.none,
            children: [
              NetworkImgLayer(
                width: 160,
                height: 100,
                src: item.cover,
              ),
              PBadge(
                text: DurationUtils.formatDuration(item.duration),
                right: 6.0,
                bottom: 6.0,
                type: PBadgeType.gray,
              ),
              if (item.type == 12)
                const PBadge(
                  text: '音频',
                  top: 6.0,
                  right: 6.0,
                  type: PBadgeType.gray,
                )
              else
                PBadge(
                  text: item.ogv?.typeName,
                  top: 6.0,
                  right: 6.0,
                  bottom: null,
                  left: null,
                ),
              if (!isSort)
                Positioned.fill(
                  child: selectMask(
                    colorScheme,
                    item.checked,
                  ),
                ),
            ],
          ),
          content: content(context, theme, colorScheme, isOwner),
        ),
      ),
    );
  }

  /// 构建收藏视频卡片右侧标题、收藏信息、播放统计与取消收藏按钮。
  Widget content(
    BuildContext context,
    ThemeData theme,
    ColorScheme colorScheme,
    bool isOwner,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Flexible(
                child: Text(
                  item.title!,
                  textAlign: TextAlign.start,
                  style: theme.textTheme.titleSmall?.copyWith(
                    height: 1.35,
                    color: colorScheme.onSurface,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (item.type == 24 && item.intro?.isNotEmpty == true) ...[
                const SizedBox(height: 2),
                Text(
                  item.intro!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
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
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${DateFormatUtils.dateFormat(item.favTime)} ${item.upper?.name ?? ''}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                  if (item.type != 24) ...[
                    const SizedBox(height: 2),
                    FittedBox(
                      fit: .scaleDown,
                      alignment: .centerLeft,
                      child: Row(
                        spacing: 8,
                        children: [
                          StatWidget(
                            type: StatType.play,
                            value: item.cntInfo?.play,
                          ),
                          StatWidget(
                            type: StatType.danmaku,
                            value: item.cntInfo?.danmaku,
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
            if (isOwner)
              iconButton(
                size: 32,
                iconSize: 18,
                icon: const Icon(Icons.close_rounded),
                tooltip: '取消收藏',
                iconColor: colorScheme.onSurfaceVariant,
                onPressed: () => showDialog(
                  context: context,
                  builder: (context) => AlertDialog(
                    title: const Text('提示'),
                    content: const Text('要取消收藏吗?'),
                    actions: [
                      TextButton(
                        onPressed: Get.back,
                        child: Text(
                          '取消',
                          style: TextStyle(color: colorScheme.onSurfaceVariant),
                        ),
                      ),
                      TextButton(
                        onPressed: () {
                          Get.back();
                          ctr!.onCancelFav(index!, item.id!, item.type!);
                        },
                        child: const Text('确定取消'),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}
