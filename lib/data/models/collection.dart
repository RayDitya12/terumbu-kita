/// Koleksi pengguna: spesies karang, hewan + aksesoris, badge (spec.md §7.3).
/// CD4: rasa memiliki lewat koleksi yang terus bertambah.
class Collection {
  const Collection({
    this.speciesUnlocked = const [],
    this.badges = const [],
    this.animalsOwned = const [],
    this.accessoriesOwned = const [],
    this.equipped = const [],
    this.badgesEquipped = const [],
  });

  factory Collection.fromJson(Map<String, dynamic> json) => Collection(
    speciesUnlocked: _stringList(json['speciesUnlocked']),
    badges: _stringList(json['badges']),
    animalsOwned: _stringList(json['animalsOwned']),
    accessoriesOwned: _stringList(json['accessoriesOwned']),
    equipped: _stringList(json['equipped']),
    badgesEquipped: _stringList(json['badgesEquipped']),
  );

  final List<String> speciesUnlocked;
  final List<String> badges;

  /// id hewan streak yang sudah dipunyai: 'udang', 'nemo', 'bluetang'.
  final List<String> animalsOwned;

  /// Aksesoris terenkoded `hewan:indeksDasar:warna`, mis. `udang:0:kuning`.
  final List<String> accessoriesOwned;

  /// Aksesoris yang sedang dipakai (maks. 1 per slot visual per hewan);
  /// tiap item harus berupa key yang ada di [accessoriesOwned].
  final List<String> equipped;

  /// Badge yang dipilih untuk header Profil (maks. 3, spec §15 T-12);
  /// tiap item harus anggota [badges].
  final List<String> badgesEquipped;

  Collection copyWith({
    List<String>? speciesUnlocked,
    List<String>? badges,
    List<String>? animalsOwned,
    List<String>? accessoriesOwned,
    List<String>? equipped,
    List<String>? badgesEquipped,
  }) => Collection(
    speciesUnlocked: speciesUnlocked ?? this.speciesUnlocked,
    badges: badges ?? this.badges,
    animalsOwned: animalsOwned ?? this.animalsOwned,
    accessoriesOwned: accessoriesOwned ?? this.accessoriesOwned,
    equipped: equipped ?? this.equipped,
    badgesEquipped: badgesEquipped ?? this.badgesEquipped,
  );

  Map<String, dynamic> toJson() => {
    'speciesUnlocked': speciesUnlocked,
    'badges': badges,
    'animalsOwned': animalsOwned,
    'accessoriesOwned': accessoriesOwned,
    'equipped': equipped,
    'badgesEquipped': badgesEquipped,
  };

  static List<String> _stringList(Object? value) => value is List
      ? value.whereType<String>().toList(growable: false)
      : const [];
}
