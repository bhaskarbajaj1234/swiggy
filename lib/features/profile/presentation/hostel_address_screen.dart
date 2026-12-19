import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/di/providers.dart';
import '../../../core/theme/design_tokens.dart';
import '../../../core/widgets/error_state.dart';
import '../../../core/widgets/skeleton_loader.dart';
import '../../auth/domain/models/user_profile.dart';
import '../../auth/presentation/auth_controller.dart';
import '../../kitchens/presentation/kitchens_controller.dart';

class HostelAddressScreen extends ConsumerWidget {
  const HostelAddressScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authControllerProvider).valueOrNull;
    final addressesAsync = ref.watch(addressesProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Hostel Addresses')),
      body: addressesAsync.when(
        loading: () => const SkeletonList(itemCount: 3, itemHeight: 88),
        error: (e, _) => ErrorState(
          message: e.toString(),
          onRetry: () => ref.invalidate(addressesProvider),
        ),
        data: (addresses) => ListView.separated(
          padding: const EdgeInsets.all(AppSpacing.screenPadding),
          itemCount: addresses.length,
          separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.sm),
          itemBuilder: (context, index) {
            final a = addresses[index];
            final selected = a.id == user?.selectedAddressId;
            return Card(
              shape: RoundedRectangleBorder(
                borderRadius: AppRadius.cardRadius,
                side: BorderSide(
                  color: selected
                      ? AppColors.primary
                      : Theme.of(context).colorScheme.outline,
                  width: selected ? 1.5 : 1,
                ),
              ),
              child: ListTile(
                leading: Icon(
                  selected
                      ? Icons.radio_button_checked_rounded
                      : Icons.radio_button_off_rounded,
                  color: selected ? AppColors.primary : null,
                ),
                title: Text(a.label),
                subtitle: Text('${a.line1}\n${a.campus}'),
                isThreeLine: true,
                onTap: () async {
                  if (user == null) return;
                  await ref
                      .read(authControllerProvider.notifier)
                      .updateProfile(user.copyWith(selectedAddressId: a.id));
                  ref.invalidate(kitchensProvider);
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Switched hostel to ${a.label}.')),
                    );
                  }
                },
              ),
            );
          },
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _addHostelDialog(context, ref),
        icon: const Icon(Icons.add_location_alt_outlined),
        label: const Text('Add hostel'),
      ),
    );
  }

  Future<void> _addHostelDialog(BuildContext context, WidgetRef ref) async {
    final labelCtrl = TextEditingController();
    final lineCtrl = TextEditingController();
    final campusCtrl = TextEditingController(text: 'HSR Tech Campus');
    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Add hostel / PG'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: labelCtrl,
              decoration: const InputDecoration(
                labelText: 'Label (e.g. Block C)',
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: lineCtrl,
              decoration: const InputDecoration(
                labelText: 'Room / street line',
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: campusCtrl,
              decoration: const InputDecoration(labelText: 'Campus'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (saved == true && labelCtrl.text.trim().isNotEmpty) {
      await ref
          .read(kitchenRepositoryProvider)
          .saveAddress(
            HostelAddress(
              id: 'addr_${DateTime.now().millisecondsSinceEpoch}',
              label: labelCtrl.text.trim(),
              line1: lineCtrl.text.trim(),
              hostelName: labelCtrl.text.trim(),
              campus: campusCtrl.text.trim(),
              latitude: 12.914,
              longitude: 77.645,
            ),
            isNew: true,
          );
      ref.invalidate(addressesProvider);
    }
    labelCtrl.dispose();
    lineCtrl.dispose();
    campusCtrl.dispose();
  }
}
