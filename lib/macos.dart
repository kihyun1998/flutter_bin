/// Reads values from a macOS app bundle's `Info.plist` that have no place in
/// the cross-platform [BinaryFileMetadata] of
/// `package:flutter_bin/flutter_bin.dart`.
///
/// Parsing is pure Dart, so it runs on any host.
library;

import 'models/binary_file_metadata.dart';

export 'src/macos/info_plist_reader.dart' show readBundleIdentifier;
