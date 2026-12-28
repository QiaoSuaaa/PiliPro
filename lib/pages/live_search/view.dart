import 'package:PiliPlus/common/style.dart';
import 'package:PiliPlus/common/widgets/personal_tab_bar.dart';
import 'package:PiliPlus/common/widgets/scaffold/simple_scaffold.dart';
import 'package:PiliPlus/common/widgets/scroll_physics.dart' show tabBarView;
import 'package:PiliPlus/common/widgets/view_safe_area.dart';
import 'package:PiliPlus/pages/live_search/child/view.dart';
import 'package:PiliPlus/pages/live_search/controller.dart';
import 'package:PiliPlus/utils/utils.dart';
import 'package:get/get.dart';
import 'package:material_ui/material_ui.dart';

class LiveSearchPage extends StatefulWidget {
  const LiveSearchPage({super.key});

  @override
  State<LiveSearchPage> createState() => _LiveSearchPageState();
}

class _LiveSearchPageState extends State<LiveSearchPage> {
  final _controller = Get.put(
    LiveSearchController(),
    tag: Utils.generateRandomString(8),
  );

  /// 构建直播搜索页的胶囊输入框与分类标签栏。
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return SimpleScaffold(
      appBar: AppBar(
        actions: [
          IconButton(
            tooltip: '搜索',
            onPressed: _controller.submit,
            icon: const Icon(Icons.search_rounded, size: 22),
          ),
          const SizedBox(width: 8),
        ],
        title: TextField(
          autofocus: true,
          focusNode: _controller.focusNode,
          controller: _controller.editingController,
          textInputAction: TextInputAction.search,
          textAlignVertical: TextAlignVertical.center,
          decoration: InputDecoration(
            hintText: '搜索房间或主播',
            hintStyle: TextStyle(color: colors.onSurfaceVariant),
            filled: true,
            fillColor: colors.surfaceContainerHigh,
            isDense: true,
            contentPadding: const .symmetric(horizontal: 14, vertical: 8),
            border: const OutlineInputBorder(
              borderRadius: Style.dialogRadius,
              borderSide: BorderSide.none,
            ),
            suffixIcon: IconButton(
              tooltip: '清空',
              icon: const Icon(Icons.clear_rounded, size: 20),
              onPressed: _controller.onClear,
            ),
          ),
          onSubmitted: (value) => _controller.submit(),
          onChanged: (value) {
            if (value.isEmpty) {
              _controller.hasData.value = false;
            }
          },
        ),
      ),
      body: ViewSafeArea.horizontal(
        child: Obx(() {
          return Opacity(
            opacity: _controller.hasData.value ? 1 : 0,
            child: Column(
              children: [
                PersonalTabBar(
                  controller: _controller.tabController,
                  scrollable: false,
                  tabs: [
                    Obx(
                      () => Tab(
                        text:
                            '正在直播 ${_controller.counts[0] != -1 ? _controller.counts[0] : ''}',
                      ),
                    ),
                    Obx(
                      () => Tab(
                        text:
                            '主播 ${_controller.counts[1] != -1 ? _controller.counts[1] : ''}',
                      ),
                    ),
                  ],
                  onTap: (index) {
                    if (!_controller.tabController.indexIsChanging) {
                      if (index == 0) {
                        _controller.roomCtr.animateToTop();
                      } else {
                        _controller.userCtr.animateToTop();
                      }
                    }
                  },
                ),
                Divider(
                  height: 0.5,
                  thickness: 0.5,
                  color: colors.outlineVariant.withValues(alpha: 0.45),
                ),
                Expanded(
                  child: tabBarView(
                    controller: _controller.tabController,
                    children: [
                      LiveSearchChildPage(
                        controller: _controller.roomCtr,
                        searchType: .room,
                      ),
                      LiveSearchChildPage(
                        controller: _controller.userCtr,
                        searchType: .user,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        }),
      ),
    );
  }
}
