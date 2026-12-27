typedef AndroidReleaseAsset = ({int versionCode, String url});

/// Older releases may contain more than one build of the same tag.
AndroidReleaseAsset? latestArm64Apk(List<dynamic> assets) {
  AndroidReleaseAsset? best;
  final suffix = RegExp(r'\+(\d+)_arm64-v8a\.apk$');
  for (final asset in assets) {
    if (asset is! Map || asset['state'] != 'uploaded') continue;
    final size = asset['size'];
    final name = asset['name'];
    final url = asset['browser_download_url'];
    if (size is! int ||
        size <= 0 ||
        name is! String ||
        url is! String ||
        url.isEmpty) {
      continue;
    }
    final match = suffix.firstMatch(name);
    if (match == null) continue;
    final code = int.tryParse(match[1]!);
    if (code != null && (best == null || code > best.versionCode)) {
      best = (versionCode: code, url: url);
    }
  }
  return best;
}

typedef ReleaseDownloads = ({int? versionCode, Map<String, String> urls});

// Desktop packages are built before the joint release is published. A
// matching tag must not prompt the user to install the same build again.
bool isDesktopReleaseCurrent({
  required String installedName,
  required int builtAt,
  required Map release,
}) =>
    installedName == release['tag_name'] ||
    builtAt >=
        DateTime.parse(release['published_at'] ?? release['created_at'])
                .millisecondsSinceEpoch ~/
            1000;

/// Older releases can lack Windows files. Filter before prompting.
ReleaseDownloads? compatibleDownloads(
  List<dynamic> assets, {
  required String platform,
  required bool arm64Android,
  required bool x64,
}) {
  if (platform == 'android') {
    final apk = arm64Android ? latestArm64Apk(assets) : null;
    if (apk == null) return null;
    return (versionCode: apk.versionCode, urls: {'下载安装包': apk.url});
  }
  final suffixes = switch (platform) {
    'windows' when x64 => const {
      'zip': '_x64_portable.zip',
      'exe': '_x64_setup.exe',
    },
    'linux' when x64 => const {
      'rpm': '_amd64.rpm',
      'deb': '_amd64.deb',
      'tar.gz': '_amd64.tar.gz',
      'AppImage': '_amd64.AppImage',
    },
    'ios' => const {'ipa': '.ipa'},
    'macos' => const {'dmg': '.dmg'},
    _ => const <String, String>{},
  };
  final urls = <String, String>{};
  for (final asset in assets) {
    if (asset is! Map || asset['state'] != 'uploaded') continue;
    final name = asset['name'];
    final size = asset['size'];
    final url = asset['browser_download_url'];
    if (size is! int ||
        size <= 0 ||
        name is! String ||
        !name.startsWith('PiliPlus_${platform}_') ||
        url is! String ||
        url.isEmpty) {
      continue;
    }
    for (final entry in suffixes.entries) {
      if (name.endsWith(entry.value)) urls[entry.key] ??= url;
    }
  }
  return urls.isEmpty ? null : (versionCode: null, urls: urls);
}
