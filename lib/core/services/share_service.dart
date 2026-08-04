import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';

/// Builds and hands off the app's shareable text.
///
/// Everything shared ends with the app's name: a verse forwarded to a
/// WhatsApp group is the one place the app introduces itself to people who
/// don't have it, so the signature is part of the format rather than an
/// afterthought left to each caller.
abstract final class ShareService {
  static const appName = 'Vivo Manantial';

  /// Composes the shared block: an optional [heading], the [body] in quotes
  /// when it carries a [reference], the citation, and the signature.
  static String compose({
    required String body,
    String? reference,
    String? heading,
  }) {
    final buffer = StringBuffer();
    if (heading != null && heading.isNotEmpty) {
      buffer.writeln(heading);
      buffer.writeln();
    }

    buffer.writeln(reference == null ? body : '«$body»');
    if (reference != null && reference.isNotEmpty) {
      buffer.writeln('— $reference');
    }

    buffer.writeln();
    buffer.write(appName);
    return buffer.toString();
  }

  static Future<void> share(String text, {String? subject}) {
    return SharePlus.instance.share(ShareParams(text: text, subject: subject));
  }

  static Future<void> copy(String text) {
    return Clipboard.setData(ClipboardData(text: text));
  }
}
