import 'package:PiliPlus/common/style.dart';
import 'package:PiliPlus/common/widgets/badge.dart';
import 'package:PiliPlus/common/widgets/image/image_save.dart';
import 'package:PiliPlus/common/widgets/image/network_img_layer.dart';
import 'package:PiliPlus/utils/platform_utils.dart';
import 'package:material_ui/material_ui.dart';

/// 追番、时间表和索引共用的竖版海报。
class PgcPosterCard extends StatelessWidget {
  const PgcPosterCard({
    super.key,
    required this.title,
    required this.cover,
    required this.subtitle,
    required this.badge,
    required this.caption,
    required this.onTap,
  });

  final String? title;
  final String? cover;
  final String? subtitle;
  final String? badge;
  final String? caption;
  final VoidCallback onTap;

  /// 长按和桌面端右键沿用封面预览。
  void _showCover() => showPgcCover(title: title, cover: cover);

  /// 角标限制在海报内，避免长更新时间跨到相邻卡片。
  Widget _badge(String text, {required bool top}) => Positioned(
    top: top ? 6 : null,
    bottom: top ? null : 6,
    left: 6,
    right: 6,
    child: FittedBox(
      alignment: top ? .centerRight : .centerLeft,
      fit: .scaleDown,
      child: PBadge(
        text: text,
        type: top ? .primary : .gray,
        isStack: false,
        padding: const .symmetric(horizontal: 5, vertical: 3),
      ),
    ),
  );

  /// 竖版封面下方依次显示标题和进度，保留用户主题与字体。
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Card(
      margin: EdgeInsets.zero,
      color:
          CardTheme.of(context).color ??
          (colors.brightness == .dark
              ? colors.surfaceContainer
              : colors.surface),
      child: InkWell(
        borderRadius: Style.cardRadius,
        onTap: onTap,
        onLongPress: _showCover,
        onSecondaryTap: PlatformUtils.isMobile ? null : _showCover,
        child: Column(
          crossAxisAlignment: .stretch,
          children: [
            Stack(
              children: [
                AspectRatio(
                  aspectRatio: Style.aspectRatio3x4,
                  child: NetworkImgLayer.adaptive(
                    src: cover,
                    borderRadius: Style.coverRadius,
                  ),
                ),
                if (badge?.isNotEmpty == true) _badge(badge!, top: true),
                if (caption?.isNotEmpty == true) _badge(caption!, top: false),
              ],
            ),
            Expanded(
              child: Padding(
                padding: const .symmetric(horizontal: 8),
                child: Column(
                  crossAxisAlignment: .start,
                  mainAxisAlignment: .center,
                  spacing: 2,
                  children: [
                    Text(
                      title ?? '',
                      maxLines: 1,
                      overflow: .ellipsis,
                      style: theme.textTheme.titleSmall?.copyWith(
                        height: 1.25,
                        letterSpacing: 0,
                      ),
                    ),
                    if (subtitle != null)
                      Text(
                        subtitle!,
                        maxLines: 1,
                        overflow: .ellipsis,
                        style: theme.textTheme.labelMedium?.copyWith(
                          height: 1.25,
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
