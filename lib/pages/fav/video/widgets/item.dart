import 'package:PiliPlus/common/widgets/image/image_save.dart';
import 'package:PiliPlus/common/widgets/image/network_img_layer.dart';
import 'package:PiliPlus/common/widgets/video_card/library_row.dart';
import 'package:PiliPlus/models_new/fav/fav_folder/list.dart';
import 'package:PiliPlus/utils/bili_utils.dart';
import 'package:material_ui/material_ui.dart';

class FavVideoItem extends StatelessWidget {
  final String heroTag;
  final FavFolderInfo item;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;

  const FavVideoItem({
    super.key,
    this.onTap,
    this.onLongPress,
    required this.heroTag,
    required this.item,
  });

  /// 收藏夹名称和简介按剩余空间排版，底部保留数量和可见性。
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final detail = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
      height: 1.3,
    );
    return Material(
      type: MaterialType.transparency,
      child: InkWell(
        onTap: onTap,
        onLongPress:
            onLongPress ??
            (onTap == null
                ? null
                : () => imageSaveDialog(
                    title: item.title,
                    cover: item.cover,
                  )),
        child: LibraryRow(
          cover: NetworkImgLayer(width: 160, height: 100, src: item.cover),
          content: Column(
            crossAxisAlignment: .start,
            spacing: 4,
            children: [
              Expanded(
                child: Text(
                  item.title,
                  maxLines: 2,
                  overflow: .ellipsis,
                  style: theme.textTheme.titleSmall?.copyWith(height: 1.35),
                ),
              ),
              if (item.intro?.isNotEmpty == true)
                Flexible(
                  child: Text(
                    item.intro!,
                    maxLines: 2,
                    overflow: .ellipsis,
                    style: detail,
                  ),
                ),
              FittedBox(
                fit: .scaleDown,
                child: Row(
                  spacing: 8,
                  children: [
                    Icon(Icons.folder_outlined, size: 16, color: detail?.color),
                    Text('${item.mediaCount}个内容', style: detail),
                    Text(BiliUtils.isPublicFavText(item.attr), style: detail),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
