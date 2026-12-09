import 'package:flutter_tts/flutter_tts.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'tts_service.g.dart';

/// Reads entries aloud with the phone's installed voices.
class TtsService {
  TtsService([FlutterTts? tts]) : _tts = tts ?? FlutterTts();

  final FlutterTts _tts;

  Future<void> speak(String text, {String? language, double rate = 0.5}) async {
    if (text.trim().isEmpty) return;
    if (language != null) await _tts.setLanguage(language);
    await _tts.setSpeechRate(rate);
    await _tts.speak(text);
  }

  Future<void> stop() => _tts.stop();
}

@Riverpod(keepAlive: true)
TtsService ttsService(Ref ref) {
  final service = TtsService();
  ref.onDispose(service.stop);
  return service;
}
