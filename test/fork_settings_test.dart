import 'package:PiliPlus/models/common/video/cdn_type.dart';
import 'package:PiliPlus/utils/release_asset.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Windows does not offer its own release after a delayed publish', () {
    final release = {
      'tag_name': '2.2.2F',
      'published_at': '2026-12-28T00:10:00Z',
    };
    bool current(String name, int minute) => isDesktopReleaseCurrent(
      installedName: name,
      builtAt:
          DateTime.utc(2026, 12, 28, 0, minute).millisecondsSinceEpoch ~/ 1000,
      release: release,
    );
    expect(current('2.2.2F', 0), isTrue);
    expect(current('2.2.2F-pre', 0), isFalse);
    expect(current('2.2.2F.1-pre', 20), isTrue);
  });

  test('only installs available for this platform and ABI are offered', () {
    Map<String, Object> asset(String name) => {
      'name': name,
      'state': 'uploaded',
      'size': 5000,
      'browser_download_url': 'https://example.org/$name',
    };
    final assets = [asset('PiliPlus_android_2.2.2+555_arm64-v8a.apk')];
    ReleaseDownloads? select(
      String platform, {
      bool arm64 = false,
      bool x64 = true,
    }) => compatibleDownloads(
      assets,
      platform: platform,
      arm64Android: arm64,
      x64: x64,
    );
    for (final platform in ['windows', 'linux', 'macos', 'ios', 'android']) {
      expect(select(platform), isNull);
    }
    expect(select('android', arm64: true)?.versionCode, 555);
    assets.addAll([
      asset('PiliPlus_windows_2.2.2_x64_portable.zip'),
      asset('PiliPlus_windows_2.2.2_x64_setup.exe')..['state'] = 'starter',
      asset('PiliPlus_linux_2.2.2_amd64.tar.gz'),
      asset('PiliPlus_linux_2.2.2_amd64.deb')..['size'] = 0,
      asset('PiliPlus_linux_2.2.2_amd64.AppImage'),
      asset('PiliPlus_linux_2.2.2_arm64.rpm'),
      asset('PiliPlus_macos_2.2.2.dmg'),
      asset('PiliPlus_ios_2.2.2.ipa'),
    ]);
    expect(select('windows')?.urls.keys, ['zip']);
    expect(select('windows', x64: false), isNull);
    expect(select('linux')?.urls.keys, ['tar.gz', 'AppImage']);
    expect(select('linux', x64: false), isNull);
    expect(select('macos')?.urls.keys, ['dmg']);
    expect(select('ios')?.urls.keys, ['ipa']);
  });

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
