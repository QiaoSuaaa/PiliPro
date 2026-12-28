import 'package:PiliPlus/common/widgets/dialog/simple_dialog_option.dart';
import 'package:PiliPlus/common/widgets/personal_tab_bar.dart';
import 'package:PiliPlus/common/widgets/scaffold/simple_scaffold.dart';
import 'package:PiliPlus/common/widgets/view_safe_area.dart';
import 'package:PiliPlus/models/common/pgc_review_type.dart';
import 'package:PiliPlus/pages/pgc_review/child/controller.dart';
import 'package:PiliPlus/pages/pgc_review/child/view.dart';
import 'package:PiliPlus/pages/pgc_review/post/view.dart';
import 'package:PiliPlus/utils/extension/scroll_controller_ext.dart';
import 'package:PiliPlus/utils/extension/theme_ext.dart';
import 'package:get/get.dart';
import 'package:material_ui/material_ui.dart';

class PgcReviewPage extends StatefulWidget {
  const PgcReviewPage({
    super.key,
    required this.name,
    required this.mediaId,
  });

  final String name;
  final dynamic mediaId;

  @override
  State<PgcReviewPage> createState() => _PgcReviewPageState();
}

class _PgcReviewPageState extends State<PgcReviewPage>
    with SingleTickerProviderStateMixin, AutomaticKeepAliveClientMixin {
  late final TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(
      length: PgcReviewType.values.length,
      vsync: this,
    );
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  /// 构建番剧评价页面，使用统一的胶囊分类标签栏。
  @override
  Widget build(BuildContext context) {
    super.build(context);
    final theme = Theme.of(context);
    return SimpleScaffold(
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          PersonalTabBar(
            controller: _tabController,
            tabs: PgcReviewType.values.map((e) => Tab(text: e.label)).toList(),
            onTap: (index) {
              try {
                if (!_tabController.indexIsChanging) {
                  final item = PgcReviewType.values[index];
                  Get.find<PgcReviewController>(
                    tag: '${widget.mediaId}${item.name}',
                  ).scrollController.animToTop();
                }
              } catch (_) {}
            },
          ),
          Expanded(
            child: TabBarView(
              controller: _tabController,
              physics: const NeverScrollableScrollPhysics(),
              children: PgcReviewType.values
                  .map(
                    (e) => PgcReviewChildPage(
                      type: e,
                      name: widget.name,
                      mediaId: widget.mediaId,
                    ),
                  )
                  .toList(),
            ),
          ),
        ],
      ),
      fab: ViewSafeArea.bottom(
        minRight: kFloatingActionButtonMargin,
        minBottom: kFloatingActionButtonMargin,
        child: FloatingActionButton(
          onPressed: () => showDialog(
            context: context,
            builder: (context) => SimpleDialog(
              clipBehavior: Clip.hardEdge,
              contentPadding: const EdgeInsets.symmetric(vertical: 12),
              children: [
                DialogOption(
                  child: const Text('写短评', style: TextStyle(fontSize: 14)),
                  onPressed: () {
                    Get.back();
                    showModalBottomSheet(
                      context: context,
                      useSafeArea: true,
                      isScrollControlled: true,
                      builder: (context) {
                        return PgcReviewPostPanel(
                          name: widget.name,
                          mediaId: widget.mediaId,
                        );
                      },
                    );
                  },
                ),
                DialogOption(
                  child: const Text('写长评', style: TextStyle(fontSize: 14)),
                  onPressed: () => Get
                    ..back()
                    ..toNamed(
                      '/webview',
                      parameters: {
                        'url':
                            'https://member.bilibili.com/article-text/mobile?theme=${theme.isDark ? 1 : 0}&media_id=${widget.mediaId}',
                      },
                    ),
                ),
              ],
            ),
          ),
          child: const Icon(Icons.edit),
        ),
      ),
    );
  }

  @override
  bool get wantKeepAlive => true;
}
