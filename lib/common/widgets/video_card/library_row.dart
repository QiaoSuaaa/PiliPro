import 'package:PiliPlus/common/style.dart';
import 'package:material_ui/material_ui.dart';

/// 横版列表按实际列宽分配封面空间，封面上的角标、进度和选中层同步缩放。
class LibraryRow extends StatelessWidget {
  const LibraryRow({super.key, required this.cover, required this.content});

  final Widget cover;
  final Widget content;

  /// 保留原有网格行高，并为窄列中的标题和操作区留出空间。
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const .symmetric(horizontal: Style.safeSpace, vertical: 5),
      child: LayoutBuilder(
        builder: (context, constraints) => Row(
          children: [
            SizedBox(
              width: (constraints.maxWidth * 0.44).clamp(0.0, 160.0),
              child: FittedBox(fit: .scaleDown, child: cover),
            ),
            const SizedBox(width: 12),
            Expanded(child: content),
          ],
        ),
      ),
    );
  }
}
