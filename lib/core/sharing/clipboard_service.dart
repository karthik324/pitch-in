import 'package:flutter/services.dart';

abstract interface class ClipboardService {
  Future<void> copyText(String text);
}

class SystemClipboardService implements ClipboardService {
  const SystemClipboardService();

  @override
  Future<void> copyText(String text) =>
      Clipboard.setData(ClipboardData(text: text));
}
