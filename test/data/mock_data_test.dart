import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:terumbu_kita/core/constants/app_strings.dart';
import 'package:terumbu_kita/core/constants/game_rules.dart';
import 'package:terumbu_kita/core/utils/streak_rewards.dart';
import 'package:terumbu_kita/data/mock/mock_data.dart';

void main() {
  // Diperlukan supaya rootBundle dapat membaca aset asli (quiz.json).
  TestWidgetsFlutterBinding.ensureInitialized();

  MockDataLoader loaderWith(Map<String, String> files) =>
      MockDataLoader(reader: (path) async => files[path] ?? 'invalid{');

  test('community.json termuat ke typed model', () async {
    final loader = loaderWith({
      'assets/mock/community.json':
          '{"campus":"UC","leaderboard":[{"name":"Rani","xp":10,"avatarId":1}],'
          '"teams":[],"nationalCounterGrams":99,"joinHint":"halo"}',
    });
    final data = await loader.loadCommunity();
    expect(data.campus, 'UC');
    expect(data.leaderboard.single.name, 'Rani');
    expect(data.nationalCounterGrams, 99);
  });

  test('rewards memberi daftar voucher + disclaimer simulasi', () async {
    final loader = loaderWith({
      'assets/mock/rewards.json':
          '{"vouchers":[{"id":"v1","title":"Diskon","partner":"P",'
          '"condition":"C","quotaTotal":10,"quotaLeft":3}],'
          '"disclaimer":"simulasi"}',
    });
    final data = await loader.loadRewards();
    expect(data.vouchers.single.quotaLeft, 3);
    expect(data.disclaimer, 'simulasi');
  });

  test('aset korup menghasilkan data kosong, bukan exception', () async {
    final loader = loaderWith({});
    expect((await loader.loadCommunity()).leaderboard, isEmpty);
    expect(await loader.loadFacts(), isEmpty);
    expect(await loader.loadSpecies(), isEmpty);
  });

  test('bank soal Pilah Cepat ≥ 40 item dan lengkap (spec §15 T-14)', () async {
    final bank = await const MockDataLoader().loadQuizQuestions();
    expect(bank.length, greaterThanOrEqualTo(40));
    expect(bank.every((q) => q.label.isNotEmpty), isTrue);
    expect(bank.where((q) => q.recyclable), hasLength(greaterThan(0)));
    expect(bank.where((q) => !q.recyclable), hasLength(greaterThan(0)));
  });

  test('facts dan species termuat sebagai list', () async {
    final loader = loaderWith({
      'assets/mock/facts.json':
          '{"facts":[{"text":"a","source":"s"},{"text":"b"}]}',
      'assets/mock/species.json':
          '{"species":[{"id":"x","name":"X","rarity":"umum","minActions":0}]}',
    });
    final facts = await loader.loadFacts();
    expect(facts, hasLength(2));
    expect(facts[1].source, '');
    final species = await loader.loadSpecies();
    expect(species.single.name, 'X');
  });

  test(
    'profil kunjungan terparse dan dicari lewat id (spec §15 T-17)',
    () async {
      final loader = loaderWith({
        'assets/mock/community.json':
            '{"leaderboard":[{"name":"Dina","xp":120,"avatarId":1,"profileId":"dina"}],'
            '"teams":[{"id":"t1","name":"T","memberCount":1,'
            '"weeklyContribution":3,"memberIds":["eka"]}],'
            '"profiles":[{"id":"dina","name":"Dina","xp":120,"totalActions":20,'
            '"reefHealth":100,"badges":["streak_7"],'
            '"companions":[{"animalId":"udang","name":"Kiki",'
            '"equipped":["udang:0:kuning","bluetang:1:biru"]}]}]}',
      });
      final data = await loader.loadCommunity();
      final profile = data.profileById('dina');

      expect(profile, isNotNull);
      expect(profile!.name, 'Dina');
      expect(profile.xp, 120);
      expect(profile.totalActions, 20);
      expect(profile.badges, ['streak_7']);
      expect(data.leaderboard.single.profileId, 'dina');
      expect(data.teams.single.memberIds, ['eka']);
      // Key milik hewan lain tidak dipakai pada hewan ini.
      expect(profile.companions.single.worn, ['udang:0:kuning']);
      expect(profile.equippedKeys, ['udang:0:kuning']);
      expect(profile.companionNames, {'udang': 'Kiki'});
      // Id asing/kosong → null, bukan exception (spec §9: data korup aman).
      expect(data.profileById('tidak-ada'), isNull);
      expect(data.profileById(''), isNull);
    },
  );

  test('aset community.json: profil kunjungan koheren dengan leaderboard', () {
    // Aset dibaca langsung: rootBundle tidak pernah resolve di zona
    // fake-async, sama seperti bank soal Pilah Cepat.
    final data = CommunityData.fromJson(
      jsonDecode(File('assets/mock/community.json').readAsStringSync())
          as Map<String, dynamic>,
    );
    final animalIds = streakCompanions.map((c) => c.id).toSet();

    expect(data.profiles, isNotEmpty);
    for (final entry in data.leaderboard) {
      final profile = data.profileById(entry.profileId);
      expect(profile, isNotNull, reason: '${entry.name} tanpa data kunjungan');
      expect(profile!.name, entry.name);
      // Baris dan halaman kunjungan tidak boleh menyebut dua angka XP.
      expect(profile.xp, entry.xp, reason: 'XP ${entry.name} berbeda');
    }

    expect(
      data.profiles.map((p) => p.id).toSet(),
      hasLength(data.profiles.length),
      reason: 'id profil ganda',
    );
    for (final team in data.teams) {
      expect(team.memberIds, hasLength(team.memberCount));
      for (final id in team.memberIds) {
        expect(data.profileById(id), isNotNull, reason: '${team.name}: $id');
      }
    }

    for (final profile in data.profiles) {
      expect(
        profile.badges.length,
        lessThanOrEqualTo(GameRules.maxEquippedBadges),
        reason: 'badge ${profile.name} melebihi batas header Profil',
      );
      for (final badge in profile.badges) {
        expect(AppStrings.badgeNames, contains(badge), reason: profile.name);
      }
      for (final companion in profile.companions) {
        expect(animalIds, contains(companion.animalId), reason: profile.name);
        final slots = <int>[];
        for (final key in companion.worn) {
          expect(
            baseIndexOf(key),
            inInclusiveRange(0, totalAccessoryBases - 1),
            reason: key,
          );
          expect(accessoryColorOf(key), isNotNull, reason: key);
          final slot = accessorySlotOf(key);
          // Satu slot visual satu aksesoris — kalau dilanggar, aksesoris
          // tersembunyi lagi seperti bug T-11.
          expect(
            slots,
            isNot(contains(slot)),
            reason: '${profile.name} $key memakai slot $slot ganda',
          );
          slots.add(slot);
        }
      }
    }
  });
}
