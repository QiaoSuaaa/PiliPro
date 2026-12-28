import 'package:PiliPlus/common/style.dart';
import 'package:PiliPlus/common/widgets/personal_tab_bar.dart';
import 'package:PiliPlus/common/widgets/scaffold/simple_scaffold.dart';
import 'package:PiliPlus/common/widgets/scroll_physics.dart' show tabBarView;
import 'package:PiliPlus/common/widgets/view_safe_area.dart';
import 'package:PiliPlus/models/common/reply/reply_search_type.dart';
import 'package:PiliPlus/pages/video/reply_search_item/child/view.dart';
import 'package:PiliPlus/pages/video/reply_search_item/controller.dart';
import 'package:PiliPlus/utils/utils.dart';
import 'package:get/get.dart';
import 'package:material_ui/material_ui.dart';

class ReplySearchPage extends StatefulWidget {
  const ReplySearchPage({
    super.key,
    required this.type,
    required this.oid,
  });

  final int type;
  final int oid;

  @override
  State<ReplySearchPage> createState() => _ReplySearchPageState();
}

class _ReplySearchPageState extends State<ReplySearchPage> {
  late final ReplySearchController _controller;

  @override
  void initState() {
    super.initState();
    _controller = Get.put(
      ReplySearchController(widget.type, widget.oid),
      tag: Utils.generateRandomString(8),
    );
  }

  /// 构建评论关联内容搜索页，统一胶囊搜索框与胶囊标签栏。
  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return SimpleScaffold(
      appBar: AppBar(
        shape: Border(
          bottom: BorderSide(
            color: colors.outlineVariant.withValues(alpha: 0.45),
            width: 0.5,
          ),
        ),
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
            hintText: '搜索',
            hintStyle: TextStyle(color: colors.onSurfaceVariant),
            filled: true,
            fillColor: colors.surfaceContainerHigh,
            isDense: true,
            contentPadding: const .symmetric(horizontal: 14, vertical: 8),
            visualDensity: .standard,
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
        ),
      ),
      body: ViewSafeArea.horizontal(
        child: Column(
          children: [
            PersonalTabBar(
              controller: _controller.tabController,
              scrollable: false,
              tabs: const [
                Tab(text: '视频'),
                Tab(text: '专栏'),
              ],
              onTap: (index) {
                if (!_controller.tabController.indexIsChanging) {
                  if (index == 0) {
                    _controller.videoCtr.animateToTop();
                  } else {
                    _controller.articleCtr.animateToTop();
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
                  ReplySearchChildPage(
                    controller: _controller.videoCtr,
                    searchType: ReplySearchType.video,
                  ),
                  ReplySearchChildPage(
                    controller: _controller.articleCtr,
                    searchType: ReplySearchType.article,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
