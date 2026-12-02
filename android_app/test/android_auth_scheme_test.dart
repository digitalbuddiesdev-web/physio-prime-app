import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Android manifest handles the physioprime OAuth callback scheme', () {
    final manifest = File('android/app/src/main/AndroidManifest.xml').readAsStringSync();

    expect(manifest, contains('<data android:scheme="physioprime"'));
  });
}
