import 'package:PiliPlus/models_new/pgc/pgc_index_result/list.dart';
import 'package:PiliPlus/pages/pgc/widgets/pgc_poster_card.dart';
import 'package:PiliPlus/utils/page_utils.dart';
import 'package:material_ui/material_ui.dart';

class PgcCardVPgcIndex extends StatelessWidget {
  const PgcCardVPgcIndex({super.key, required this.item});

  final PgcIndexItem item;

  /// 推荐和索引页共用集数、排序信息及原有详情入口。
  @override
  Widget build(BuildContext context) => PgcPosterCard(
    title: item.title,
    cover: item.cover,
    subtitle: item.indexShow,
    badge: item.badge,
    caption: item.order,
    onTap: () => PageUtils.viewPgc(seasonId: item.seasonId),
  );
}
