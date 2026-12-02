import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Jitsi dropbox_app_key resolves to a real string resource and is preserved from shrinking', () {
    final strings = File('android/app/src/main/res/values/strings.xml').readAsStringSync();
    final match = RegExp(r'<string name="dropbox_app_key">(.*?)</string>').firstMatch(strings);

    expect(match, isNotNull);
    expect(match!.group(1)!.trim(), isNotEmpty);

    // Verify keep.xml guarantees resource shrinker retains dropbox_app_key
    final keepFile = File('android/app/src/main/res/raw/keep.xml');
    expect(keepFile.existsSync(), isTrue);
    expect(keepFile.readAsStringSync(), contains('@string/dropbox_app_key'));

    // Verify build.gradle.kts sets isShrinkResources = false
    final gradle = File('android/app/build.gradle.kts').readAsStringSync();
    expect(gradle, contains('isShrinkResources = false'));

    // Verify ProGuard rules retain Jitsi Meet SDK
    final proguard = File('android/app/proguard-rules.pro').readAsStringSync();
    expect(proguard, contains('-keep class org.jitsi.meet.sdk.**'));
  });
}
