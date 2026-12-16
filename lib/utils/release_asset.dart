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
