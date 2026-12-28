import 'package:PiliPlus/common/widgets/loading_widget/loading_widget.dart';
import 'package:PiliPlus/common/widgets/scaffold/simple_scaffold.dart';
import 'package:PiliPlus/common/widgets/view_sliver_safe_area.dart';
import 'package:PiliPlus/http/loading_state.dart';
import 'package:PiliPlus/models_new/space_setting/privacy.dart';
import 'package:PiliPlus/pages/space_setting/controller.dart';
import 'package:get/get.dart';
import 'package:material_ui/material_ui.dart';

class SpaceSettingPage extends StatefulWidget {
  const SpaceSettingPage({super.key});

  @override
  State<SpaceSettingPage> createState() => _SpaceSettingPageState();
}

class _SpaceSettingPageState extends State<SpaceSettingPage> {
  final _controller = Get.put(SpaceSettingController());

  /// 构建空间隐私设置页，补充顶栏细底边。
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SimpleScaffold(
      appBar: AppBar(
        title: const Text('空间设置'),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(0.5),
          child: Divider(
            height: 0.5,
            thickness: 0.5,
            color: theme.colorScheme.outlineVariant.withValues(alpha: 0.45),
          ),
        ),
      ),
      body: Obx(() => _buildBody(theme, _controller.loadingState.value)),
    );
  }

  @override
  void dispose() {
    _controller.onMod();
    super.dispose();
  }

  /// 构建空间设置分组列表，统一细分隔线与柔和组间距。
  Widget _buildBody(ThemeData theme, LoadingState<Privacy?> loadingState) {
    final colorScheme = theme.colorScheme;
    return switch (loadingState) {
      Loading() => const SizedBox.shrink(),
      Success<Privacy?>(:final response) =>
        response == null
            ? scrollErrorWidget(onReload: _controller.onReload)
            : Builder(
                builder: (context) {
                  final divider = Divider(
                    height: 0.5,
                    thickness: 0.5,
                    indent: 16,
                    endIndent: 16,
                    color: colorScheme.outlineVariant.withValues(alpha: 0.35),
                  );
                  final dividerL = SliverToBoxAdapter(
                    child: SizedBox(
                      height: 10,
                      child: ColoredBox(
                        color: colorScheme.surfaceContainerLow,
                      ),
                    ),
                  );
                  return CustomScrollView(
                    slivers: [
                      dividerL,
                      SliverList.separated(
                        itemCount: response.list1.length,
                        itemBuilder: (context, index) {
                          return _item(response.list1[index]);
                        },
                        separatorBuilder: (context, index) => divider,
                      ),
                      dividerL,
                      SliverList.separated(
                        itemCount: response.list2.length,
                        itemBuilder: (context, index) {
                          return _item(response.list2[index]);
                        },
                        separatorBuilder: (context, index) => divider,
                      ),
                      dividerL,
                      SliverList.separated(
                        itemCount: response.list3.length,
                        itemBuilder: (context, index) {
                          return _item(response.list3[index]);
                        },
                        separatorBuilder: (context, index) => divider,
                      ),
                      dividerL,
                      const ViewSliverSafeArea.bottom(),
                    ],
                  );
                },
              ),
      Error(:final errMsg) => scrollErrorWidget(
        errMsg: errMsg,
        onReload: _controller.onReload,
      ),
    };
  }

  /// 构建单条空间隐私开关项，统一开关缩放比例。
  Widget _item(SpaceSettingModel item) {
    return Builder(
      builder: (context) {
        void onChanged([bool? value]) {
          _controller.hasMod ??= true;

          value ??= !item.boolVal;
          item.value = item.isReverse
              ? value
                    ? 0
                    : 1
              : value
              ? 1
              : 0;
          (context as Element).markNeedsBuild();
        }

        return ListTile(
          dense: true,
          onTap: onChanged,
          title: Text(
            item.name,
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          trailing: Transform.scale(
            alignment: Alignment.centerRight,
            scale: 0.85,
            child: Switch(
              value: item.boolVal,
              onChanged: onChanged,
            ),
          ),
        );
      },
    );
  }
}
