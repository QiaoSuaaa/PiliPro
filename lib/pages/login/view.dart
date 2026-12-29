import 'package:PiliPlus/common/constants.dart';
import 'package:PiliPlus/common/dial_prefix.dart';
import 'package:PiliPlus/common/style.dart';
import 'package:PiliPlus/common/widgets/loading_widget/http_error.dart';
import 'package:PiliPlus/common/widgets/loading_widget/loading_widget.dart';
import 'package:PiliPlus/common/widgets/scaffold/simple_scaffold.dart';
import 'package:PiliPlus/common/widgets/scroll_physics.dart' show tabBarView;
import 'package:PiliPlus/common/widgets/view_insets_safe_area.dart';
import 'package:PiliPlus/common/widgets/view_safe_area.dart';
import 'package:PiliPlus/http/loading_state.dart';
import 'package:PiliPlus/pages/login/controller.dart';
import 'package:PiliPlus/utils/extension/widget_ext.dart';
import 'package:PiliPlus/utils/image_utils.dart';
import 'package:PiliPlus/utils/page_utils.dart';
import 'package:PiliPlus/utils/platform_utils.dart';
import 'package:PiliPlus/utils/utils.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:get/get.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pretty_qr_code/pretty_qr_code.dart';
import 'package:url_launcher/url_launcher.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final LoginPageController _loginPageCtr = Get.put(LoginPageController());
  // 二维码生成时间
  bool showPassword = false;
  GlobalKey globalKey = GlobalKey();
  late bool isPortrait;
  late ThemeData theme;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _loginPageCtr.didChangeDependencies(context);
    theme = Theme.of(context);
    isPortrait = MediaQuery.isPortraitOf(context);
  }

  /// 构建统一的圆角分组登录卡片容器。
  Widget _buildFormCard(Widget child) {
    final colors = theme.colorScheme;
    return Container(
      margin: const .fromLTRB(16, 16, 16, 0),
      padding: const .all(16),
      decoration: BoxDecoration(
        color: colors.surfaceContainerLow,
        borderRadius: Style.cardRadius,
        border: Border.all(
          color: colors.outlineVariant.withValues(alpha: 0.45),
          width: 0.5,
        ),
      ),
      child: child,
    );
  }

  /// 构建统一的圆角填充输入框样式。
  InputDecoration _inputDecoration({
    required IconData icon,
    required String label,
    String? hint,
    VoidCallback? onClear,
  }) {
    final colors = theme.colorScheme;
    return InputDecoration(
      filled: true,
      fillColor: colors.surfaceContainerHigh,
      prefixIcon: Icon(icon, size: 20, color: colors.onSurfaceVariant),
      labelText: label,
      hintText: hint,
      hintStyle: TextStyle(color: colors.onSurfaceVariant),
      border: const OutlineInputBorder(
        borderRadius: Style.mdRadius,
        borderSide: BorderSide.none,
      ),
      contentPadding: const .symmetric(horizontal: 14, vertical: 14),
      suffixIcon: onClear == null
          ? null
          : IconButton(
              onPressed: onClear,
              icon: const Icon(Icons.clear_rounded, size: 18),
            ),
    );
  }

  /// 构建全宽圆角胶囊主登录按钮。
  Widget _buildPrimaryButton({
    required VoidCallback onPressed,
    required String label,
  }) {
    return SizedBox(
      width: double.infinity,
      height: 46,
      child: FilledButton.icon(
        style: FilledButton.styleFrom(
          shape: const RoundedRectangleBorder(borderRadius: Style.dialogRadius),
          elevation: 0,
        ),
        onPressed: onPressed,
        icon: const Icon(Icons.login_rounded, size: 18),
        label: Text(label, style: const TextStyle(fontWeight: .w600)),
      ),
    );
  }

  /// 构建登录页底部柔和提示说明文本。
  Widget _buildNoticeText(String text) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: theme.textTheme.bodySmall?.copyWith(
          color: theme.colorScheme.onSurfaceVariant,
          height: 1.5,
        ),
      ),
    );
  }

  /// 构建扫码登录面板，保持二维码扫描与保存分享逻辑不变。
  Widget loginByQRCode() {
    final colors = theme.colorScheme;
    return Column(
      children: [
        _buildFormCard(
          Column(
            children: [
              Text(
                '使用 bilibili 官方 App 扫码登录',
                style: theme.textTheme.titleMedium?.copyWith(fontWeight: .w600),
              ),
              const SizedBox(height: 8),
              Obx(
                () => Text(
                  '剩余有效时间: ${_loginPageCtr.qrCodeLeftTime} 秒',
                  style: theme.textTheme.bodySmall?.copyWith(
                    fontFeatures: const [FontFeature.tabularFigures()],
                    color: colors.primary,
                    fontWeight: .w600,
                  ),
                ),
              ),
              const SizedBox(height: 14),
              RepaintBoundary(
                key: globalKey,
                child: Obx(
                  () => switch (_loginPageCtr.codeInfo.value) {
                    Loading() => const SizedBox(
                      height: 204,
                      width: 204,
                      child: m3eLoading,
                    ),
                    Success(:final response) => Container(
                      width: 204,
                      height: 204,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: Style.cardRadius,
                        border: Border.all(
                          color: colors.outlineVariant.withValues(alpha: 0.4),
                        ),
                      ),
                      child: PrettyQrView.data(
                        data: response.url,
                        decoration: const PrettyQrDecoration(
                          shape: PrettyQrSquaresSymbol(
                            color: Colors.black87,
                          ),
                        ),
                      ),
                    ),
                    Error(:final errMsg) => HttpError(
                      isSliver: false,
                      errMsg: errMsg,
                      onReload: _loginPageCtr.refreshQRCode,
                    ),
                  },
                ),
              ),
              const SizedBox(height: 12),
              Obx(
                () => Text(
                  _loginPageCtr.statusQRCode.value,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Wrap(
                alignment: WrapAlignment.center,
                spacing: 4,
                runSpacing: 4,
                children: [
                  TextButton.icon(
                    onPressed: _loginPageCtr.refreshQRCode,
                    icon: const Icon(Icons.refresh_rounded, size: 18),
                    label: const Text('刷新二维码'),
                  ),
                  TextButton.icon(
                    onPressed: () async {
                      SmartDialog.showLoading(msg: '正在生成截图');
                      final boundary =
                          globalKey.currentContext!.findRenderObject()
                              as RenderRepaintBoundary;
                      final image = await boundary.toImage(pixelRatio: 3);
                      final byteData = await image.toByteData(format: .png);
                      final pngBytes = byteData!.buffer.asUint8List();
                      image.dispose();
                      SmartDialog.dismiss();
                      final picName =
                          "${Constants.appName}_loginQRCode_${_loginPageCtr.codeInfo.value.data.authCode.hashCode.toUnsigned(32).toRadixString(16)}";
                      ImageUtils.saveByteImg(
                        bytes: pngBytes,
                        fileName: picName,
                      );
                    },
                    icon: const Icon(Icons.save_alt_rounded, size: 18),
                    label: const Text('保存至相册'),
                  ),
                  if (kDebugMode || PlatformUtils.isMobile)
                    TextButton.icon(
                      onPressed: () => PageUtils.launchURL(
                        'bilibili://browser?url=${Uri.encodeComponent(_loginPageCtr.codeInfo.value.data.url)}',
                        mode: LaunchMode.externalNonBrowserApplication,
                      ),
                      icon: const Icon(
                        Icons.open_in_browser_outlined,
                        size: 18,
                      ),
                      label: const Text('其他应用打开'),
                    ),
                ],
              ),
            ],
          ),
        ),
        Obx(
          () {
            final url = _loginPageCtr.codeInfo.value.dataOrNull?.url ?? '';
            if (url.isEmpty) return const SizedBox(height: 16);
            return GestureDetector(
              onTap: () => Utils.copyText(
                url,
                toastText: '已复制到剪贴板，可粘贴至已登录的app私信处发送，然后点击已发送的链接打开',
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 14,
                ),
                child: Text(
                  url,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: colors.onSurfaceVariant.withValues(alpha: 0.75),
                  ),
                ),
              ),
            );
          },
        ),
        _buildNoticeText('请务必在 ${Constants.appName} 开源仓库等可信渠道下载安装。'),
      ],
    );
  }

  /// 构建 Cookie 登录面板。
  Widget loginByCookie() {
    final colors = theme.colorScheme;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _buildFormCard(
          Column(
            children: [
              Text(
                '使用 Cookie 登录',
                style: theme.textTheme.titleMedium?.copyWith(fontWeight: .w600),
              ),
              const SizedBox(height: 8),
              Container(
                padding: const .symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: colors.primary.withValues(alpha: 0.1),
                  borderRadius: Style.mdRadius,
                ),
                child: Text(
                  '使用 App 端 API 实现的功能将不可用',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: colors.primary,
                    fontWeight: .w500,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                minLines: 2,
                maxLines: 8,
                controller: _loginPageCtr.cookieTextController,
                inputFormatters: [
                  FilteringTextInputFormatter.deny(RegExp(r"\s")),
                ],
                decoration: _inputDecoration(
                  icon: Icons.cookie_outlined,
                  label: 'Cookie',
                  onClear: _loginPageCtr.cookieTextController.clear,
                ),
              ),
              const SizedBox(height: 16),
              _buildPrimaryButton(
                onPressed: _loginPageCtr.loginByCookie,
                label: '登录',
              ),
            ],
          ),
        ),
      ],
    );
  }

  /// 构建账号密码登录面板。
  Widget loginByPassword() {
    return Column(
      children: [
        _buildFormCard(
          Column(
            children: [
              Text(
                '使用账号密码登录',
                style: theme.textTheme.titleMedium?.copyWith(fontWeight: .w600),
              ),
              const SizedBox(height: 16),
              AutofillGroup(
                child: Column(
                  spacing: 12,
                  children: [
                    TextField(
                      controller: _loginPageCtr.usernameTextController,
                      autofillHints: const [
                        AutofillHints.telephoneNumber,
                        AutofillHints.email,
                      ],
                      inputFormatters: [
                        FilteringTextInputFormatter.deny(RegExp(r"\s")),
                      ],
                      decoration: _inputDecoration(
                        icon: Icons.person_outline_rounded,
                        label: '账号',
                        hint: '邮箱/手机号',
                        onClear: _loginPageCtr.usernameTextController.clear,
                      ),
                    ),
                    TextField(
                      obscureText: !showPassword,
                      keyboardType: TextInputType.visiblePassword,
                      inputFormatters: [
                        FilteringTextInputFormatter.deny(RegExp(r"\s")),
                      ],
                      controller: _loginPageCtr.passwordTextController,
                      autofillHints: const [AutofillHints.password],
                      decoration: _inputDecoration(
                        icon: Icons.lock_outline_rounded,
                        label: '密码',
                        onClear: _loginPageCtr.passwordTextController.clear,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  Checkbox(
                    value: showPassword,
                    onChanged: (value) => setState(() => showPassword = value!),
                  ),
                  const Flexible(
                    child: Text(
                      '显示密码',
                      maxLines: 1,
                      overflow: .ellipsis,
                    ),
                  ),
                  const Spacer(),
                  TextButton(
                    onPressed: () {
                      //https://passport.bilibili.com/h5-app/passport/login/findPassword
                      //https://passport.bilibili.com/passport/findPassword
                      showDialog(
                        context: context,
                        builder: (context) => SimpleDialog(
                          clipBehavior: Clip.hardEdge,
                          title: const Text('忘记密码？'),
                          contentPadding: const .only(top: 2, bottom: 16),
                          children: [
                            const Padding(
                              padding: .fromLTRB(25, 0, 25, 10),
                              child: Text("试试扫码、手机号登录，或选择"),
                            ),
                            ListTile(
                              title: const Text(
                                '找回密码（手机版）',
                              ),
                              leading: const Icon(Icons.smartphone_outlined),
                              subtitle: const Text(
                                'https://passport.bilibili.com/h5-app/passport/login/findPassword',
                              ),
                              dense: false,
                              onTap: () => Get
                                ..back()
                                ..toNamed(
                                  '/webview',
                                  parameters: {
                                    'url': 'https://passport.bilibili.com/h5-app/passport/login/findPassword',
                                    'type': 'url',
                                    'pageTitle': '忘记密码',
                                  },
                                ),
                            ),
                            ListTile(
                              title: const Text('找回密码（电脑版）'),
                              leading: const Icon(
                                Icons.desktop_windows_outlined,
                              ),
                              subtitle: const Text(
                                'https://passport.bilibili.com/pc/passport/findPassword',
                              ),
                              dense: false,
                              onTap: () => Get
                                ..back()
                                ..toNamed(
                                  '/webview',
                                  parameters: {
                                    'url': 'https://passport.bilibili.com/pc/passport/findPassword',
                                    'type': 'url',
                                    'pageTitle': '忘记密码',
                                    'uaType': 'pc',
                                  },
                                ),
                            ),
                          ],
                        ),
                      );
                    },
                    child: const Text('忘记密码'),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              _buildPrimaryButton(
                onPressed: _loginPageCtr.loginByPassword,
                label: '登录',
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        _buildNoticeText(
          '根据 bilibili 官方登录接口规范，密码将在本地加盐、加密后传输。\n'
          '盐与公钥均由官方提供；以 RSA/ECB/PKCS1Padding 方式加密。\n'
          '账号密码仅用于该登录接口，不予保存；本地仅存储登录凭证。\n'
          '请务必在 ${Constants.appName} 开源仓库等可信渠道下载安装。',
        ),
      ],
    );
  }

  /// 构建手机短信验证码登录面板。
  Widget loginBySmS() {
    final colors = theme.colorScheme;
    return Column(
      children: [
        _buildFormCard(
          Column(
            children: [
              Text(
                '使用手机短信验证码登录',
                style: theme.textTheme.titleMedium?.copyWith(fontWeight: .w600),
              ),
              const SizedBox(height: 16),
              Container(
                padding: const .symmetric(horizontal: 12, vertical: 2),
                decoration: BoxDecoration(
                  color: colors.surfaceContainerHigh,
                  borderRadius: Style.mdRadius,
                ),
                child: Row(
                  children: [
                    Builder(
                      builder: (context) {
                        return PopupMenuButton(
                          padding: EdgeInsets.zero,
                          tooltip:
                              '选择国际冠码，'
                              '当前为${_loginPageCtr.selectedCountryCodeId.cname}，'
                              '+${_loginPageCtr.selectedCountryCodeId.countryId}',
                          onSelected: (item) {
                            _loginPageCtr.selectedCountryCodeId = item;
                            (context as Element).markNeedsBuild();
                          },
                          initialValue: _loginPageCtr.selectedCountryCodeId,
                          itemBuilder: (_) => Login.dialPrefix.map((item) {
                            return PopupMenuItem(
                              value: item,
                              child: Row(
                                children: [
                                  Text(item.cname),
                                  const Spacer(),
                                  Text("+${item.countryId}"),
                                ],
                              ),
                            );
                          }).toList(),
                          child: Padding(
                            padding: const .symmetric(vertical: 8),
                            child: Row(
                              children: [
                                Icon(
                                  Icons.phone_outlined,
                                  size: 20,
                                  color: colors.onSurfaceVariant,
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  "+${_loginPageCtr.selectedCountryCodeId.countryId}",
                                  style: const TextStyle(fontWeight: .w500),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                    const SizedBox(width: 8),
                    SizedBox(
                      height: 22,
                      child: VerticalDivider(
                        width: 1,
                        color: colors.outlineVariant,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: _loginPageCtr.telTextController,
                        keyboardType: TextInputType.number,
                        inputFormatters: <TextInputFormatter>[
                          FilteringTextInputFormatter.digitsOnly,
                        ],
                        decoration: InputDecoration(
                          border: InputBorder.none,
                          labelText: '手机号',
                          suffixIcon: IconButton(
                            onPressed: _loginPageCtr.telTextController.clear,
                            icon: const Icon(Icons.clear_rounded, size: 18),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Container(
                padding: const .only(left: 4, right: 6, top: 2, bottom: 2),
                decoration: BoxDecoration(
                  color: colors.surfaceContainerHigh,
                  borderRadius: Style.mdRadius,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _loginPageCtr.smsCodeTextController,
                        decoration: InputDecoration(
                          prefixIcon: Icon(
                            Icons.sms_outlined,
                            size: 20,
                            color: colors.onSurfaceVariant,
                          ),
                          border: InputBorder.none,
                          labelText: '验证码',
                        ),
                        keyboardType: TextInputType.number,
                        inputFormatters: <TextInputFormatter>[
                          FilteringTextInputFormatter.digitsOnly,
                        ],
                      ),
                    ),
                    Obx(
                      () => TextButton.icon(
                        onPressed: _loginPageCtr.smsSendCooldown > 0
                            ? null
                            : _loginPageCtr.sendSmsCode,
                        icon: const Icon(Icons.send_rounded, size: 16),
                        label: Text(
                          _loginPageCtr.smsSendCooldown > 0
                              ? '等待${_loginPageCtr.smsSendCooldown}秒'
                              : '获取验证码',
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              _buildPrimaryButton(
                onPressed: _loginPageCtr.loginBySmsCode,
                label: '登录',
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        _buildNoticeText(
          '手机号仅用于 bilibili 官方发送验证码与登录接口，不予保存；\n'
          '本地仅存储登录凭证。\n'
          '请务必在 ${Constants.appName} 开源仓库等可信渠道下载安装。',
        ),
      ],
    );
  }

  /// 构建登录页顶栏与多方式切换标签页。
  @override
  Widget build(BuildContext context) {
    final colors = theme.colorScheme;
    final indicator = BoxDecoration(
      color:
          theme.navigationBarTheme.indicatorColor ??
          colors.primary.withValues(alpha: 0.12),
      borderRadius: Style.dialogRadius,
    );
    return SimpleScaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: '关闭',
          icon: const Icon(Icons.close_rounded),
          onPressed: Get.back,
        ),
        title: Row(
          children: [
            const Text('登录'),
            if (!isPortrait)
              Expanded(
                child: Align(
                  alignment: Alignment.centerRight,
                  child: TabBar(
                    isScrollable: true,
                    dividerHeight: 0,
                    indicatorSize: .tab,
                    indicatorPadding: const .symmetric(
                      horizontal: 2,
                      vertical: 6,
                    ),
                    indicator: indicator,
                    splashBorderRadius: Style.dialogRadius,
                    labelColor: colors.primary,
                    unselectedLabelColor: colors.onSurfaceVariant,
                    labelStyle: theme.textTheme.labelLarge?.copyWith(
                      fontWeight: .w600,
                    ),
                    unselectedLabelStyle: theme.textTheme.labelLarge,
                    tabs: const [
                      Tab(
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.password, size: 18),
                            Text(' 密码'),
                          ],
                        ),
                      ),
                      Tab(
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.sms_outlined, size: 18),
                            Text(' 短信'),
                          ],
                        ),
                      ),
                      Tab(
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.qr_code, size: 18),
                            Text(' 扫码'),
                          ],
                        ),
                      ),
                      Tab(
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.cookie_outlined, size: 18),
                            Text(' Cookie'),
                          ],
                        ),
                      ),
                    ],
                    controller: _loginPageCtr.tabController,
                  ),
                ),
              ),
          ],
        ),
      ),
      body: Column(
        children: [
          if (isPortrait)
            DecoratedBox(
              decoration: BoxDecoration(
                border: Border(
                  bottom: BorderSide(
                    color: colors.outlineVariant.withValues(alpha: 0.45),
                    width: 0.5,
                  ),
                ),
              ),
              child: TabBar(
                dividerHeight: 0,
                indicatorSize: .tab,
                indicatorPadding: const .symmetric(horizontal: 6, vertical: 6),
                indicator: indicator,
                splashBorderRadius: Style.dialogRadius,
                labelColor: colors.primary,
                unselectedLabelColor: colors.onSurfaceVariant,
                labelStyle: theme.textTheme.labelMedium?.copyWith(
                  fontWeight: .w600,
                ),
                unselectedLabelStyle: theme.textTheme.labelMedium,
                tabs: const [
                  Tab(icon: Icon(Icons.password, size: 20), text: '密码'),
                  Tab(icon: Icon(Icons.sms_outlined, size: 20), text: '短信'),
                  Tab(icon: Icon(Icons.qr_code, size: 20), text: '扫码'),
                  Tab(
                    icon: Icon(Icons.cookie_outlined, size: 20),
                    text: 'Cookie',
                  ),
                ],
                controller: _loginPageCtr.tabController,
              ),
            ),
          Expanded(
            child: NotificationListener<ScrollStartNotification>(
              onNotification: (notification) {
                if (notification.depth == 0 &&
                    notification.metrics.axis == Axis.horizontal) {
                  FocusScope.of(context).unfocus();
                }
                return false;
              },
              child: ViewInsetsSafeArea(
                child: tabBarView(
                  controller: _loginPageCtr.tabController,
                  children: [
                    tabViewOuter(loginByPassword()),
                    tabViewOuter(loginBySmS()),
                    tabViewOuter(loginByQRCode()),
                    tabViewOuter(loginByCookie()),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget tabViewOuter(Widget child) {
    return SingleChildScrollView(
      child: ViewSafeArea.horizontal(
        bottom: true,
        minBottom: 25,
        child: child.constraintWidth(),
      ),
    );
  }
}
