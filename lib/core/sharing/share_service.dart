import 'package:share_plus/share_plus.dart';

/// Opens the system share sheet (WhatsApp is one tap from there).
abstract interface class ShareService {
  Future<void> shareText(String text);
}

class SystemShareService implements ShareService {
  const SystemShareService();

  @override
  Future<void> shareText(String text) =>
      SharePlus.instance.share(ShareParams(text: text));
}
