import 'package:PiliPlus/common/style.dart';
import 'package:PiliPlus/common/widgets/button/icon_button.dart';
import 'package:PiliPlus/common/widgets/dialog/dialog.dart';
import 'package:PiliPlus/common/widgets/keep_alive_wrapper.dart';
import 'package:PiliPlus/common/widgets/loading_widget/loading_widget.dart';
import 'package:PiliPlus/common/widgets/personal_tab_bar.dart';
import 'package:PiliPlus/common/widgets/scaffold/simple_scaffold.dart';
import 'package:PiliPlus/common/widgets/scroll_physics.dart' show tabBarView;
import 'package:PiliPlus/common/widgets/view_safe_area.dart';
import 'package:PiliPlus/common/widgets/view_sliver_safe_area.dart';
import 'package:PiliPlus/models/common/dm_block_type.dart';
import 'package:PiliPlus/models/user/danmaku_block.dart';
import 'package:PiliPlus/models/user/danmaku_rule.dart';
import 'package:PiliPlus/pages/danmaku_block/controller.dart';
import 'package:PiliPlus/plugin/pl_player/controller.dart';
import 'package:PiliPlus/utils/storage.dart';
import 'package:PiliPlus/utils/storage_key.dart';
import 'package:flutter/services.dart';
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:get/get.dart';
import 'package:material_ui/material_ui.dart';

class DanmakuBlockPage extends StatefulWidget {
  const DanmakuBlockPage({super.key});

  @override
  State<DanmakuBlockPage> createState() => _DanmakuBlockPageState();
}

class _DanmakuBlockPageState extends State<DanmakuBlockPage> {
  final DanmakuBlockController _controller = Get.put(DanmakuBlockController());
  late PlPlayerController plPlayerController;

  @override
  void initState() {
    super.initState();
    plPlayerController = Get.arguments as PlPlayerController;
  }

  @override
  void dispose() {
    final ruleFilter = RuleFilter.fromRuleTypeEntries(_controller.rules);
    plPlayerController.filters = ruleFilter;
    GStorage.localCache.put(LocalCacheKey.danmakuFilterRules, ruleFilter);
    super.dispose();
  }

  /// 构建弹幕屏蔽管理页，采用统一胶囊标签栏与细分割线。
  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return SimpleScaffold(
      appBar: AppBar(title: const Text('弹幕屏蔽')),
      body: Column(
        children: [
          PersonalTabBar(
            controller: _controller.tabController,
            scrollable: false,
            tabs: DmBlockType.values
                .map(
                  (e) => Obx(
                    () => Tab(
                      text: '${e.label}(${_controller.rules[e.index].length})',
                    ),
                  ),
                )
                .toList(),
          ),
          Divider(
            height: 0.5,
            thickness: 0.5,
            color: colorScheme.outlineVariant.withValues(alpha: 0.45),
          ),
          Expanded(
            child: tabBarView(
              controller: _controller.tabController,
              children: DmBlockType.values
                  .map(
                    (e) => KeepAliveWrapper(
                      child: Obx(
                        () =>
                            tabViewBuilder(e.index, _controller.rules[e.index]),
                      ),
                    ),
                  )
                  .toList(),
            ),
          ),
        ],
      ),
      fab: ViewSafeArea.fab(
        minRight: kFloatingActionButtonMargin,
        minBottom: kFloatingActionButtonMargin,
        child: FloatingActionButton(
          tooltip: '添加',
          onPressed: () => _showAddDialog(
            DmBlockType.values[_controller.tabController.index],
          ),
          child: const Icon(Icons.add),
        ),
      ),
    );
  }

  /// 构建单个分类下的屏蔽规则列表，补齐细分隔线层次。
  Widget tabViewBuilder(int tabIndex, List<SimpleRule> list) {
    if (list.isEmpty) {
      return scrollableError;
    }
    final colorScheme = Theme.of(context).colorScheme;
    return CustomScrollView(
      slivers: [
        ViewSliverSafeArea.bottom(
          sliver: SliverList.separated(
            itemCount: list.length,
            separatorBuilder: (context, index) => Divider(
              height: 0.5,
              thickness: 0.5,
              indent: 16,
              endIndent: 16,
              color: colorScheme.outlineVariant.withValues(alpha: 0.35),
            ),
            itemBuilder: (context, itemIndex) {
              final SimpleRule item = list[itemIndex];
              final child = iconButton(
                iconSize: 20,
                tooltip: '删除',
                icon: const Icon(Icons.delete_outlined),
                onPressed: () => showConfirmDialog(
                  context: context,
                  title: const Text('确定删除该规则？'),
                  onConfirm: () => _controller.danmakuFilterDel(
                    tabIndex,
                    itemIndex,
                    item.id,
                  ),
                ),
              );
              return ListTile(
                title: Text(
                  item.filter,
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                trailing: tabIndex == 2
                    ? child
                    : Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          iconButton(
                            iconSize: 20,
                            tooltip: '编辑',
                            icon: const Icon(Icons.edit_outlined),
                            onPressed: () => _showAddDialog(
                              DmBlockType.values[_controller
                                  .tabController
                                  .index],
                              initFilter: item.filter,
                              itemIndex: itemIndex,
                              itemId: item.id,
                            ),
                          ),
                          child,
                        ],
                      ),
              );
            },
          ),
        ),
      ],
    );
  }

  /// 弹出添加或编辑弹幕屏蔽规则弹窗，优化提示文案与圆角输入框。
  void _showAddDialog(
    DmBlockType type, {
    String initFilter = '',
    int? itemIndex,
    int? itemId,
  }) {
    assert((itemIndex == null) == (itemId == null));
    String filter = initFilter;
    final hintText = switch (type) {
      DmBlockType.keyword => '输入过滤的关键词，其它类别请切换标签页后添加',
      DmBlockType.regex => '输入//之间的正则表达式，无需包含头尾的"/"',
      DmBlockType.uid => '输入用户UID',
    };
    final isUid = type == DmBlockType.uid;
    showDialog(
      context: context,
      builder: (context) {
        final theme = Theme.of(context);
        final colorScheme = theme.colorScheme;
        return AlertDialog(
          title: Text('${itemId != null ? "编辑" : "添加新的"}${type.label}规则'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                hintText,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                autofocus: true,
                initialValue: filter,
                onChanged: (value) => filter = value,
                keyboardType: isUid ? TextInputType.number : null,
                inputFormatters: isUid
                    ? [FilteringTextInputFormatter.digitsOnly]
                    : null,
                decoration: const InputDecoration(
                  isDense: true,
                  border: OutlineInputBorder(borderRadius: Style.mdRadius),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: Get.back,
              child: Text(
                '取消',
                style: TextStyle(color: colorScheme.onSurfaceVariant),
              ),
            ),
            TextButton(
              child: const Text('确定'),
              onPressed: () async {
                if (filter != initFilter) {
                  Get.back();
                  if (itemId != null) {
                    await _controller.danmakuFilterDel(
                      type.index,
                      itemIndex!,
                      itemId,
                    );
                  }
                  await _controller.danmakuFilterAdd(
                    filter: filter,
                    type: type.index,
                  );
                } else {
                  SmartDialog.showToast(
                    '输入内容${filter.isEmpty ? "不能为空" : "与上次相同"}',
                  );
                }
              },
            ),
          ],
        );
      },
    );
  }
}
