import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/meal_tiers.dart';
import '../../../core/theme/design_tokens.dart';
import '../../kitchens/domain/models/kitchen.dart';
import '../../kitchens/domain/models/nutrition_info.dart';
import 'kitchen_portal_controller.dart';

/// Menu item editor enforcing High-Protein Low-Carb thresholds and tier price caps.
class KitchenMenuEditorSheet extends ConsumerStatefulWidget {
  const KitchenMenuEditorSheet({super.key, required this.item});

  final MenuItem item;

  static Future<void> show(BuildContext context, MenuItem item) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => KitchenMenuEditorSheet(item: item),
    );
  }

  @override
  ConsumerState<KitchenMenuEditorSheet> createState() =>
      _KitchenMenuEditorSheetState();
}

class _KitchenMenuEditorSheetState
    extends ConsumerState<KitchenMenuEditorSheet> {
  late final TextEditingController _priceCtrl;
  late final TextEditingController _capCtrl;
  late final TextEditingController _proteinCtrl;
  late final TextEditingController _carbsCtrl;
  late final TextEditingController _fatCtrl;
  late final TextEditingController _calCtrl;
  late MealTier _tier;
  String? _errorText;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final n = widget.item.nutrition;
    _tier = widget.item.tier;
    _priceCtrl = TextEditingController(text: '${widget.item.priceInr}');
    _capCtrl = TextEditingController(text: '${widget.item.availableQty}');
    _proteinCtrl = TextEditingController(
      text: n != null ? n.proteinGrams.toStringAsFixed(0) : '18',
    );
    _carbsCtrl = TextEditingController(
      text: n != null ? n.carbsGrams.toStringAsFixed(0) : '45',
    );
    _fatCtrl = TextEditingController(
      text: n != null ? n.fatGrams.toStringAsFixed(0) : '12',
    );
    _calCtrl = TextEditingController(text: n != null ? '${n.calories}' : '380');
  }

  @override
  void dispose() {
    _priceCtrl.dispose();
    _capCtrl.dispose();
    _proteinCtrl.dispose();
    _carbsCtrl.dispose();
    _fatCtrl.dispose();
    _calCtrl.dispose();
    super.dispose();
  }

  String? _liveValidationMessage() {
    final protein = double.tryParse(_proteinCtrl.text) ?? 0;
    final carbs = double.tryParse(_carbsCtrl.text) ?? 0;
    final price = int.tryParse(_priceCtrl.text) ?? 0;
    if (_tier == MealTier.highProtein) {
      final violation = MealTierRules.highProteinViolation(
        proteinGrams: protein,
        carbsGrams: carbs,
      );
      if (violation != null) return violation;
    }
    final cap = MealTierRules.configFor(_tier).priceCapInr;
    if (price > cap) {
      return 'Price ₹$price exceeds ${MealTierRules.configFor(_tier).label} cap of ₹$cap.';
    }
    return null;
  }

  Future<void> _save() async {
    final validation = _liveValidationMessage();
    if (validation != null) {
      setState(() => _errorText = validation);
      return;
    }
    setState(() {
      _saving = true;
      _errorText = null;
    });

    final nutrition = NutritionInfo(
      proteinGrams: double.tryParse(_proteinCtrl.text) ?? 0,
      carbsGrams: double.tryParse(_carbsCtrl.text) ?? 0,
      fatGrams: double.tryParse(_fatCtrl.text) ?? 0,
      calories: int.tryParse(_calCtrl.text) ?? 0,
      claimedTier: _tier,
    );
    final res = await ref
        .read(kitchenPortalActionsProvider)
        .updateMenuItem(
          item: widget.item,
          priceInr: int.tryParse(_priceCtrl.text) ?? widget.item.priceInr,
          dailyCap: int.tryParse(_capCtrl.text) ?? widget.item.availableQty,
          nutrition: nutrition,
        );

    if (!mounted) return;
    setState(() => _saving = false);
    res.fold(
      onSuccess: (_) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Updated ${widget.item.name} macros & tier.')),
        );
      },
      onFailure: (f) => setState(() => _errorText = f.message),
    );
  }

  @override
  Widget build(BuildContext context) {
    final viewInsets = MediaQuery.of(context).viewInsets;
    final priceCap = MealTierRules.configFor(_tier).priceCapInr;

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
            Text(
              widget.item.name,
              style: Theme.of(context).textTheme.titleLarge,
            ),
            Text(
              'High-Protein requires ≥ ${MealTierRules.highProteinMinGrams.toInt()}g protein '
              'and ≤ ${MealTierRules.highProteinMaxCarbsGrams.toInt()}g carbs.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: AppSpacing.md),
            SegmentedButton<MealTier>(
              segments: const [
                ButtonSegment(
                  value: MealTier.standard,
                  label: Text('Standard (≤₹150)'),
                ),
                ButtonSegment(
                  value: MealTier.highProtein,
                  label: Text('High-Protein (≤₹220)'),
                ),
              ],
              selected: {_tier},
              onSelectionChanged: (s) => setState(() {
                _tier = s.first;
                _errorText = _liveValidationMessage();
              }),
            ),
            const SizedBox(height: AppSpacing.sm),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _priceCtrl,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: 'Price (max ₹$priceCap)',
                    ),
                    onChanged: (_) =>
                        setState(() => _errorText = _liveValidationMessage()),
                  ),
                ),
                const SizedBox(width: AppSpacing.xs),
                Expanded(
                  child: TextField(
                    controller: _capCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Daily qty cap',
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _proteinCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Protein (g)'),
                    onChanged: (_) =>
                        setState(() => _errorText = _liveValidationMessage()),
                  ),
                ),
                const SizedBox(width: AppSpacing.xs),
                Expanded(
                  child: TextField(
                    controller: _carbsCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Carbs (g)'),
                    onChanged: (_) =>
                        setState(() => _errorText = _liveValidationMessage()),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _fatCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Fat (g)'),
                  ),
                ),
                const SizedBox(width: AppSpacing.xs),
                Expanded(
                  child: TextField(
                    controller: _calCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Calories'),
                  ),
                ),
              ],
            ),
            if (_errorText != null) ...[
              const SizedBox(height: AppSpacing.sm),
              Container(
                padding: const EdgeInsets.all(AppSpacing.sm),
                decoration: BoxDecoration(
                  color: AppColors.dangerSoftLight,
                  borderRadius: BorderRadius.circular(AppRadius.sm),
                ),
                child: Text(
                  _errorText!,
                  style: const TextStyle(
                    color: AppColors.danger,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
            const SizedBox(height: AppSpacing.md),
            FilledButton(
              onPressed: _saving ? null : _save,
              child: Text(_saving ? 'Validating & saving…' : 'Save menu item'),
            ),
          ],
        ),
      ),
    );
  }
}
