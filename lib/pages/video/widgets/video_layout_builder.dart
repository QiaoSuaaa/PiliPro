/*
 * This file is part of PiliPlus
 *
 * PiliPlus is free software: you can redistribute it and/or modify
 * it under the terms of the GNU General Public License as published by
 * the Free Software Foundation, either version 3 of the License, or
 * (at your option) any later version.
 *
 * PiliPlus is distributed in the hope that it will be useful,
 * but WITHOUT ANY WARRANTY; without even the implied warranty of
 * MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
 * GNU General Public License for more details.
 *
 * You should have received a copy of the GNU General Public License
 * along with PiliPlus.  If not, see <https://www.gnu.org/licenses/>.
 */

// ignore_for_file: library_private_types_in_public_api,  invalid_use_of_protected_member

import 'package:PiliPlus/models/common/video/vertical_video_layout.dart';
import 'package:PiliPlus/models/common/video/video_layout_profile.dart';
import 'package:PiliPlus/pages/video/widgets/video_layout_constraints.dart';
import 'package:flutter/rendering.dart'
    show
        RenderObjectWithChildMixin,
        RenderObjectWithLayoutCallbackMixin,
        BoxHitTestResult,
        Constraints;
import 'package:flutter/widgets.dart';

class VideoLayoutBuilder extends AbstractLayoutBuilder<VideoLayoutConstraints> {
  const VideoLayoutBuilder({
    super.key,
    required this.theme,
    required this.isVertical,
    required this.horizontalScreen,
    this.verticalVideoLayout = VerticalVideoLayout.centerThreeColumn,
    this.layoutProfile,
    required this.padding,
    required this.builder,
  });

  final int theme;
  final bool isVertical;
  final bool horizontalScreen;
  final VerticalVideoLayout verticalVideoLayout;
  final VideoLayoutProfile? layoutProfile;
  final EdgeInsets padding;

  @override
  final Widget Function(BuildContext context, VideoLayoutConstraints layoutInfo)
  builder;

  @override
  RenderObjectElement createElement() => _LayoutBuilderElement(this);

  /// 创建视频布局构建渲染对象并传递当前排版配置。
  @override
  _RenderVideoLayoutBuilder createRenderObject(BuildContext context) =>
      _RenderVideoLayoutBuilder(
        theme: theme,
        padding: padding,
        isVertical: isVertical,
        horizontalScreen: horizontalScreen,
        verticalVideoLayout: verticalVideoLayout,
        layoutProfile: layoutProfile,
      );

  /// 同步更新主题、安全边距、竖屏标记及当前排版配置。
  @override
  void updateRenderObject(
    BuildContext context,
    _RenderVideoLayoutBuilder renderObject,
  ) {
    renderObject
      ..theme = theme
      ..padding = padding
      ..isVertical = isVertical
      ..verticalVideoLayout = verticalVideoLayout
      ..layoutProfile = layoutProfile;
  }
}

class _LayoutBuilderElement
    extends LayoutBuilderElement<VideoLayoutConstraints> {
  _LayoutBuilderElement(super.widget);

  /// 比较两次布局约束是否完全一致，包含自定义占比与镜像方向。
  static bool _isSameLayout(
    VideoLayoutConstraints? lastLayoutInfo,
    VideoLayoutConstraints layoutInfo,
  ) {
    return lastLayoutInfo != null &&
        lastLayoutInfo.theme == layoutInfo.theme &&
        lastLayoutInfo.padding == layoutInfo.padding &&
        lastLayoutInfo.layoutType == layoutInfo.layoutType &&
        lastLayoutInfo.isVertical == layoutInfo.isVertical &&
        lastLayoutInfo.playerWidthRatio == layoutInfo.playerWidthRatio &&
        lastLayoutInfo.mirrorHorizontal == layoutInfo.mirrorHorizontal;
  }

  VideoLayoutConstraints? _lastLayoutInfo;

  @override
  void rebuildWithConstraints(Constraints c) {
    final layoutInfo = renderObject.layoutInfo;
    if (_isSameLayout(_lastLayoutInfo, layoutInfo)) {
      return;
    }
    _lastLayoutInfo = layoutInfo;
    super.rebuildWithConstraints(c);
  }
}

class _RenderVideoLayoutBuilder extends RenderBox
    with
        RenderObjectWithChildMixin<RenderBox>,
        RenderObjectWithLayoutCallbackMixin,
        RenderAbstractLayoutBuilderMixin<VideoLayoutConstraints, RenderBox> {
  _RenderVideoLayoutBuilder({
    required this._theme,
    required this._isVertical,
    required this._horizontalScreen,
    required this._verticalVideoLayout,
    required this._layoutProfile,
    required this._padding,
  });

  int _theme;
  set theme(int value) {
    if (_theme == value) return;
    _theme = value;
    markNeedsLayout();
  }

  bool _isVertical;
  set isVertical(bool value) {
    if (_isVertical == value) return;
    _isVertical = value;
    markNeedsLayout();
  }

  final bool _horizontalScreen;

  VerticalVideoLayout _verticalVideoLayout;
  set verticalVideoLayout(VerticalVideoLayout value) {
    if (_verticalVideoLayout == value) return;
    _verticalVideoLayout = value;
    markNeedsLayout();
  }

  VideoLayoutProfile? _layoutProfile;
  set layoutProfile(VideoLayoutProfile? value) {
    if (_layoutProfile == value) return;
    _layoutProfile = value;
    markNeedsLayout();
  }

  EdgeInsets _padding;
  set padding(EdgeInsets value) {
    if (_padding == value) return;
    _padding = value;
    markNeedsLayout();
  }

  /// 计算当前窗口下的视频布局约束并驱动子组件重建。
  @override
  void performLayout() {
    final constraints = this.constraints;
    final profile = _layoutProfile;
    layoutInfo = VideoLayoutConstraints.tightFor(
      theme: _theme,
      padding: _padding,
      isVertical: _isVertical,
      layoutType: defineVideoLayoutType(
        constraints,
        horizontalScreen: _horizontalScreen,
        isVertical: _isVertical,
        verticalVideoLayout: _verticalVideoLayout,
        layoutProfile: profile,
      ),
      playerWidthRatio: profile?.widthRatio,
      mirrorHorizontal: profile?.style.isMirrored ?? false,
      width: constraints.maxWidth,
      height: constraints.maxHeight,
    );
    runLayoutCallback();
    child!.layout(constraints);
    size = constraints.biggest;
  }

  @override
  late VideoLayoutConstraints layoutInfo;

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) {
    return child!.hitTest(result, position: position);
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    context.paintChild(child!, offset);
  }
}
