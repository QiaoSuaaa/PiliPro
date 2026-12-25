import 'package:PiliPlus/common/style.dart';
import 'package:material_ui/material_ui.dart';

/// 个人内容页的分类栏，保留原生标签的选择、手势和无障碍语义。
class PersonalTabBar extends StatelessWidget {
  const PersonalTabBar({
    super.key,
    required this.controller,
    required this.tabs,
    required this.onTap,
    this.scrollable = true,
  });

  final TabController? controller;
  final List<Widget> tabs;
  final ValueChanged<int> onTap;
  final bool scrollable;

  /// 短标签均分宽度，长列表和放大文字允许横向滚动。
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final canScroll =
        scrollable || MediaQuery.textScalerOf(context).scale(14) > 18;
    return TabBar(
      controller: controller,
      tabs: tabs,
      onTap: onTap,
      isScrollable: canScroll,
      tabAlignment: canScroll ? .start : .fill,
      padding: const .symmetric(horizontal: 10),
      labelPadding: .symmetric(horizontal: canScroll ? 14 : 2),
      dividerHeight: 0,
      indicatorSize: .tab,
      indicatorPadding: const .symmetric(horizontal: 2, vertical: 6),
      indicator: BoxDecoration(
        color:
            theme.navigationBarTheme.indicatorColor ??
            colors.primary.withValues(alpha: 0.12),
        borderRadius: Style.dialogRadius,
      ),
      splashBorderRadius: Style.dialogRadius,
      labelColor: colors.primary,
      unselectedLabelColor: colors.onSurfaceVariant,
      labelStyle: theme.textTheme.labelLarge?.copyWith(fontWeight: .w600),
      unselectedLabelStyle: theme.textTheme.labelLarge,
    );
  }
}
