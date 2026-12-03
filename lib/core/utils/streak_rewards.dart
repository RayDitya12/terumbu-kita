import 'dart:math' as math;

import '../../data/models/collection.dart';

/// Hadiah hewan temani streak + aksesorisnya (spec.md §15 T-04).
///
/// Jadwal **pasti 30 hari**, bukan undian peluang: hewan udang (hari 1),
/// nemo (hari 3), bluetang (hari 7), lalu 9 base aksesoris streak
/// (3 per hewan, base naik urut per hewan) pada hari-hari tetap sampai
/// hari 30; setelah hari 30 tidak ada lagi hadiah streak. Warna ikut
/// ditentukan per entri sehingga roadmap [streakRewardSchedule] dapat
/// menampilkan hadiah yang akan datang.
/// Base chest (3..7) hanya lewat Mystery Chest; warna baru untuk base yang
/// sudah terbuka juga lewat chest ([rollChestColorDrop]).
///
/// Fungsi murni tanpa keacakan untuk hadiah streak ([streakRewardForDay]).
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

/// Banyak slot visual per hewan; base memakai tampilan `base % 3`.
const int accessoryVisualSlots = 3;

/// Satu entri jadwal pasti hadiah streak pada hari ke-[day] (spec §15 T-04).
class StreakScheduleEntry {
  const StreakScheduleEntry.animal(this.day, this.animalId)
    : accessoryBase = null,
      colorId = null;

  const StreakScheduleEntry.accessory(
    this.day,
    this.animalId,
    this.accessoryBase,
    this.colorId,
  );

  final int day;
  final String animalId;
  final int? accessoryBase;
  final String? colorId;

  bool get isAnimal => accessoryBase == null;

  /// Key lengkap `hewan:base:warna`; null untuk entri hewan.
  String? get accessoryKey =>
      isAnimal ? null : '$animalId:$accessoryBase:$colorId';
}

/// Jadwal pasti hari-1..30: 3 hewan (1/3/7) + 9 base aksesoris (3 per
/// hewan, base naik urut, semua warna palet terpakai). CD2 + CD6: target
/// jangka pendek terlihat jelas lewat roadmap; tanpa faktor keberuntungan.
const List<StreakScheduleEntry> streakRewardSchedule = [
  StreakScheduleEntry.animal(1, 'udang'),
  StreakScheduleEntry.accessory(2, 'udang', 0, 'kuning'),
  StreakScheduleEntry.animal(3, 'nemo'),
  StreakScheduleEntry.accessory(4, 'nemo', 0, 'hijau'),
  StreakScheduleEntry.accessory(5, 'udang', 1, 'biru'),
  StreakScheduleEntry.animal(7, 'bluetang'),
  StreakScheduleEntry.accessory(8, 'bluetang', 0, 'ungu'),
  StreakScheduleEntry.accessory(10, 'nemo', 1, 'oranye'),
  StreakScheduleEntry.accessory(13, 'udang', 2, 'pink'),
  StreakScheduleEntry.accessory(16, 'bluetang', 1, 'biru'),
  StreakScheduleEntry.accessory(20, 'nemo', 2, 'kuning'),
  StreakScheduleEntry.accessory(30, 'bluetang', 2, 'pink'),
];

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

/// Hadiah satu hari streak sesuai jadwal pasti.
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

/// Hadiah untuk hari streak ke-[streakDay] (dipanggil hanya saat streak
/// bertambah), diambil dari [streakRewardSchedule]. Idempoten: entri yang
/// sudah dimiliki tidak diberikan ulang (streak bisa putus lalu dibangun
/// kembali melewati hari yang sama).
StreakGrant streakRewardForDay(
  int streakDay, {
  required Collection collection,
}) {
  for (final entry in streakRewardSchedule) {
    if (entry.day != streakDay) continue;
    if (entry.isAnimal) {
      return collection.animalsOwned.contains(entry.animalId)
          ? const StreakGrant()
          : StreakGrant(animalId: entry.animalId);
    }
    final key = entry.accessoryKey!;
    return collection.accessoriesOwned.contains(key)
        ? const StreakGrant()
        : StreakGrant(accessoryKey: key);
  }
  return const StreakGrant();
}

CompanionDef _companion(String id) =>
    streakCompanions.firstWhere((c) => c.id == id);

/// Nama hewan dari id (mis. untuk roadmap); null bila tak dikenal.
String? companionName(String id) {
  for (final companion in streakCompanions) {
    if (companion.id == id) return companion.name;
  }
  return null;
}

/// Nama tampil hewan: nama kustom dari Koleksi bila ada, jika tidak nama
/// bawaan (spec §15 T-13). Dipakai semua layar yang menyebut companion.
String companionDisplay(Collection collection, String id) =>
    collection.animalNames[id] ?? companionName(id) ?? id;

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
