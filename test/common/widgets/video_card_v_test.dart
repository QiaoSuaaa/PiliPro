import 'package:PiliPlus/common/style.dart';
import 'package:PiliPlus/common/widgets/stat/stat.dart';
import 'package:PiliPlus/common/widgets/video_card/video_card_v.dart';
import 'package:PiliPlus/common/widgets/video_popup_menu.dart';
import 'package:PiliPlus/models/model_rec_video_item.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// 使用本地占位封面检查推荐卡片，不请求视频数据。
void main() {
  for (final brightness in Brightness.values) {
    testWidgets('推荐卡片在 $brightness 下保留标题、统计和菜单', (tester) async {
      const title = '这是一条超过两行的长标题，用来检查推荐卡片的排版';
      final item = RcmdVideoItemModel.fromJson({
        'goto': 'av',
        'title': title,
        'duration': 756,
        'pubdate': 1700000000,
        'owner': {'mid': 1, 'name': '示例作者'},
        'stat': {'view': 12345678, 'danmaku': 12345},
        'is_followed': 1,
        'rcmd_reason': {'content': '好友推荐的视频'},
      });
      for (final (width, scale) in [(182.0, 1.0), (142.0, 1.4), (230.0, 1.2)]) {
        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData(brightness: brightness),
            home: MediaQuery(
              data: MediaQueryData(textScaler: TextScaler.linear(scale)),
              child: Center(
                child: SizedBox(
                  width: width,
                  height: width / Style.aspectRatio + 90 * scale,
                  child: VideoCardV(videoItem: item),
                ),
              ),
            ),
          ),
        );
        expect(tester.takeException(), isNull);
        expect(find.text(title), findsOneWidget);
        expect(find.text('已关注'), findsOneWidget);
        expect(find.text('示例作者'), findsOneWidget);
        expect(find.byType(StatWidget), findsNWidgets(2));
        expect(find.byType(VideoPopupMenu), findsOneWidget);
      }
    });
  }
}
