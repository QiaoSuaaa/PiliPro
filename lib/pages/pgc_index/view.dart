import 'package:PiliPlus/common/style.dart';
import 'package:PiliPlus/common/widgets/animated_height.dart';
import 'package:PiliPlus/common/widgets/loading_widget/http_error.dart';
import 'package:PiliPlus/common/widgets/loading_widget/loading_widget.dart';
import 'package:PiliPlus/common/widgets/scaffold/simple_scaffold.dart';
import 'package:PiliPlus/common/widgets/view_safe_area.dart';
import 'package:PiliPlus/common/widgets/view_sliver_safe_area.dart';
import 'package:PiliPlus/http/loading_state.dart';
import 'package:PiliPlus/models_new/pgc/pgc_index_condition/data.dart';
import 'package:PiliPlus/models_new/pgc/pgc_index_condition/sort.dart';
import 'package:PiliPlus/models_new/pgc/pgc_index_condition/value.dart';
import 'package:PiliPlus/models_new/pgc/pgc_index_result/list.dart';
import 'package:PiliPlus/pages/pgc_index/controller.dart';
import 'package:PiliPlus/pages/pgc_index/widgets/pgc_card_v_pgc_index.dart';
import 'package:PiliPlus/pages/search/widgets/search_text.dart';
import 'package:PiliPlus/utils/grid.dart';
import 'package:get/get.dart';
import 'package:material_ui/material_ui.dart';

class PgcIndexPage extends StatefulWidget {
  const PgcIndexPage({super.key, this.indexType});

  final int? indexType;

  @override
  State<PgcIndexPage> createState() => _PgcIndexPageState();
}

class _PgcIndexPageState extends State<PgcIndexPage>
    with AutomaticKeepAliveClientMixin {
  late final PgcIndexController _ctr;

  late double tagHeight;
  late ColorScheme colorScheme;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    colorScheme = ColorScheme.of(context);
    tagHeight = MediaQuery.textScalerOf(context).scale(14) + 2 * 6;
  }

  @override
  void initState() {
    super.initState();
    _ctr = Get.put(
      PgcIndexController(widget.indexType),
      tag: widget.indexType.toString(),
    );
  }

  @override
  bool get wantKeepAlive => widget.indexType != null;

  /// 构建番剧索引页，独立页面模式补充顶栏细底边。
  @override
  Widget build(BuildContext context) {
    super.build(context);
    return widget.indexType == null
        ? SimpleScaffold(
            appBar: AppBar(
              title: const Text('索引'),
              bottom: PreferredSize(
                preferredSize: const Size.fromHeight(0.5),
                child: Divider(
                  height: 0.5,
                  thickness: 0.5,
                  color: colorScheme.outlineVariant.withValues(alpha: 0.45),
                ),
              ),
            ),
            body: Obx(() => _buildBody(_ctr.conditionState.value)),
          )
        : Obx(() => _buildBody(_ctr.conditionState.value));
  }

  Widget _buildBody(LoadingState<PgcIndexConditionData> loadingState) {
    return switch (loadingState) {
      Loading() => m3eLoading,
      Success(:final response) => Builder(
        builder: (context) {
          int count =
              (response.order?.isNotEmpty == true ? 1 : 0) +
              (response.filter?.length ?? 0);
          if (count == 0) return const SizedBox.shrink();
          return ViewSafeArea.horizontal(
            child: CustomScrollView(
              controller: _ctr.scrollController,
              slivers: [
                if (widget.indexType != null)
                  const SliverToBoxAdapter(child: SizedBox(height: 12)),
                SliverToBoxAdapter(
                  child: count > 5
                      ? Obx(
                          () => AnimatedHeightWidget(
                            curve: Curves.easeInOut,
                            expand: _ctr.isExpand.value,
                            duration: const Duration(milliseconds: 200),
                            child: _buildSortsWidget(count, response),
                          ),
                        )
                      : _buildSortsWidget(count, response),
                ),
                ViewSliverSafeArea.bottom(
                  minLeft: Style.safeSpace,
                  minTop: Style.safeSpace,
                  minRight: Style.safeSpace,
                  sliver: Obx(() => _buildList(_ctr.loadingState.value)),
                ),
              ],
            ),
          );
        },
      ),
      Error(:final errMsg) => scrollErrorWidget(
        errMsg: errMsg,
        onReload: () => _ctr
          ..conditionState.value = LoadingState.loading()
          ..getPgcIndexCondition(),
      ),
    };
  }

  /// 构建单个筛选项胶囊，优化左右留白与选中对比度。
  Widget _buildSortWidget(
    int index,
    PgcIndexConditionData data,
    Object item,
    Map<String, dynamic> indexParams,
  ) {
    final String text;
    final String key;
    final String? value;
    final bool isCurr;

    if (item is PgcConditionOrder) {
      text = item.name!;
      key = 'order';
      value = item.field;
      isCurr = indexParams[key] == item.field;
    } else if (item is PgcConditionValue) {
      text = item.name!;
      if (data.order?.isNotEmpty == true) index -= 1;
      key = data.filter![index].field!;
      value = item.keyword;
      isCurr = indexParams[key] == item.keyword;
    } else {
      throw UnsupportedError(item.toString());
    }

    return SearchText(
      height: 1,
      bgColor: isCurr ? colorScheme.secondaryContainer : Colors.transparent,
      textColor: isCurr
          ? colorScheme.onSecondaryContainer
          : colorScheme.onSurfaceVariant,
      text: text,
      padding: const .symmetric(horizontal: 10, vertical: 6),
      onTap: (_) => _ctr
        ..indexParams[key] = value
        ..onReload(),
    );
  }

  /// 构建可折叠的多行筛选条件区，放大展开/收起按钮触控范围。
  Widget _buildSortsWidget(
    int count,
    PgcIndexConditionData data,
  ) => Column(
    mainAxisSize: .min,
    crossAxisAlignment: .start,
    children: [
      ...List.generate(
        count > 5
            ? _ctr.isExpand.value
                  ? count
                  : count ~/ 2
            : count,
        (index) {
          final isFirst = index == 0;
          List? item = data.order?.isNotEmpty == true
              ? isFirst
                    ? data.order
                    : data.filter![index - 1].values
              : data.filter![index].values;
          if (item != null && item.isNotEmpty) {
            return SizedBox(
              height: isFirst ? tagHeight : tagHeight + 10,
              child: Obx(() {
                // ignore: invalid_use_of_protected_member
                final indexParams = _ctr.indexParams.value;
                return ListView.separated(
                  scrollDirection: .horizontal,
                  padding: isFirst
                      ? const .symmetric(horizontal: 12)
                      : const .fromLTRB(12, 10, 12, 0),
                  separatorBuilder: (_, _) => const SizedBox(width: 8),
                  itemBuilder: (context, childIndex) => _buildSortWidget(
                    index,
                    data,
                    item[childIndex],
                    indexParams,
                  ),
                  itemCount: item.length,
                );
              }),
            );
          }
          return const SizedBox.shrink();
        },
      ),
      if (count > 5) ...[
        const SizedBox(height: 6),
        Center(
          child: InkWell(
            borderRadius: Style.dialogRadius,
            onTap: _ctr.isExpand.toggle,
            child: Padding(
              padding: const .symmetric(horizontal: 14, vertical: 6),
              child: Row(
                mainAxisSize: .min,
                spacing: 2,
                children: [
                  Text(
                    _ctr.isExpand.value ? '收起' : '展开',
                    style: TextStyle(
                      fontSize: 13,
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                  Icon(
                    size: 18,
                    _ctr.isExpand.value
                        ? Icons.keyboard_arrow_up_rounded
                        : Icons.keyboard_arrow_down_rounded,
                    color: colorScheme.onSurfaceVariant,
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    ],
  );

  late final gridDelegate = SliverGridDelegateWithExtentAndRatio(
    mainAxisSpacing: Style.cardSpace,
    crossAxisSpacing: Style.cardSpace,
    maxCrossAxisExtent: Grid.smallCardWidth * 0.6,
    childAspectRatio: 0.75,
    mainAxisExtent: MediaQuery.textScalerOf(context).scale(50),
  );

  Widget _buildList(LoadingState<List<PgcIndexItem>?> loadingState) {
    return switch (loadingState) {
      Loading() => linearLoading,
      Success(:final response) =>
        response != null && response.isNotEmpty
            ? SliverGrid.builder(
                gridDelegate: gridDelegate,
                itemBuilder: (context, index) {
                  if (index == response.length - 1) {
                    _ctr.onLoadMore();
                  }
                  return PgcCardVPgcIndex(item: response[index]);
                },
                itemCount: response.length,
              )
            : HttpError(onReload: _ctr.onReload),
      Error(:final errMsg) => HttpError(
        errMsg: errMsg,
        onReload: _ctr.onReload,
      ),
    };
  }
}
