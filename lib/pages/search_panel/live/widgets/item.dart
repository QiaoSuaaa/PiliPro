import 'package:PiliPlus/common/style.dart';
import 'package:PiliPlus/common/widgets/image/image_save.dart';
import 'package:PiliPlus/common/widgets/image/network_img_layer.dart';
import 'package:PiliPlus/models/search/result.dart';
import 'package:PiliPlus/utils/num_utils.dart';
import 'package:PiliPlus/utils/page_utils.dart';
import 'package:PiliPlus/utils/platform_utils.dart';
import 'package:material_ui/material_ui.dart';

class LiveItem extends StatelessWidget {
  final SearchLiveItemModel liveItem;

  const LiveItem({super.key, required this.liveItem});

  /// 构建直播搜索结果卡片。
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    void onLongPress() => imageSaveDialog(
      title: liveItem.title.map((item) => item.text).join(),
      cover: liveItem.cover,
    );
    return Card(
      child: InkWell(
        onTap: () => PageUtils.toLiveRoom(liveItem.roomid),
        onLongPress: onLongPress,
        onSecondaryTap: PlatformUtils.isMobile ? null : onLongPress,
        borderRadius: Style.cardRadius,
        child: Column(
          crossAxisAlignment: .start,
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                AspectRatio(
                  aspectRatio: Style.aspectRatio,
                  child: NetworkImgLayer.adaptive(
                    src: liveItem.cover,
                    borderRadius: Style.coverRadius,
                  ),
                ),
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  child: liveStat(
                    liveItem.online,
                    liveItem.cateName,
                  ),
                ),
              ],
            ),
            liveContent(theme),
          ],
        ),
      ),
    );
  }

  /// 构建直播卡片底部的标题与主播名信息区。
  Widget liveContent(ThemeData theme) {
    final colors = theme.colorScheme;
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Text.rich(
                maxLines: 2,
                overflow: .ellipsis,
                style: theme.textTheme.titleSmall?.copyWith(
                  height: 1.3,
                  color: colors.onSurface,
                ),
                TextSpan(
                  children: liveItem.title
                      .map(
                        (e) => TextSpan(
                          text: e.text,
                          style: e.isEm
                              ? TextStyle(
                                  color: colors.primary,
                                  fontWeight: .w600,
                                )
                              : null,
                        ),
                      )
                      .toList(),
                ),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              liveItem.uname ?? '',
              maxLines: 1,
              overflow: .ellipsis,
              style: theme.textTheme.labelMedium?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// 构建直播封面底部的分区名称与围观人数遮罩栏。
  Widget liveStat(int? online, String? cateName) {
    return Container(
      height: 44,
      padding: const EdgeInsets.only(top: 20, left: 8, right: 8),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: <Color>[
            Colors.transparent,
            Colors.black54,
          ],
          tileMode: TileMode.mirror,
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Flexible(
            child: Text(
              cateName ?? '',
              maxLines: 1,
              overflow: .ellipsis,
              style: const TextStyle(fontSize: 11, color: Colors.white),
            ),
          ),
          const SizedBox(width: 6),
          Text(
            '${NumUtils.numFormat(online)}围观',
            maxLines: 1,
            style: const TextStyle(fontSize: 11, color: Colors.white),
          ),
        ],
      ),
    );
  }
}
