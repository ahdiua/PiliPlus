import 'dart:io';

import 'package:PiliPlus/models/common/video/cdn_type.dart';
import 'package:PiliPlus/utils/storage.dart';
import 'package:PiliPlus/utils/storage_key.dart';
import 'package:PiliPlus/utils/storage_pref.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';

void main() {
  late Directory temp;
  setUpAll(() async {
    temp = await Directory.systemTemp.createTemp('piliplus-playback-prefs-');
    Hive.init(temp.path);
    GStorage.setting = await Hive.openBox('setting');
    GStorage.video = await Hive.openBox('video');
  });
  tearDownAll(() async {
    await Hive.close();
    await temp.delete(recursive: true);
  });

  test('import retains explicit opt-outs and migrates renamed CDNs', () async {
    await GStorage.importAllJsonSettings({
      'setting': {
        SettingBoxKey.CDNService: 'hk_bcache',
        SettingBoxKey.threadRipperEnabled: false,
        SettingBoxKey.threadRipperConcurrency: 16,
        SettingBoxKey.directCdnAuto: true,
      },
      'video': {'test': 42},
    });
    expect(Pref.defaultCDNService, CDNService.hk_equinix);
    expect(Pref.threadRipperEnabled, isFalse);
    expect(Pref.threadRipperConcurrency, 16);
    expect(Pref.directCdnAuto, isTrue);
    expect(GStorage.video.get('test'), 42);
  });

  test('malformed network settings fall back without a type error', () async {
    await GStorage.setting.put(SettingBoxKey.threadRipperConcurrency, 16.0);
    expect(Pref.threadRipperConcurrency, 8);
    await GStorage.importAllJsonSettings({
      'setting': {
        SettingBoxKey.threadRipperEnabled: 'false',
        SettingBoxKey.directCdnAuto: 1,
        SettingBoxKey.threadRipperConcurrency: 16.0,
      },
      'video': {},
    });
    expect(Pref.threadRipperEnabled, isTrue);
    expect(Pref.directCdnAuto, isFalse);
    expect(Pref.threadRipperConcurrency, 8);
  });

  test('reject an incomplete backup before clearing either box', () async {
    await GStorage.setting.put(SettingBoxKey.threadRipperEnabled, false);
    await GStorage.video.put('test', 12);
    expect(
      () => GStorage.importAllJsonSettings({'setting': {}}),
      throwsFormatException,
    );
    expect(Pref.threadRipperEnabled, isFalse);
    expect(GStorage.video.get('test'), 12);
  });
}
