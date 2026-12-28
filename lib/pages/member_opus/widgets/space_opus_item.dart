import 'package:PiliPlus/common/style.dart';
import 'package:PiliPlus/common/widgets/image/network_img_layer.dart';
import 'package:PiliPlus/common/widgets/stat/stat.dart';
import 'package:PiliPlus/models/common/stat_type.dart';
import 'package:PiliPlus/models_new/space/space_opus/item.dart';
import 'package:PiliPlus/utils/page_utils.dart';
import 'package:material_ui/material_ui.dart';

class SpaceOpusItem extends StatelessWidget {
  const SpaceOpusItem({
    super.key,
    required this.item,
  });

  final SpaceOpusItemModel item;

  /// 构建空间图文瀑布流卡片，统一 14dp 卡片圆角与顶部封面圆角。
  @override
  Widget build(BuildContext context) {
    final hasPic = item.cover?.url?.isNotEmpty == true;
    return Card(
      clipBehavior: .antiAlias,
      shape: const RoundedRectangleBorder(borderRadius: Style.cardRadius),
      child: InkWell(
        onTap: () => PageUtils.pushDynFromId(id: item.opusId!),
        borderRadius: Style.cardRadius,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (hasPic)
              Stack(
                children: [
                  AspectRatio(
                    aspectRatio: item.cover!.ratio,
                    child: NetworkImgLayer.adaptive(
                      quality: 60,
                      src: item.cover!.url,
                      borderRadius: Style.coverRadius,
                      alignment: item.cover!.ratio >= Style.imgMaxRatio
                          ? .topCenter
                          : .center,
                    ),
                  ),
                  Positioned(
                    left: 0,
                    bottom: 0,
                    right: 0,
                    child: DecoratedBox(
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [Colors.transparent, Colors.black54],
                        ),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.only(
                          left: 8,
                          top: 18,
                          bottom: 6,
                        ),
                        child: StatWidget(
                          type: StatType.like,
                          value: item.stat?.like,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            if (item.content?.isNotEmpty == true)
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 10,
                ),
                child: Text(
                  item.content!,
                  maxLines: hasPic ? 4 : 6,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            if (!hasPic)
              Padding(
                padding: const EdgeInsets.only(left: 10, bottom: 10, right: 10),
                child: StatWidget(
                  type: StatType.like,
                  value: item.stat?.like,
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
