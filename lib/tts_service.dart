import 'package:flutter_tts/flutter_tts.dart';

import 'i18n.dart';

/// Thin wrapper around Android text-to-speech, in Filipino or English.
class Narrator {
  Narrator._();
  static final Narrator instance = Narrator._();

  final FlutterTts _tts = FlutterTts();
  bool _ready = false;
  AppLang? _voiceLang;

  static const Map<AppLang, List<String>> _voiceCodes = {
    AppLang.fil: ['fil-PH', 'tl-PH'],
    AppLang.en: ['en-PH', 'en-US', 'en-GB'],
  };

  Future<void> _init() async {
    if (_ready) return;
    _ready = true;
    try {
      // Make speak() complete only when the speech has finished.
      await _tts.awaitSpeakCompletion(true);
      await _tts.setSpeechRate(0.42);
    } catch (_) {
      // Fall back to the phone's default settings.
    }
  }

  Future<void> _useLanguage(AppLang lang) async {
    if (_voiceLang == lang) return;
    _voiceLang = lang;
    try {
      for (final code in _voiceCodes[lang]!) {
        final r = await _tts.setLanguage(code);
        if (r == 1) break;
      }
    } catch (_) {
      // Fall back to the phone's default voice.
    }
  }

  /// Speaks [text] in [lang]. Returns false if speech could not be started.
  Future<bool> speak(String text, AppLang lang) async {
    await _init();
    await _useLanguage(lang);
    try {
      final r = await _tts.speak(text);
      return r == 1;
    } catch (_) {
      return false;
    }
  }

  Future<void> stop() async {
    try {
      await _tts.stop();
    } catch (_) {}
  }
}
