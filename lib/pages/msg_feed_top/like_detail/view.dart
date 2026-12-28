import 'package:PiliPlus/common/skeleton/msg_feed_top.dart';
import 'package:PiliPlus/common/sliver_single_child_delegate.dart';
import 'package:PiliPlus/common/widgets/flutter/refresh_indicator.dart';
import 'package:PiliPlus/common/widgets/image/network_img_layer.dart';
import 'package:PiliPlus/common/widgets/loading_widget/http_error.dart';
import 'package:PiliPlus/common/widgets/scaffold/simple_scaffold.dart';
import 'package:PiliPlus/common/widgets/view_sliver_safe_area.dart';
import 'package:PiliPlus/http/loading_state.dart';
import 'package:PiliPlus/models/common/image_type.dart';
import 'package:PiliPlus/models_new/msg/msg_like_detail/card.dart';
import 'package:PiliPlus/models_new/msg/msg_like_detail/item.dart';
import 'package:PiliPlus/pages/msg_feed_top/like_detail/controller.dart';
import 'package:PiliPlus/utils/app_scheme.dart';
import 'package:PiliPlus/utils/date_utils.dart';
import 'package:PiliPlus/utils/utils.dart';
import 'package:get/get.dart';
import 'package:material_ui/material_ui.dart';

class LikeDetailPage extends StatefulWidget {
  const LikeDetailPage({super.key});

  @override
  State<LikeDetailPage> createState() => _LikeDetailPageState();
}

class _LikeDetailPageState extends State<LikeDetailPage> {
  final LikeDetailController _controller = Get.put(
    LikeDetailController(),
    tag: Utils.generateRandomString(8),
  );

  /// 构建点赞详情页，补充顶栏细底边。
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SimpleScaffold(
      appBar: AppBar(
        title: const Text('点赞详情'),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(0.5),
          child: Divider(
            height: 0.5,
            thickness: 0.5,
            color: theme.colorScheme.outlineVariant.withValues(alpha: 0.45),
          ),
        ),
      ),
      body: refreshIndicator(
        onRefresh: _controller.onRefresh,
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            ViewSliverSafeArea.bottom(
              sliver: Obx(
                () => _buildBody(theme, _controller.loadingState.value),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// 构建点赞详情主体列表，统一缩进细分隔线。
  Widget _buildBody(
    ThemeData theme,
    LoadingState<List<MsgLikeDetailItem>?> loadingState,
  ) {
    final colorScheme = theme.colorScheme;
    switch (loadingState) {
      case Loading():
        return const SliverPrototypeExtentList(
          prototypeItem: MsgFeedTopSkeleton(),
          delegate: SliverSingleChildDelegate(
            count: 12,
            child: MsgFeedTopSkeleton(),
          ),
        );
      case Success(:final response):
        final divider = Divider(
          indent: 72,
          endIndent: 16,
          height: 0.5,
          thickness: 0.5,
          color: colorScheme.outlineVariant.withValues(alpha: 0.35),
        );
        return SliverMainAxisGroup(
          slivers: [
            if (_controller.card != null) ...[
              _buildCard(theme, _controller.card!),
              SliverToBoxAdapter(
                child: Divider(
                  height: 0.5,
                  thickness: 0.5,
                  color: colorScheme.outlineVariant.withValues(alpha: 0.45),
                ),
              ),
            ],
            SliverList.separated(
              itemCount: response!.length,
              itemBuilder: (context, index) {
                if (index == response.length - 1) {
                  _controller.onLoadMore();
                }
                return _buildItem(theme, response[index]);
              },
              separatorBuilder: (context, index) => divider,
            ),
          ],
        );
      case Error(:final errMsg):
        return HttpError(
          errMsg: errMsg,
          onReload: _controller.onReload,
        );
    }
  }

  /// 构建被赞内容摘要头部，突出原文标题层级。
  Widget _buildCard(ThemeData theme, MsgLikeDetailCard card) {
    return SliverToBoxAdapter(
      child: ListTile(
        tileColor: theme.colorScheme.surfaceContainerLow,
        onTap: () {
          if (_controller.uri != null) {
            PiliScheme.routePushFromUrl(_controller.uri!);
          }
        },
        title: Text(
          '${card.business}: ${card.title}',
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.titleSmall?.copyWith(fontWeight: .w600),
        ),
        trailing: Icon(
          Icons.chevron_right_rounded,
          size: 20,
          color: theme.colorScheme.onSurfaceVariant,
        ),
      ),
    );
  }

  /// 构建单条点赞用户记录，统一头像尺寸与次要时间字色。
  Widget _buildItem(ThemeData theme, MsgLikeDetailItem item) {
    final colorScheme = theme.colorScheme;
    return ListTile(
      onTap: () => Get.toNamed('/member?mid=${item.user!.mid}'),
      leading: NetworkImgLayer(
        width: 44,
        height: 44,
        type: ImageType.avatar,
        src: item.user!.avatar,
      ),
      title: Text.rich(
        TextSpan(
          children: [
            TextSpan(
              text: "${item.user!.nickname}",
              style: theme.textTheme.titleSmall!.copyWith(
                height: 1.5,
                color: colorScheme.primary,
                fontWeight: .w600,
              ),
            ),
            TextSpan(
              text: " 赞了我",
              style: theme.textTheme.bodySmall!.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
      ),
      subtitle: Text(
        DateFormatUtils.dateFormat(item.likeTime),
        style: theme.textTheme.bodySmall!.copyWith(
          color: colorScheme.onSurfaceVariant,
        ),
      ),
    );
  }
}
