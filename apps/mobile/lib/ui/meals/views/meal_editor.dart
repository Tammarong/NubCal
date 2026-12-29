import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../domain/models/local_id.dart';
import '../../../domain/models/meal.dart';
import '../../core/format.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/wellness.dart';
import '../meal_start.dart';
import '../view_models/meal_editor_view_model.dart';

class MealEditor extends ConsumerStatefulWidget {
  const MealEditor({required this.start, super.key});

  final MealStart start;

  @override
  ConsumerState<MealEditor> createState() => _MealEditorState();
}

class _MealEditorState extends ConsumerState<MealEditor> {
  final _form = GlobalKey<FormState>();
  late final _provider = mealEditorViewModelProvider(newLocalId());

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(_begin());
    });
  }

  /// Applies what the user already chose on the way here.
  Future<void> _begin() async {
    final start = widget.start;
    final viewModel = ref.read(_provider.notifier);
    if (start.type case final type?) viewModel.setType(type);
    if (start.copyOf case final meal?) return viewModel.copyMeal(meal);
    if (start.photo case final photo?) return viewModel.usePhoto(photo);
    return switch (start.method) {
      MealMethod.camera => viewModel.takePhoto(),
      MealMethod.gallery => viewModel.chooseFromGallery(),
      MealMethod.text => null,
    };
  }

  Future<void> _save() async {
    _form.currentState!.validate();
    final xp = await ref.read(_provider.notifier).save(widget.start.day);
    if (!mounted || xp == null) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(xp > 0 ? 'Meal saved · +$xp XP' : 'Meal saved')),
    );
    context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(_provider);
    final viewModel = ref.read(_provider.notifier);
    final enabled = !state.isWorking;
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.start.usesPhoto ? 'Scan a Meal' : 'Log a Meal'),
      ),
      body: SizedBox.expand(
        child: SafeArea(
          child: ContentRail(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: Form(
                    key: _form,
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                      children: [
                        if (widget.start.usesPhoto) ...[
                          _PhotoCard(
                            photo: state.photo,
                            usesSampleAi: state.usesSampleAi,
                            onCamera: enabled ? viewModel.takePhoto : null,
                            onGallery: enabled
                                ? viewModel.chooseFromGallery
                                : null,
                            onSample: enabled ? viewModel.trySample : null,
                          ),
                          const SizedBox(height: 12),
                        ],
                        if (state.isWorking) const LinearProgressIndicator(),
                        DropdownButtonFormField<String>(
                          key: ValueKey(state.type),
                          isExpanded: true,
                          initialValue: state.type,
                          decoration: const InputDecoration(labelText: 'Meal'),
                          items: [
                            for (final type in mealTypes)
                              DropdownMenuItem(value: type, child: Text(type)),
                          ],
                          onChanged: enabled
                              ? (type) {
                                  if (type != null) viewModel.setType(type);
                                }
                              : null,
                        ),
                        const SizedBox(height: 12),
                        for (final (index, food) in state.foods.indexed)
                          Padding(
                            key: ValueKey(food.id),
                            padding: const EdgeInsets.only(bottom: 10),
                            child: _FoodCard(
                              number: index + 1,
                              food: food,
                              catalog: state.catalog,
                              enabled: enabled,
                              viewModel: viewModel,
                              onRemove: state.foods.length > 1
                                  ? () => viewModel.removeFood(food.id)
                                  : null,
                            ),
                          ),
                        if (state.canAddFood)
                          OutlinedButton.icon(
                            onPressed: enabled ? viewModel.addFood : null,
                            icon: const Icon(Icons.add),
                            label: const Text('Add food'),
                          ),
                      ],
                    ),
                  ),
                ),
                _MealReviewBar(
                  total: state.totalKcal,
                  error: state.error,
                  onSave: enabled ? _save : null,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PhotoCard extends StatelessWidget {
  const _PhotoCard({
    required this.photo,
    required this.usesSampleAi,
    required this.onCamera,
    required this.onGallery,
    required this.onSample,
  });

  final Uint8List? photo;
  final bool usesSampleAi;
  final VoidCallback? onCamera;
  final VoidCallback? onGallery;
  final VoidCallback? onSample;

  @override
  Widget build(BuildContext context) => SurfaceCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (photo != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(18),
              child: Image.memory(
                photo!,
                height: 150,
                fit: BoxFit.cover,
                semanticLabel: 'Selected meal photo',
              ),
            ),
          ),
        Text(
          usesSampleAi ? 'Sample analysis' : 'Add a food photo',
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: 8),
        const Text(
          'Review foods and portions before saving.',
          style: TextStyle(color: slate),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 6,
          children: [
            FilledButton.tonalIcon(
              onPressed: onCamera,
              icon: const Icon(Icons.photo_camera_outlined),
              label: const Text('Camera'),
            ),
            OutlinedButton.icon(
              onPressed: onGallery,
              icon: const Icon(Icons.photo_library_outlined),
              label: const Text('Gallery'),
            ),
            if (usesSampleAi)
              TextButton(
                onPressed: onSample,
                child: const Text('Try sample meal'),
              ),
          ],
        ),
      ],
    ),
  );
}

/// Owns the text controllers for one food. Its key is the draft ID, which
/// changes when the app fills in the fields, so the controllers start afresh.
class _FoodCard extends StatefulWidget {
  const _FoodCard({
    required this.number,
    required this.food,
    required this.catalog,
    required this.enabled,
    required this.viewModel,
    required this.onRemove,
  });

  final int number;
  final FoodDraft food;
  final List<Food> catalog;
  final bool enabled;
  final MealEditorViewModel viewModel;
  final VoidCallback? onRemove;

  @override
  State<_FoodCard> createState() => _FoodCardState();
}

class _FoodCardState extends State<_FoodCard> {
  late final _name = TextEditingController(text: widget.food.name);
  late final _grams = TextEditingController(text: widget.food.grams);
  late final _density = TextEditingController(text: widget.food.density);

  @override
  void dispose() {
    _name.dispose();
    _grams.dispose();
    _density.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final id = widget.food.id;
    final enabled = widget.enabled;
    final viewModel = widget.viewModel;
    return SurfaceCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Food ${widget.number}',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              if (widget.onRemove != null)
                IconButton(
                  onPressed: enabled ? widget.onRemove : null,
                  tooltip: 'Remove food',
                  icon: const Icon(Icons.close),
                ),
            ],
          ),
          if (widget.catalog.isNotEmpty)
            Align(
              alignment: Alignment.centerLeft,
              child: PopupMenuButton<Food>(
                tooltip: 'Choose from catalog',
                enabled: enabled,
                onSelected: (food) => viewModel.chooseFromCatalog(id, food),
                itemBuilder: (context) => [
                  for (final food in widget.catalog)
                    PopupMenuItem(value: food, child: Text(food.name)),
                ],
                child: const Padding(
                  padding: EdgeInsets.symmetric(vertical: 12),
                  child: Text(
                    'Choose from catalog',
                    style: TextStyle(
                      color: accent,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ),
          TextFormField(
            controller: _name,
            enabled: enabled,
            maxLength: 100,
            decoration: const InputDecoration(
              labelText: 'Food name',
              counterText: '',
            ),
            validator: FoodDraft.validateName,
            onChanged: (text) => viewModel.typeFood(id, name: text),
          ),
          const SizedBox(height: 8),
          TextFormField(
            controller: _grams,
            enabled: enabled,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(labelText: 'Portion (g)'),
            validator: FoodDraft.validateGrams,
            onChanged: (text) => viewModel.typeFood(id, grams: text),
          ),
          const SizedBox(height: 8),
          TextFormField(
            controller: _density,
            enabled: enabled,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(labelText: 'Calories per 100 g'),
            validator: FoodDraft.validateDensity,
            onChanged: (text) => viewModel.typeFood(id, density: text),
          ),
        ],
      ),
    );
  }
}

class _MealReviewBar extends StatelessWidget {
  const _MealReviewBar({
    required this.total,
    required this.error,
    required this.onSave,
  });

  final int? total;
  final String? error;
  final VoidCallback? onSave;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: const BoxDecoration(
      color: Colors.white,
      border: Border(top: BorderSide(color: hairline)),
    ),
    child: Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (error != null) ...[
            Text(
              error!,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
            const SizedBox(height: 8),
          ],
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Estimated total',
                      style: TextStyle(color: slate),
                    ),
                    Text(
                      total == null
                          ? '— kcal'
                          : '${formatNumber(context, total!)} kcal',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Flexible(
                child: Align(
                  alignment: Alignment.centerRight,
                  heightFactor: 1,
                  child: FilledButton(
                    onPressed: onSave,
                    child: const Text('Save meal', textAlign: TextAlign.center),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    ),
  );
}
