import 'package:PiliPlus/common/style.dart';
import 'package:PiliPlus/common/widgets/flutter/vertical_tabs.dart';
import 'package:PiliPlus/models/common/rank_type.dart';
import 'package:PiliPlus/pages/rank/controller.dart';
import 'package:PiliPlus/pages/rank/zone/view.dart';
import 'package:get/get.dart';
import 'package:material_ui/material_ui.dart';

class RankPage extends StatefulWidget {
  const RankPage({super.key});

  /// 创建分区导航和榜单的页面状态。
  @override
  State<RankPage> createState() => _RankPageState();
}

class _RankPageState extends State<RankPage>
    with AutomaticKeepAliveClientMixin {
  final RankController _rankController = Get.put(RankController());

  /// 切换首页标签时保留当前分区。
  @override
  bool get wantKeepAlive => true;

  /// 左侧选择分类，右侧沿用原有的榜单切换方式。
  @override
  Widget build(BuildContext context) {
    super.build(context);
    final theme = Theme.of(context);
    return Row(
      children: [
        Material(color: theme.colorScheme.surface, child: _buildTab(theme)),
        Expanded(
          child: TabBarView(
            physics: const NeverScrollableScrollPhysics(),
            controller: _rankController.tabController,
            children: RankType.values
                .map(
                  (item) => ZonePage(
                    rid: item.rid,
                    seasonType: item.seasonType,
                  ),
                )
                .toList(),
          ),
        ),
      ],
    );
  }

  /// 选中分类使用主题色底块，保留整行点击范围及底部安全距离。
  Widget _buildTab(ThemeData theme) {
    final colors = theme.colorScheme;
    final label = theme.textTheme.bodyMedium!.copyWith(letterSpacing: 0);
    return VerticalTabBar(
      dividerWidth: 0,
      isScrollable: true,
      indicatorWeight: 0,
      indicatorSize: .tab,
      indicatorPadding: const .symmetric(horizontal: 6, vertical: 4),
      indicator: BoxDecoration(
        color:
            theme.navigationBarTheme.indicatorColor ?? colors.primaryContainer,
        borderRadius: Style.mdRadius,
      ),
      splashBorderRadius: Style.mdRadius,
      labelPadding: EdgeInsets.zero,
      labelStyle: label.copyWith(fontWeight: .w600),
      unselectedLabelStyle: label,
      labelColor: colors.primary,
      unselectedLabelColor: colors.onSurfaceVariant,
      controller: _rankController.tabController,
      padding: .only(
        top: 6,
        bottom: MediaQuery.paddingOf(context).bottom + 105,
      ),
      tabs: [
        for (final item in RankType.values)
          VerticalTab(
            width: 68,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48),
              child: Center(
                heightFactor: 1,
                child: FittedBox(fit: .scaleDown, child: Text(item.label)),
              ),
            ),
          ),
      ],
      onTap: (index) {
        if (!_rankController.tabController.indexIsChanging) {
          _rankController.animateToTop();
        } else {
          _rankController
            ..tabIndex.value = index
            ..tabController.animateTo(index);
        }
      },
    );
  }
}
