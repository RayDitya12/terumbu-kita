/// Koleksi pengguna: spesies karang, dekorasi, badge (spec.md §7.3).
/// CD4: rasa memiliki lewat koleksi yang terus bertambah.
class Collection {
  const Collection({
    this.speciesUnlocked = const [],
    this.decorationsOwned = const [],
    this.badges = const [],
    this.animalsOwned = const [],
    this.accessoriesOwned = const [],
  });

  factory Collection.fromJson(Map<String, dynamic> json) => Collection(
    speciesUnlocked: _stringList(json['speciesUnlocked']),
    decorationsOwned: _stringList(json['decorationsOwned']),
    badges: _stringList(json['badges']),
    animalsOwned: _stringList(json['animalsOwned']),
    accessoriesOwned: _stringList(json['accessoriesOwned']),
  );

  final List<String> speciesUnlocked;
  final List<String> decorationsOwned;
  final List<String> badges;

  /// id hewan streak yang sudah dipunyai: 'udang', 'nemo', 'bluetang'.
  final List<String> animalsOwned;

  /// Aksesoris terenkoded `hewan:indeksDasar:warna`, mis. `udang:0:kuning`.
  final List<String> accessoriesOwned;

  Collection copyWith({
    List<String>? speciesUnlocked,
    List<String>? decorationsOwned,
    List<String>? badges,
    List<String>? animalsOwned,
    List<String>? accessoriesOwned,
  }) => Collection(
    speciesUnlocked: speciesUnlocked ?? this.speciesUnlocked,
    decorationsOwned: decorationsOwned ?? this.decorationsOwned,
    badges: badges ?? this.badges,
    animalsOwned: animalsOwned ?? this.animalsOwned,
    accessoriesOwned: accessoriesOwned ?? this.accessoriesOwned,
  );

  Map<String, dynamic> toJson() => {
    'speciesUnlocked': speciesUnlocked,
    'decorationsOwned': decorationsOwned,
    'badges': badges,
    'animalsOwned': animalsOwned,
    'accessoriesOwned': accessoriesOwned,
  };

  static List<String> _stringList(Object? value) => value is List
      ? value.whereType<String>().toList(growable: false)
      : const [];
}
