import 'package:PiliPlus/common/style.dart';
import 'package:PiliPlus/common/widgets/badge.dart';
import 'package:PiliPlus/common/widgets/image/image_save.dart';
import 'package:PiliPlus/common/widgets/image/network_img_layer.dart';
import 'package:PiliPlus/models/search/result.dart';
import 'package:PiliPlus/utils/date_utils.dart';
import 'package:PiliPlus/utils/page_utils.dart';
import 'package:PiliPlus/utils/platform_utils.dart';
import 'package:material_ui/material_ui.dart';

class SearchPgcItem extends StatelessWidget {
  const SearchPgcItem({
    super.key,
    required this.item,
  });

  final SearchPgcItemModel item;

  void onLongPress() => showPgcCover(
    title: item.title.map((item) => item.text).join(),
    cover: item.cover,
  );

  /// 构建番剧/影视搜索结果卡片。
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final metaStyle = theme.textTheme.bodySmall?.copyWith(
      color: colors.onSurfaceVariant,
      height: 1.4,
    );
    final score = item.mediaScore?['score'];
    return Material(
      type: MaterialType.transparency,
      child: InkWell(
        onTap: () => PageUtils.viewPgc(seasonId: item.seasonId),
        onLongPress: onLongPress,
        onSecondaryTap: PlatformUtils.isMobile ? null : onLongPress,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: Style.safeSpace,
            vertical: 6,
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  NetworkImgLayer(
                    width: 111,
                    height: 148,
                    src: item.cover,
                  ),
                  PBadge(
                    text: item.seasonTypeName,
                    top: 6.0,
                    right: 6.0,
                    bottom: null,
                    left: null,
                  ),
                ],
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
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
                    if (score != null) ...[
                      Container(
                        padding: const .symmetric(horizontal: 7, vertical: 2),
                        decoration: BoxDecoration(
                          color: colors.primary.withValues(alpha: 0.1),
                          borderRadius: Style.borderRadius6,
                        ),
                        child: Text(
                          '评分 $score',
                          maxLines: 1,
                          overflow: .ellipsis,
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: colors.primary,
                            fontWeight: .w600,
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                    ],
                    Text.rich(
                      maxLines: 1,
                      overflow: .ellipsis,
                      style: metaStyle,
                      TextSpan(
                        children: [
                          if (item.areas?.isNotEmpty == true)
                            TextSpan(text: '${item.areas!} · '),
                          TextSpan(
                            text: DateFormatUtils.dateFormat(item.pubtime),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text.rich(
                      maxLines: 1,
                      overflow: .ellipsis,
                      style: metaStyle,
                      TextSpan(
                        children: [
                          if (item.styles?.isNotEmpty == true)
                            TextSpan(text: '${item.styles!} · '),
                          if (item.indexShow?.isNotEmpty == true)
                            TextSpan(text: item.indexShow!),
                        ],
                      ),
                    ),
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
