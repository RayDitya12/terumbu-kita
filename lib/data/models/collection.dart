/// Koleksi pengguna: spesies karang, dekorasi, badge (spec.md §7.3).
/// CD4: rasa memiliki lewat koleksi yang terus bertambah.
class Collection {
  const Collection({
    this.speciesUnlocked = const [],
    this.decorationsOwned = const [],
    this.badges = const [],
    this.animalsOwned = const [],
    this.accessoriesOwned = const [],
    this.equipped = const [],
  });

  factory Collection.fromJson(Map<String, dynamic> json) => Collection(
    speciesUnlocked: _stringList(json['speciesUnlocked']),
    decorationsOwned: _stringList(json['decorationsOwned']),
    badges: _stringList(json['badges']),
    animalsOwned: _stringList(json['animalsOwned']),
    accessoriesOwned: _stringList(json['accessoriesOwned']),
    equipped: _stringList(json['equipped']),
  );

  final List<String> speciesUnlocked;
  final List<String> decorationsOwned;
  final List<String> badges;

  /// id hewan streak yang sudah dipunyai: 'udang', 'nemo', 'bluetang'.
  final List<String> animalsOwned;

  /// Aksesoris terenkoded `hewan:indeksDasar:warna`, mis. `udang:0:kuning`.
  final List<String> accessoriesOwned;

  /// Aksesoris yang sedang dipakai (maks. 1 per slot visual per hewan);
  /// tiap item harus berupa key yang ada di [accessoriesOwned].
  final List<String> equipped;

  Collection copyWith({
    List<String>? speciesUnlocked,
    List<String>? decorationsOwned,
    List<String>? badges,
    List<String>? animalsOwned,
    List<String>? accessoriesOwned,
    List<String>? equipped,
  }) => Collection(
    speciesUnlocked: speciesUnlocked ?? this.speciesUnlocked,
    decorationsOwned: decorationsOwned ?? this.decorationsOwned,
    badges: badges ?? this.badges,
    animalsOwned: animalsOwned ?? this.animalsOwned,
    accessoriesOwned: accessoriesOwned ?? this.accessoriesOwned,
    equipped: equipped ?? this.equipped,
  );

  Map<String, dynamic> toJson() => {
    'speciesUnlocked': speciesUnlocked,
    'decorationsOwned': decorationsOwned,
    'badges': badges,
    'animalsOwned': animalsOwned,
    'accessoriesOwned': accessoriesOwned,
    'equipped': equipped,
  };

  static List<String> _stringList(Object? value) => value is List
      ? value.whereType<String>().toList(growable: false)
      : const [];
}
