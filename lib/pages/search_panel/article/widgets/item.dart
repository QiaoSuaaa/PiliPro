import 'package:PiliPlus/common/style.dart';
import 'package:PiliPlus/common/widgets/image/image_save.dart';
import 'package:PiliPlus/common/widgets/image/network_img_layer.dart';
import 'package:PiliPlus/common/widgets/video_card/library_row.dart';
import 'package:PiliPlus/models/search/result.dart';
import 'package:PiliPlus/pages/article/view.dart';
import 'package:PiliPlus/utils/date_utils.dart';
import 'package:PiliPlus/utils/platform_utils.dart';
import 'package:material_ui/material_ui.dart';

class SearchArticleItem extends StatelessWidget {
  const SearchArticleItem({super.key, required this.item});

  final SearchArticleItemModel item;

  /// 构建专栏搜索结果卡片，有封面时接入自适应媒体行布局。
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final textStyle = theme.textTheme.labelSmall?.copyWith(
      color: colors.onSurfaceVariant,
    );
    void onLongPress() => imageSaveDialog(
      title: item.title.map((item) => item.text).join(),
      cover: item.imageUrls?.firstOrNull,
    );
    final hasCover = item.imageUrls?.isNotEmpty == true;
    final content = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text.rich(
          maxLines: 2,
          overflow: .ellipsis,
          style: theme.textTheme.titleSmall?.copyWith(
            height: 1.35,
            color: colors.onSurface,
          ),
          TextSpan(
            children: item.title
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
        const SizedBox(height: 8),
        Text(
          DateFormatUtils.dateFormat(item.pubTime),
          maxLines: 1,
          overflow: .ellipsis,
          style: textStyle,
        ),
        const SizedBox(height: 2),
        Text(
          '${item.view}浏览 · ${item.reply}评论',
          maxLines: 1,
          overflow: .ellipsis,
          style: textStyle,
        ),
      ],
    );
    return Material(
      type: MaterialType.transparency,
      child: InkWell(
        onTap: () =>
            ArticlePage.toArticlePage(id: item.id.toString(), type: .read),
        onLongPress: onLongPress,
        onSecondaryTap: PlatformUtils.isMobile ? null : onLongPress,
        child: hasCover
            ? LibraryRow(
                cover: NetworkImgLayer(
                  width: 160,
                  height: 100,
                  src: item.imageUrls?.firstOrNull,
                ),
                content: content,
              )
            : Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: Style.safeSpace,
                  vertical: 8,
                ),
                child: content,
              ),
      ),
    );
  }
}
