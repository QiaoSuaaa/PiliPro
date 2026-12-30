import 'package:PiliPlus/models/common/enum_with_label.dart';
import 'package:PiliPlus/models/common/video/vertical_video_layout.dart';
import 'package:PiliPlus/plugin/pl_player/models/video_fit_type.dart';

/// 横屏或桌面端视频页的可选排版布局方式。
enum VideoLayoutStyle with EnumWithLabel {
  /// 左侧整列全高播放器，右侧统一显示简介/评论/分集栏。
  leftFullHeight('左侧全高'),

  /// 右侧整列全高播放器，左侧统一显示简介/评论/分集栏。
  rightFullHeight('右侧全高'),

  /// 左上播放器 + 左下简介，右侧显示评论与相关视频。
  leftSplit('左播右评'),

  /// 右上播放器 + 右下简介，左侧显示评论与相关视频。
  rightSplit('右播左评'),

  /// 左简介、中间全高播放器、右评论的三栏布局。
  centerThreeColumn('居中三栏');

  @override
  final String label;

  const VideoLayoutStyle(this.label);

  /// 当前布局方式是否将播放器置于右侧（与左侧布局左右镜像）。
  bool get isMirrored =>
      this == VideoLayoutStyle.rightFullHeight ||
      this == VideoLayoutStyle.rightSplit;

  /// 当前布局方式是否为全高单侧播放器分栏模式。
  bool get isFullHeightSide =>
      this == VideoLayoutStyle.leftFullHeight ||
      this == VideoLayoutStyle.rightFullHeight;
}

/// 单个视频方向（竖屏视频或横屏视频）的自定义布局与画面格式配置。
class VideoLayoutProfile {
  /// 允许配置的播放器最小宽度占比。
  static const double minWidthRatio = 0.30;

  /// 允许配置的播放器最大宽度占比。
  static const double maxWidthRatio = 0.70;

  /// 桌面端竖屏视频默认占比（左右各占一半）。
  static const double defaultDesktopPortraitRatio = 0.50;

  /// 布局形态与播放器位置。
  final VideoLayoutStyle style;

  /// 播放器宽度占窗口总宽度的比例，`null` 表示按原版比例自动计算。
  final double? widthRatio;

  /// 该方向视频的默认画面填充格式，`null` 表示跟随播放器全局设置。
  final VideoFitType? videoFit;

  const VideoLayoutProfile({
    required this.style,
    this.widthRatio,
    this.videoFit,
  });

  /// 返回指定视频方向可选的布局方式列表。
  static List<VideoLayoutStyle> supportedStyles({
    required bool isVerticalVideo,
  }) {
    if (isVerticalVideo) {
      return const [
        VideoLayoutStyle.leftFullHeight,
        VideoLayoutStyle.rightFullHeight,
        VideoLayoutStyle.centerThreeColumn,
        VideoLayoutStyle.leftSplit,
      ];
    }
    return const [
      VideoLayoutStyle.leftSplit,
      VideoLayoutStyle.rightSplit,
      VideoLayoutStyle.leftFullHeight,
      VideoLayoutStyle.rightFullHeight,
    ];
  }

  /// 生成指定视频方向的默认排版配置，并兼容迁移旧版竖屏布局设置。
  factory VideoLayoutProfile.defaultFor({
    required bool isVerticalVideo,
    required bool isDesktop,
    VerticalVideoLayout? legacyVerticalLayout,
  }) {
    if (isVerticalVideo) {
      if (legacyVerticalLayout != null) {
        return switch (legacyVerticalLayout) {
          .leftFullHeight => VideoLayoutProfile(
            style: VideoLayoutStyle.leftFullHeight,
            widthRatio: isDesktop ? defaultDesktopPortraitRatio : null,
          ),
          .centerThreeColumn => const VideoLayoutProfile(
            style: VideoLayoutStyle.centerThreeColumn,
          ),
          .standard => const VideoLayoutProfile(
            style: VideoLayoutStyle.leftSplit,
          ),
        };
      }
      if (isDesktop) {
        return const VideoLayoutProfile(
          style: VideoLayoutStyle.leftFullHeight,
          widthRatio: defaultDesktopPortraitRatio,
        );
      }
      return const VideoLayoutProfile(style: VideoLayoutStyle.leftSplit);
    }
    return const VideoLayoutProfile(style: VideoLayoutStyle.leftSplit);
  }

  /// 从持久化 Map 解析排版配置，遇到异常或非法值时自动回退到默认值。
  factory VideoLayoutProfile.fromMap(
    Map<dynamic, dynamic>? map, {
    required VideoLayoutProfile fallback,
    required bool isVerticalVideo,
  }) {
    if (map == null) return fallback;
    final allowed = supportedStyles(isVerticalVideo: isVerticalVideo);
    VideoLayoutStyle style = fallback.style;
    final rawStyle = map['style'];
    if (rawStyle is String) {
      for (final item in allowed) {
        if (item.name == rawStyle) {
          style = item;
          break;
        }
      }
    }

    double? widthRatio;
    final rawRatio = map['widthRatio'];
    if (rawRatio is num) {
      widthRatio = rawRatio.toDouble().clamp(minWidthRatio, maxWidthRatio);
    }

    VideoFitType? videoFit;
    final rawFit = map['videoFit'];
    if (rawFit is String) {
      for (final item in VideoFitType.values) {
        if (item.name == rawFit) {
          videoFit = item;
          break;
        }
      }
    }

    return VideoLayoutProfile(
      style: style,
      widthRatio: widthRatio,
      videoFit: videoFit,
    );
  }

  /// 序列化为可写入 Hive 的持久化 Map。
  Map<String, dynamic> toMap() => {
    'style': style.name,
    'widthRatio': widthRatio,
    'videoFit': videoFit?.name,
  };

  /// 返回修改部分字段后的新配置实例。
  VideoLayoutProfile copyWith({
    VideoLayoutStyle? style,
    double? widthRatio,
    bool clearWidthRatio = false,
    VideoFitType? videoFit,
    bool clearVideoFit = false,
  }) {
    final nextRatio = clearWidthRatio
        ? null
        : (widthRatio ?? this.widthRatio)?.clamp(minWidthRatio, maxWidthRatio);
    return VideoLayoutProfile(
      style: style ?? this.style,
      widthRatio: nextRatio,
      videoFit: clearVideoFit ? null : (videoFit ?? this.videoFit),
    );
  }

  /// 生成用于设置项副标题的简短摘要文本。
  String get summaryLabel {
    final ratioText = widthRatio == null
        ? '自动'
        : '${(widthRatio! * 100).round()}%';
    final fitText = videoFit == null ? '' : ' · ${videoFit!.desc}';
    return '${style.label} · $ratioText$fitText';
  }

  /// 判断两个排版配置内容是否完全一致。
  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is VideoLayoutProfile &&
        other.style == style &&
        other.widthRatio == widthRatio &&
        other.videoFit == videoFit;
  }

  /// 计算配置对象的哈希值，便于布局约束缓存比对。
  @override
  int get hashCode => Object.hash(style, widthRatio, videoFit);
}
