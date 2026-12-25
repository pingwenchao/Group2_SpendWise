import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';

import 'model_parsers.dart';

/// Maps persisted integer icon codes to compile-time constant [IconData]
/// instances so Android Release APK icon tree-shaking works safely.
class CategoryIconCatalog {
  CategoryIconCatalog._();

  static const int food = 1;
  static const int transport = 2;
  static const int study = 3;
  static const int bills = 4;
  static const int shopping = 5;
  static const int allowance = 6;
  static const int other = 7;
  static const int coffee = 8;
  static const int health = 9;
  static const int sports = 10;
  static const int entertainment = 11;
  static const int travel = 12;
  static const int savings = 13;
  static const int gift = 14;
  static const int tech = 15;
  static const int pets = 16;

  static const Map<int, IconData> icons = {
    food: Icons.restaurant_rounded,
    transport: Icons.directions_bus_rounded,
    study: Icons.menu_book_rounded,
    bills: Icons.receipt_long_rounded,
    shopping: Icons.shopping_bag_rounded,
    allowance: Icons.account_balance_wallet_rounded,
    other: Icons.category_rounded,
    coffee: Icons.local_cafe_rounded,
    health: Icons.medical_services_rounded,
    sports: Icons.fitness_center_rounded,
    entertainment: Icons.movie_rounded,
    travel: Icons.flight_rounded,
    savings: Icons.savings_rounded,
    gift: Icons.card_giftcard_rounded,
    tech: Icons.devices_rounded,
    pets: Icons.pets_rounded,
  };

  static const List<int> selectableCodes = [
    food,
    coffee,
    transport,
    study,
    bills,
    shopping,
    allowance,
    health,
    sports,
    entertainment,
    travel,
    savings,
    gift,
    tech,
    pets,
    other,
  ];

  static IconData resolve(int code) => icons[code] ?? Icons.category_rounded;
}

/// Curated Fintech palette for category badges, grids, and `fl_chart` slices.
class CategoryColorPalette {
  CategoryColorPalette._();

  static const int emerald = 0xFF0F766E;
  static const int sapphire = 0xFF2563EB;
  static const int amber = 0xFFD97706;
  static const int violet = 0xFF7C3AED;
  static const int rose = 0xFFE11D48;
  static const int mint = 0xFF059669;
  static const int slate = 0xFF64748B;
  static const int coral = 0xFFEA580C;
  static const int cyan = 0xFF0891B2;
  static const int indigo = 0xFF4F46E5;
  static const int pink = 0xFFDB2777;
  static const int lime = 0xFF65A30D;

  static const List<int> selectable = [
    emerald,
    sapphire,
    amber,
    violet,
    rose,
    mint,
    coral,
    cyan,
    indigo,
    pink,
    lime,
    slate,
  ];
}

/// Transaction category model supporting 7 deterministic defaults (incl. `Other`)
/// plus user-defined custom categories with icon, color, and soft delete.
class CategoryItem {
  static const Uuid _uuid = Uuid();
  static const String defaultNamespace = '6ba7b811-9dad-11d1-80b4-00c04fd430c8';

  final String id;
  final String uid;
  final String name;
  final int iconCode;
  final int colorValue;
  final bool isCustom;
  final int updatedAt;
  final bool isDeleted;

  const CategoryItem({
    required this.id,
    required this.uid,
    required this.name,
    required this.iconCode,
    required this.colorValue,
    this.isCustom = false,
    required this.updatedAt,
    this.isDeleted = false,
  });

  IconData get icon => CategoryIconCatalog.resolve(iconCode);

  Color get color => Color(colorValue);

  /// Returns the localized display name for the 7 built-in default categories;
  /// preserves user-defined custom category names verbatim.
  static String localizedDefaultName(String rawName, String languageCode) {
    if (!languageCode.toLowerCase().startsWith('zh')) return rawName;
    return switch (rawName.trim().toLowerCase()) {
      'food' => '餐饮',
      'transport' => '交通',
      'study' => '学习',
      'bills' => '账单',
      'shopping' => '购物',
      'allowance' => '零用钱',
      'other' => '其他',
      _ => rawName,
    };
  }

  /// Matches a lowercased search [normalizedLowerQuery] against both the raw
  /// category name and (for built-in categories) its Chinese label.
  bool matchesSearchQuery(String normalizedLowerQuery) {
    if (name.toLowerCase().contains(normalizedLowerQuery)) return true;
    if (!isCustom) {
      return localizedDefaultName(name, 'zh')
          .toLowerCase()
          .contains(normalizedLowerQuery);
    }
    return false;
  }

  /// Deterministic UUID v5 for built-in defaults so multi-device sync merges cleanly.
  static String defaultIdFor(String uid, String slug) =>
      _uuid.v5(defaultNamespace, 'spendwise:$uid:default_cat:$slug');

  static String otherCategoryIdFor(String uid) => defaultIdFor(uid, 'other');

  static List<CategoryItem> defaultCategoriesForUser(
    String uid, {
    int updatedAt = 0,
  }) {
    final specs = [
      (
        slug: 'food',
        name: 'Food',
        icon: CategoryIconCatalog.food,
        color: CategoryColorPalette.coral,
      ),
      (
        slug: 'transport',
        name: 'Transport',
        icon: CategoryIconCatalog.transport,
        color: CategoryColorPalette.sapphire,
      ),
      (
        slug: 'study',
        name: 'Study',
        icon: CategoryIconCatalog.study,
        color: CategoryColorPalette.violet,
      ),
      (
        slug: 'bills',
        name: 'Bills',
        icon: CategoryIconCatalog.bills,
        color: CategoryColorPalette.amber,
      ),
      (
        slug: 'shopping',
        name: 'Shopping',
        icon: CategoryIconCatalog.shopping,
        color: CategoryColorPalette.pink,
      ),
      (
        slug: 'allowance',
        name: 'Allowance',
        icon: CategoryIconCatalog.allowance,
        color: CategoryColorPalette.mint,
      ),
      (
        slug: 'other',
        name: 'Other',
        icon: CategoryIconCatalog.other,
        color: CategoryColorPalette.slate,
      ),
    ];

    return [
      for (final s in specs)
        CategoryItem(
          id: defaultIdFor(uid, s.slug),
          uid: uid,
          name: s.name,
          iconCode: s.icon,
          colorValue: s.color,
          isCustom: false,
          updatedAt: updatedAt,
          isDeleted: false,
        ),
    ];
  }

  CategoryItem copyWith({
    String? name,
    int? iconCode,
    int? colorValue,
    bool? isCustom,
    int? updatedAt,
    bool? isDeleted,
  }) {
    return CategoryItem(
      id: id,
      uid: uid,
      name: name ?? this.name,
      iconCode: iconCode ?? this.iconCode,
      colorValue: colorValue ?? this.colorValue,
      isCustom: isCustom ?? this.isCustom,
      updatedAt: updatedAt ?? this.updatedAt,
      isDeleted: isDeleted ?? this.isDeleted,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'uid': uid,
        'name': name,
        'iconCode': iconCode,
        'colorValue': colorValue,
        'isCustom': isCustom ? 1 : 0,
        'updatedAt': updatedAt,
        'isDeleted': isDeleted ? 1 : 0,
      };

  Map<String, dynamic> toFirestoreMap() => {
        'id': id,
        'uid': uid,
        'name': name,
        'iconCode': iconCode,
        'colorValue': colorValue,
        'isCustom': isCustom,
        'updatedAt': updatedAt,
        'isDeleted': isDeleted,
      };

  factory CategoryItem.fromMap(Map<String, dynamic> map) {
    return CategoryItem(
      id: parseString(map['id']),
      uid: parseString(map['uid']),
      name: parseString(map['name'], fallback: 'Other'),
      iconCode: parseInt(map['iconCode'], fallback: CategoryIconCatalog.other),
      colorValue:
          parseInt(map['colorValue'], fallback: CategoryColorPalette.slate),
      isCustom: parseBool(map['isCustom']),
      updatedAt: parseEpochMs(map['updatedAt']),
      isDeleted: parseBool(map['isDeleted']),
    );
  }
}
