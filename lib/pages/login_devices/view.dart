import 'package:PiliPlus/common/style.dart';
import 'package:PiliPlus/common/widgets/flutter/list_tile.dart';
import 'package:PiliPlus/common/widgets/flutter/refresh_indicator.dart';
import 'package:PiliPlus/common/widgets/loading_widget/http_error.dart';
import 'package:PiliPlus/common/widgets/scaffold/simple_scaffold.dart';
import 'package:PiliPlus/common/widgets/view_sliver_safe_area.dart';
import 'package:PiliPlus/http/loading_state.dart';
import 'package:PiliPlus/models_new/login_devices/device.dart';
import 'package:PiliPlus/pages/login_devices/controller.dart';
import 'package:PiliPlus/utils/extension/widget_ext.dart';
import 'package:get/get.dart';
import 'package:material_ui/material_ui.dart' hide ListTile;

class LoginDevicesPage extends StatefulWidget {
  const LoginDevicesPage({super.key});

  @override
  State<LoginDevicesPage> createState() => LoginDevicesPageState();
}

class LoginDevicesPageState extends State<LoginDevicesPage> {
  final _controller = Get.put(LoginDevicesController());

  /// 构建登录设备页，补充顶栏细底边。
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    return SimpleScaffold(
      appBar: AppBar(
        title: const Text('登录设备'),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(0.5),
          child: Divider(
            height: 0.5,
            thickness: 0.5,
            color: colorScheme.outlineVariant.withValues(alpha: 0.45),
          ),
        ),
      ),
      body: refreshIndicator(
        onRefresh: _controller.onRefresh,
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            ViewSliverSafeArea.all(
              sliver: Obx(
                () => _buildBody(theme, _controller.loadingState.value),
              ),
            ),
          ],
        ),
      ).constraintWidth(),
    );
  }

  /// 构建设备列表主体，使用缩进细分隔线。
  Widget _buildBody(
    ThemeData theme,
    LoadingState<List<LoginDevice>?> loadingState,
  ) {
    final colorScheme = theme.colorScheme;
    switch (loadingState) {
      case Loading():
        return const SliverToBoxAdapter();
      case Success<List<LoginDevice>?>(:final response):
        if (response != null && response.isNotEmpty) {
          final divider = Divider(
            height: 0.5,
            thickness: 0.5,
            indent: 16,
            endIndent: 16,
            color: colorScheme.outlineVariant.withValues(alpha: 0.35),
          );
          return SliverList.separated(
            itemBuilder: (context, index) {
              return _buildItem(theme, response[index]);
            },
            itemCount: response.length,
            separatorBuilder: (_, _) => divider,
          );
        }
        return HttpError(onReload: _controller.onReload);
      case Error(:final errMsg):
        return HttpError(
          errMsg: errMsg,
          onReload: _controller.onReload,
        );
    }
  }

  /// 构建单条登录设备项，为当前设备提供胶囊徽章与高对比副标题。
  Widget _buildItem(ThemeData theme, LoginDevice item) {
    final colorScheme = theme.colorScheme;
    final style = theme.textTheme.bodySmall?.copyWith(
      color: colorScheme.onSurfaceVariant,
    );
    return ListTile(
      dense: true,
      title: Text(
        item.deviceName ?? '',
        style: theme.textTheme.bodyMedium?.copyWith(fontWeight: .w500),
      ),
      subtitle: Text(
        '${item.latestLoginAt} ${item.source}',
        style: style,
      ),
      trailing: item.isCurrentDevice == true
          ? DecoratedBox(
              decoration: BoxDecoration(
                color: colorScheme.primaryContainer,
                borderRadius: Style.borderRadius6,
              ),
              child: Padding(
                padding: const .symmetric(horizontal: 8, vertical: 3),
                child: Text(
                  '本机',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: colorScheme.onPrimaryContainer,
                    fontWeight: .w600,
                  ),
                ),
              ),
            )
          : null,
    );
  }
}
