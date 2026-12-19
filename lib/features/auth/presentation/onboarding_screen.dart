import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/mcp/mock_swiggy_mcp_client.dart';
import '../../../core/theme/design_tokens.dart';
import '../domain/models/user_profile.dart';
import 'auth_controller.dart';

class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  final _phoneCtrl = TextEditingController(text: '9876543210');
  final _otpCtrl = TextEditingController(text: '1234');
  final _nameCtrl = TextEditingController(text: 'Aarav Mehta');

  UserRole _role = UserRole.student;
  bool _otpSent = false;
  bool _otpVerified = false;
  bool _saving = false;

  String _selectedAddressId = MockSwiggyMcpClient.defaultAddresses.first.id;
  DietaryPreference _diet = DietaryPreference.nonVeg;
  FitnessGoal _fitnessGoal = FitnessGoal.muscleGain;
  final Set<String> _allergies = {};
  String _selectedKitchenId = 'k_macrobox';

  static const _commonAllergies = [
    'Dairy',
    'Nuts',
    'Gluten',
    'Soy',
    'Egg',
    'Fish',
  ];

  @override
  void dispose() {
    _phoneCtrl.dispose();
    _otpCtrl.dispose();
    _nameCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() => _saving = true);
    await ref
        .read(authControllerProvider.notifier)
        .completeOnboarding(
          phone: _phoneCtrl.text.trim(),
          name: _nameCtrl.text.trim(),
          role: _role,
          addressId: _selectedAddressId,
          dietaryPreference: _diet,
          fitnessGoal: _fitnessGoal,
          allergies: _allergies.toList(),
          managedKitchenId: _selectedKitchenId,
        );
    if (!mounted) return;
    setState(() => _saving = false);
    context.go(_role == UserRole.student ? '/student/kitchens' : '/kitchen');
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final proteinAccent = isDark
        ? AppColors.proteinDarkAccent
        : AppColors.protein;

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          children: [
            Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: AppColors.primary,
                    borderRadius: BorderRadius.circular(AppRadius.sm),
                  ),
                  child: const Icon(
                    Icons.restaurant_menu_rounded,
                    color: Colors.white,
                    size: 24,
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Swiggy Stay',
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                    Text(
                      'Prepaid meal pass for campus life',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.lg),
            Text(
              'Predictable food spend, daily kitchen freshness.',
              style: Theme.of(context).textTheme.displaySmall,
            ),
            const SizedBox(height: 6),
            Text(
              'Pay once a month. Redeem Standard meals (1 credit) or '
              'High-Protein Low-Carb bowls (1.5 credits) with ₹0 at checkout.',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: AppSpacing.lg),
            Text('Continue as', style: Theme.of(context).textTheme.titleSmall),
            const SizedBox(height: AppSpacing.xs),
            SegmentedButton<UserRole>(
              segments: const [
                ButtonSegment(
                  value: UserRole.student,
                  label: Text('Student'),
                  icon: Icon(Icons.school_rounded),
                ),
                ButtonSegment(
                  value: UserRole.kitchen,
                  label: Text('Cloud Kitchen'),
                  icon: Icon(Icons.storefront_rounded),
                ),
              ],
              selected: {_role},
              onSelectionChanged: (s) => setState(() => _role = s.first),
            ),
            const SizedBox(height: AppSpacing.lg),
            TextField(
              controller: _nameCtrl,
              decoration: InputDecoration(
                labelText: _role == UserRole.student
                    ? 'Your name'
                    : 'Partner contact name',
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _phoneCtrl,
                    keyboardType: TextInputType.phone,
                    decoration: const InputDecoration(
                      labelText: 'Mobile number',
                      prefixText: '+91 ',
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.xs),
                OutlinedButton(
                  onPressed: () => setState(() => _otpSent = true),
                  child: Text(_otpSent ? 'Resend' : 'Get OTP'),
                ),
              ],
            ),
            if (_otpSent) ...[
              const SizedBox(height: AppSpacing.sm),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _otpCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'OTP (mock: 1234)',
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  FilledButton(
                    onPressed: () => setState(() => _otpVerified = true),
                    child: Text(_otpVerified ? 'Verified' : 'Verify'),
                  ),
                ],
              ),
            ],
            const SizedBox(height: AppSpacing.lg),
            if (_role == UserRole.student) ...[
              Text(
                'Select hostel / campus',
                style: Theme.of(context).textTheme.titleSmall,
              ),
              const SizedBox(height: AppSpacing.xs),
              DropdownButtonFormField<String>(
                initialValue: _selectedAddressId,
                items: MockSwiggyMcpClient.defaultAddresses
                    .map(
                      (a) => DropdownMenuItem(
                        value: a.id,
                        child: Text(
                          '${a.label} · ${a.campus}',
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    )
                    .toList(),
                onChanged: (v) {
                  if (v != null) setState(() => _selectedAddressId = v);
                },
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                'Dietary preference',
                style: Theme.of(context).textTheme.titleSmall,
              ),
              const SizedBox(height: AppSpacing.xs),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: DietaryPreference.values
                    .map(
                      (d) => ChoiceChip(
                        label: Text(d.label),
                        selected: _diet == d,
                        onSelected: (_) => setState(() => _diet = d),
                      ),
                    )
                    .toList(),
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                'Fitness goal (optional)',
                style: Theme.of(context).textTheme.titleSmall,
              ),
              const SizedBox(height: 2),
              Text(
                'Used only to highlight qualifying High-Protein Low-Carb meals.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: AppSpacing.xs),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: FitnessGoal.values
                    .map(
                      (g) => ChoiceChip(
                        label: Text(g.label),
                        selected: _fitnessGoal == g,
                        selectedColor: isDark
                            ? AppColors.proteinSoftDark
                            : AppColors.proteinSoftLight,
                        labelStyle: TextStyle(
                          color: _fitnessGoal == g ? proteinAccent : null,
                          fontWeight: FontWeight.w700,
                        ),
                        onSelected: (_) => setState(() => _fitnessGoal = g),
                      ),
                    )
                    .toList(),
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                'Allergies (optional)',
                style: Theme.of(context).textTheme.titleSmall,
              ),
              const SizedBox(height: AppSpacing.xs),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _commonAllergies
                    .map(
                      (allergy) => FilterChip(
                        label: Text(allergy),
                        selected: _allergies.contains(allergy),
                        onSelected: (selected) => setState(() {
                          if (selected) {
                            _allergies.add(allergy);
                          } else {
                            _allergies.remove(allergy);
                          }
                        }),
                      ),
                    )
                    .toList(),
              ),
            ] else ...[
              Text(
                'Select partner kitchen',
                style: Theme.of(context).textTheme.titleSmall,
              ),
              const SizedBox(height: AppSpacing.xs),
              DropdownButtonFormField<String>(
                initialValue: _selectedKitchenId,
                items: MockSwiggyMcpClient.seededKitchens
                    .map(
                      (k) => DropdownMenuItem(
                        value: k.id,
                        child: Text('${k.name} · ${k.area}'),
                      ),
                    )
                    .toList(),
                onChanged: (v) {
                  if (v != null) setState(() => _selectedKitchenId = v);
                },
              ),
              const SizedBox(height: AppSpacing.sm),
              Container(
                padding: const EdgeInsets.all(AppSpacing.md),
                decoration: BoxDecoration(
                  color: isDark
                      ? AppColors.proteinSoftDark
                      : AppColors.proteinSoftLight,
                  borderRadius: AppRadius.cardRadius,
                ),
                child: Text(
                  'Assured daily demand + separate AI forecasts for Standard and '
                  'High-Protein tiers (higher ₹185 payout per High-Protein meal).',
                  style: Theme.of(context).textTheme.bodySmall
                      ?.copyWith(color: proteinAccent),
                ),
              ),
            ],
            const SizedBox(height: AppSpacing.xl),
            FilledButton(
              onPressed: _saving ? null : _submit,
              child: Text(
                _saving
                    ? 'Setting up…'
                    : (_role == UserRole.student
                          ? 'Enter Swiggy Stay'
                          : 'Open Kitchen Portal'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
