import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image/image.dart' as photo;
import 'package:image_picker/image_picker.dart';

import '../application.dart';
import '../domain/models.dart';
import '../domain/ports.dart';
import 'dashboard.dart';
import 'theme.dart';

class MealsScreen extends ConsumerWidget {
  const MealsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final today = dayOnly(DateTime.now());
    return WellnessScrollPage(
      heading: const WellnessHeading(
        'Meals',
        caption: 'Log what you eat and review today’s calories.',
        icon: Icons.restaurant_outlined,
      ),
      children: [
        MealActions(day: today),
        const SizedBox(height: 20),
        Text('Today’s meals', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 10),
        MealList(meals: ref.watch(mealsProvider(dayKey(today)))),
      ],
    );
  }
}

class MealEditor extends ConsumerStatefulWidget {
  const MealEditor({required this.start, this.recovered, super.key});

  final MealStart start;
  final XFile? recovered;

  @override
  ConsumerState<MealEditor> createState() => _MealEditorState();
}

class _MealEditorState extends ConsumerState<MealEditor> {
  final _id = newLocalId();
  final _picker = ImagePicker();
  final _form = GlobalKey<FormState>();
  final _items = <_ItemFields>[_ItemFields()];
  Uint8List? _image;
  bool _working = false;
  String? _error;
  String _type = 'Lunch';

  @override
  void initState() {
    super.initState();
    final recovered = widget.recovered;
    if (recovered != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _process(() async => recovered);
      });
    }
  }

  @override
  void dispose() {
    for (final item in _items) {
      item.dispose();
    }
    super.dispose();
  }

  Future<void> _process(Future<XFile?> Function() pick) async {
    if (_working) return;
    _setWorking();
    final ai = ref.read(aiProvider);
    try {
      final file = await pick();
      if (file == null || !mounted) return;
      if (await file.length() > 16 * 1024 * 1024) throw const FormatException();
      final jpeg = await compute(_prepareImage, await file.readAsBytes());
      if (!mounted) return;
      setState(() => _image = jpeg);
      final foods = await ref.read(catalogProvider.future);
      final estimates = await ai.scan(jpeg);
      if (mounted) _applyEstimates(estimates, foods);
    } on AiUnavailable catch (error) {
      if (mounted) {
        setState(
          () => _error = '${error.message} You can enter the meal below.',
        );
      }
    } on FormatException {
      if (mounted) {
        setState(
          () =>
              _error = 'Choose a smaller JPEG or PNG, or enter the meal below.',
        );
      }
    } catch (_) {
      if (mounted) {
        setState(
          () => _error =
              'Could not read the photo. You can enter the meal below.',
        );
      }
    } finally {
      if (mounted) setState(() => _working = false);
    }
  }

  void _setWorking() => setState(() {
    _working = true;
    _error = null;
  });

  Future<void> _sample() async {
    if (_working) return;
    _setWorking();
    final api = ref.read(aiProvider);
    try {
      final foods = await ref.read(catalogProvider.future);
      final estimates = await api.scan(Uint8List(0));
      if (mounted) _applyEstimates(estimates, foods);
    } catch (_) {
      if (mounted) {
        setState(
          () => _error = 'Could not load the sample. Enter a meal below.',
        );
      }
    } finally {
      if (mounted) setState(() => _working = false);
    }
  }

  void _applyEstimates(List<FoodEstimate> estimates, List<Food> catalog) {
    final foodLookup = {
      for (final food in catalog) food.name.toLowerCase(): food,
    };
    final replacements = estimates
        .map(
          (estimate) => _ItemFields(
            name: estimate.name,
            grams: estimate.grams,
            density: foodLookup[estimate.name.toLowerCase()]?.kcalPer100g,
          ),
        )
        .toList();
    if (replacements.isEmpty) return;
    final old = List<_ItemFields>.of(_items);
    setState(
      () => _items
        ..clear()
        ..addAll(replacements),
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      for (final item in old) {
        item.dispose();
      }
    });
  }

  Future<void> _save() async {
    if (_working) return;
    final fieldsValid = _form.currentState!.validate();
    final portions = _items.map((item) => item.portion).toList();
    if (!fieldsValid || portions.any((item) => item == null || !item.isValid)) {
      setState(
        () => _error = 'Complete the name, portion and calories for each food.',
      );
      return;
    }
    _setWorking();
    try {
      final day = widget.start.day;
      await ref
          .read(repositoryProvider)
          .saveMeal(
            Meal(
              id: _id,
              day: day,
              type: _type,
              portions: portions.cast<Portion>(),
            ),
          );
      if (!mounted) return;
      ref.invalidate(mealsProvider(dayKey(day)));
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Meal saved')));
      context.pop();
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Could not save the meal. Try again.');
      }
    } finally {
      if (mounted) setState(() => _working = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final foods = ref.watch(catalogProvider).asData?.value ?? const <Food>[];
    final current = _items.map((item) => item.portion).toList();
    final kcal = current
        .whereType<Portion>()
        .where((item) => item.isValid)
        .fold<double>(0, (total, item) => total + item.kcal);
    final complete = current.every((item) => item?.isValid ?? false);
    final demo = ref.watch(aiProvider).usesFixtures;
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.start.scan ? 'Scan meal' : 'Log a meal'),
        flexibleSpace: const WellnessHero(child: SizedBox.expand()),
      ),
      body: WellnessPanel(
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
                        if (widget.start.scan) ...[
                          SurfaceCard(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                if (_image != null)
                                  Padding(
                                    padding: const EdgeInsets.only(bottom: 12),
                                    child: ClipRRect(
                                      borderRadius: BorderRadius.circular(16),
                                      child: Image.memory(
                                        _image!,
                                        height: 150,
                                        fit: BoxFit.cover,
                                        semanticLabel: 'Selected meal photo',
                                      ),
                                    ),
                                  ),
                                Text(
                                  demo ? 'Sample analysis' : 'Add a food photo',
                                  style: Theme.of(context).textTheme.titleLarge,
                                ),
                                const SizedBox(height: 8),
                                const Text(
                                  'Review foods and portions before saving.',
                                  style: TextStyle(color: plum),
                                ),
                                const SizedBox(height: 10),
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 6,
                                  children: [
                                    FilledButton.tonalIcon(
                                      onPressed: _working
                                          ? null
                                          : () => _process(
                                              () => _picker.pickImage(
                                                source: ImageSource.camera,
                                                maxWidth: 1600,
                                                maxHeight: 1600,
                                              ),
                                            ),
                                      icon: const Icon(
                                        Icons.photo_camera_outlined,
                                      ),
                                      label: const Text('Camera'),
                                    ),
                                    OutlinedButton.icon(
                                      onPressed: _working
                                          ? null
                                          : () => _process(
                                              () => _picker.pickImage(
                                                source: ImageSource.gallery,
                                                maxWidth: 1600,
                                                maxHeight: 1600,
                                              ),
                                            ),
                                      icon: const Icon(
                                        Icons.photo_library_outlined,
                                      ),
                                      label: const Text('Gallery'),
                                    ),
                                    if (demo)
                                      TextButton(
                                        onPressed: _working ? null : _sample,
                                        child: const Text('Try sample meal'),
                                      ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 12),
                        ],
                        if (_working) const LinearProgressIndicator(),
                        DropdownButtonFormField<String>(
                          initialValue: _type,
                          decoration: const InputDecoration(labelText: 'Meal'),
                          items: const ['Breakfast', 'Lunch', 'Dinner', 'Snack']
                              .map(
                                (type) => DropdownMenuItem(
                                  value: type,
                                  child: Text(type),
                                ),
                              )
                              .toList(),
                          onChanged: _working
                              ? null
                              : (value) {
                                  if (value != null) _type = value;
                                },
                        ),
                        const SizedBox(height: 12),
                        for (final (index, item) in _items.indexed)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: SurfaceCard(
                              key: ObjectKey(item),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          'Food ${index + 1}',
                                          style: Theme.of(
                                            context,
                                          ).textTheme.titleMedium,
                                        ),
                                      ),
                                      if (_items.length > 1)
                                        IconButton(
                                          onPressed: _working
                                              ? null
                                              : () {
                                                  setState(
                                                    () =>
                                                        _items.removeAt(index),
                                                  );
                                                  WidgetsBinding.instance
                                                      .addPostFrameCallback(
                                                        (_) => item.dispose(),
                                                      );
                                                },
                                          tooltip: 'Remove food',
                                          icon: const Icon(Icons.close),
                                        ),
                                    ],
                                  ),
                                  if (foods.isNotEmpty)
                                    Align(
                                      alignment: Alignment.centerLeft,
                                      child: PopupMenuButton<Food>(
                                        tooltip: 'Choose from catalog',
                                        enabled: !_working,
                                        onSelected: (food) => setState(() {
                                          item.name.text = food.name;
                                          item.density.text =
                                              _measurement(food.kcalPer100g) ??
                                              '';
                                        }),
                                        itemBuilder: (context) => foods
                                            .map(
                                              (food) => PopupMenuItem(
                                                value: food,
                                                child: Text(food.name),
                                              ),
                                            )
                                            .toList(),
                                        child: const Padding(
                                          padding: EdgeInsets.symmetric(
                                            vertical: 12,
                                          ),
                                          child: Text(
                                            'Choose from catalog',
                                            style: TextStyle(
                                              color: lilac,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  TextFormField(
                                    controller: item.name,
                                    enabled: !_working,
                                    maxLength: 100,
                                    decoration: const InputDecoration(
                                      labelText: 'Food name',
                                      counterText: '',
                                    ),
                                    validator: (text) =>
                                        (text?.trim().isEmpty ?? true)
                                        ? 'Enter a food name.'
                                        : null,
                                    onChanged: (_) => setState(() {}),
                                  ),
                                  const SizedBox(height: 8),
                                  _number(item.grams, 'Portion (g)', 5000),
                                  const SizedBox(height: 8),
                                  _number(
                                    item.density,
                                    'Calories per 100 g',
                                    1000,
                                    allowZero: true,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        if (_items.length < 8)
                          OutlinedButton.icon(
                            onPressed: _working
                                ? null
                                : () =>
                                      setState(() => _items.add(_ItemFields())),
                            icon: const Icon(Icons.add),
                            label: const Text('Add food'),
                          ),
                      ],
                    ),
                  ),
                ),
                _MealReviewBar(
                  total: complete ? kcal.round() : null,
                  error: _error,
                  onSave: _working ? null : _save,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _number(
    TextEditingController controller,
    String label,
    double max, {
    bool allowZero = false,
  }) {
    return TextFormField(
      controller: controller,
      enabled: !_working,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      decoration: InputDecoration(labelText: label),
      validator: (text) {
        final number = _parse(text ?? '');
        if (number == null ||
            !number.isFinite ||
            number > max ||
            number < 0 ||
            (!allowZero && number == 0)) {
          return 'Enter a valid amount.';
        }
        return null;
      },
      onChanged: (_) => setState(() {}),
    );
  }
}

Uint8List _prepareImage(Uint8List data) {
  final decoded = photo.decodeImage(data);
  if (decoded == null) throw const FormatException();
  final oriented = photo.bakeOrientation(decoded);
  final longest = oriented.width > oriented.height
      ? oriented.width
      : oriented.height;
  final normalized = longest > 1000
      ? photo.copyResize(
          oriented,
          width: oriented.width >= oriented.height ? 1000 : null,
          height: oriented.height > oriented.width ? 1000 : null,
        )
      : oriented;
  normalized.exif = photo.ExifData();
  return photo.encodeJpg(normalized, quality: 79);
}

double? _parse(String input) =>
    double.tryParse(input.trim().replaceAll(',', '.'));
String? _measurement(double? value) => value == null
    ? null
    : value == value.roundToDouble()
    ? value.toInt().toString()
    : value.toString();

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
      border: Border(top: BorderSide(color: line)),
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
                      style: TextStyle(color: plum),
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
              FilledButton(onPressed: onSave, child: const Text('Save meal')),
            ],
          ),
        ],
      ),
    ),
  );
}

class _ItemFields {
  _ItemFields({String? name, double? grams, double? density})
    : name = TextEditingController(text: name),
      grams = TextEditingController(text: _measurement(grams)),
      density = TextEditingController(text: _measurement(density));

  final TextEditingController name;
  final TextEditingController grams;
  final TextEditingController density;

  Portion? get portion {
    final weight = _parse(grams.text);
    final energy = _parse(density.text);
    if (weight == null || energy == null) return null;
    return Portion(name.text.trim(), weight, energy);
  }

  void dispose() {
    name.dispose();
    grams.dispose();
    density.dispose();
  }
}
