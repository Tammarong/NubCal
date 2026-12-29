import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../domain/models/profile.dart';
import '../../../domain/use_cases/maintenance_energy.dart';
import '../../core/format.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/wellness.dart';
import '../view_models/profile_view_model.dart';

class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  final _form = GlobalKey<FormState>();
  late final ProfileState _saved = ref.read(profileViewModelProvider);
  late final _stepTarget = TextEditingController(text: _saved.stepTarget);
  late final _calorieTarget = TextEditingController(text: _saved.calorieTarget);
  late final _weight = TextEditingController(text: _saved.weight);
  late final _height = TextEditingController(text: _saved.height);
  late final _age = TextEditingController(text: _saved.age);

  ProfileViewModel get _viewModel =>
      ref.read(profileViewModelProvider.notifier);

  @override
  void dispose() {
    _stepTarget.dispose();
    _calorieTarget.dispose();
    _weight.dispose();
    _height.dispose();
    _age.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    final messenger = ScaffoldMessenger.of(context);
    final isNew = ref.read(profileViewModelProvider).isNew;
    final saved = await _viewModel.save();
    if (saved && !isNew) {
      messenger.showSnackBar(const SnackBar(content: Text('Profile saved')));
    }
  }

  void _useEstimate(int estimate) {
    _calorieTarget.text = '$estimate';
    _viewModel.edit((form) => form.copyWith(calorieTarget: '$estimate'));
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Target filled in. Save your profile to apply it.'),
      ),
    );
  }

  DropdownButtonFormField<String> _dropdown(
    String label,
    String value,
    List<String> options,
    bool enabled,
    void Function(String) onChanged, {
    Map<String, String> explanations = const {},
  }) {
    return DropdownButtonFormField<String>(
      initialValue: value,
      decoration: InputDecoration(
        labelText: label,
        helperText: explanations[value],
        helperMaxLines: 6,
      ),
      isExpanded: true,
      // Lets explained options grow to fit their text.
      itemHeight: explanations.isEmpty ? kMinInteractiveDimension : null,
      selectedItemBuilder: (_) => [for (final option in options) Text(option)],
      items: [
        for (final option in options)
          DropdownMenuItem(
            value: option,
            child: switch (explanations[option]) {
              null => Text(option),
              final explanation => Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(option),
                    Text(
                      explanation,
                      style: Theme.of(
                        context,
                      ).textTheme.bodySmall?.copyWith(color: slate),
                    ),
                  ],
                ),
              ),
            },
          ),
      ],
      onChanged: enabled
          ? (option) {
              if (option != null) onChanged(option);
            }
          : null,
    );
  }

  Widget _number(
    TextEditingController controller,
    String label, {
    required bool enabled,
    required String? Function(String?) validator,
    required ProfileState Function(ProfileState form, String text) change,
    String? unit,
    bool decimal = false,
  }) => TextFormField(
    controller: controller,
    enabled: enabled,
    keyboardType: TextInputType.numberWithOptions(decimal: decimal),
    decoration: InputDecoration(labelText: label, suffixText: unit),
    validator: validator,
    onChanged: (text) => _viewModel.edit((form) => change(form, text)),
  );

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(profileViewModelProvider);
    final starting = state.isNew;
    final enabled = !state.isSaving;
    final estimate = state.maintenanceEstimate;
    return Form(
      key: _form,
      child: WellnessScrollPage(
        heading: WellnessHeading(
          starting ? 'Make it yours' : 'Profile',
          caption: starting
              ? 'Set a few goals before you start tracking.'
              : 'Manage your goals and preferences',
        ),
        children: [
          SurfaceCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Fitness goals',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 14),
                _dropdown(
                  'Goal',
                  state.goal,
                  profileGoals,
                  enabled,
                  (goal) =>
                      _viewModel.edit((form) => form.copyWith(goal: goal)),
                ),
                const SizedBox(height: 12),
                _dropdown(
                  'Activity level',
                  state.activity,
                  profileActivityLevels.keys.toList(),
                  enabled,
                  (activity) => _viewModel.edit(
                    (form) => form.copyWith(activity: activity),
                  ),
                  explanations: profileActivityLevels,
                ),
                const SizedBox(height: 20),
                _number(
                  _stepTarget,
                  'Daily step target',
                  enabled: enabled,
                  validator: ProfileState.validateStepTarget,
                  change: (form, text) => form.copyWith(stepTarget: text),
                ),
                const SizedBox(height: 12),
                _number(
                  _calorieTarget,
                  'Daily calorie target (optional)',
                  unit: 'kcal',
                  enabled: enabled,
                  validator: ProfileState.validateCalorieTarget,
                  change: (form, text) => form.copyWith(calorieTarget: text),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          SurfaceCard(
            child: _dropdown(
              'Dietary preference',
              state.foodPreference,
              foodPreferences,
              enabled,
              (option) => _viewModel.edit(
                (form) => form.copyWith(foodPreference: option),
              ),
            ),
          ),
          const SizedBox(height: 12),
          SurfaceCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Body measurements',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 6),
                const Text(
                  'Optional. For a maintenance estimate, enter all four '
                  'values. The estimate is for adults 19 and older outside '
                  'pregnancy and breastfeeding.',
                ),
                const SizedBox(height: 14),
                _number(
                  _weight,
                  'Weight',
                  unit: 'kg',
                  decimal: true,
                  enabled: enabled,
                  validator: ProfileState.validateWeight,
                  change: (form, text) => form.copyWith(weight: text),
                ),
                const SizedBox(height: 12),
                _number(
                  _height,
                  'Height',
                  unit: 'cm',
                  decimal: true,
                  enabled: enabled,
                  validator: ProfileState.validateHeight,
                  change: (form, text) => form.copyWith(height: text),
                ),
                const SizedBox(height: 12),
                _number(
                  _age,
                  'Age',
                  unit: 'years',
                  enabled: enabled,
                  validator: ProfileState.validateAge,
                  change: (form, text) => form.copyWith(age: text),
                ),
                const SizedBox(height: 12),
                _dropdown(
                  'Sex used for the estimate',
                  switch (state.energySex) {
                    EnergySex.female => 'Female',
                    EnergySex.male => 'Male',
                    null => 'Skip',
                  },
                  const ['Skip', 'Female', 'Male'],
                  enabled,
                  (option) => _viewModel.edit(
                    (form) => form.copyWith(
                      energySex: () => switch (option) {
                        'Female' => EnergySex.female,
                        'Male' => EnergySex.male,
                        _ => null,
                      },
                    ),
                  ),
                ),
                if (estimate != null) ...[
                  const SizedBox(height: 16),
                  Text(
                    'Estimated maintenance: '
                    '${formatNumber(context, estimate)} '
                    'kcal/day',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  OutlinedButton(
                    onPressed: enabled ? () => _useEstimate(estimate) : null,
                    child: const Text('Use as calorie target'),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 12),
          SurfaceCard(
            child: Material(
              type: MaterialType.transparency,
              child: SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Use profile with AI Coach'),
                subtitle: const Text(
                  'Send your goal, activity level, food preference and saved '
                  'calorie target to Gemini with Coach messages. Body '
                  'measurements stay on this device.',
                ),
                value: state.shareWithCoach,
                onChanged: enabled
                    ? (share) => _viewModel.edit(
                        (form) => form.copyWith(shareWithCoach: share),
                      )
                    : null,
              ),
            ),
          ),
          const SizedBox(height: 16),
          if (state.error != null)
            Text(
              state.error!,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          FilledButton(
            onPressed: enabled ? _save : null,
            child: Text(
              state.isSaving
                  ? 'Saving…'
                  : starting
                  ? 'Save and continue'
                  : 'Save profile',
            ),
          ),
        ],
      ),
    );
  }
}
