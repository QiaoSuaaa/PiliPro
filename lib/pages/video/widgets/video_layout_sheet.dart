import 'package:PiliPlus/common/style.dart';
import 'package:PiliPlus/models/common/video/video_layout_profile.dart';
import 'package:PiliPlus/plugin/pl_player/controller.dart';
import 'package:PiliPlus/plugin/pl_player/models/video_fit_type.dart';
import 'package:PiliPlus/utils/storage_pref.dart';
import 'package:material_ui/material_ui.dart';

/// 在设置页以对话框形式打开视频布局与排版配置面板。
Future<void> showVideoLayoutDialog(
  BuildContext context, {
  bool initialIsVertical = true,
  PlPlayerController? plPlayerController,
}) {
  return showDialog<void>(
    context: context,
    builder: (context) => Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440, maxHeight: 620),
        child: VideoLayoutSheet(
          initialIsVertical: initialIsVertical,
          currentVideoIsVertical: null,
          plPlayerController: plPlayerController,
          onClose: () => Navigator.of(context).pop(),
        ),
      ),
    ),
  );
}

/// 视频页「更多设置」与「播放设置」共用的自定义布局与画面排版面板。
class VideoLayoutSheet extends StatefulWidget {
  const VideoLayoutSheet({
    super.key,
    required this.initialIsVertical,
    this.currentVideoIsVertical,
    this.plPlayerController,
    this.onClose,
  });

  /// 打开面板时默认选中的方向（`true` 为竖屏视频，`false` 为横屏视频）。
  final bool initialIsVertical;

  /// 当前正在播放的视频方向，用于标注「当前」并决定是否实时同步画面填充格式。
  final bool? currentVideoIsVertical;

  /// 当前播放器控制器，用于实时同步画面填充格式。
  final PlPlayerController? plPlayerController;

  /// 关闭面板回调。
  final VoidCallback? onClose;

  @override
  State<VideoLayoutSheet> createState() => _VideoLayoutSheetState();
}

class _VideoLayoutSheetState extends State<VideoLayoutSheet> {
  static const List<double?> _ratioPresets = [null, 0.40, 0.50, 0.60, 0.70];
  static const List<VideoFitType?> _fitOptions = [
    null,
    VideoFitType.contain,
    VideoFitType.cover,
    VideoFitType.fill,
    VideoFitType.ratio_16x9,
    VideoFitType.ratio_4x3,
  ];

  late bool _editingVertical = widget.initialIsVertical;
  late VideoLayoutProfile _profile = Pref.videoLayoutProfileFor(
    isVerticalVideo: _editingVertical,
  );

  /// 切换当前正在编辑的排版方向（竖屏视频 / 横屏视频）。
  void _switchTarget(bool isVertical) {
    if (_editingVertical == isVertical) return;
    setState(() {
      _editingVertical = isVertical;
      _profile = Pref.videoLayoutProfileFor(isVerticalVideo: isVertical);
    });
  }

  /// 更新并持久化当前方向的排版配置，同时实时驱动当前播放页更新。
  void _updateProfile(VideoLayoutProfile next) {
    setState(() => _profile = next);
    Pref.saveVideoLayoutProfile(next, isVerticalVideo: _editingVertical);
    if (widget.currentVideoIsVertical == _editingVertical) {
      widget.plPlayerController?.applyLayoutVideoFit(
        next.videoFit,
        isVerticalVideo: _editingVertical,
      );
    }
  }

  /// 将当前方向的排版配置恢复为系统默认值。
  Future<void> _resetCurrent() async {
    final reset = await Pref.resetVideoLayoutProfile(
      isVerticalVideo: _editingVertical,
    );
    if (!mounted) return;
    setState(() => _profile = reset);
    if (widget.currentVideoIsVertical == _editingVertical) {
      widget.plPlayerController?.applyLayoutVideoFit(
        reset.videoFit,
        isVerticalVideo: _editingVertical,
      );
    }
  }

  /// 构建主面板内容，支持小屏与桌面弹窗内自适应滚动。
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final styles = VideoLayoutProfile.supportedStyles(
      isVerticalVideo: _editingVertical,
    );
    final ratio = _profile.widthRatio;
    final sliderValue =
        ratio ??
        (_editingVertical
            ? VideoLayoutProfile.defaultDesktopPortraitRatio
            : 0.62);

    return Material(
      color: colorScheme.surface,
      borderRadius: Style.cardRadius,
      clipBehavior: Clip.hardEdge,
      child: ListView(
        shrinkWrap: true,
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '视频布局与排版',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              TextButton(
                onPressed: _resetCurrent,
                style: TextButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                ),
                child: const Text('恢复默认'),
              ),
              if (widget.onClose != null)
                IconButton(
                  tooltip: '关闭',
                  visualDensity: VisualDensity.compact,
                  onPressed: widget.onClose,
                  icon: const Icon(Icons.close, size: 20),
                ),
            ],
          ),
          const SizedBox(height: 8),
          _buildDirectionSelector(colorScheme),
          const SizedBox(height: 16),
          _buildSectionTitle(theme, '布局位置'),
          const SizedBox(height: 8),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: styles.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              mainAxisSpacing: 8,
              crossAxisSpacing: 8,
              mainAxisExtent: 82,
            ),
            itemBuilder: (context, index) =>
                _buildStyleCard(theme, styles[index]),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(child: _buildSectionTitle(theme, '播放器宽度占比')),
              Text(
                ratio == null ? '自动' : '${(ratio * 100).round()}%',
                style: theme.textTheme.labelLarge?.copyWith(
                  color: colorScheme.primary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _ratioPresets.map((preset) {
              final selected = preset == null
                  ? ratio == null
                  : (ratio != null && (ratio - preset).abs() < 0.005);
              final label = preset == null
                  ? '自动'
                  : preset == 0.50
                  ? '50% 一半'
                  : '${(preset * 100).round()}%';
              return ChoiceChip(
                label: Text(label),
                selected: selected,
                visualDensity: VisualDensity.compact,
                onSelected: (_) {
                  if (preset == null) {
                    _updateProfile(_profile.copyWith(clearWidthRatio: true));
                  } else {
                    _updateProfile(_profile.copyWith(widthRatio: preset));
                  }
                },
              );
            }).toList(),
          ),
          Slider(
            min: VideoLayoutProfile.minWidthRatio,
            max: VideoLayoutProfile.maxWidthRatio,
            divisions: 40,
            value: sliderValue.clamp(
              VideoLayoutProfile.minWidthRatio,
              VideoLayoutProfile.maxWidthRatio,
            ),
            label: '${(sliderValue * 100).round()}%',
            onChanged: (value) {
              final rounded = (value * 100).round() / 100.0;
              _updateProfile(_profile.copyWith(widthRatio: rounded));
            },
          ),
          const SizedBox(height: 8),
          _buildSectionTitle(theme, '画面填充格式（按方向独立记忆）'),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _fitOptions.map((fit) {
              final selected = _profile.videoFit == fit;
              return ChoiceChip(
                label: Text(fit?.desc ?? '跟随默认'),
                selected: selected,
                visualDensity: VisualDensity.compact,
                onSelected: (_) {
                  if (fit == null) {
                    _updateProfile(_profile.copyWith(clearVideoFit: true));
                  } else {
                    _updateProfile(_profile.copyWith(videoFit: fit));
                  }
                },
              );
            }).toList(),
          ),
          const SizedBox(height: 10),
          Text(
            '竖屏与横屏视频分别保存，调整即时生效；手机竖屏模式不受影响。',
            style: theme.textTheme.bodySmall?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }

  /// 构建竖屏视频 / 横屏视频切换分段按钮。
  Widget _buildDirectionSelector(ColorScheme colorScheme) {
    final portraitLabel = widget.currentVideoIsVertical == true
        ? '竖屏视频（当前）'
        : '竖屏视频';
    final landscapeLabel = widget.currentVideoIsVertical == false
        ? '横屏视频（当前）'
        : '横屏视频';
    return SegmentedButton<bool>(
      showSelectedIcon: false,
      segments: [
        ButtonSegment<bool>(
          value: true,
          icon: const Icon(Icons.stay_current_portrait_outlined, size: 16),
          label: Text(
            portraitLabel,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        ButtonSegment<bool>(
          value: false,
          icon: const Icon(Icons.stay_current_landscape_outlined, size: 16),
          label: Text(
            landscapeLabel,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
      selected: {_editingVertical},
      onSelectionChanged: (selection) => _switchTarget(selection.first),
    );
  }

  /// 构建小节标题。
  Widget _buildSectionTitle(ThemeData theme, String title) {
    return Text(
      title,
      style: theme.textTheme.labelLarge?.copyWith(
        color: theme.colorScheme.onSurfaceVariant,
        fontWeight: FontWeight.w600,
      ),
    );
  }

  /// 构建单个布局模板的可视化选择卡片。
  Widget _buildStyleCard(ThemeData theme, VideoLayoutStyle style) {
    final colorScheme = theme.colorScheme;
    final selected = _profile.style == style;
    return Material(
      color: selected
          ? colorScheme.primaryContainer.withValues(alpha: 0.45)
          : colorScheme.surfaceContainerLow,
      borderRadius: Style.mdRadius,
      child: InkWell(
        borderRadius: Style.mdRadius,
        onTap: () => _updateProfile(_profile.copyWith(style: style)),
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: Style.mdRadius,
            border: Border.all(
              width: selected ? 1.5 : 0.5,
              color: selected
                  ? colorScheme.primary
                  : colorScheme.outlineVariant.withValues(alpha: 0.5),
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                SizedBox(
                  width: 68,
                  height: 36,
                  child: _buildStylePreview(colorScheme, style, selected),
                ),
                const SizedBox(height: 6),
                Text(
                  style.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: selected
                        ? colorScheme.primary
                        : colorScheme.onSurface,
                    fontWeight: selected ? FontWeight.w600 : FontWeight.normal,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// 绘制轻量纯色块布局示意图，直观展示播放器与评论/简介的位置关系。
  Widget _buildStylePreview(
    ColorScheme colorScheme,
    VideoLayoutStyle style,
    bool selected,
  ) {
    final playerColor = selected
        ? colorScheme.primary
        : colorScheme.onSurfaceVariant.withValues(alpha: 0.65);
    final panelColor = colorScheme.outlineVariant.withValues(alpha: 0.45);

    Widget block(Color color) => DecoratedBox(
      decoration: BoxDecoration(
        color: color,
        borderRadius: const BorderRadius.all(Radius.circular(3)),
      ),
    );

    return switch (style) {
      .leftFullHeight => Row(
        spacing: 3,
        children: [
          Expanded(flex: 5, child: block(playerColor)),
          Expanded(flex: 5, child: block(panelColor)),
        ],
      ),
      .rightFullHeight => Row(
        spacing: 3,
        children: [
          Expanded(flex: 5, child: block(panelColor)),
          Expanded(flex: 5, child: block(playerColor)),
        ],
      ),
      .leftSplit => Row(
        spacing: 3,
        children: [
          Expanded(
            flex: 6,
            child: Column(
              spacing: 3,
              children: [
                Expanded(flex: 6, child: block(playerColor)),
                Expanded(flex: 4, child: block(panelColor)),
              ],
            ),
          ),
          Expanded(flex: 4, child: block(panelColor)),
        ],
      ),
      .rightSplit => Row(
        spacing: 3,
        children: [
          Expanded(flex: 4, child: block(panelColor)),
          Expanded(
            flex: 6,
            child: Column(
              spacing: 3,
              children: [
                Expanded(flex: 6, child: block(playerColor)),
                Expanded(flex: 4, child: block(panelColor)),
              ],
            ),
          ),
        ],
      ),
      .centerThreeColumn => Row(
        spacing: 3,
        children: [
          Expanded(flex: 3, child: block(panelColor)),
          Expanded(flex: 4, child: block(playerColor)),
          Expanded(flex: 3, child: block(panelColor)),
        ],
      ),
    };
  }
}
