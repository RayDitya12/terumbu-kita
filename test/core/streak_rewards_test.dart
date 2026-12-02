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

  group('unlock hewan pasti (hari 1/3/7)', () {
    test('hari 1 udang, hari 3 nemo, hari 7 bluetang', () {
      var collection = const Collection();
      final day1 = rollStreakRewards(
        streakDay: 1,
        collection: collection,
        rng: _FixedRandom([0.99]),
      );
      expect(day1.animalId, 'udang');
      expect(day1.accessoryKey, isNull); // hari < 4: tidak ada roll.
      collection = day1.applyTo(collection);

      final day3 = rollStreakRewards(
        streakDay: 3,
        collection: collection,
        rng: _FixedRandom([0.99]),
      );
      expect(day3.animalId, 'nemo');
      collection = day3.applyTo(collection);

      final day7 = rollStreakRewards(
        streakDay: 7,
        collection: collection,
        rng: _FixedRandom([0.99]),
      );
      expect(day7.animalId, 'bluetang');
    });

    test('hewan yang sudah dimiliki tidak diberikan ulang', () {
      final grant = rollStreakRewards(
        streakDay: 1,
        collection: owned(animals: ['udang']),
        rng: _FixedRandom([0.99]),
      );
      expect(grant.animalId, isNull);
    });

    test('streak putus lalu jalan lagi: tanpa unlock baru', () {
      final grant = rollStreakRewards(
        streakDay: 1,
        collection: owned(animals: ['udang', 'nemo', 'bluetang']),
        rng: _FixedRandom([0.99]),
      );
      expect(grant.isEmpty, isTrue);
    });
  });

  group('peluang aksesoris menurun (CD7, disetel s.d. hari 50)', () {
    test('nol sebelum hari 4; 45% di hari 4; turun 6pp/hari; lantai 8%', () {
      expect(accessoryChance(3), 0);
      expect(accessoryChance(4), closeTo(0.45, 1e-9));
      expect(accessoryChance(5), closeTo(0.39, 1e-9));
      expect(accessoryChance(10), closeTo(0.09, 1e-9));
      expect(accessoryChance(11), closeTo(0.08, 1e-9));
      expect(accessoryChance(50), closeTo(0.08, 1e-9));
    });

    test('peluang monoton tidak naik terhadap hari', () {
      for (var day = 4; day < balanceHorizonDay; day++) {
        expect(
          accessoryChance(day + 1),
          lessThanOrEqualTo(accessoryChance(day)),
        );
      }
    });
  });

  group('pemilihan hewan & batas 3 aksesoris', () {
    test('roll berputar dari hewan dengan aksesoris paling sedikit', () {
      var collection = owned(
        animals: ['udang', 'nemo', 'bluetang'],
        acc: ['udang:0:kuning', 'udang:1:biru', 'nemo:0:pink'],
      );
      // always-hit: hewan terpilih = nemo (1) vs bluetang (0) → bluetang.
      final grant = rollStreakRewards(
        streakDay: 8,
        collection: collection,
        rng: _FixedRandom([0, 0]),
      );
      expect(grant.accessoryKey, startsWith('bluetang:0:'));
      collection = grant.applyTo(collection);

      // Sekarang semua punya 1... udang 2, nemo 1, bluetang 1 → nemo/bluetang
      // seri 1; nemo lebih dulu dibuka → nemo.
      final next = rollStreakRewards(
        streakDay: 9,
        collection: collection,
        rng: _FixedRandom([0, 0]),
      );
      expect(next.accessoryKey, startsWith('nemo:1:'));
    });

    test('hari 4 drop pertama selalu untuk udang (baru punya udang)', () {
      final collection = owned(animals: ['udang', 'nemo']);
      final grant = rollStreakRewards(
        streakDay: 4,
        collection: collection,
        rng: _FixedRandom([0, 0]),
      );
      expect(grant.accessoryKey, 'udang:0:kuning');
    });

    test('kap 3 per hewan: tidak ada lagi drop saat semua penuh', () {
      final collection = owned(
        animals: ['udang', 'nemo', 'bluetang'],
        acc: [
          'udang:0:kuning',
          'udang:1:biru',
          'udang:2:ungu',
          'nemo:0:kuning',
          'nemo:1:biru',
          'nemo:2:ungu',
          'bluetang:0:kuning',
          'bluetang:1:biru',
          'bluetang:2:ungu',
        ],
      );
      final grant = rollStreakRewards(
        streakDay: 12,
        collection: collection,
        rng: _FixedRandom([0, 0]), // selalu hit → tetap tidak ada hadiah.
      );
      expect(grant.isEmpty, isTrue);
    });
  });

  group('simulasi streak 50 hari', () {
    test('seed tetap: tiap hewan <= 3 aksesoris, total masuk akal', () {
      var collection = const Collection();
      final rng = math.Random(7);
      var totalAccessories = 0;
      for (var day = 1; day <= 50; day++) {
        final grant = rollStreakRewards(
          streakDay: day,
          collection: collection,
          rng: rng,
        );
        collection = grant.applyTo(collection);
        totalAccessories += grant.accessoryKey == null ? 0 : 1;
      }
      expect(collection.animalsOwned, ['udang', 'nemo', 'bluetang']);
      for (final animalId in ['udang', 'nemo', 'bluetang']) {
        final count = collection.accessoriesOwned
            .where((key) => key.startsWith('$animalId:'))
            .length;
        expect(count, lessThanOrEqualTo(maxAccessoriesPerAnimal));
      }
      // Peluang hari 4..50 menjumlah ~5; longgarkan 1..9 agar tak rapuh.
      expect(totalAccessories, inInclusiveRange(1, 9));
      // Semua key unik (base indeks != duplikat warna kebetulan).
      expect(collection.accessoriesOwned.toSet().length, totalAccessories);
    });

    test('always-hit sampai hari 50: tepat 9 aksesoris, base naik urut', () {
      var collection = const Collection();
      final rng = _FixedRandom([0, 0]);
      for (var day = 1; day <= balanceHorizonDay; day++) {
        collection = rollStreakRewards(
          streakDay: day,
          collection: collection,
          rng: rng,
        ).applyTo(collection);
      }
      expect(collection.accessoriesOwned.length, 9);
      for (final animalId in ['udang', 'nemo', 'bluetang']) {
        final bases = collection.accessoriesOwned
            .where((key) => key.startsWith('$animalId:'))
            .map((key) => key.split(':')[1])
            .toList();
        expect(bases, ['0', '1', '2']);
      }
    });
  });

  group('streak hanya menghitung base 0..2', () {
    test('base chest (3..7) tidak memengaruhi pemilihan & kap streak', () {
      final collection = owned(
        animals: ['udang', 'nemo', 'bluetang'],
        acc: [
          'udang:0:kuning',
          'udang:1:biru',
          'udang:3:pink',
          'udang:4:ungu',
          'udang:5:oranye',
          'nemo:0:kuning',
        ],
      );
      // udang punya 2 base streak (bukan 5), nemo 1, bluetang 0 → bluetang.
      final toBluetang = rollStreakRewards(
        streakDay: 8,
        collection: collection,
        rng: _FixedRandom([0, 0]),
      );
      expect(toBluetang.accessoryKey, startsWith('bluetang:0:'));

      // Setelah bluetang 1 dan nemo tetap 1: seri dimenangkan nemo (lebih
      // dulu dibuka); udang tetap boleh dapat base 2 meski total 5 key.
      final afterBluetang = toBluetang.applyTo(collection);
      final next = rollStreakRewards(
        streakDay: 9,
        collection: afterBluetang,
        rng: _FixedRandom([0, 0]),
      );
      expect(next.accessoryKey, startsWith('nemo:1:'));

      final nemoFull = next.applyTo(afterBluetang);
      final bluetangNext = rollStreakRewards(
        streakDay: 10,
        collection: nemoFull,
        rng: _FixedRandom([0, 0]),
      );
      // bluetang paling sedikit (1 vs udang 2 & nemo 2) → bluetang:1.
      expect(bluetangNext.accessoryKey, startsWith('bluetang:1:'));

      // Udang (2 streak + 3 chest) tetap boleh dapat base 2: bila ia
      // paling sedikit sendiri, kap dihitung dari base streak saja.
      final udangOnly = owned(
        animals: ['udang'],
        acc: [
          'udang:0:kuning',
          'udang:1:biru',
          'udang:3:pink',
          'udang:4:ungu',
          'udang:5:oranye',
        ],
      );
      final udangDrop = rollStreakRewards(
        streakDay: 10,
        collection: udangOnly,
        rng: _FixedRandom([0, 0]),
      );
      expect(udangDrop.accessoryKey, startsWith('udang:2:'));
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

    test('StreakGrant.applyTo otomatis memasang aksesoris pertama', () {
      final collection = owned(animals: ['udang'], acc: ['udang:0:kuning']);
      final grant = rollStreakRewards(
        streakDay: 5,
        collection: collection,
        rng: _FixedRandom([0, 0]),
      );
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
      // Streak 50 hari always-hit → base 0..2 tiap hewan pasti terisi.
      for (var day = 1; day <= balanceHorizonDay; day++) {
        collection = rollStreakRewards(
          streakDay: day,
          collection: collection,
          rng: _FixedRandom([0, 0]),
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
