import 'package:PiliPlus/models_new/fav/fav_pgc/list.dart';
import 'package:PiliPlus/pages/pgc/widgets/pgc_poster_card.dart';
import 'package:PiliPlus/utils/page_utils.dart';
import 'package:material_ui/material_ui.dart';

class PgcCardV extends StatelessWidget {
  const PgcCardV({super.key, required this.item});

  final FavPgcItemModel item;

  /// 最近追番或追剧优先展示观看进度，未观看时展示更新集数。
  @override
  Widget build(BuildContext context) => PgcPosterCard(
    title: item.title,
    cover: item.cover,
    subtitle: item.progress ?? item.newEp?.indexShow,
    badge: item.badge,
    caption: item.isFinish == 0 ? item.renewalTime : null,
    onTap: () => PageUtils.viewPgc(seasonId: item.seasonId),
  );
}
