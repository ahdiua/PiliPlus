import 'dart:ffi' show Abi;
import 'dart:io' show Platform;

import 'package:PiliPlus/build_config.dart';
import 'package:PiliPlus/common/constants.dart';
import 'package:PiliPlus/http/api.dart';
import 'package:PiliPlus/http/browser_ua.dart';
import 'package:PiliPlus/http/init.dart';
import 'package:PiliPlus/utils/accounts/account.dart';
import 'package:PiliPlus/utils/page_utils.dart';
import 'package:PiliPlus/utils/release_asset.dart';
import 'package:PiliPlus/utils/storage.dart';
import 'package:PiliPlus/utils/storage_key.dart';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:material_ui/material_ui.dart';

abstract final class Update {
  // 检查更新
  static Future<void> checkUpdate([bool isAuto = true]) async {
    if (kDebugMode) return;
    SmartDialog.dismiss();
    try {
      final res = await Request().get(
        Api.latestApp,
        options: Options(
          headers: {'user-agent': BrowserUa.mob},
          extra: {'account': const NoAccount()},
        ),
      );
      if (res.statusCode == 404) {
        if (!isAuto) SmartDialog.showToast('暂无可用的正式版本');
        return;
      }
      if (res.statusCode != 200) {
        if (!isAuto) SmartDialog.showToast('检查更新失败，请检查 GitHub 网络连接');
        return;
      }
      if (res.data is! Map || res.data.isEmpty) {
        if (!isAuto) {
          SmartDialog.showToast('检查更新失败，GitHub接口未返回数据，请检查网络');
        }
        return;
      }
      // /latest returns the official release; reject unexpected preview data.
      final data = res.data as Map;
      final assets = data['assets'];
      if (data['draft'] != false ||
          data['prerelease'] != false ||
          assets is! List) {
        if (!isAuto) SmartDialog.showToast('暂无可用的正式版本');
        return;
      }
      final downloads = compatibleDownloads(
        assets,
        platform: Platform.operatingSystem,
        arm64Android:
            Platform.isAndroid &&
            (await DeviceInfoPlugin().androidInfo).supportedAbis.contains(
              'arm64-v8a',
            ),
        x64: Abi.current() == Abi.windowsX64 || Abi.current() == Abi.linuxX64,
      );
      if (downloads == null) {
        if (!isAuto) SmartDialog.showToast('当前正式版没有适用于此设备的安装包');
        return;
      }
      final isLatest = downloads.versionCode != null
          ? BuildConfig.versionCode >= downloads.versionCode!
          : BuildConfig.buildTime >=
                DateTime.parse(data['published_at'] ?? data['created_at'])
                        .millisecondsSinceEpoch ~/
                    1000;
      if (isLatest) {
        if (!isAuto) {
          SmartDialog.showToast('已是最新版本');
        }
      } else {
        SmartDialog.show(
          animationType: SmartAnimationType.centerFade_otherSlide,
          builder: (context) {
            final colorScheme = ColorScheme.of(context);
            return AlertDialog(
              title: const Text('🎉 发现新版本 '),
              content: SizedBox(
                height: 280,
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${data['tag_name']}',
                        style: const TextStyle(fontSize: 20),
                      ),
                      const SizedBox(height: 8),
                      Text('${data['body']}'),
                      TextButton(
                        onPressed: () => PageUtils.launchURL(
                          '${Constants.releaseUrl}/commits/main',
                        ),
                        child: Text(
                          "点此查看完整更新(即commit)内容",
                          style: TextStyle(color: colorScheme.primary),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              actions: [
                if (isAuto)
                  TextButton(
                    onPressed: () {
                      SmartDialog.dismiss();
                      GStorage.setting.put(SettingBoxKey.autoUpdate, false);
                    },
                    child: Text(
                      '不再提醒',
                      style: TextStyle(color: colorScheme.outline),
                    ),
                  ),
                TextButton(
                  onPressed: SmartDialog.dismiss,
                  child: Text(
                    '取消',
                    style: TextStyle(color: colorScheme.outline),
                  ),
                ),
                for (final download in downloads.urls.entries)
                  TextButton(
                    onPressed: () {
                      SmartDialog.dismiss();
                      PageUtils.launchURL(download.value);
                    },
                    child: Text(download.key),
                  ),
              ],
            );
          },
        );
      }
    } catch (e) {
      if (kDebugMode) debugPrint('failed to check update: $e');
      if (!isAuto) SmartDialog.showToast('检查更新失败，请检查 GitHub 网络连接');
    }
  }
}
