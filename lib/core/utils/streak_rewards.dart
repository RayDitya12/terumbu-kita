import 'dart:math' as math;

import '../../data/models/collection.dart';

/// Hadiah hewan temani streak + aksesorisnya (ide pengguna, revisi pasca-v0.2).
///
/// Hewan: udang (hari 1), nemo (hari 3), bluetang (hari 7) — pasti didapat.
/// Aksesoris: mulai hari ke-4 tiap hari streak bertambah ada peluang drop;
/// peluangnya makin hari makin kecil dan tiap hewan maksimal 3 aksesoris,
/// sehingga keseimbangan dihitung sampai hari ke-[balanceHorizonDay].
/// Warna aksesoris ikut di-roll saat drop (dapat base + warna sekaligus).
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

const List<CompanionDef> streakCompanions = [
  CompanionDef(
    id: 'udang',
    name: 'Udang',
    unlockStreakDay: 1,
    accessoryNames: ['Topi Krill', 'Kacamata Rumput Laut', 'Syal Arus Dingin'],
  ),
  CompanionDef(
    id: 'nemo',
    name: 'Ikan Nemo',
    unlockStreakDay: 3,
    accessoryNames: ['Liontin Anemon', 'Topi Kapal Karam', 'Gelang Karang'],
  ),
  CompanionDef(
    id: 'bluetang',
    name: 'Blue Tang',
    unlockStreakDay: 7,
    accessoryNames: ['Pita Arus', 'Mahkota Karang', 'Jubah Planaria'],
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

const int maxAccessoriesPerAnimal = 3;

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

  /// Perubahan Collection bila hadiah ini disimpan.
  Collection applyTo(Collection collection) => collection.copyWith(
    animalsOwned: [...collection.animalsOwned, ?animalId],
    accessoriesOwned: [...collection.accessoriesOwned, ?accessoryKey],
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
    // Pilih hewan dengan aksesoris paling sedikit (adil, berputar);
    // seri dimenangkan hewan yang lebih dulu dibuka.
    int countOf(String animalId) => collection.accessoriesOwned
        .where((key) => key.startsWith('$animalId:'))
        .length;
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
