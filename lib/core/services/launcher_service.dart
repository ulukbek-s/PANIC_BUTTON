import 'package:url_launcher/url_launcher.dart';

import '../../models/emergency_contact.dart';

/// Opens messaging apps via deep links. User presses Send; no automatic sending.
class LauncherService {
  /// Encode message for URL (query params). Required for spaces and Cyrillic — otherwise the link can break.
  static String encodeMessage(String text) {
    return Uri.encodeComponent(text);
  }

  /// Build and open the appropriate app based on [method] and contact data.
  /// Checks [canLaunchUrl] and retries once to improve reliability (system intent resolution can be slow).
  /// Returns error message if something fails (e.g. app not installed).
  Future<String?> openMessagingApp({
    required CommunicationMethod method,
    required String body,
    String? phoneNumber,
    String? whatsappNumber,
    String? telegramUsername,
    String? email,
  }) async {
    final uri = _buildUri(method, body: body, phone: phoneNumber, whatsapp: whatsappNumber, telegram: telegramUsername, email: email);
    if (uri == null) {
      return 'Missing contact for ${method.displayName}. Please set it in Settings.';
    }

    const delay = Duration(milliseconds: 500);

    for (int attempt = 0; attempt < 2; attempt++) {
      bool canLaunch = false;
      try {
        canLaunch = await canLaunchUrl(uri);
      } catch (_) {}

      if (canLaunch) {
        try {
          await launchUrl(uri, mode: LaunchMode.externalApplication);
          return null;
        } catch (_) {
          if (attempt == 0) await Future<void>.delayed(delay);
          continue;
        }
      }

      if (attempt == 0) await Future<void>.delayed(delay);
    }

    return 'Cannot open ${method.displayName}. Install the app or set it as default and try again.';
  }

  Uri? _buildUri(CommunicationMethod method, {required String body, String? phone, String? whatsapp, String? telegram, String? email}) {
    final encoded = encodeMessage(body);
    switch (method) {
      case CommunicationMethod.sms:
        if (phone == null || phone.trim().isEmpty) return null;
        final number = phone.replaceAll(RegExp(r'[\s\-\(\)]'), '');
        return Uri.parse('sms:$number?body=$encoded');
      case CommunicationMethod.whatsapp:
        if (whatsapp == null || whatsapp.trim().isEmpty) return null;
        final number = whatsapp.replaceAll(RegExp(r'[\s\-\(\)]'), '').replaceFirst(RegExp(r'^\+'), '');
        return Uri.parse('https://wa.me/$number?text=$encoded');
      case CommunicationMethod.telegram:
        if (telegram == null || telegram.trim().isEmpty) return null;
        final user = telegram.startsWith('@') ? telegram.substring(1) : telegram;
        return Uri.parse('https://t.me/$user?text=$encoded');
      case CommunicationMethod.email:
        if (email == null || email.trim().isEmpty) return null;
        return Uri.parse('mailto:$email?subject=${encodeMessage('SOS')}&body=$encoded');
    }
  }
}
