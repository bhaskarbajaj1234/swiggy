import '../models/voice_intent.dart';

/// Abstraction allowing a rule-based parser today and an LLM parser later
/// without changing the voice assistant UI or orchestration service.
abstract interface class IntentParser {
  VoiceIntent parse(String utterance);
}
