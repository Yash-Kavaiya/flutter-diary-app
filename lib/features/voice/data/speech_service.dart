import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:speech_to_text/speech_recognition_result.dart';
import 'package:speech_to_text/speech_to_text.dart';

part 'speech_service.g.dart';

/// Live dictation with the phone's own recogniser (free tier).
///
/// The recogniser stops after pauses on Android and after about a minute on
/// iOS, so it suits short dictation. Long recordings with cloud transcription
/// are a premium feature for a later phase.
class SpeechService {
  SpeechService([SpeechToText? speech]) : _speech = speech ?? SpeechToText();

  final SpeechToText _speech;
  bool _ready = false;

  bool get isListening => _speech.isListening;

  Future<bool> init({void Function(String status)? onStatus}) async {
    if (_ready) return true;
    _ready = await _speech.initialize(onStatus: onStatus, onError: (_) {});
    return _ready;
  }

  Future<void> start({
    required void Function(String words, bool isFinal) onWords,
    String? localeId,
  }) async {
    if (!await init()) return;
    await _speech.listen(
      onResult: (SpeechRecognitionResult r) =>
          onWords(r.recognizedWords, r.finalResult),
      listenOptions: SpeechListenOptions(
        localeId: localeId,
        partialResults: true,
        listenMode: ListenMode.dictation,
      ),
    );
  }

  Future<void> stop() => _speech.stop();
}

@Riverpod(keepAlive: true)
SpeechService speechService(Ref ref) => SpeechService();
