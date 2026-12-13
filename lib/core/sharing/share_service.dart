import 'dart:typed_data';

import 'package:share_plus/share_plus.dart';

/// Opens the system share sheet (WhatsApp is one tap from there).
abstract interface class ShareService {
  Future<void> shareText(String text);

  /// A PNG (e.g. the lineup card), with optional caption text.
  Future<void> shareImage(Uint8List png, {required String fileName});
}

class SystemShareService implements ShareService {
  const SystemShareService();

  @override
  Future<void> shareText(String text) =>
      SharePlus.instance.share(ShareParams(text: text));

  @override
  Future<void> shareImage(Uint8List png, {required String fileName}) =>
      SharePlus.instance.share(
        ShareParams(
          files: [XFile.fromData(png, mimeType: 'image/png', name: fileName)],
          fileNameOverrides: [fileName],
        ),
      );
}
