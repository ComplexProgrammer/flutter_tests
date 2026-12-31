import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_tests/core/app_state.dart';
import 'package:flutter_tests/core/l10n.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

const kTelegramUrl = 'https://t.me/schooltestsuzb';
const kFeedbackEmail = 'complexprogrammer@mail.ru';
const kPrivacyUrl = 'https://complexprogrammer.uz/privacy/maktab-testlari/';
const kStoreUrl =
    'https://play.google.com/store/apps/details?id=schooltests.complexprogrammer.uz';

/// Sound effects and haptics, respecting the user's settings.
class Sfx {
  static final _players = <String, AudioPlayer>{};

  static Future<void> _play(String name) async {
    if (!AppState.instance.sound) return;
    try {
      final player = _players.putIfAbsent(
        name,
        () => AudioPlayer()..setReleaseMode(ReleaseMode.stop),
      );
      await player.stop();
      await player.play(AssetSource('raw/$name.mp3'));
    } catch (e) {
      debugPrint('Sound error: $e');
    }
  }

  static void tap() {
    if (AppState.instance.haptics) HapticFeedback.selectionClick();
  }

  static void right() {
    _play('right');
    if (AppState.instance.haptics) HapticFeedback.lightImpact();
  }

  static void wrong() {
    _play('wrong');
    if (AppState.instance.haptics) HapticFeedback.heavyImpact();
  }
}

Future<void> shareText(String text) =>
    SharePlus.instance.share(ShareParams(text: text));

Future<void> openLink(BuildContext context, String url) async {
  var ok = false;
  try {
    ok = await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
  } catch (_) {}
  if (!ok && context.mounted) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(context.tr('err_open_link'))));
  }
}

Future<void> sendEmail(BuildContext context, String subject, String body) =>
    openLink(
      context,
      'mailto:$kFeedbackEmail?subject=${Uri.encodeComponent(subject)}'
      '&body=${Uri.encodeComponent(body)}',
    );
