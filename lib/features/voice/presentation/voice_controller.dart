import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/di/providers.dart';
import '../../../core/persistence/seed_data.dart';
import '../../auth/presentation/auth_controller.dart';
import '../../kitchens/presentation/kitchens_controller.dart';
import '../../meal_pass/presentation/pass_controller.dart';
import '../../orders/presentation/cart_controller.dart';
import '../../schedule/presentation/schedule_controller.dart';
import '../domain/services/voice_assistant_service.dart';

class VoiceUiState {
  const VoiceUiState({
    this.isListening = false,
    this.isProcessing = false,
    this.transcript = '',
    this.reply,
    this.sttUnavailable = false,
  });

  final bool isListening;
  final bool isProcessing;
  final String transcript;
  final VoiceReply? reply;
  final bool sttUnavailable;

  VoiceUiState copyWith({
    bool? isListening,
    bool? isProcessing,
    String? transcript,
    VoiceReply? reply,
    bool clearReply = false,
    bool? sttUnavailable,
  }) => VoiceUiState(
    isListening: isListening ?? this.isListening,
    isProcessing: isProcessing ?? this.isProcessing,
    transcript: transcript ?? this.transcript,
    reply: clearReply ? null : (reply ?? this.reply),
    sttUnavailable: sttUnavailable ?? this.sttUnavailable,
  );
}

class VoiceController extends StateNotifier<VoiceUiState> {
  VoiceController(this._ref) : super(const VoiceUiState());

  final Ref _ref;

  VoiceAssistantService get _service =>
      _ref.read(voiceAssistantServiceProvider);

  Future<void> beginListening() async {
    state = state.copyWith(isListening: true, clearReply: true, transcript: '');
    final ok = await _service.startListening(
      onResult: (words) {
        state = state.copyWith(transcript: words);
      },
    );
    if (!ok) {
      state = state.copyWith(isListening: false, sttUnavailable: true);
    }
  }

  Future<void> finishListeningAndSubmit() async {
    await _service.stopListening();
    state = state.copyWith(isListening: false);
    if (state.transcript.trim().isNotEmpty) {
      await submitText(state.transcript);
    }
  }

  Future<void> submitText(String text) async {
    final utterance = text.trim();
    if (utterance.isEmpty) return;

    state = state.copyWith(isProcessing: true, transcript: utterance);
    final user = _ref.read(authControllerProvider).valueOrNull;
    final addresses = _ref.read(addressesProvider).valueOrNull ?? const [];
    final addressId = user?.selectedAddressId ?? 'addr_hostel_b';
    final addressLabel =
        addresses.where((a) => a.id == addressId).firstOrNull?.label ??
        'Hostel Block B';
    final pass = _ref.read(passControllerProvider).valueOrNull?.pass;
    final scheduled =
        _ref.read(scheduleControllerProvider).valueOrNull?.meals ?? const [];

    final reply = await _service.handleUtterance(
      utterance: utterance,
      userId: user?.id ?? SeedData.demoUserId,
      addressId: addressId,
      addressLabel: addressLabel,
      pass: pass,
      scheduledMeals: scheduled,
    );

    state = state.copyWith(isProcessing: false, reply: reply);
    await _service.speak(reply.spokenText);
  }

  Future<void> confirmPendingAction() async {
    final action = state.reply?.onConfirm;
    if (action == null) return;
    state = state.copyWith(isProcessing: true);
    final resultReply = await action();
    state = state.copyWith(isProcessing: false, reply: resultReply);
    await _ref.read(passControllerProvider.notifier).refresh();
    _ref.invalidate(userOrdersProvider);
    _ref.invalidate(scheduleControllerProvider);
    await _service.speak(resultReply.spokenText);
  }

  void dismissReply() {
    state = const VoiceUiState();
  }
}

final voiceControllerProvider =
    StateNotifierProvider<VoiceController, VoiceUiState>(
      (ref) => VoiceController(ref),
    );
