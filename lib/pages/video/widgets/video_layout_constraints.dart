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

// ignore_for_file: constant_identifier_names

import 'package:PiliPlus/common/style.dart';
import 'package:PiliPlus/models/common/video/vertical_video_layout.dart';
import 'package:PiliPlus/models/common/video/video_layout_profile.dart';
import 'package:PiliPlus/plugin/pl_player/models/fullscreen_mode.dart'
    show kScreenRatio;
import 'package:flutter/painting.dart' show EdgeInsets;
import 'package:flutter/rendering.dart' show BoxConstraints;

enum VideoLayoutType { V, HLV, HLH, SH, HS, SV }

/// 根据窗口约束、横屏开关与视频排版配置计算当前视频页布局类型。
VideoLayoutType defineVideoLayoutType(
  BoxConstraints constraints, {
  required bool horizontalScreen,
  required bool isVertical,
  VerticalVideoLayout verticalVideoLayout =
      VerticalVideoLayout.centerThreeColumn,
  VideoLayoutProfile? layoutProfile,
}) {
  if (!horizontalScreen) return .V;

  final maxWidth = constraints.maxWidth;
  final maxHeight = constraints.maxHeight;

  final ratio = maxWidth / maxHeight;
  if (ratio >= kScreenRatio) {
    if (layoutProfile != null) {
      return switch (layoutProfile.style) {
        .leftFullHeight || .rightFullHeight => isVertical ? .SV : .SH,
        .centerThreeColumn => .HLV,
        .leftSplit || .rightSplit =>
          (ratio > 2.2 && layoutProfile.widthRatio == null) ? .SH : .HLH,
      };
    }
    if (isVertical) {
      return switch (verticalVideoLayout) {
        .leftFullHeight => .SV,
        .centerThreeColumn => .HLV,
        .standard => ratio > 2.2 ? .SH : .HLH,
      };
    }
    return ratio > 2.2 ? .SH : .HLH;
  }
  if (maxWidth / Style.aspectRatio16x9 < 0.4 * maxHeight) {
    return .V;
  }
  if (layoutProfile != null) {
    if (isVertical &&
        (layoutProfile.style.isFullHeightSide ||
            layoutProfile.style == .centerThreeColumn)) {
      return .SV;
    }
    return .HS;
  }
  return isVertical && verticalVideoLayout != .standard ? .SV : .HS;
}

class VideoLayoutConstraints extends BoxConstraints {
  const VideoLayoutConstraints({
    super.minWidth,
    super.maxWidth,
    super.minHeight,
    super.maxHeight,
    required this.theme,
    required this.isVertical,
    required this.padding,
    required this.layoutType,
    this.playerWidthRatio,
    this.mirrorHorizontal = false,
  });

  VideoLayoutConstraints.tight(
    super.size, {
    required this.theme,
    required this.isVertical,
    required this.padding,
    required this.layoutType,
    this.playerWidthRatio,
    this.mirrorHorizontal = false,
  }) : super.tight();

  const VideoLayoutConstraints.tightFor({
    super.width,
    super.height,
    required this.theme,
    required this.isVertical,
    required this.padding,
    required this.layoutType,
    this.playerWidthRatio,
    this.mirrorHorizontal = false,
  }) : super.tightFor();

  const VideoLayoutConstraints.tightForFinite({
    super.width,
    super.height,
    required this.theme,
    required this.isVertical,
    required this.padding,
    required this.layoutType,
    this.playerWidthRatio,
    this.mirrorHorizontal = false,
  }) : super.tightForFinite();

  VideoLayoutConstraints.loose(
    super.size, {
    required this.theme,
    required this.isVertical,
    required this.padding,
    required this.layoutType,
    this.playerWidthRatio,
    this.mirrorHorizontal = false,
  }) : super.loose();

  const VideoLayoutConstraints.expand({
    super.width,
    super.height,
    required this.theme,
    required this.isVertical,
    required this.padding,
    required this.layoutType,
    this.playerWidthRatio,
    this.mirrorHorizontal = false,
  }) : super.expand();

  VideoLayoutConstraints.fromViewConstraints(
    super.constraints, {
    required this.theme,
    required this.isVertical,
    required this.padding,
    required this.layoutType,
    this.playerWidthRatio,
    this.mirrorHorizontal = false,
  }) : super.fromViewConstraints();

  final int theme;
  final bool isVertical;
  final EdgeInsets padding;
  final VideoLayoutType layoutType;

  /// 用户自定义的播放器宽度占比（`null` 表示自动）。
  final double? playerWidthRatio;

  /// 是否将播放器与信息栏左右镜像（播放器靠右）。
  final bool mirrorHorizontal;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    if (other.runtimeType != runtimeType) {
      return false;
    }
    return other is VideoLayoutConstraints &&
        other.theme == theme &&
        other.layoutType == layoutType &&
        other.isVertical == isVertical &&
        other.padding == padding &&
        other.playerWidthRatio == playerWidthRatio &&
        other.mirrorHorizontal == mirrorHorizontal &&
        other.minWidth == minWidth &&
        other.maxWidth == maxWidth &&
        other.minHeight == minHeight &&
        other.maxHeight == maxHeight;
  }

  @override
  int get hashCode => Object.hash(
    theme,
    layoutType,
    isVertical,
    padding,
    playerWidthRatio,
    mirrorHorizontal,
    minWidth,
    maxWidth,
    minHeight,
    maxHeight,
  );

  @override
  String toString() {
    return 'VideoLayoutConstraints(theme=$theme, layoutType=$layoutType, isVertical=$isVertical, padding=$padding, playerWidthRatio=$playerWidthRatio, mirrorHorizontal=$mirrorHorizontal), ${super.toString()}';
  }
}
