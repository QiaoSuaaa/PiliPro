import 'package:PiliPlus/common/style.dart';
import 'package:PiliPlus/common/widgets/icon/custom_icons.dart';
import 'package:PiliPlus/common/widgets/view_insets_safe_area.dart';
import 'package:PiliPlus/http/pgc.dart';
import 'package:PiliPlus/utils/accounts.dart';
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:get/get.dart';
import 'package:material_ui/material_ui.dart';

class PgcReviewPostPanel extends StatefulWidget {
  const PgcReviewPostPanel({
    super.key,
    required this.name,
    required this.mediaId,
    this.reviewId,
    this.score,
    this.content,
  });

  final String name;
  final dynamic mediaId;
  // modify
  final dynamic reviewId;
  final int? score;
  final String? content;

  @override
  State<PgcReviewPostPanel> createState() => _PgcReviewPostPanelState();
}

class _PgcReviewPostPanelState extends State<PgcReviewPostPanel> {
  late final TextEditingController _controller;
  late final RxInt _score = (widget.score ?? 0).obs;
  late final RxBool _shareFeed = false.obs;
  late final RxBool _enablePost = _isMod.obs;
  late final _isMod = widget.reviewId != null;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.content);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _onScore(double dx) {
    int index = (dx ~/ 50).clamp(0, 4);
    _enablePost.value = true;
    _score.value = index + 1;
  }

  /// 构建番剧短评发布/编辑面板，采用圆角输入框、细分割线与主提交按钮。
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AppBar(
          backgroundColor: Colors.transparent,
          automaticallyImplyLeading: false,
          titleSpacing: 16,
          toolbarHeight: 50,
          title: Text(
            widget.name,
            maxLines: 1,
            overflow: .ellipsis,
            style: theme.textTheme.titleMedium?.copyWith(fontWeight: .w600),
          ),
          actions: [
            IconButton(
              tooltip: '关闭',
              icon: const Icon(Icons.close_rounded, size: 20),
              onPressed: Get.back,
            ),
            const SizedBox(width: 4),
          ],
          shape: Border(
            bottom: BorderSide(
              width: 0.5,
              color: colorScheme.outlineVariant.withValues(alpha: 0.45),
            ),
          ),
        ),
        Center(
          child: Padding(
            padding: const EdgeInsets.only(top: 10, bottom: 8),
            child: FittedBox(
              fit: .scaleDown,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onHorizontalDragUpdate: (details) =>
                    _onScore(details.localPosition.dx),
                onTapDown: (details) => _onScore(details.localPosition.dx),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: List.generate(
                    5,
                    (index) {
                      return Obx(
                        () => index <= _score.value - 1
                            ? const Icon(
                                CustomIcons.star_favorite_solid,
                                size: 46,
                                color: Color(0xFFFFAD35),
                              )
                            : Icon(
                                CustomIcons.star_favorite_line,
                                size: 46,
                                color: colorScheme.outlineVariant,
                              ),
                      );
                    },
                  ),
                ),
              ),
            ),
          ),
        ),
        Center(
          child: Obx(
            () {
              final score = _score.value;
              return Text(
                switch (score) {
                  1 => '很差',
                  2 => '较差',
                  3 => '还行',
                  4 => '很好',
                  5 => '佳作',
                  _ => '轻触评分',
                },
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: score == 0 ? null : .w600,
                  color: score == 0
                      ? colorScheme.onSurfaceVariant
                      : const Color(0xFFFFAD35),
                ),
              );
            },
          ),
        ),
        Flexible(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: TextField(
              maxLength: 100,
              minLines: 5,
              maxLines: 5,
              controller: _controller,
              decoration: InputDecoration(
                hintText: '写下你的评价...',
                filled: true,
                fillColor: colorScheme.surfaceContainerLow,
                border: const OutlineInputBorder(borderRadius: Style.mdRadius),
              ),
              textInputAction: TextInputAction.done,
            ),
          ),
        ),
        if (!_isMod)
          Padding(
            padding: const EdgeInsets.only(left: 14, right: 14, bottom: 12),
            child: GestureDetector(
              behavior: .opaque,
              onTap: _shareFeed.toggle,
              child: Obx(
                () {
                  final shareFeed = _shareFeed.value;
                  Color color = shareFeed
                      ? colorScheme.primary
                      : colorScheme.onSurfaceVariant;
                  return Row(
                    mainAxisSize: .min,
                    children: [
                      Icon(
                        size: 20,
                        shareFeed
                            ? Icons.check_box_outlined
                            : Icons.check_box_outline_blank_outlined,
                        color: color,
                      ),
                      Text(' 分享到动态', style: TextStyle(color: color)),
                    ],
                  );
                },
              ),
            ),
          ),
        ViewInsetsSafeArea(
          child: Container(
            padding: EdgeInsets.only(
              left: 14,
              right: 14,
              top: 8,
              bottom: MediaQuery.paddingOf(context).bottom + 8,
            ),
            width: double.infinity,
            decoration: BoxDecoration(
              color: colorScheme.surfaceContainerLow,
              border: Border(
                top: BorderSide(
                  width: 0.5,
                  color: colorScheme.outlineVariant.withValues(alpha: 0.45),
                ),
              ),
            ),
            child: Obx(
              () => FilledButton(
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(44),
                  shape: const RoundedRectangleBorder(
                    borderRadius: Style.mdRadius,
                  ),
                ),
                onPressed: _enablePost.value ? _onPost : null,
                child: _isMod ? const Text('编辑') : const Text('发布'),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _onPost() async {
    if (_isMod) {
      final res = await PgcHttp.pgcReviewMod(
        mediaId: widget.mediaId,
        score: _score.value * 2,
        content: _controller.text,
        reviewId: widget.reviewId,
      );
      if (res.isSuccess) {
        Get.back();
        SmartDialog.showToast('编辑成功');
      } else {
        res.toast();
      }
      return;
    }
    if (!Accounts.main.isLogin) {
      SmartDialog.showToast('账号未登录');
      return;
    }
    final res = await PgcHttp.pgcReviewPost(
      mediaId: widget.mediaId,
      score: _score.value * 2,
      content: _controller.text,
      shareFeed: _isMod ? false : _shareFeed.value,
    );
    if (res.isSuccess) {
      Get.back();
      SmartDialog.showToast('点评成功');
    } else {
      res.toast();
    }
  }
}
