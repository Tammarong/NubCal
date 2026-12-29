import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../di/dependencies.dart';
import '../../../domain/models/local_id.dart';
import '../../../domain/models/meal.dart';
import '../../../domain/services/ai_service.dart';
import '../../../domain/services/meal_photo_source.dart';
import '../../core/state/app_data.dart';

const mealTypes = ['Breakfast', 'Lunch', 'Dinner', 'Snack'];
const maxFoodsPerMeal = 8;

/// One food as typed, before it is a valid [Portion].
class FoodDraft {
  FoodDraft({this.name = '', this.grams = '', this.density = '', String? id})
    : id = id ?? newLocalId();

  factory FoodDraft.fromEstimate(FoodEstimate estimate, Food? match) =>
      FoodDraft(
        name: estimate.name,
        grams: formatMeasurement(estimate.grams),
        density: formatMeasurement(match?.kcalPer100g),
      );

  /// Changes whenever the app, rather than the user, fills in the fields.
  final String id;
  final String name;
  final String grams;
  final String density;

  Portion? get portion {
    final weight = parseMeasurement(grams);
    final energy = parseMeasurement(density);
    if (weight == null || energy == null) return null;
    final portion = Portion(name.trim(), weight, energy);
    return portion.isValid ? portion : null;
  }

  FoodDraft typed({String? name, String? grams, String? density}) => FoodDraft(
    id: id,
    name: name ?? this.name,
    grams: grams ?? this.grams,
    density: density ?? this.density,
  );

  static String? validateName(String? text) =>
      (text?.trim().isEmpty ?? true) ? 'Enter a food name.' : null;

  static String? validateGrams(String? text) =>
      _validate(text, (value) => value > 0 && value <= 5000);

  static String? validateDensity(String? text) =>
      _validate(text, (value) => value >= 0 && value <= 1000);

  static String? _validate(String? text, bool Function(double) accepts) {
    final number = parseMeasurement(text ?? '');
    return number != null && number.isFinite && accepts(number)
        ? null
        : 'Enter a valid amount.';
  }
}

double? parseMeasurement(String input) =>
    double.tryParse(input.trim().replaceAll(',', '.'));

String formatMeasurement(double? value) => value == null
    ? ''
    : value == value.roundToDouble()
    ? value.toInt().toString()
    : value.toString();

class MealEditorState {
  const MealEditorState({
    required this.foods,
    required this.usesSampleAi,
    this.type = 'Lunch',
    this.catalog = const [],
    this.photo,
    this.isWorking = false,
    this.error,
  });

  final List<FoodDraft> foods;
  final bool usesSampleAi;
  final String type;
  final List<Food> catalog;
  final Uint8List? photo;
  final bool isWorking;
  final String? error;

  bool get canAddFood => foods.length < maxFoodsPerMeal;

  /// The meal's calories, or null until every food is complete.
  int? get totalKcal {
    var total = 0.0;
    for (final food in foods) {
      final portion = food.portion;
      if (portion == null) return null;
      total += portion.kcal;
    }
    return total.round();
  }

  MealEditorState copyWith({
    List<FoodDraft>? foods,
    String? type,
    List<Food>? catalog,
    Uint8List? photo,
    bool? isWorking,
    String? Function()? error,
  }) => MealEditorState(
    usesSampleAi: usesSampleAi,
    foods: foods ?? this.foods,
    type: type ?? this.type,
    catalog: catalog ?? this.catalog,
    photo: photo ?? this.photo,
    isWorking: isWorking ?? this.isWorking,
    error: error == null ? this.error : error(),
  );
}

/// Edits one meal. The family key is the new meal's ID, so saving the same
/// editor twice can't log the meal twice.
class MealEditorViewModel extends Notifier<MealEditorState> {
  MealEditorViewModel(this._mealId);

  final String _mealId;

  @override
  MealEditorState build() {
    ref.listen(catalogProvider, (_, next) {
      final foods = next.value;
      if (foods != null) state = state.copyWith(catalog: foods);
    });
    return MealEditorState(
      foods: [FoodDraft()],
      usesSampleAi: ref.read(aiServiceProvider).usesFixtures,
      catalog: ref.read(catalogProvider).value ?? const [],
    );
  }

  void setType(String type) => state = state.copyWith(type: type);

  /// Starts from the foods of a meal logged before.
  void copyMeal(Meal meal) => state = state.copyWith(
    foods: [
      for (final portion in meal.portions.take(maxFoodsPerMeal))
        FoodDraft(
          name: portion.name,
          grams: formatMeasurement(portion.grams),
          density: formatMeasurement(portion.kcalPer100g),
        ),
    ],
  );

  void addFood() {
    if (state.canAddFood) {
      state = state.copyWith(foods: [...state.foods, FoodDraft()]);
    }
  }

  void removeFood(String id) => state = state.copyWith(
    foods: state.foods.where((food) => food.id != id).toList(),
  );

  void typeFood(String id, {String? name, String? grams, String? density}) =>
      _replace(
        id,
        (food) => food.typed(name: name, grams: grams, density: density),
      );

  void chooseFromCatalog(String id, Food choice) => _replace(
    id,
    (food) => FoodDraft(
      name: choice.name,
      grams: food.grams,
      density: formatMeasurement(choice.kcalPer100g),
    ),
  );

  void _replace(String id, FoodDraft Function(FoodDraft) change) =>
      state = state.copyWith(
        foods: [
          for (final food in state.foods) food.id == id ? change(food) : food,
        ],
      );

  Future<void> takePhoto() =>
      _analyze(ref.read(mealPhotoSourceProvider).takePhoto);

  Future<void> chooseFromGallery() =>
      _analyze(ref.read(mealPhotoSourceProvider).chooseFromGallery);

  Future<void> usePhoto(MealPhoto photo) => _analyze(() async => photo);

  Future<void> _analyze(Future<MealPhoto?> Function() pick) => _work(
    () async {
      final photo = await pick();
      if (photo == null || !ref.mounted) return;
      final jpeg = await photo.toJpeg();
      if (!ref.mounted) return;
      state = state.copyWith(photo: jpeg);
      await _scan(jpeg);
    },
    describe: (error) => switch (error) {
      AiUnavailable() => '${error.message} You can enter the meal below.',
      FormatException() =>
        'Choose a smaller JPEG or PNG, or enter the meal below.',
      _ => 'Could not read the photo. You can enter the meal below.',
    },
  );

  Future<void> trySample() => _work(
    () => _scan(Uint8List(0)),
    describe: (_) => 'Could not load the sample. Enter a meal below.',
  );

  Future<void> _scan(Uint8List jpeg) async {
    final ai = ref.read(aiServiceProvider);
    final catalog = await ref.read(catalogProvider.future);
    final estimates = await ai.scan(jpeg);
    if (!ref.mounted || estimates.isEmpty) return;
    final matches = {for (final food in catalog) food.name.toLowerCase(): food};
    state = state.copyWith(
      foods: [
        for (final estimate in estimates)
          FoodDraft.fromEstimate(
            estimate,
            matches[estimate.name.toLowerCase()],
          ),
      ],
    );
  }

  /// Saves the meal and returns the XP it earned, or null if it wasn't saved.
  Future<int?> save(DateTime day) async {
    if (state.isWorking) return null;
    final portions = state.foods.map((food) => food.portion).toList();
    if (portions.contains(null)) {
      state = state.copyWith(
        error: () => 'Complete the name, portion and calories for each food.',
      );
      return null;
    }
    int? earned;
    await _work(() async {
      earned = await ref.read(logMealProvider)(
        Meal(
          id: _mealId,
          day: day,
          type: state.type,
          portions: portions.nonNulls.toList(),
        ),
      );
      if (!ref.mounted) return;
      ref
        ..invalidate(mealsProvider(day))
        ..invalidate(mealHistoryProvider);
    }, describe: (_) => 'Could not save the meal. Try again.');
    return earned;
  }

  Future<void> _work(
    Future<void> Function() task, {
    required String Function(Object error) describe,
  }) async {
    if (state.isWorking) return;
    state = state.copyWith(isWorking: true, error: () => null);
    String? failure;
    try {
      await task();
    } catch (error) {
      failure = describe(error);
    }
    if (ref.mounted) {
      state = state.copyWith(isWorking: false, error: () => failure);
    }
  }
}

final mealEditorViewModelProvider = NotifierProvider.autoDispose
    .family<MealEditorViewModel, MealEditorState, String>(
      MealEditorViewModel.new,
    );
