import 'package:PiliPlus/models/video/play/url.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('the UI trial marker also excludes acceleration', () {
    final preview = PlayUrlModel.fromJson({
      'accept_description': ['试看'],
    });
    expect(preview.canAccelerate(isUgc: false, episodesEnabled: true), isFalse);
    expect(preview.canAccelerate(isUgc: true, episodesEnabled: true), isFalse);
  });

  test('episode DRM and preview flags exclude acceleration', () {
    final plain = PlayUrlModel.fromJson({});
    expect((plain.isDrm, plain.isPreview), (false, false));
    for (final value in [true, 1, '1', 'true']) {
      final marked = PlayUrlModel.fromJson({
        'is_drm': value,
        'is_preview': value,
      });
      expect((marked.isDrm, marked.isPreview), (true, true));
    }
  });

  test('episode preference applies to both OGV and courses', () {
    final plain = PlayUrlModel.fromJson({});
    expect(plain.canAccelerate(isUgc: true, episodesEnabled: false), isTrue);
    expect(plain.canAccelerate(isUgc: false, episodesEnabled: false), isFalse);
    expect(plain.canAccelerate(isUgc: false, episodesEnabled: true), isTrue);
  });

  test('restrictions survive nested and fallback responses', () {
    for (final flag in ['is_drm', 'is_preview']) {
      for (final info in [
        {flag: '1'},
        {
          'arc': {flag: true},
        },
        {
          'play_view_business_info': {flag: 1},
        },
      ]) {
        final model = PlayUrlModel.fromJson({flag: false})
          ..includeRestrictions(info)
          ..includeRestrictions({flag: 0});
        for (final ugc in [true, false]) {
          expect(
            model.canAccelerate(isUgc: ugc, episodesEnabled: true),
            isFalse,
          );
        }
      }
    }
  });
}
