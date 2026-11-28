import 'package:classync/update/app_update.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('isNewer compares x.y.z numerically', () {
    expect(isNewer('1.4.0', '1.3.0'), isTrue);
    expect(isNewer('1.10.0', '1.9.9'), isTrue);
    expect(isNewer('2.0', '1.9.9'), isTrue);
    expect(isNewer('1.3.0', '1.3.0'), isFalse);
    expect(isNewer('1.2.9', '1.3.0'), isFalse);
    expect(isNewer('1.3.0', '1.3.0+4'), isFalse);
  });

  test('parseRelease picks the APK and strips the v', () {
    final info = parseRelease({
      'tag_name': 'v1.4.0',
      'body': 'notes',
      'assets': [
        {'name': 'notes.txt', 'browser_download_url': 'x'},
        {'name': 'ClasSync-v1.4.0.apk', 'browser_download_url': 'https://a/b.apk'},
      ],
    })!;
    expect(info.version, '1.4.0');
    expect(info.notes, 'notes');
    expect(info.apkUrl, 'https://a/b.apk');
  });

  test('a release without an APK offers nothing', () {
    expect(parseRelease({'tag_name': 'v1.4.0', 'assets': []}), isNull);
  });

  test('notesLines turns release markdown into plain lines', () {
    final lines = notesLines(
      '### Added\n\n- **In-app** updates for `apk` (7a7a96b, 4acc49d)\nPlain line\n',
    );
    expect(lines, [
      (text: 'Added', heading: true, bullet: false),
      (text: 'In-app updates for apk', heading: false, bullet: true),
      (text: 'Plain line', heading: false, bullet: false),
    ]);
  });
}
