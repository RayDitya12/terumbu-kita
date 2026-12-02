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
  }) => Collection(animalsOwned: animals, accessoriesOwned: acc);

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
