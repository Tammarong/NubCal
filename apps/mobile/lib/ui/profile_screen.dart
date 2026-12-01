import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../application.dart';
import '../domain/maintenance_energy.dart';
import '../domain/models.dart';
import 'theme.dart';

class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({this.profile, super.key});

  final Profile? profile;

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  static const goals = [
    'Build a healthy routine',
    'Maintain my weight',
    'Get more active',
  ];
  static const preferences = [
    'No preference',
    'Vegetarian',
    'Vegan',
    'Pescatarian',
  ];

  final _form = GlobalKey<FormState>();
  late String _goal = widget.profile?.goal ?? goals.first;
  late String _activity = widget.profile?.activity ?? 'Lightly active';
  late String _preference = widget.profile?.foodPreference ?? preferences.first;
  late final _stepTarget = TextEditingController(
    text: '${widget.profile?.stepTarget ?? 7000}',
  );
  late final _calorieTarget = TextEditingController(
    text: widget.profile?.calorieTarget?.toString(),
  );
  late final _weight = TextEditingController(
    text: widget.profile?.weightKg?.toString(),
  );
  late final _height = TextEditingController(
    text: widget.profile?.heightCm?.toString(),
  );
  late final _age = TextEditingController(
    text: widget.profile?.ageYears?.toString(),
  );
  late EnergySex? _energySex = widget.profile?.energySex;
  late bool _shareProfileWithCoach =
      widget.profile?.shareProfileWithCoach ?? false;
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _stepTarget.dispose();
    _calorieTarget.dispose();
    _weight.dispose();
    _height.dispose();
    _age.dispose();
    super.dispose();
  }

  String? _positiveInt(String? value, {bool optional = false}) {
    final text = value?.trim() ?? '';
    if (text.isEmpty && optional) return null;
    final number = int.tryParse(text);
    return number != null && number > 0 && number <= 100000
        ? null
        : 'Enter a valid positive whole number.';
  }

  double? _measurement(String? value) =>
      double.tryParse((value ?? '').trim().replaceAll(',', '.'));

  String? _validateMeasurement(String? value, int min, int max) {
    if (value == null || value.trim().isEmpty) return null;
    final number = _measurement(value);
    return number != null && number.isFinite && number >= min && number <= max
        ? null
        : 'Enter a value from $min to $max.';
  }

  Future<void> _save() async {
    if (_saving || !_form.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await ref
          .read(repositoryProvider)
          .saveProfile(
            Profile(
              goal: _goal,
              activity: _activity,
              foodPreference: _preference,
              stepTarget: int.parse(_stepTarget.text.trim()),
              calorieTarget: int.tryParse(_calorieTarget.text.trim()),
              weightKg: _measurement(_weight.text),
              heightCm: _measurement(_height.text),
              ageYears: int.tryParse(_age.text.trim()),
              energySex: _energySex,
              shareProfileWithCoach: _shareProfileWithCoach,
            ),
          );
      if (!mounted) return;
      final messenger = ScaffoldMessenger.of(context);
      ref.invalidate(profileProvider);
      if (widget.profile != null) {
        messenger.showSnackBar(const SnackBar(content: Text('Profile saved')));
      }
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Could not save your profile. Try again.');
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  DropdownButtonFormField<String> _dropdown(
    String label,
    String value,
    List<String> options,
    void Function(String) onChanged,
  ) {
    return DropdownButtonFormField<String>(
      initialValue: value,
      decoration: InputDecoration(labelText: label),
      isExpanded: true,
      items: options
          .map((option) => DropdownMenuItem(value: option, child: Text(option)))
          .toList(),
      onChanged: _saving
          ? null
          : (option) {
              if (option != null) onChanged(option);
            },
    );
  }

  Widget _bodyMeasurement(
    TextEditingController controller,
    String label,
    String unit,
    int min,
    int max,
  ) => TextFormField(
    controller: controller,
    enabled: !_saving,
    keyboardType: const TextInputType.numberWithOptions(decimal: true),
    decoration: InputDecoration(labelText: label, suffixText: unit),
    validator: (value) => _validateMeasurement(value, min, max),
    onChanged: (_) => setState(() {}),
  );

  @override
  Widget build(BuildContext context) {
    final starting = widget.profile == null;
    final estimate = estimateMaintenanceCalories(
      sex: _energySex,
      ageYears: int.tryParse(_age.text.trim()),
      heightCm: _measurement(_height.text),
      weightKg: _measurement(_weight.text),
      activity: _activity,
    );
    return Form(
      key: _form,
      child: WellnessScrollPage(
        heading: WellnessHeading(
          starting ? 'Make it yours' : 'Profile',
          icon: starting ? Icons.spa_rounded : Icons.person_outline_rounded,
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
                _dropdown('Goal', _goal, goals, (option) => _goal = option),
                const SizedBox(height: 12),
                _dropdown(
                  'Activity level',
                  _activity,
                  profileActivityLevels,
                  (option) => setState(() => _activity = option),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _stepTarget,
                  enabled: !_saving,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Daily step target',
                  ),
                  validator: _positiveInt,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _calorieTarget,
                  enabled: !_saving,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Daily calorie target (optional)',
                    suffixText: 'kcal',
                  ),
                  validator: (value) => _positiveInt(value, optional: true),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          SurfaceCard(
            child: _dropdown(
              'Dietary preference',
              _preference,
              preferences,
              (option) => _preference = option,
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
                _bodyMeasurement(_weight, 'Weight', 'kg', 20, 500),
                const SizedBox(height: 12),
                _bodyMeasurement(_height, 'Height', 'cm', 80, 260),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _age,
                  enabled: !_saving,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Age',
                    suffixText: 'years',
                  ),
                  validator: (value) {
                    final text = value?.trim() ?? '';
                    if (text.isEmpty) return null;
                    final age = int.tryParse(text);
                    return age != null && age >= 1 && age <= 120
                        ? null
                        : 'Enter a whole number from 1 to 120.';
                  },
                  onChanged: (_) => setState(() {}),
                ),
                const SizedBox(height: 12),
                _dropdown(
                  'Sex used for the estimate',
                  switch (_energySex) {
                    EnergySex.female => 'Female',
                    EnergySex.male => 'Male',
                    null => 'Skip',
                  },
                  const ['Skip', 'Female', 'Male'],
                  (option) => setState(() {
                    _energySex = switch (option) {
                      'Female' => EnergySex.female,
                      'Male' => EnergySex.male,
                      _ => null,
                    };
                  }),
                ),
                if (estimate != null) ...[
                  const SizedBox(height: 16),
                  Text(
                    'Estimated maintenance: '
                    '${MaterialLocalizations.of(context).formatDecimal(estimate)} '
                    'kcal/day',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  OutlinedButton(
                    onPressed: _saving
                        ? null
                        : () {
                            _calorieTarget.text = estimate.toString();
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'Target filled in. Save your profile to apply it.',
                                ),
                              ),
                            );
                          },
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
                value: _shareProfileWithCoach,
                onChanged: _saving
                    ? null
                    : (value) => setState(() => _shareProfileWithCoach = value),
              ),
            ),
          ),
          const SizedBox(height: 16),
          if (_error != null)
            Text(
              _error!,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          FilledButton(
            onPressed: _saving ? null : _save,
            child: Text(
              _saving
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
