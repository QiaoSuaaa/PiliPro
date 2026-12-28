import 'dart:async';
import 'dart:io';

import 'package:PiliPlus/build_config.dart';
import 'package:PiliPlus/common/assets.dart';
import 'package:PiliPlus/common/constants.dart';
import 'package:PiliPlus/common/style.dart';
import 'package:PiliPlus/common/widgets/dialog/dialog.dart';
import 'package:PiliPlus/common/widgets/dialog/export_import.dart';
import 'package:PiliPlus/common/widgets/dialog/simple_dialog_option.dart';
import 'package:PiliPlus/common/widgets/flutter/list_tile.dart';
import 'package:PiliPlus/common/widgets/scaffold/simple_scaffold.dart';
import 'package:PiliPlus/common/widgets/view_sliver_safe_area.dart';
import 'package:PiliPlus/services/logger.dart';
import 'package:PiliPlus/utils/accounts.dart';
import 'package:PiliPlus/utils/android/bindings.g.dart';
import 'package:PiliPlus/utils/app_scheme.dart';
import 'package:PiliPlus/utils/cache_manager.dart';
import 'package:PiliPlus/utils/date_utils.dart';
import 'package:PiliPlus/utils/device_utils.dart';
import 'package:PiliPlus/utils/extension/num_ext.dart';
import 'package:PiliPlus/utils/page_utils.dart';
import 'package:PiliPlus/utils/platform_utils.dart';
import 'package:PiliPlus/utils/storage.dart';
import 'package:PiliPlus/utils/update.dart';
import 'package:PiliPlus/utils/utils.dart';
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:get/get.dart';
import 'package:material_design_icons_flutter/material_design_icons_flutter.dart';
import 'package:material_ui/material_ui.dart' hide ListTile;

class AboutPage extends StatefulWidget {
  const AboutPage({super.key, this.showAppBar = true});

  final bool showAppBar;

  @override
  State<AboutPage> createState() => _AboutPageState();
}

class _AboutPageState extends State<AboutPage> {
  final currentVersion =
      '${BuildConfig.versionName}+${BuildConfig.versionCode}';
  RxString cacheSize = ''.obs;

  late int _pressCount = 0;

  @override
  void initState() {
    super.initState();
    getCacheSize();
  }

  @override
  void dispose() {
    cacheSize.close();
    super.dispose();
  }

  void getCacheSize() {
    CacheManager.loadApplicationCache().then((res) {
      if (mounted) {
        cacheSize.value = res.formatSize;
      }
    });
  }

  /// 弹出路由直达输入框，采用统一圆角边框。
  void _showDialog() => showDialog(
    context: context,
    builder: (context) => AlertDialog(
      constraints: Style.dialogFixedConstraints,
      content: TextField(
        autofocus: true,
        decoration: const InputDecoration(
          isDense: true,
          hintText: '输入链接或路由',
          border: OutlineInputBorder(borderRadius: Style.mdRadius),
        ),
        onSubmitted: (value) {
          Get.back();
          if (value.isNotEmpty) {
            PiliScheme.routePushFromUrl(value);
          }
        },
      ),
    ),
  );

  /// 构建关于页，优化品牌标语防溢出与次要文字对比度。
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    const style = TextStyle(fontSize: 15);
    final outline = colorScheme.onSurfaceVariant;
    final subTitleStyle = theme.textTheme.bodySmall!.copyWith(color: outline);
    final showAppBar = widget.showAppBar;
    return SimpleScaffold(
      appBar: showAppBar
          ? AppBar(
              title: const Text('关于'),
              bottom: PreferredSize(
                preferredSize: const Size.fromHeight(0.5),
                child: Divider(
                  height: 0.5,
                  thickness: 0.5,
                  color: colorScheme.outlineVariant.withValues(alpha: 0.45),
                ),
              ),
            )
          : null,
      body: CustomScrollView(
        slivers: [
          ViewSliverSafeArea.bottom(
            left: widget.showAppBar,
            right: widget.showAppBar,
            sliver: SliverList.list(
              children: [
                const SizedBox(height: 12),
                GestureDetector(
                  onTap: () {
                    if (++_pressCount == 5) {
                      _pressCount = 0;
                      _showDialog();
                    }
                  },
                  onSecondaryTap: PlatformUtils.isDesktop ? _showDialog : null,
                  child: Image.asset(
                    width: 140,
                    height: 140,
                    excludeFromSemantics: true,
                    cacheWidth: 140.cacheSize(context),
                    Assets.logo,
                  ),
                ),
                ListTile(
                  title: Text(
                    Constants.appName,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.titleLarge!.copyWith(
                      fontWeight: .w600,
                      height: 1.8,
                    ),
                  ),
                  subtitle: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Flexible(
                        child: Text(
                          '使用Flutter开发的B站第三方客户端',
                          textAlign: TextAlign.center,
                          style: subTitleStyle,
                          semanticsLabel: '与你一起，发现不一样的世界',
                        ),
                      ),
                      const SizedBox(width: 4),
                      Icon(
                        Icons.accessibility_new,
                        semanticLabel: "无障碍适配",
                        size: 16,
                        color: outline,
                      ),
                    ],
                  ),
                ),
                Divider(
                  height: 16,
                  thickness: 0.5,
                  indent: 16,
                  endIndent: 16,
                  color: colorScheme.outlineVariant.withValues(alpha: 0.4),
                ),
                ListTile(
                  onTap: () => Update.checkUpdate(false),
                  onLongPress: () => Utils.copyText(currentVersion),
                  onSecondaryTap: PlatformUtils.isMobile
                      ? null
                      : () => Utils.copyText(currentVersion),
                  title: const Text('当前版本'),
                  leading: const Icon(Icons.commit_outlined),
                  trailing: Text(
                    currentVersion,
                    style: subTitleStyle,
                  ),
                ),
                ListTile(
                  title: Text(
                    '''
Build Time: ${DateFormatUtils.format(BuildConfig.buildTime, format: DateFormatUtils.longFormatDs)}
Commit Hash: ${BuildConfig.commitHash}''',
                    style: const TextStyle(fontSize: 14),
                  ),
                  leading: const Icon(Icons.info_outline),
                  onTap: () => PageUtils.launchURL(
                    '${Constants.sourceCodeUrl}/commit/${BuildConfig.commitHash}',
                  ),
                  onLongPress: () => Utils.copyText(BuildConfig.commitHash),
                  onSecondaryTap: PlatformUtils.isMobile
                      ? null
                      : () => Utils.copyText(BuildConfig.commitHash),
                ),
                Divider(
                  thickness: 1,
                  height: 30,
                  color: theme.colorScheme.outlineVariant,
                ),
                ListTile(
                  onTap: () => PageUtils.launchURL(Constants.sourceCodeUrl),
                  leading: const Icon(Icons.code),
                  title: const Text('Source Code'),
                  subtitle: Text(Constants.sourceCodeUrl, style: subTitleStyle),
                ),
                if (Platform.isAndroid)
                  ListTile(
                    onTap: AndroidHelper.openLinkVerifySettings,
                    leading: const Icon(MdiIcons.linkBoxOutline),
                    title: const Text('打开受支持的链接'),
                    trailing: Icon(
                      Icons.arrow_forward,
                      size: 16,
                      color: outline,
                    ),
                  ),
                ListTile(
                  onTap: () =>
                      PageUtils.launchURL('${Constants.sourceCodeUrl}/issues'),
                  leading: const Icon(Icons.feedback_outlined),
                  title: const Text('问题反馈'),
                  trailing: Icon(Icons.arrow_forward, size: 16, color: outline),
                ),
                ListTile(
                  onTap: () => Get.toNamed('/logs'),
                  onLongPress: LoggerUtils.clearLogs,
                  onSecondaryTap: PlatformUtils.isMobile
                      ? null
                      : LoggerUtils.clearLogs,
                  leading: const Icon(Icons.bug_report_outlined),
                  title: const Text('错误日志'),
                  subtitle: Text('长按清除日志', style: subTitleStyle),
                  trailing: Icon(Icons.arrow_forward, size: 16, color: outline),
                ),
                ListTile(
                  onTap: () {
                    if (cacheSize.value.isNotEmpty) {
                      showConfirmDialog(
                        context: context,
                        title: const Text('提示'),
                        content: const Text('该操作将清除图片及网络请求缓存数据，确认清除？'),
                        onConfirm: () async {
                          SmartDialog.showLoading(msg: '正在清除...');
                          try {
                            await CacheManager.clearLibraryCache();
                            SmartDialog.showToast('清除成功');
                          } catch (err) {
                            SmartDialog.showToast(err.toString());
                          } finally {
                            SmartDialog.dismiss();
                          }
                          getCacheSize();
                        },
                      );
                    }
                  },
                  leading: const Icon(Icons.delete_outline),
                  title: const Text('清除缓存'),
                  subtitle: Obx(
                    () => Text(
                      '图片及网络缓存 ${cacheSize.value}',
                      style: subTitleStyle,
                    ),
                  ),
                ),
                ListTile(
                  title: const Text('导入/导出登录信息'),
                  leading: const Icon(Icons.import_export_outlined),
                  onTap: () => showImportExportDialog<Map<String, dynamic>>(
                    context,
                    title: '登录信息',
                    localFileName: () => 'account',
                    onExport: () =>
                        Utils.jsonEncoder.convert(Accounts.account.toMap()),
                    onImport: Accounts.importJsonAccount,
                  ),
                ),
                ListTile(
                  title: const Text('导入/导出设置'),
                  dense: false,
                  leading: const Icon(Icons.import_export_outlined),
                  onTap: () => showImportExportDialog<Map<String, dynamic>>(
                    context,
                    title: '设置',
                    localFileName: () => 'setting_${DeviceUtils.platformName}',
                    onExport: GStorage.exportAllSettings,
                    onImport: GStorage.importAllJsonSettings,
                  ),
                ),
                ListTile(
                  title: const Text('导入/导出所有数据'),
                  dense: false,
                  leading: const Icon(Icons.archive_outlined),
                  onTap: () => showDataImportExportDialog(context),
                ),
                ListTile(
                  title: const Text('重置所有设置'),
                  leading: const Icon(Icons.settings_backup_restore_outlined),
                  onTap: () => showDialog(
                    context: context,
                    builder: (context) {
                      return SimpleDialog(
                        clipBehavior: Clip.hardEdge,
                        title: const Text('是否重置所有设置？'),
                        children: [
                          DialogOption(
                            onPressed: () async {
                              Get.back();
                              await Future.wait([
                                GStorage.setting.clear(),
                                GStorage.video.clear(),
                              ]);
                              SmartDialog.showToast('重置成功');
                            },
                            child: const Text('重置可导出的设置', style: style),
                          ),
                          DialogOption(
                            onPressed: () async {
                              Get.back();
                              await GStorage.clear();
                              SmartDialog.showToast('重置成功');
                            },
                            child: const Text('重置所有数据（含登录信息）', style: style),
                          ),
                        ],
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
