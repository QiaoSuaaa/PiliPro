import 'dart:io' show File;

import 'package:PiliPlus/common/style.dart';
import 'package:PiliPlus/common/widgets/dialog/simple_dialog_option.dart';
import 'package:PiliPlus/common/widgets/image/network_img_layer.dart';
import 'package:PiliPlus/common/widgets/loading_widget/loading_widget.dart';
import 'package:PiliPlus/common/widgets/scaffold/simple_scaffold.dart';
import 'package:PiliPlus/common/widgets/view_insets_safe_area.dart';
import 'package:PiliPlus/common/widgets/view_safe_area.dart';
import 'package:PiliPlus/http/fav.dart';
import 'package:PiliPlus/http/loading_state.dart';
import 'package:PiliPlus/http/msg.dart';
import 'package:PiliPlus/utils/bili_utils.dart';
import 'package:PiliPlus/utils/extension/context_ext.dart';
import 'package:PiliPlus/utils/extension/file_ext.dart';
import 'package:PiliPlus/utils/extension/theme_ext.dart';
import 'package:PiliPlus/utils/platform_utils.dart';
import 'package:easy_debounce/easy_throttle.dart';
import 'package:flutter/services.dart' show LengthLimitingTextInputFormatter;
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:get/get.dart';
import 'package:image_cropper/image_cropper.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

class CreateFavPage extends StatefulWidget {
  const CreateFavPage({super.key});

  @override
  State<CreateFavPage> createState() => _CreateFavPageState();
}

class _CreateFavPageState extends State<CreateFavPage> {
  dynamic _mediaId;
  late final TextEditingController _titleController;
  late final TextEditingController _introController;
  String? _cover;
  bool _isPublic = false;
  late final _imagePicker = ImagePicker();
  String? _errMsg;

  late ColorScheme colorScheme;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    colorScheme = ColorScheme.of(context);
  }

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController();
    _introController = TextEditingController();
    _mediaId = Get.parameters['mediaId'];
    if (_mediaId != null) {
      _getFolderInfo();
    }
  }

  void _getFolderInfo() {
    _errMsg = null;
    FavHttp.favFolderInfo(mediaId: _mediaId).then((res) {
      if (res case Success(:final response)) {
        _titleController.text = response.title;
        _introController.text = response.intro ?? '';
        _isPublic = BiliUtils.isPublicFav(response.attr);
        _cover = response.cover;
      } else {
        _errMsg = res.toString();
      }
      setState(() {});
    });
  }

  @override
  void dispose() {
    _titleController.dispose();
    _introController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SimpleScaffold(
      appBar: AppBar(
        title: _mediaId != null ? const Text('编辑') : const Text('创建'),
        actions: [
          TextButton(
            onPressed: () {
              if (_titleController.text.isEmpty) {
                SmartDialog.showToast('名称不能为空');
                return;
              }
              FavHttp.addOrEditFolder(
                isAdd: _mediaId == null,
                mediaId: _mediaId,
                title: _titleController.text,
                privacy: _isPublic ? 0 : 1,
                cover: _cover ?? '',
                intro: _introController.text,
              ).then((res) {
                if (res case Success(:final response)) {
                  SmartDialog.showToast('${_mediaId != null ? '编辑' : '创建'}成功');
                  if (mounted) {
                    Get.back(result: response);
                  }
                } else {
                  res.toast();
                }
              });
            },
            child: const Text('完成'),
          ),
          const SizedBox(width: 16),
        ],
      ),
      body: _mediaId != null
          ? _titleController.text.isNotEmpty
                ? _buildBody()
                : _errMsg?.isNotEmpty == true
                ? scrollErrorWidget(errMsg: _errMsg, onReload: _getFolderInfo)
                : m3eLoading
          : _buildBody(),
    );
  }

  Future<void> _pickImg(BuildContext context) async {
    try {
      final pickedFile = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 100,
        requestFullMetadata: false,
      );
      if (pickedFile != null && mounted) {
        String imgPath = pickedFile.path;
        if (PlatformUtils.isMobile) {
          final croppedFile = await ImageCropper.platform.cropImage(
            sourcePath: imgPath,
            uiSettings: [
              AndroidUiSettings(
                toolbarTitle: '裁剪',
                toolbarColor: colorScheme.secondaryContainer,
                toolbarWidgetColor: colorScheme.onSecondaryContainer,
                statusBarLight: colorScheme.isLight,
                aspectRatioPresets: [CropAspectRatioPreset.ratio16x9],
                lockAspectRatio: true,
                hideBottomControls: true,
                initAspectRatio: CropAspectRatioPreset.ratio16x9,
              ),
              IOSUiSettings(
                title: '裁剪',
                // aspectRatioPresets: [CropAspectRatioPreset.ratio16x9],
                // aspectRatioLockEnabled: false,
                // resetAspectRatioEnabled: false,
                // aspectRatioPickerButtonHidden: true,
              ),
            ],
          );
          if (croppedFile != null) {
            File(imgPath).tryDel();
            imgPath = croppedFile.path;
          }
        }
        MsgHttp.uploadImage(
          path: imgPath,
          bucket: 'medialist',
          dir: 'cover',
        ).then((res) {
          if (context.mounted) {
            if (res case Success(:final response)) {
              _cover = response['location'];
              context.refresh();
            } else {
              res.toast();
            }
          }
          if (PlatformUtils.isMobile) {
            File(imgPath).tryDel();
          }
        });
      }
    } catch (e) {
      SmartDialog.showToast(e.toString());
    }
  }

  final leadingStyle = const TextStyle(fontSize: 14);

  void _onEditCover(BuildContext context) {
    if (_cover?.isNotEmpty == true) {
      showDialog(
        context: context,
        builder: (_) => SimpleDialog(
          clipBehavior: .hardEdge,
          contentPadding: const .symmetric(vertical: 12),
          children: [
            DialogOption(
              onPressed: () {
                Get.back();
                _pickImg(context);
              },
              child: const Text('替换封面'),
            ),
            DialogOption(
              onPressed: () {
                Get.back();
                _cover = null;
                context.refresh();
              },
              child: const Text('移除封面'),
            ),
          ],
        ),
      );
    } else {
      _pickImg(context);
    }
  }

  /// 构建圆角分组表单卡片容器。
  Widget _buildGroupCard(Widget child) {
    return Card(
      margin: EdgeInsets.zero,
      elevation: 0,
      clipBehavior: Clip.antiAlias,
      color: colorScheme.surfaceContainerLow,
      shape: RoundedRectangleBorder(
        borderRadius: Style.cardRadius,
        side: BorderSide(
          color: colorScheme.outlineVariant.withValues(alpha: 0.45),
          width: 0.5,
        ),
      ),
      child: child,
    );
  }

  /// 构建创建/编辑收藏夹的分组卡片表单主体。
  Widget _buildBody() {
    final divider = Divider(
      height: 0.5,
      thickness: 0.5,
      indent: 16,
      endIndent: 16,
      color: colorScheme.outlineVariant.withValues(alpha: 0.45),
    );
    return ViewInsetsSafeArea(
      child: SingleChildScrollView(
        padding: const .symmetric(horizontal: Style.safeSpace, vertical: 12),
        child: ViewSafeArea.bottom(
          minBottom: 25,
          child: Column(
            spacing: 12,
            children: [
              _buildGroupCard(
                Column(
                  children: [
                    Builder(
                      builder: (context) => ListTile(
                        visualDensity: .standard,
                        onTap: () => EasyThrottle.throttle(
                          'imagePicker',
                          const Duration(milliseconds: 500),
                          () => _onEditCover(context),
                        ),
                        leading: Text('封面', style: leadingStyle),
                        trailing: Row(
                          spacing: 10,
                          mainAxisSize: .min,
                          children: [
                            if (_cover?.isNotEmpty == true)
                              Padding(
                                padding: const .symmetric(vertical: 5),
                                child: NetworkImgLayer(
                                  src: _cover,
                                  height: 55,
                                  width: 88,
                                  borderRadius: Style.mdRadius,
                                ),
                              ),
                            Icon(
                              Icons.keyboard_arrow_right_rounded,
                              color: colorScheme.onSurfaceVariant,
                            ),
                          ],
                        ),
                      ),
                    ),
                    divider,
                    ListTile(
                      title: Row(
                        children: [
                          ConstrainedBox(
                            constraints: const BoxConstraints(minWidth: 56),
                            child: Text.rich(
                              TextSpan(
                                children: [
                                  TextSpan(
                                    text: '*',
                                    style: TextStyle(
                                      fontSize: 14,
                                      color: colorScheme.error,
                                    ),
                                  ),
                                  const TextSpan(
                                    text: '名称',
                                    style: TextStyle(fontSize: 14),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: TextField(
                              autofocus: true,
                              controller: _titleController,
                              style: const TextStyle(fontSize: 14),
                              inputFormatters: [
                                LengthLimitingTextInputFormatter(20),
                              ],
                              decoration: InputDecoration(
                                isDense: true,
                                hintText: '请输入收藏夹名称',
                                hintStyle: TextStyle(
                                  fontSize: 14,
                                  color: colorScheme.onSurfaceVariant,
                                ),
                                border: const OutlineInputBorder(
                                  borderSide: .none,
                                  gapPadding: 0,
                                ),
                                contentPadding: .zero,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    divider,
                    ListTile(
                      title: Row(
                        crossAxisAlignment: .start,
                        children: [
                          ConstrainedBox(
                            constraints: const BoxConstraints(minWidth: 56),
                            child: Text(
                              '简介',
                              style: TextStyle(
                                fontSize: 14,
                                color: colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: TextField(
                              minLines: 6,
                              maxLines: 6,
                              controller: _introController,
                              style: const TextStyle(fontSize: 14),
                              inputFormatters: [
                                LengthLimitingTextInputFormatter(200),
                              ],
                              decoration: InputDecoration(
                                isDense: true,
                                hintText: '可填写简介',
                                hintStyle: TextStyle(
                                  fontSize: 14,
                                  color: colorScheme.onSurfaceVariant,
                                ),
                                border: const OutlineInputBorder(
                                  borderSide: BorderSide.none,
                                  gapPadding: 0,
                                ),
                                contentPadding: .zero,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              _buildGroupCard(
                Builder(
                  builder: (context) {
                    void onTap([_]) {
                      _isPublic = !_isPublic;
                      context.refresh();
                    }

                    return ListTile(
                      onTap: onTap,
                      leading: Text(
                        '公开',
                        style: leadingStyle,
                      ),
                      trailing: Transform.scale(
                        alignment: .centerRight,
                        scale: 0.85,
                        child: Switch(
                          value: _isPublic,
                          onChanged: onTap,
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
