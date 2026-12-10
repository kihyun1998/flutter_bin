import 'dart:io';

import 'package:test/test.dart';

String bundleFromBytes(List<int> bytes) {
  final tmp = Directory.systemTemp.createTempSync('flutter_bin_macos');
  addTearDown(() => tmp.deleteSync(recursive: true));
  final bundle = '${tmp.path}/App.app';
  Directory('$bundle/Contents').createSync(recursive: true);
  File('$bundle/Contents/Info.plist').writeAsBytesSync(bytes);
  return bundle;
}

String bundleFrom(String fixture) =>
    bundleFromBytes(File('test/macos/fixtures/$fixture').readAsBytesSync());
