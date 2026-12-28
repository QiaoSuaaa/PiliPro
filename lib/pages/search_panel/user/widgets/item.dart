import 'package:PiliPlus/common/style.dart';
import 'package:PiliPlus/common/widgets/pendant_avatar.dart';
import 'package:PiliPlus/models/search/result.dart';
import 'package:PiliPlus/utils/bili_utils.dart';
import 'package:PiliPlus/utils/num_utils.dart';
import 'package:get/get_core/src/get_main.dart';
import 'package:get/get_navigation/src/extension_navigation.dart';
import 'package:material_ui/material_ui.dart';

class SearchUserItem extends StatelessWidget {
  const SearchUserItem({
    super.key,
    required this.item,
  });

  final SearchUserItemModel item;

  /// 构建用户搜索结果卡片，防止长昵称与认证信息在窄屏下溢出。
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final style = theme.textTheme.labelSmall?.copyWith(
      color: colors.onSurfaceVariant,
    );
    return Material(
      type: MaterialType.transparency,
      child: InkWell(
        onTap: () => Get.toNamed('/member?mid=${item.mid}'),
        child: Padding(
          padding: const .symmetric(horizontal: Style.safeSpace, vertical: 6),
          child: Row(
            children: [
              PendantAvatar(
                item.upic,
                size: 44,
                officialType: item.officialVerify?.type,
                liveBottom: -5,
                liveFontSize: 11,
                roomId: item.isLive == 1 ? item.roomId : null,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            item.uname ?? '',
                            maxLines: 1,
                            overflow: .ellipsis,
                            style: theme.textTheme.titleSmall?.copyWith(
                              color: colors.onSurface,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        BiliUtils.levelPicture(
                          item.level!,
                          isSeniorMember: item.isSeniorMember == 1,
                          height: 11,
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '粉丝：${NumUtils.numFormat(item.fans)}  视频：${NumUtils.numFormat(item.videos)}',
                      maxLines: 1,
                      overflow: .ellipsis,
                      style: style,
                    ),
                    if (item.officialVerify?.desc?.isNotEmpty == true)
                      Text(
                        item.officialVerify!.desc!,
                        maxLines: 1,
                        overflow: .ellipsis,
                        style: style,
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
