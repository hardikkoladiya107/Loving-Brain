import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:loving_brain/core/app_locale.dart';
import 'package:loving_brain/generated/locale_keys.g.dart';

enum FeedingType { breastfeed, bottle, food }

enum BreastSide { left, right, both }

enum MilkType { breastMilk, formula, other }

enum MealType { breakfast, lunch, dinner, snack }

enum FoodAmount { little, some, most }

/// FeedingLogModel stores a feeding update under `children/{childId}/feeding_logs`.
class FeedingLogModel {
  const FeedingLogModel({
    this.id,
    this.ref,
    required this.type,
    required this.timestamp,
    this.breastSide,
    this.durationMinutes,
    this.milkType,
    this.bottleAmountMl,
    this.mealType,
    this.foodItems = const <String>[],
    this.foodAmount,
    this.notes = '',
    this.userId,
    this.caregiverName = '',
    this.childId,
    this.createdAt,
  });

  final String? id;
  final DocumentReference<Object?>? ref;
  final FeedingType type;
  final DateTime timestamp;
  final BreastSide? breastSide;
  final int? durationMinutes;
  final MilkType? milkType;
  final int? bottleAmountMl;
  final MealType? mealType;
  final List<String> foodItems;
  final FoodAmount? foodAmount;
  final String notes;
  final String? userId;
  final String caregiverName;
  final String? childId;
  final DateTime? createdAt;

  FeedingLogModel copyWith({
    String? id,
    DocumentReference<Object?>? ref,
    FeedingType? type,
    DateTime? timestamp,
    BreastSide? breastSide,
    bool clearBreastSide = false,
    int? durationMinutes,
    bool clearDurationMinutes = false,
    MilkType? milkType,
    bool clearMilkType = false,
    int? bottleAmountMl,
    bool clearBottleAmountMl = false,
    MealType? mealType,
    bool clearMealType = false,
    List<String>? foodItems,
    FoodAmount? foodAmount,
    bool clearFoodAmount = false,
    String? notes,
    String? userId,
    String? caregiverName,
    String? childId,
    DateTime? createdAt,
  }) {
    return FeedingLogModel(
      id: id ?? this.id,
      ref: ref ?? this.ref,
      type: type ?? this.type,
      timestamp: timestamp ?? this.timestamp,
      breastSide: clearBreastSide ? null : (breastSide ?? this.breastSide),
      durationMinutes: clearDurationMinutes
          ? null
          : (durationMinutes ?? this.durationMinutes),
      milkType: clearMilkType ? null : (milkType ?? this.milkType),
      bottleAmountMl: clearBottleAmountMl
          ? null
          : (bottleAmountMl ?? this.bottleAmountMl),
      mealType: clearMealType ? null : (mealType ?? this.mealType),
      foodItems: foodItems ?? this.foodItems,
      foodAmount: clearFoodAmount ? null : (foodAmount ?? this.foodAmount),
      notes: notes ?? this.notes,
      userId: userId ?? this.userId,
      caregiverName: caregiverName ?? this.caregiverName,
      childId: childId ?? this.childId,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  String get displayTitle {
    switch (type) {
      case FeedingType.breastfeed:
        return AppLocale.trStatic(LocaleKeys.breastfeedLabel, 'Breastfeed');
      case FeedingType.bottle:
        return AppLocale.trStatic(LocaleKeys.bottleLabel, 'Bottle');
      case FeedingType.food:
        switch (mealType) {
          case MealType.breakfast:
            return AppLocale.trStatic(LocaleKeys.mealBreakfast, 'Breakfast');
          case MealType.lunch:
            return AppLocale.trStatic(LocaleKeys.mealLunch, 'Lunch');
          case MealType.dinner:
            return AppLocale.trStatic(LocaleKeys.mealDinner, 'Dinner');
          case MealType.snack:
            return AppLocale.trStatic(LocaleKeys.mealSnack, 'Snack');
          case null:
            return AppLocale.trStatic(LocaleKeys.foodLabel, 'Food');
        }
    }
  }

  String formatDetailSummary() {
    final List<String> parts = <String>[];
    switch (type) {
      case FeedingType.breastfeed:
        if (breastSide != null) {
          final String side = _breastSideLabel(breastSide!);
          parts.add(
            AppLocale.trStatic(
              LocaleKeys.breastSideNamed,
              '$side side',
              namedArgs: <String, String>{'side': side},
            ),
          );
        }
        if (durationMinutes != null && durationMinutes! > 0) {
          parts.add(
            AppLocale.trStatic(
              LocaleKeys.durationMinutesUnit,
              '$durationMinutes min',
              namedArgs: <String, String>{'minutes': '$durationMinutes'},
            ),
          );
        }
      case FeedingType.bottle:
        if (bottleAmountMl != null && bottleAmountMl! > 0) {
          parts.add(
            AppLocale.trStatic(
              LocaleKeys.amountMlUnit,
              '$bottleAmountMl ml',
              namedArgs: <String, String>{'amount': '$bottleAmountMl'},
            ),
          );
        }
        if (milkType != null) {
          parts.add(_milkTypeLabel(milkType!));
        }
      case FeedingType.food:
        if (foodItems.isNotEmpty) {
          parts.add(foodItems.map(localizeFoodItem).join(', '));
        }
        if (foodAmount != null) {
          parts.add(_foodAmountLabel(foodAmount!));
        }
    }
    if (parts.isEmpty && notes.trim().isNotEmpty) {
      parts.add(notes.trim());
    }
    return parts.join(' · ');
  }

  static String localizeFoodItem(String raw) {
    switch (raw.trim()) {
      case 'Banana':
        return AppLocale.trStatic(LocaleKeys.foodBanana, 'Banana');
      case 'Rice & dal':
        return AppLocale.trStatic(LocaleKeys.foodRiceAndDal, 'Rice & dal');
      case 'Idli':
        return AppLocale.trStatic(LocaleKeys.foodIdli, 'Idli');
      case 'Khichdi':
        return AppLocale.trStatic(LocaleKeys.foodKhichdi, 'Khichdi');
      case 'Curd':
        return AppLocale.trStatic(LocaleKeys.foodCurd, 'Curd');
      default:
        return raw;
    }
  }

  static String _breastSideLabel(BreastSide side) {
    switch (side) {
      case BreastSide.left:
        return AppLocale.trStatic(LocaleKeys.leftSideLabel, 'Left');
      case BreastSide.right:
        return AppLocale.trStatic(LocaleKeys.rightSideLabel, 'Right');
      case BreastSide.both:
        return AppLocale.trStatic(LocaleKeys.bothSidesLabel, 'Both');
    }
  }

  static String _milkTypeLabel(MilkType milk) {
    switch (milk) {
      case MilkType.breastMilk:
        return AppLocale.trStatic(LocaleKeys.breastMilkLabel, 'Breast milk');
      case MilkType.formula:
        return AppLocale.trStatic(LocaleKeys.formulaLabel, 'Formula');
      case MilkType.other:
        return AppLocale.trStatic(LocaleKeys.otherMilkLabel, 'Other milk');
    }
  }

  static String _foodAmountLabel(FoodAmount amt) {
    switch (amt) {
      case FoodAmount.little:
        return AppLocale.trStatic(LocaleKeys.foodAmountLittle, 'Little');
      case FoodAmount.some:
        return AppLocale.trStatic(LocaleKeys.foodAmountSome, 'Some');
      case FoodAmount.most:
        return AppLocale.trStatic(LocaleKeys.foodAmountMost, 'Most');
    }
  }

  static String feedingTypeToWire(FeedingType t) => t.name;

  static FeedingType parseFeedingType(String? raw) {
    switch ((raw ?? '').trim().toLowerCase()) {
      case 'bottle':
        return FeedingType.bottle;
      case 'food':
        return FeedingType.food;
      default:
        return FeedingType.breastfeed;
    }
  }

  static BreastSide? parseBreastSide(String? raw) {
    switch ((raw ?? '').trim().toLowerCase()) {
      case 'left':
        return BreastSide.left;
      case 'right':
        return BreastSide.right;
      case 'both':
        return BreastSide.both;
      default:
        return null;
    }
  }

  static MilkType? parseMilkType(String? raw) {
    switch ((raw ?? '').trim().toLowerCase()) {
      case 'breastmilk':
      case 'breast_milk':
        return MilkType.breastMilk;
      case 'formula':
        return MilkType.formula;
      case 'other':
        return MilkType.other;
      default:
        return null;
    }
  }

  static MealType? parseMealType(String? raw) {
    switch ((raw ?? '').trim().toLowerCase()) {
      case 'breakfast':
        return MealType.breakfast;
      case 'lunch':
        return MealType.lunch;
      case 'dinner':
        return MealType.dinner;
      case 'snack':
        return MealType.snack;
      default:
        return null;
    }
  }

  static FoodAmount? parseFoodAmount(String? raw) {
    switch ((raw ?? '').trim().toLowerCase()) {
      case 'little':
        return FoodAmount.little;
      case 'some':
        return FoodAmount.some;
      case 'most':
        return FoodAmount.most;
      default:
        return null;
    }
  }

  Map<String, dynamic> toMap() => <String, dynamic>{
    'type': type.name,
    'timestamp': Timestamp.fromDate(timestamp.toUtc()),
    if (breastSide != null) 'breastSide': breastSide!.name,
    if (durationMinutes != null) 'durationMinutes': durationMinutes,
    if (milkType != null) 'milkType': milkType!.name,
    if (bottleAmountMl != null) 'bottleAmountMl': bottleAmountMl,
    if (mealType != null) 'mealType': mealType!.name,
    if (foodItems.isNotEmpty) 'foodItems': foodItems,
    if (foodAmount != null) 'foodAmount': foodAmount!.name,
    'notes': notes,
    'userId': userId,
    'caregiverName': caregiverName,
    'childId': childId,
    'createdAt': createdAt != null
        ? Timestamp.fromDate(createdAt!)
        : FieldValue.serverTimestamp(),
  };

  factory FeedingLogModel.fromDoc(DocumentSnapshot<Object?> doc) {
    final Map<String, dynamic> data =
        (doc.data() as Map<String, dynamic>?) ?? <String, dynamic>{};
    return FeedingLogModel.fromMap(data, id: doc.id, ref: doc.reference);
  }

  factory FeedingLogModel.fromMap(
    Map<String, dynamic> map, {
    String? id,
    DocumentReference<Object?>? ref,
  }) {
    final dynamic rawTime = map['timestamp'];
    DateTime parsedTime = DateTime.now();
    if (rawTime is Timestamp) {
      parsedTime = rawTime.toDate().toLocal();
    } else if (rawTime is DateTime) {
      parsedTime = rawTime;
    } else if (rawTime is String) {
      parsedTime = DateTime.tryParse(rawTime) ?? DateTime.now();
    }

    final dynamic rawCreatedAt = map['createdAt'];
    DateTime? parsedCreatedAt;
    if (rawCreatedAt is Timestamp) {
      parsedCreatedAt = rawCreatedAt.toDate().toLocal();
    } else if (rawCreatedAt is DateTime) {
      parsedCreatedAt = rawCreatedAt;
    }

    final List<String> parsedFoods =
        (map['foodItems'] as List<dynamic>?)
            ?.map((dynamic e) => e.toString())
            .where((String s) => s.trim().isNotEmpty)
            .toList() ??
        const <String>[];

    return FeedingLogModel(
      id: id,
      ref: ref,
      type: parseFeedingType(map['type']?.toString()),
      timestamp: parsedTime,
      breastSide: parseBreastSide(map['breastSide']?.toString()),
      durationMinutes: (map['durationMinutes'] as num?)?.toInt(),
      milkType: parseMilkType(map['milkType']?.toString()),
      bottleAmountMl: (map['bottleAmountMl'] as num?)?.toInt(),
      mealType: parseMealType(map['mealType']?.toString()),
      foodItems: parsedFoods,
      foodAmount: parseFoodAmount(map['foodAmount']?.toString()),
      notes: (map['notes'] as String?) ?? '',
      userId: map['userId']?.toString(),
      caregiverName: (map['caregiverName'] as String?) ?? '',
      childId: map['childId']?.toString(),
      createdAt: parsedCreatedAt,
    );
  }
}
