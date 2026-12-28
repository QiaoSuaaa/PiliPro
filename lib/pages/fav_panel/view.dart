import 'package:PiliPlus/common/widgets/loading_widget/loading_widget.dart';
import 'package:PiliPlus/common/widgets/view_safe_area.dart';
import 'package:PiliPlus/http/loading_state.dart';
import 'package:PiliPlus/models_new/fav/fav_folder/list.dart';
import 'package:PiliPlus/pages/common/common_intro_controller.dart';
import 'package:PiliPlus/utils/bili_utils.dart';
import 'package:PiliPlus/utils/feed_back.dart';
import 'package:PiliPlus/utils/num_utils.dart';
import 'package:get/get.dart';
import 'package:material_ui/material_ui.dart';

class FavPanel extends StatefulWidget {
  const FavPanel({
    super.key,
    required this.ctr,
    this.scrollController,
  });

  final FavMixin ctr;
  final ScrollController? scrollController;

  @override
  State<FavPanel> createState() => _FavPanelState();
}

class _FavPanelState extends State<FavPanel> {
  LoadingState loadingState = LoadingState.loading();
  late ColorScheme colorScheme;

  @override
  void initState() {
    super.initState();
    _queryVideoInFolder();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    colorScheme = ColorScheme.of(context);
  }

  Future<void> _queryVideoInFolder() async {
    final res = await widget.ctr.queryVideoInFolder();
    if (mounted) {
      loadingState = res;
      setState(() {});
    }
  }

  Widget get _buildBody {
    switch (loadingState) {
      case Loading():
        return m3eLoading;
      case Success():
        final list = widget.ctr.favFolderData.value.list!;
        return ListView.builder(
          controller: widget.scrollController,
          itemCount: list.length,
          itemBuilder: (context, index) {
            FavFolderInfo item = list[index];
            return Material(
              type: .transparency,
              child: Builder(
                builder: (context) {
                  final isChecked = item.favState == 1;

                  void onTap() {
                    item
                      ..favState = isChecked ? 0 : 1
                      ..mediaCount += isChecked ? -1 : 1;
                    (context as Element).markNeedsBuild();
                  }

                  final isFull =
                      BiliUtils.isFavFolderFull(item.attr, item.mediaCount) &&
                      !isChecked;
                  final textStyle = TextStyle(
                    fontSize: 12.5,
                    color: isFull
                        ? colorScheme.outline
                        : colorScheme.onSurfaceVariant,
                  );

                  return ListTile(
                    onTap: isFull ? null : onTap,
                    dense: true,
                    leading: BiliUtils.isPublicFav(item.attr)
                        ? isFull
                              ? Icon(
                                  Icons.folder_outlined,
                                  color: colorScheme.outline,
                                )
                              : const Icon(Icons.folder_outlined)
                        : isFull
                        ? Icon(
                            Icons.lock_outline,
                            color: colorScheme.outline,
                          )
                        : const Icon(Icons.lock_outline),
                    minLeadingWidth: 0,
                    title: Text(item.title),
                    subtitle: Text(
                      '${NumUtils.numFormat(item.mediaCount)}个内容${isFull ? '(已满)' : ''} · ${BiliUtils.isPublicFavText(item.attr)}',
                      style: textStyle,
                    ),
                    trailing: isFull
                        ? Padding(
                            padding: const .only(right: 8),
                            child: Icon(
                              size: 21.6,
                              color: colorScheme.outline,
                              Icons.indeterminate_check_box_outlined,
                            ),
                          )
                        : Transform.scale(
                            scale: 0.9,
                            alignment: .centerRight,
                            child: Checkbox(
                              value: isChecked,
                              materialTapTargetSize: .shrinkWrap,
                              onChanged: (bool? checkValue) => onTap(),
                            ),
                          ),
                  );
                },
              ),
            );
          },
        );
      case Error(:final errMsg):
        return scrollErrorWidget(
          errMsg: errMsg,
          controller: widget.scrollController,
          onReload: _queryVideoInFolder,
        );
    }
  }

  /// 构建添加到收藏夹面板，统一细分隔线与主次操作按钮层次。
  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        AppBar(
          backgroundColor: Colors.transparent,
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(0.5),
            child: Divider(
              height: 0.5,
              thickness: 0.5,
              color: colorScheme.outlineVariant.withValues(alpha: 0.45),
            ),
          ),
          leading: IconButton(
            tooltip: '关闭',
            onPressed: Get.back,
            icon: const Icon(Icons.close_rounded),
          ),
          title: const Text('添加到收藏夹'),
          actions: [
            TextButton.icon(
              onPressed: () => Get.toNamed('/createFav')?.then((data) {
                if (data is FavFolderInfo && mounted) {
                  widget.ctr.favFolderData.value.list?.insert(
                    1,
                    data
                      ..favState = 1
                      ..mediaCount = 1,
                  );
                  setState(() {});
                }
              }),
              icon: Icon(Icons.add_rounded, color: colorScheme.primary),
              label: const Text('新建收藏夹'),
              style: const ButtonStyle(
                visualDensity: .compact,
                padding: WidgetStatePropertyAll(
                  .symmetric(horizontal: 14, vertical: 10),
                ),
              ),
            ),
            const SizedBox(width: 8),
          ],
        ),
        Expanded(child: _buildBody),
        Divider(
          height: 0.5,
          thickness: 0.5,
          color: colorScheme.outlineVariant.withValues(alpha: 0.45),
        ),
        ViewSafeArea.bottom(
          minLeft: 16,
          minRight: 16,
          minTop: 10,
          minBottom: 10,
          child: Row(
            spacing: 12,
            mainAxisAlignment: .end,
            children: [
              FilledButton.tonal(
                onPressed: Get.back,
                style: FilledButton.styleFrom(
                  foregroundColor: colorScheme.onSurfaceVariant,
                  backgroundColor: colorScheme.surfaceContainerHigh,
                ),
                child: const Text('取消'),
              ),
              FilledButton(
                onPressed: () {
                  feedBack();
                  widget.ctr.actionFavVideo();
                },
                child: const Text('完成'),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
