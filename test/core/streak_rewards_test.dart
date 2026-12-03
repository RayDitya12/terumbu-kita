import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:terumbu_kita/core/utils/streak_rewards.dart';
import 'package:terumbu_kita/data/models/collection.dart';

/// Random yang selalu mengembalikan nilai tetap berurutan (untuk alur pasti).
class _FixedRandom implements math.Random {
  _FixedRandom(this.values) : _index = 0;
  final List<double> values;
  int _index;

  @override
  double nextDouble() => values[_index++ % values.length];

  @override
  int nextInt(int max) => nextDouble().round() % max;

  @override
  bool nextBool() => nextDouble() >= 0.5;

  @override
  noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  Collection owned({
    List<String> animals = const [],
    List<String> acc = const [],
    List<String> equipped = const [],
  }) => Collection(
    animalsOwned: animals,
    accessoriesOwned: acc,
    equipped: equipped,
  );

  group('jadwal pasti 30 hari (spec §15 T-04)', () {
    test('3 hewan (1/3/7) + 9 base aksesoris, 3 per hewan base naik urut', () {
      final animals = streakRewardSchedule.where((e) => e.isAnimal).toList();
      expect([for (final e in animals) e.day], [1, 3, 7]);
      expect(
        [for (final e in animals) e.animalId],
        ['udang', 'nemo', 'bluetang'],
      );

      final accessories = streakRewardSchedule
          .where((e) => !e.isAnimal)
          .toList();
      expect(accessories.length, 9);
      for (final animalId in ['udang', 'nemo', 'bluetang']) {
        final bases = accessories
            .where((e) => e.animalId == animalId)
            .map((e) => e.accessoryBase)
            .toList();
        expect(bases, [0, 1, 2], reason: '$animalId: 3 base urut');
      }
    });

    test(
      'hari unik 1..30; semua key valid, terurut naik, dan tak duplikat',
      () {
        final days = [for (final e in streakRewardSchedule) e.day];
        expect(days.toSet().length, days.length);
        for (final day in days) {
          expect(day, inInclusiveRange(1, 30));
        }
        final keys = [
          for (final e in streakRewardSchedule)
            if (!e.isAnimal) e.accessoryKey!,
        ];
        expect(keys.toSet().length, keys.length);
        for (final key in keys) {
          expect(accessoryColorOf(key), isNotNull, reason: key);
          final base = baseIndexOf(key);
          expect(base, inInclusiveRange(0, streakAccessoryBases - 1));
        }
      },
    );

    test(
      'entri per hari sesuai tabel: hewan dan aksesoris base+warna tetap',
      () {
        expect(
          streakRewardForDay(1, collection: const Collection()).animalId,
          'udang',
        );
        expect(
          streakRewardForDay(3, collection: owned(animals: ['udang'])).animalId,
          'nemo',
        );
        expect(
          streakRewardForDay(
            7,
            collection: owned(animals: ['udang', 'nemo']),
          ).animalId,
          'bluetang',
        );
        expect(
          streakRewardForDay(
            2,
            collection: owned(animals: ['udang']),
          ).accessoryKey,
          'udang:0:kuning',
        );
        expect(
          streakRewardForDay(
            4,
            collection: owned(animals: ['udang', 'nemo']),
          ).accessoryKey,
          'nemo:0:hijau',
        );
        expect(
          streakRewardForDay(
            30,
            collection: owned(animals: ['bluetang']),
          ).accessoryKey,
          'bluetang:2:pink',
        );
      },
    );

    test('hari tanpa entri jadwal → grant kosong', () {
      for (final day in [6, 9, 11, 15, 21, 29, 31, 40, 50]) {
        expect(
          streakRewardForDay(day, collection: const Collection()).isEmpty,
          isTrue,
          reason: 'hari $day tidak ada di jadwal',
        );
      }
    });

    test('item yang sudah dimiliki tidak diberikan ulang (streak diulang)', () {
      expect(
        streakRewardForDay(1, collection: owned(animals: ['udang'])).isEmpty,
        isTrue,
      );
      expect(
        streakRewardForDay(
          2,
          collection: owned(acc: ['udang:0:kuning']),
        ).isEmpty,
        isTrue,
      );
    });
  });

  group('simulasi streak 1..50 dengan jadwal pasti', () {
    test('hari 30: tepat 3 hewan + 9 aksesoris; auto-equip base pertama; '
        'hari 31..50 tanpa hadiah baru', () {
      var collection = const Collection();
      var grants = 0;
      for (var day = 1; day <= 30; day++) {
        final grant = streakRewardForDay(day, collection: collection);
        if (!grant.isEmpty) grants++;
        collection = grant.applyTo(collection);
      }
      expect(grants, streakRewardSchedule.length);
      expect(collection.animalsOwned, ['udang', 'nemo', 'bluetang']);
      for (final animalId in ['udang', 'nemo', 'bluetang']) {
        final bases = collection.accessoriesOwned
            .where((key) => key.startsWith('$animalId:'))
            .map(baseIndexOf)
            .toList();
        expect(bases..sort(), [0, 1, 2], reason: animalId);
      }
      // Base 0..2 memakai slot visual berbeda → semua hadiah terpasang.
      expect(collection.equipped.toSet(), collection.accessoriesOwned.toSet());

      for (var day = 31; day <= 50; day++) {
        expect(
          streakRewardForDay(day, collection: collection).isEmpty,
          isTrue,
          reason: 'hari $day harus tanpa hadiah',
        );
      }
      expect(collection.accessoriesOwned.length, 9);
    });
  });

  group('drop base aksesoris dari chest (base 3..7)', () {
    test('belum ada hewan → null', () {
      expect(
        rollChestBaseDrop(const Collection(), _FixedRandom([0, 0])),
        isNull,
      );
    });

    test('memberi base chest terendah yang belum dimiliki + warna acak', () {
      final collection = owned(animals: ['udang']);
      expect(
        rollChestBaseDrop(collection, _FixedRandom([0, 0])),
        'udang:3:kuning',
      );

      final partial = owned(
        animals: ['udang'],
        acc: ['udang:3:kuning', 'udang:4:biru'],
      );
      // kandidat hewan = [udang] → base lowest unowned = 5, warna idx 0.
      expect(
        rollChestBaseDrop(partial, _FixedRandom([0, 0])),
        'udang:5:kuning',
      );
    });

    test('hewan dipilih acak dari yang belum penuh base chest-nya', () {
      final collection = owned(animals: ['udang', 'nemo', 'bluetang']);
      // Udang penuh (3..7), nemo & bluetang kosong → kandidat [nemo, bluetang].
      final full = owned(
        animals: ['udang', 'nemo', 'bluetang'],
        acc: [
          'udang:3:kuning',
          'udang:4:kuning',
          'udang:5:kuning',
          'udang:6:kuning',
          'udang:7:kuning',
        ],
      );
      expect(rollChestBaseDrop(full, _FixedRandom([0, 0])), 'nemo:3:kuning');
      expect(
        rollChestBaseDrop(full, _FixedRandom([0.99, 0])),
        'bluetang:3:kuning',
      );
      expect(
        rollChestBaseDrop(collection, _FixedRandom([0, 0])),
        'udang:3:kuning',
      );
    });

    test('semua hewan penuh base chest → null', () {
      final collection = owned(
        animals: ['udang', 'nemo', 'bluetang'],
        acc: [
          for (final animal in ['udang', 'nemo', 'bluetang'])
            for (var base = 3; base < totalAccessoryBases; base++)
              '$animal:$base:kuning',
        ],
      );
      expect(rollChestBaseDrop(collection, _FixedRandom([0, 0])), isNull);
    });
  });

  group('drop warna dari chest (spin warna)', () {
    test('belum punya aksesoris → null', () {
      final collection = owned(animals: ['udang'], acc: []);
      expect(rollChestColorDrop(collection, _FixedRandom([0, 0])), isNull);
    });

    test('hanya warna baru untuk base yang sudah terbuka', () {
      final collection = owned(animals: ['udang'], acc: ['udang:0:kuning']);
      // base terbuka = {udang:0}; warna tersisa mulai biru.
      expect(
        rollChestColorDrop(collection, _FixedRandom([0, 0])),
        'udang:0:biru',
      );
      final second = rollChestColorDrop(
        owned(animals: ['udang'], acc: ['udang:0:kuning', 'udang:0:biru']),
        _FixedRandom([0, 0]),
      );
      expect(second, 'udang:0:ungu');
    });

    test('base lain yang belum terbuka tidak dapat warna via chest', () {
      final collection = owned(
        animals: ['udang'],
        acc: ['udang:0:kuning', 'udang:3:biru'],
      );
      // Kandidat base = udang:0 dan udang:3 (keduanya terbuka), bukan :1/:2.
      final seen = <String>{};
      for (final seed in [0, 1, 2, 3, 4, 5]) {
        final key = rollChestColorDrop(collection, math.Random(seed));
        expect(key, anyOf(startsWith('udang:0:'), startsWith('udang:3:')));
        seen.add(key!);
      }
      expect(seen.length, greaterThan(1));
    });

    test('semua base punya semua warna → null', () {
      final collection = owned(
        animals: ['udang'],
        acc: [
          for (final base in [0, 3])
            for (final color in accessoryColors) 'udang:$base:${color.id}',
        ],
      );
      expect(rollChestColorDrop(collection, _FixedRandom([0, 0])), isNull);
    });
  });

  group('equip aksesoris', () {
    test('hanya key yang dimiliki yang bisa dipasang', () {
      final collection = owned(animals: ['udang'], acc: ['udang:0:kuning']);
      expect(equipAccessory(collection, 'udang:0:biru').equipped, isEmpty);
      expect(equipAccessory(collection, 'udang:0:kuning').equipped, [
        'udang:0:kuning',
      ]);
    });

    test('satu slot visual menampung satu aksesoris per hewan', () {
      // base 0 dan 3 sama-sama slot kepala (base % 3 == 0).
      var collection = owned(
        animals: ['udang'],
        acc: ['udang:0:kuning', 'udang:3:biru', 'udang:1:ungu'],
      );
      collection = equipAccessory(collection, 'udang:0:kuning');
      collection = equipAccessory(collection, 'udang:1:ungu');
      expect(collection.equipped, ['udang:0:kuning', 'udang:1:ungu']);
      collection = equipAccessory(collection, 'udang:3:biru');
      expect(collection.equipped.toSet(), {
        'udang:3:biru',
        'udang:1:ungu',
      }, reason: 'base 3 menggantikan base 0 di slot kepala');
    });

    test('hewan berbeda punya slot sendiri', () {
      var collection = owned(
        animals: ['udang', 'nemo'],
        acc: ['udang:0:kuning', 'nemo:0:biru'],
      );
      collection = equipAccessory(collection, 'udang:0:kuning');
      collection = equipAccessory(collection, 'nemo:0:biru');
      expect(collection.equipped.toSet(), {'udang:0:kuning', 'nemo:0:biru'});
    });

    test('auto-pasang hadiah: hanya saat slot kosong', () {
      var collection = owned(animals: ['udang'], acc: ['udang:0:kuning']);
      collection = autoEquipGrant(
        collection.copyWith(
          accessoriesOwned: [...collection.accessoriesOwned, 'udang:1:biru'],
        ),
        'udang:1:biru',
      );
      expect(collection.equipped, ['udang:1:biru']);

      // Slot wajah terisi → hadiah base 4 (slot 1) tidak auto-pasang.
      final withSlot = equipAccessory(collection, 'udang:1:biru');
      final later = withSlot.copyWith(
        accessoriesOwned: [...withSlot.accessoriesOwned, 'udang:4:ungu'],
      );
      expect(autoEquipGrant(later, 'udang:4:ungu').equipped, ['udang:1:biru']);
      expect(autoEquipGrant(later, null).equipped, ['udang:1:biru']);
    });

    test('StreakGrant.applyTo otomatis memasang aksesoris jadwal', () {
      final collection = owned(animals: ['udang'], acc: ['udang:0:kuning']);
      final grant = streakRewardForDay(5, collection: collection);
      expect(grant.accessoryKey, 'udang:1:biru');
      final updated = grant.applyTo(collection);
      expect(
        updated.accessoriesOwned.length,
        collection.accessoriesOwned.length + 1,
      );
      expect(updated.equipped.length, 1);
      expect(updated.equipped.first, grant.accessoryKey);
    });

    test('unequip melepas tanpa menghapus kepemilikan', () {
      final collection = owned(
        animals: ['udang'],
        acc: ['udang:0:kuning'],
        equipped: ['udang:0:kuning'],
      );
      final updated = unequipAccessory(collection, 'udang:0:kuning');
      expect(updated.equipped, isEmpty);
      expect(updated.accessoriesOwned, ['udang:0:kuning']);
    });

    test('baseUnlocked: warna lain dari base terbuka dianggap terbuka', () {
      final collection = owned(animals: ['udang'], acc: ['udang:0:kuning']);
      expect(baseUnlocked(collection, 'udang:0:biru'), isTrue);
      expect(baseUnlocked(collection, 'udang:3:biru'), isFalse);
    });
  });

  group('simulasi lengkap streak + chest sampai koleksi penuh', () {
    test('8 base & 6 warna per hewan eventually tercapai; null saat penuh', () {
      var collection = const Collection();
      final rng = math.Random(11);
      // Jadwal streak 30 hari → base 0..2 tiap hewan pasti terisi.
      for (var day = 1; day <= 30; day++) {
        collection = streakRewardForDay(
          day,
          collection: collection,
        ).applyTo(collection);
      }
      // 400 chest: base drop lalu spin warna, fallback XP saat null.
      for (var i = 0; i < 400; i++) {
        final baseDrop = rollChestBaseDrop(collection, rng);
        final key = baseDrop ?? rollChestColorDrop(collection, rng);
        if (key == null) continue;
        collection = autoEquipGrant(
          collection.copyWith(
            accessoriesOwned: {...collection.accessoriesOwned, key}.toList(),
          ),
          key,
        );
      }
      for (final animal in ['udang', 'nemo', 'bluetang']) {
        final bases = collection.accessoriesOwned
            .where((k) => k.startsWith('$animal:'))
            .map(baseIndexOf)
            .toSet();
        expect(bases.length, totalAccessoryBases, reason: '$animal bases');
        // Kap 8 per hewan tidak pernah terlampaui.
        expect(
          collection.accessoriesOwned
              .where((k) => k.startsWith('$animal:'))
              .length,
          greaterThanOrEqualTo(totalAccessoryBases),
        );
      }
      expect(rollChestBaseDrop(collection, rng), isNull);
      // Spin warna masih mungkin (6 warna per base), lalu null saat saturated.
      var guard = 0;
      while (rollChestColorDrop(collection, rng) != null && guard < 10000) {
        final key = rollChestColorDrop(collection, rng)!;
        collection = collection.copyWith(
          accessoriesOwned: {...collection.accessoriesOwned, key}.toList(),
        );
        guard++;
      }
      // Total key tak pernah melebihi 8 base x 6 warna x 3 hewan.
      expect(
        collection.accessoriesOwned.length,
        lessThanOrEqualTo(totalAccessoryBases * accessoryColors.length * 3),
      );
      // Slot terisi maksimal 3 per hewan.
      for (final animal in ['udang', 'nemo', 'bluetang']) {
        expect(
          collection.equipped.where((k) => k.startsWith('$animal:')).length,
          lessThanOrEqualTo(accessoryVisualSlots),
        );
      }
    });

    test('label & slot visual untuk base chest', () {
      expect(accessoryLabel('udang:3:kuning'), 'Baret Nakhoda (Kuning)');
      expect(accessoryLabel('nemo:7:pink'), 'Pita Ekor (Merah Muda)');
      expect(accessorySlotOf('udang:0:kuning'), 0);
      expect(accessorySlotOf('udang:2:biru'), 2);
      expect(accessorySlotOf('udang:3:biru'), 0);
      expect(accessorySlotOf('udang:7:ungu'), 1);
    });
  });

  group('label & warna', () {
    test('accessoryLabel merangkai base + warna', () {
      expect(accessoryLabel('udang:0:kuning'), 'Topi Krill (Kuning)');
      expect(accessoryLabel('nemo:2:hijau'), 'Gelang Karang (Hijau)');
      expect(accessoryLabel('bluetang:1:oranye'), 'Mahkota Karang (Oranye)');
      expect(accessoryLabel('udang:9:kuning'), 'udang:9:kuning');
    });

    test('warna unknown → null; warna dikenal punya ARGB', () {
      expect(accessoryColorOf('udang:0:hello'), isNull);
      expect(accessoryColorOf('udang:0:kuning')!.argb, 0xFFFFC94D);
    });

    test('grant memberi dua label saat hewan dan aksesoris sekaligus', () {
      final grant = StreakGrant(
        animalId: 'bluetang',
        accessoryKey: accessoryKey('bluetang', 0, 'ungu'),
      );
      expect(grant.labels, [
        'Blue Tang bergabung ke terumbu!',
        'Aksesoris baru: Pita Arus (Ungu)',
      ]);
    });
  });
}
