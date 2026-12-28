import 'package:PiliPlus/common/widgets/loading_widget/http_error.dart';
import 'package:PiliPlus/common/widgets/loading_widget/loading_widget.dart';
import 'package:PiliPlus/common/widgets/scaffold/simple_scaffold.dart';
import 'package:PiliPlus/common/widgets/view_sliver_safe_area.dart';
import 'package:PiliPlus/http/loading_state.dart';
import 'package:PiliPlus/pages/log_table/controller.dart';
import 'package:PiliPlus/utils/extension/widget_ext.dart';
import 'package:get/get.dart';
import 'package:material_ui/material_ui.dart';

class LogPage<T> extends StatefulWidget {
  const LogPage({super.key});

  @override
  State<LogPage<T>> createState() => _LogPageState<T>();
}

class _LogPageState<T> extends State<LogPage<T>> {
  final _controller = Get.put<LogController<dynamic, T>>(Get.arguments);

  /// 构建日志表格页并统一顶栏细底边。
  @override
  Widget build(BuildContext context) {
    final colorScheme = ColorScheme.of(context);
    return SimpleScaffold(
      appBar: AppBar(
        title: Text(_controller.title),
        shape: Border(
          bottom: BorderSide(
            width: 0.5,
            color: colorScheme.outlineVariant.withValues(alpha: 0.45),
          ),
        ),
      ),
      body: CustomScrollView(
        slivers: [
          ViewSliverSafeArea.horizontal(
            bottom: true,
            minLeft: 10,
            minRight: 10,
            sliver: Obx(() => _buildBody(_controller.loadingState.value)),
          ),
        ],
      ).constraintWidth(constraints: const BoxConstraints(maxWidth: 680)),
    );
  }

  /// 构建表头与日志数据行，采用柔和边框与层次表头底色。
  Widget _buildBody(LoadingState<List<T>?> loadingState) {
    return switch (loadingState) {
      Loading() => linearLoading,
      Success(:final response) =>
        response != null && response.isNotEmpty
            ? Builder(
                builder: (context) {
                  final colorScheme = ColorScheme.of(context);
                  final outline = colorScheme.outlineVariant.withValues(
                    alpha: 0.4,
                  );
                  final divider = Divider(
                    height: 0.5,
                    thickness: 0.5,
                    color: outline,
                  );
                  final sliverDivider = SliverToBoxAdapter(child: divider);
                  final dividerV = VerticalDivider(
                    width: 0.5,
                    thickness: 0.5,
                    color: outline,
                  );
                  return SliverMainAxisGroup(
                    slivers: [
                      const SliverToBoxAdapter(child: SizedBox(height: 10)),
                      sliverDivider,
                      SliverToBoxAdapter(
                        child: ColoredBox(
                          color: colorScheme.surfaceContainerHigh,
                          child: _item(
                            _controller.header,
                            dividerV,
                            isHeader: true,
                          ),
                        ),
                      ),
                      sliverDivider,
                      SliverList.separated(
                        itemCount: response.length,
                        itemBuilder: (context, index) =>
                            _item(response[index], dividerV),
                        separatorBuilder: (context, index) => divider,
                      ),
                      sliverDivider,
                    ],
                  );
                },
              )
            : HttpError(onReload: _controller.onReload),
      Error(:final errMsg) => HttpError(
        errMsg: errMsg,
        onReload: _controller.onReload,
      ),
    };
  }

  /// 构建单行日志单元格并补充水平呼吸留白。
  Widget _item(T item, Widget divider, {bool isHeader = false}) {
    Widget text(int flex, String text) => Expanded(
      flex: flex,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
        child: Center(
          child: Text(
            text,
            textAlign: TextAlign.center,
            style: isHeader
                ? const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)
                : const TextStyle(fontSize: 13),
          ),
        ),
      ),
    );

    Widget content = Row(
      children: [
        divider,
        for (final (i, j) in _controller.getFlexAndText(item)) ...[
          text(i, j),
          divider,
        ],
      ],
    );
    return IntrinsicHeight(
      child: isHeader ? content : SelectionArea(child: content),
    );
  }
}
