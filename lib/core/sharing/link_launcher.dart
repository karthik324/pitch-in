import 'package:url_launcher/url_launcher.dart';

/// Opens links outside the app: WhatsApp chats with a message already
/// written (PLAN.md §8: `wa.me/<number>?text=…`, no WhatsApp API; the
/// organizer taps send) and web pages.
abstract interface class LinkLauncher {
  /// False if nothing could open the link.
  Future<bool> openWhatsApp({required String phone, String? text});

  /// A web page (Terms, Privacy Policy) in the browser. False if it
  /// couldn't open.
  Future<bool> openUrl(Uri url);
}

class SystemLinkLauncher implements LinkLauncher {
  const SystemLinkLauncher();

  /// "+919876543210" → https://wa.me/919876543210?text=…
  static Uri whatsAppUri(String phone, {String? text}) => Uri.https(
    'wa.me',
    '/${phone.replaceAll(RegExp(r'[^0-9]'), '')}',
    text == null ? null : {'text': text},
  );

  @override
  Future<bool> openWhatsApp({required String phone, String? text}) async {
    try {
      return await launchUrl(
        whatsAppUri(phone, text: text),
        mode: LaunchMode.externalApplication,
      );
    } catch (_) {
      return false;
    }
  }

  @override
  Future<bool> openUrl(Uri url) async {
    try {
      return await launchUrl(url, mode: LaunchMode.externalApplication);
    } catch (_) {
      return false;
    }
  }
}
