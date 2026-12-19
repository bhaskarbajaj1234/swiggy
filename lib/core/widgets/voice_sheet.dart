import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/voice/domain/services/voice_assistant_service.dart';
import '../../features/voice/presentation/voice_controller.dart';
import '../theme/design_tokens.dart';
import 'credit_badge.dart';
import 'macro_chip.dart';
import 'tier_badge.dart';

/// In-app "Hey Stay" voice assistant sheet with press-and-hold mic button,
/// quick English/Hinglish prompts, text fallback, and explicit confirmation
/// before executing paid or destructive actions.
class VoiceSheet extends ConsumerStatefulWidget {
  const VoiceSheet({super.key});

  static Future<void> show(BuildContext context) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => const VoiceSheet(),
    );
  }

  @override
  ConsumerState<VoiceSheet> createState() => _VoiceSheetState();
}

class _VoiceSheetState extends ConsumerState<VoiceSheet> {
  final TextEditingController _input = TextEditingController();

  static const _quickPrompts = [
    'kitni meals bachi hain',
    'high protein lunch dikhao',
    'kal ka dinner high protein schedule karo',
    'order lunch from MacroBox',
    'show low carb options for dinner',
    'pause my pass this weekend',
  ];

  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(voiceControllerProvider);
    final controller = ref.read(voiceControllerProvider.notifier);
    final reply = state.reply;
    final viewInsets = MediaQuery.of(context).viewInsets;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.md,
        0,
        AppSpacing.md,
        AppSpacing.md + viewInsets.bottom,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: AppColors.primarySoftLight,
                    borderRadius: BorderRadius.circular(AppRadius.sm),
                  ),
                  child: const Icon(
                    Icons.graphic_eq_rounded,
                    color: AppColors.primary,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Hey Stay',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      Text(
                        'English & Hinglish meal assistant',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                if (reply != null)
                  IconButton(
                    tooltip: 'Clear reply',
                    onPressed: controller.dismissReply,
                    icon: const Icon(Icons.close_rounded),
                  ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            if (state.sttUnavailable)
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                child: Text(
                  'Mic unavailable on this device — use quick prompts or type below.',
                  style: Theme.of(context).textTheme.bodySmall
                      ?.copyWith(color: AppColors.warning),
                ),
              ),
            if (reply != null) ...[
              _ReplyCard(
                reply: reply,
                isProcessing: state.isProcessing,
                onConfirm: controller.confirmPendingAction,
                onCancel: controller.dismissReply,
              ),
              const SizedBox(height: AppSpacing.md),
            ],
            Center(
              child: GestureDetector(
                onLongPressStart: (_) => controller.beginListening(),
                onLongPressEnd: (_) => controller.finishListeningAndSubmit(),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  width: state.isListening ? 88 : 76,
                  height: state.isListening ? 88 : 76,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: state.isListening
                        ? AppColors.primaryPressed
                        : AppColors.primary,
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.primary.withValues(
                          alpha: state.isListening ? 0.45 : 0.25,
                        ),
                        blurRadius: state.isListening ? 24 : 14,
                        spreadRadius: state.isListening ? 4 : 0,
                      ),
                    ],
                  ),
                  child: state.isProcessing
                      ? const Center(
                          child: SizedBox(
                            width: 24,
                            height: 24,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.5,
                              color: Colors.white,
                            ),
                          ),
                        )
                      : Icon(
                          state.isListening
                              ? Icons.hearing_rounded
                              : Icons.mic_rounded,
                          color: Colors.white,
                          size: 32,
                        ),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              state.isListening
                  ? (state.transcript.isEmpty
                        ? 'Listening… release to send'
                        : state.transcript)
                  : 'Press & hold to speak, or tap a prompt',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: AppSpacing.md),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _quickPrompts
                  .map(
                    (prompt) => ActionChip(
                      label: Text(prompt, style: const TextStyle(fontSize: 12)),
                      onPressed: state.isProcessing
                          ? null
                          : () {
                              _input.text = prompt;
                              controller.submitText(prompt);
                            },
                    ),
                  )
                  .toList(),
            ),
            const SizedBox(height: AppSpacing.md),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _input,
                    textInputAction: TextInputAction.send,
                    decoration: const InputDecoration(
                      hintText: 'Ask Stay (e.g. high protein dinner kal)',
                    ),
                    onSubmitted: (value) {
                      controller.submitText(value);
                      _input.clear();
                    },
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filled(
                  onPressed: state.isProcessing
                      ? null
                      : () {
                          controller.submitText(_input.text);
                          _input.clear();
                        },
                  style: IconButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    minimumSize: const Size(48, 48),
                  ),
                  icon: const Icon(Icons.send_rounded, color: Colors.white),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _ReplyCard extends StatelessWidget {
  const _ReplyCard({
    required this.reply,
    required this.isProcessing,
    required this.onConfirm,
    required this.onCancel,
  });

  final VoiceReply reply;
  final bool isProcessing;
  final VoidCallback onConfirm;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    final isConfirm = reply.status == VoiceActionStatus.needsConfirmation;
    final isError = reply.status == VoiceActionStatus.error;
    final isDone = reply.status == VoiceActionStatus.completed;

    final borderColor = isError
        ? AppColors.danger
        : isDone
        ? AppColors.veg
        : isConfirm
        ? AppColors.primary
        : Theme.of(context).colorScheme.outline;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        borderRadius: AppRadius.cardRadius,
        border: Border.all(color: borderColor, width: isConfirm ? 1.5 : 1),
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(reply.spokenText, style: Theme.of(context).textTheme.bodyLarge),
          if (reply.matchedMeals.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.sm),
            ...reply.matchedMeals
                .take(3)
                .map(
                  (m) => Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Row(
                      children: [
                        TierBadge(tier: m.tier, compact: true),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            m.name,
                            style: Theme.of(context).textTheme.labelLarge,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (m.nutrition != null)
                          MacroChip(
                            label: 'P',
                            value: '${m.nutrition!.proteinGrams.toInt()}g',
                            emphasize: m.isHighProtein,
                          ),
                        const SizedBox(width: 6),
                        CreditBadge(halfUnits: m.creditHalfUnits, tier: m.tier),
                      ],
                    ),
                  ),
                ),
          ],
          if (isConfirm) ...[
            const SizedBox(height: AppSpacing.sm),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                OutlinedButton(
                  onPressed: isProcessing ? null : onCancel,
                  child: const Text('Cancel'),
                ),
                const SizedBox(width: 8),
                FilledButton(
                  onPressed: isProcessing ? null : onConfirm,
                  child: Text(reply.pendingActionLabel ?? 'Confirm'),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
