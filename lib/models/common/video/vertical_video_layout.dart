import 'package:PiliPlus/models/common/enum_with_label.dart';

/// 横屏或桌面端播放竖屏视频时的布局模式。
enum VerticalVideoLayout with EnumWithLabel {
  /// 保持原版 16:9 播放器框内展示，下方显示简介。
  standard('标准（16:9 框内）'),

  /// 左侧整列铺满全高竖屏播放器，右侧统一显示简介与评论切换栏。
  leftFullHeight('左侧全高竖屏'),

  /// 左简介、中间全高竖屏播放器、右评论的三栏布局。
  centerThreeColumn('居中三栏竖屏');

  @override
  final String label;

  const VerticalVideoLayout(this.label);
}
