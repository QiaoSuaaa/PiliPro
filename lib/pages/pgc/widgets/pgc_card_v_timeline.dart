import 'package:PiliPlus/models_new/pgc/pgc_timeline/episode.dart';
import 'package:PiliPlus/pages/pgc/widgets/pgc_poster_card.dart';
import 'package:PiliPlus/utils/page_utils.dart';
import 'package:material_ui/material_ui.dart';

class PgcCardVTimeline extends StatelessWidget {
  const PgcCardVTimeline({super.key, required this.item});

  final Episode item;

  /// 时间表展示播出时间与追番状态，点击仍打开对应剧集。
  @override
  Widget build(BuildContext context) => PgcPosterCard(
    title: item.title,
    cover: item.cover,
    subtitle: item.pubIndex,
    badge: item.follow == 1 ? '已追番' : null,
    caption: item.pubTime,
    onTap: () =>
        PageUtils.viewPgc(seasonId: item.seasonId, epId: item.episodeId),
  );
}
