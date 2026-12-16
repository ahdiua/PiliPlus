import 'package:PiliPlus/models/common/video/cdn_type.dart';
import 'package:PiliPlus/utils/release_asset.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('CDN settings survive renames, unknown values and imports', () {
    for (final cdn in CDNService.values) {
      expect(CDNService.fromStored(cdn.name), cdn);
    }
    expect(CDNService.fromStored('hk_bcache'), CDNService.hk_equinix);
    for (final value in [null, 'unknown', 42]) {
      expect(CDNService.fromStored(value), CDNService.backupUrl);
    }
  });

  test('version check and download use the highest usable ARM64 APK', () {
    Map<String, Object> apk(int code) => {
      'name': 'PiliPlus_android_2.2.1-abc+${code}_arm64-v8a.apk',
      'state': 'uploaded',
      'size': 123,
      'browser_download_url': 'https://example.org/$code',
    };
    final invalid = [
      apk(103)..['size'] = 0,
      apk(104)..['state'] = 'starter',
      apk(105)..['name'] = 'PiliPlus_android_2.2.1+105_x86_64.apk',
      apk(106)..remove('browser_download_url'),
    ];
    expect(latestArm64Apk(invalid), isNull);
    final assets = [apk(99), ...invalid, apk(101), apk(100)];
    for (final list in [assets, assets.reversed.toList()]) {
      expect(
        latestArm64Apk(list),
        (versionCode: 101, url: 'https://example.org/101'),
      );
    }
  });
}
