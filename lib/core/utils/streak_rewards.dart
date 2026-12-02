import 'dart:math' as math;

import '../../data/models/collection.dart';

/// Hadiah hewan temani streak + aksesorisnya (ide pengguna, revisi pasca-v0.2).
///
/// Hewan: udang (hari 1), nemo (hari 3), bluetang (hari 7) — pasti didapat.
/// Aksesoris streak: mulai hari ke-4 tiap hari streak bertambah ada peluang
/// drop; peluangnya makin hari makin kecil dan tiap hewan maksimal 3 base
/// streak, sehingga keseimbangan dihitung sampai hari ke-[balanceHorizonDay].
/// Warna aksesoris ikut di-roll saat drop (dapat base + warna sekaligus).
/// Base chest (3..7) hanya lewat Mystery Chest; warna baru untuk base yang
/// sudah terbuka juga lewat chest ([rollChestColorDrop]).
///
/// Fungsi murni; keacakan lewat [math.Random] yang disuntik agar teruji.
class CompanionDef {
  const CompanionDef({
    required this.id,
    required this.name,
    required this.unlockStreakDay,
    required this.accessoryNames,
  });

  final String id;
  final String name;
  final int unlockStreakDay;

  /// Urutan pemberian: indeks 0 didapat pertama kali hewan ini dipilih.
  final List<String> accessoryNames;
}

class AccessoryColorDef {
  const AccessoryColorDef(this.id, this.name, this.argb);

  final String id;
  final String name;
  final int argb;
}

/// Delapan base aksesoris per hewan: indeks 0-2 hanya dari streak,
/// 3-7 hanya dari Mystery Chest. Slot visual = base % 3 (kepala, wajah,
/// leher/ekor) sehingga tiga base pertama memakai satu tampilan.
const List<CompanionDef> streakCompanions = [
  CompanionDef(
    id: 'udang',
    name: 'Udang',
    unlockStreakDay: 1,
    accessoryNames: [
      'Topi Krill',
      'Kacamata Rumput Laut',
      'Syal Arus Dingin',
      'Baret Nakhoda',
      'Kalung Mutiara',
      'Jangkar Mini',
      'Antena Kristal',
      'Kacamata Buih',
    ],
  ),
  CompanionDef(
    id: 'nemo',
    name: 'Ikan Nemo',
    unlockStreakDay: 3,
    accessoryNames: [
      'Liontin Anemon',
      'Topi Kapal Karam',
      'Gelang Karang',
      'Mahkota Anemon',
      'Kacamata Arus',
      'Selendang Pasir',
      'Kalung Kerang',
      'Pita Ekor',
    ],
  ),
  CompanionDef(
    id: 'bluetang',
    name: 'Blue Tang',
    unlockStreakDay: 7,
    accessoryNames: [
      'Pita Arus',
      'Mahkota Karang',
      'Jubah Planaria',
      'Topi Karang',
      'Kacamata Laut',
      'Syal Anemon',
      'Kalung Perak',
      'Baret Arus',
    ],
  ),
];

const List<AccessoryColorDef> accessoryColors = [
  AccessoryColorDef('kuning', 'Kuning', 0xFFFFC94D),
  AccessoryColorDef('biru', 'Biru', 0xFF4DA8FF),
  AccessoryColorDef('ungu', 'Ungu', 0xFFB07CFF),
  AccessoryColorDef('oranye', 'Oranye', 0xFFFF8A4D),
  AccessoryColorDef('pink', 'Merah Muda', 0xFFFF7DBA),
  AccessoryColorDef('hijau', 'Hijau', 0xFF63E6A6),
];

/// Base 0..2 — hanya bisa didapat dari streak.
const int streakAccessoryBases = 3;

/// Base 3..7 — hanya bisa didapat dari Mystery Chest.
const int chestAccessoryBases = 5;

/// Total base aksesoris per hewan (8).
const int totalAccessoryBases = streakAccessoryBases + chestAccessoryBases;

/// Batas aksesoris streak per hewan (cap lama, tetap 3).
const int maxAccessoriesPerAnimal = streakAccessoryBases;

/// Banyak slot visual per hewan; base memakai tampilan `base % 3`.
const int accessoryVisualSlots = 3;

/// Batas hari yang dipakai menyeimbangkan peluang drop.
const int balanceHorizonDay = 50;

/// Peluang aksesoris pada hari streak ke-[streakDay]: 45% di hari 4,
/// turun 6 poin per hari, lantai 8% (dan nol sebelum hari 4).
double accessoryChance(int streakDay) {
  if (streakDay < 4) return 0;
  final linear = 0.45 - 0.06 * (streakDay - 4);
  return linear < 0.08 ? 0.08 : linear;
}

String accessoryKey(String animalId, int baseIndex, String colorId) =>
    '$animalId:$baseIndex:$colorId';

/// Ambil definisi warna dari key aksesoris terenkoded; null bila tak dikenal.
AccessoryColorDef? accessoryColorOf(String key) {
  final parts = key.split(':');
  if (parts.length != 3) return null;
  for (final color in accessoryColors) {
    if (color.id == parts[2]) return color;
  }
  return null;
}

/// Label manusia, mis. `Topi Krill (Kuning)`; key mentah bila tak dikenal.
String accessoryLabel(String key) {
  final parts = key.split(':');
  if (parts.length != 3) return key;
  CompanionDef? companion;
  for (final c in streakCompanions) {
    if (c.id == parts[0]) companion = c;
  }
  final color = accessoryColorOf(key);
  if (companion == null || color == null) return key;
  final index = int.tryParse(parts[1]);
  if (index == null || index < 0 || index >= companion.accessoryNames.length) {
    return key;
  }
  return '${companion.accessoryNames[index]} (${color.name})';
}

/// Hadiah hasil roll satu hari streak.
class StreakGrant {
  const StreakGrant({this.animalId, this.accessoryKey});

  final String? animalId;
  final String? accessoryKey;

  bool get isEmpty => animalId == null && accessoryKey == null;

  /// Baris untuk layar Win-State.
  List<String> get labels => [
    if (animalId != null) '${_companion(animalId!).name} bergabung ke terumbu!',
    if (accessoryKey != null)
      'Aksesoris baru: ${accessoryLabel(accessoryKey!)}',
  ];

  /// Perubahan Collection bila hadiah ini disimpan; aksesoris baru
  /// otomatis terpasang bila slot visual hewan itu masih kosong.
  Collection applyTo(Collection collection) => autoEquipGrant(
    collection.copyWith(
      animalsOwned: [...collection.animalsOwned, ?animalId],
      accessoriesOwned: [...collection.accessoriesOwned, ?accessoryKey],
    ),
    accessoryKey,
  );
}

/// Roll hadiah untuk hari streak ke-[streakDay] (dipanggil hanya saat
/// streak bertambah). Idempoten untuk hewan; roll aksesoris memakai [rng].
StreakGrant rollStreakRewards({
  required int streakDay,
  required Collection collection,
  required math.Random rng,
}) {
  String? newAnimal;
  for (final companion in streakCompanions) {
    if (companion.unlockStreakDay == streakDay &&
        !collection.animalsOwned.contains(companion.id)) {
      newAnimal = companion.id;
    }
  }

  // Hewan baru dihitung sudah tersedia untuk roll aksesoris hari yang sama?
  // Tidak: hari 1/3/7 < 4, jadi tidak pernah bersinggungan.
  final available = [
    for (final companion in streakCompanions)
      if (newAnimal == companion.id ||
          collection.animalsOwned.contains(companion.id))
        companion,
  ];

  String? droppedKey;
  if (available.isNotEmpty && rng.nextDouble() < accessoryChance(streakDay)) {
    // Pilih hewan dengan aksesoris streak (base 0..2) paling sedikit (adil,
    // berputar); seri dimenangkan hewan yang lebih dulu dibuka. Base chest
    // (3..7) tidak dihitung — streak hanya memberi base 0..2.
    int countOf(String animalId) =>
        streakBasesOwned(collection, animalId).length;
    var best = available.first;
    var bestCount = countOf(best.id);
    for (final companion in available.skip(1)) {
      final count = countOf(companion.id);
      if (count < bestCount && count < maxAccessoriesPerAnimal) {
        best = companion;
        bestCount = count;
      }
    }
    if (bestCount < maxAccessoriesPerAnimal) {
      final color = accessoryColors[rng.nextInt(accessoryColors.length)];
      droppedKey = accessoryKey(best.id, bestCount, color.id);
    }
  }

  return StreakGrant(animalId: newAnimal, accessoryKey: droppedKey);
}

CompanionDef _companion(String id) =>
    streakCompanions.firstWhere((c) => c.id == id);

int baseIndexOf(String key) {
  final parts = key.split(':');
  return parts.length == 3 ? int.tryParse(parts[1]) ?? -1 : -1;
}

/// Bagian `hewan:base` dari key — identitas base tanpa warna.
String basePart(String key) {
  final parts = key.split(':');
  return parts.length == 3 ? '${parts[0]}:${parts[1]}' : key;
}

/// Slot visual untuk base ini (kepala/wajah/leher).
int accessorySlotOf(String key) {
  final base = baseIndexOf(key);
  return base < 0 ? -1 : base % accessoryVisualSlots;
}

List<int> streakBasesOwned(Collection collection, String animalId) => collection
    .accessoriesOwned
    .where((k) => k.startsWith('$animalId:'))
    .map(baseIndexOf)
    .where((b) => b >= 0 && b < streakAccessoryBases)
    .toList();

List<int> chestBasesOwned(Collection collection, String animalId) => collection
    .accessoriesOwned
    .where((k) => k.startsWith('$animalId:'))
    .map(baseIndexOf)
    .where(
      (b) =>
          b >= streakAccessoryBases &&
          b < streakAccessoryBases + chestAccessoryBases,
    )
    .toList();

/// Base sudah terbuka bila ada varian warna apa pun untuk base itu.
bool baseUnlocked(Collection collection, String key) =>
    collection.accessoriesOwned.any((k) => basePart(k) == basePart(key));

Set<String> colorsOwnedForBase(Collection collection, String baseKey) =>
    collection.accessoriesOwned
        .where((k) => basePart(k) == baseKey)
        .map((k) => k.split(':').last)
        .toSet();

/// Drop Mystery Chest 7.5%: base chest baru (3..7) + warna acak, dari hewan
/// acak yang base chest-nya belum penuh. Null bila semua hewan penuh
/// (atau belum ada hewan) — pemanggil jatuh ke spin warna / fallback.
String? rollChestBaseDrop(Collection collection, math.Random rng) {
  final candidates = [
    for (final companion in streakCompanions)
      if (collection.animalsOwned.contains(companion.id) &&
          chestBasesOwned(collection, companion.id).length <
              chestAccessoryBases)
        companion,
  ];
  if (candidates.isEmpty) return null;
  final pick = candidates[rng.nextInt(candidates.length)];
  final owned = chestBasesOwned(collection, pick.id).toSet();
  int base = streakAccessoryBases;
  while (owned.contains(base)) {
    base++;
  }
  final color = accessoryColors[rng.nextInt(accessoryColors.length)];
  return accessoryKey(pick.id, base, color.id);
}

/// Pasang aksesoris [key] pada hewan-nya: hanya boleh bila key sudah
/// dimiliki dan base-nya terbuka; satu slot visual hanya menampung satu.
Collection equipAccessory(Collection collection, String key) {
  if (!collection.accessoriesOwned.contains(key)) return collection;
  final animal = key.split(':').first;
  final slot = accessorySlotOf(key);
  return collection.copyWith(
    equipped: [
      for (final e in collection.equipped)
        if (!(e.split(':').first == animal && accessorySlotOf(e) == slot)) e,
      key,
    ],
  );
}

/// Lepas satu aksesoris yang sedang dipakai.
Collection unequipAccessory(Collection collection, String key) => collection
    .copyWith(equipped: collection.equipped.where((e) => e != key).toList());

/// Auto-pasang hadiah baru bila slot visual hewan itu masih kosong.
Collection autoEquipGrant(Collection collection, String? key) {
  if (key == null) return collection;
  final animal = key.split(':').first;
  final slot = accessorySlotOf(key);
  final occupied = collection.equipped.any(
    (e) => e.split(':').first == animal && accessorySlotOf(e) == slot,
  );
  return occupied ? collection : equipAccessory(collection, key);
}

/// Drop Mystery Chest 15%: warna baru untuk base yang sudah dibuka
/// (hanya warna yang bisa didapat dari chest selain base chest). Null bila
/// semua base sudah punya semua warna — pemanggil memakai fallback XP.
String? rollChestColorDrop(Collection collection, math.Random rng) {
  final openBases = collection.accessoriesOwned
      .map(basePart)
      .toSet()
      .where(
        (bk) =>
            colorsOwnedForBase(collection, bk).length < accessoryColors.length,
      )
      .toList();
  if (openBases.isEmpty) return null;
  final baseKey = openBases[rng.nextInt(openBases.length)];
  final owned = colorsOwnedForBase(collection, baseKey);
  final remaining = accessoryColors
      .where((c) => !owned.contains(c.id))
      .toList();
  final parts = baseKey.split(':');
  final color = remaining[rng.nextInt(remaining.length)];
  return accessoryKey(parts[0], int.parse(parts[1]), color.id);
}
