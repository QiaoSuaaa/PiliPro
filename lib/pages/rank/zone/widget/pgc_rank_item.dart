import 'package:PiliPlus/common/style.dart';
import 'package:PiliPlus/common/widgets/image/image_save.dart';
import 'package:PiliPlus/common/widgets/image/network_img_layer.dart';
import 'package:PiliPlus/common/widgets/stat/stat.dart';
import 'package:PiliPlus/models/common/stat_type.dart';
import 'package:PiliPlus/models_new/pgc/pgc_rank/pgc_rank_item_model.dart';
import 'package:PiliPlus/utils/app_scheme.dart';
import 'package:PiliPlus/utils/platform_utils.dart';
import 'package:material_ui/material_ui.dart';

class PgcRankItem extends StatelessWidget {
  const PgcRankItem({super.key, required this.item, required this.coverSize});

  final PgcRankItemModel item;
  final Size coverSize;

  /// 长按或右键沿用原有封面预览。
  void onLongPress() => showPgcCover(title: item.title, cover: item.cover);

  /// 竖版海报与标题、更新进度和播放统计分栏展示。
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Material(
      type: MaterialType.transparency,
      child: InkWell(
        onTap: () {
          if (item.url != null) {
            PiliScheme.routePushFromUrl(item.url!);
          }
        },
        onLongPress: onLongPress,
        onSecondaryTap: PlatformUtils.isMobile ? null : onLongPress,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: Style.safeSpace,
            vertical: 5,
          ),
          child: Row(
            spacing: 10,
            children: [
              NetworkImgLayer(
                width: coverSize.width,
                height: coverSize.height,
                src: item.cover,
                borderRadius: Style.mdRadius,
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        item.title!,
                        maxLines: 2,
                        overflow: .ellipsis,
                        style: theme.textTheme.titleSmall!.copyWith(
                          height: 1.4,
                          letterSpacing: 0,
                        ),
                      ),
                    ),
                    if (item.newEp?.indexShow?.isNotEmpty == true) ...[
                      Text(
                        item.newEp!.indexShow!,
                        maxLines: 1,
                        style: TextStyle(
                          fontSize: 12,
                          height: 1.2,
                          color: theme.colorScheme.onSurfaceVariant,
                          overflow: .ellipsis,
                        ),
                      ),
                      const SizedBox(height: 4),
                    ],
                    FittedBox(
                      fit: .scaleDown,
                      child: Row(
                        mainAxisSize: .min,
                        spacing: 8,
                        children: [
                          StatWidget(
                            type: StatType.play,
                            value: item.stat!.view,
                          ),
                          StatWidget(
                            type: StatType.follow,
                            value: item.stat!.follow,
                          ),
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
