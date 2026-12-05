import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:terumbu_kita/app.dart';
import 'package:terumbu_kita/core/providers.dart';
import 'package:terumbu_kita/data/models/action_log.dart';
import 'package:terumbu_kita/data/models/app_settings.dart';
import 'package:terumbu_kita/data/models/collection.dart';
import 'package:terumbu_kita/data/models/quest.dart';
import 'package:terumbu_kita/data/models/progress.dart';
import 'package:terumbu_kita/data/models/user_profile.dart';
import 'package:terumbu_kita/data/mock/mock_data.dart';
import 'package:terumbu_kita/data/repositories/local_storage_repository.dart';

/// Fixture JSON untuk tes layar berbasis data mock (spec.md §7.4).
///
/// `profiles` + `profileId` + `memberIds` adalah data kunjungan T-17 (spec
/// §15): "Dina" bisa dibuka, "Oki" sengaja tanpa profil untuk menguji baris
/// yang tetap tidak dapat diketuk.
const _fixtureCommunity =
    '{"campus":"Univ",'
    '"leaderboard":[{"name":"Dina","xp":120,"avatarId":1,"profileId":"dina"},'
    '{"name":"Oki","xp":90,"avatarId":2}],'
    '"profiles":[{"id":"dina","name":"Dina","xp":120,"totalActions":20,'
    '"reefHealth":100,"badges":["streak_7","penyelam_baru"],'
    '"companions":[{"animalId":"udang","name":"Kiki",'
    '"equipped":["udang:0:kuning","udang:1:biru"]}]},'
    '{"id":"eka","name":"Eka","xp":60,"totalActions":25,"reefHealth":50,'
    '"badges":[],"companions":[]}],'
    '"teams":[{"id":"t1","name":"Tim Karang","memberCount":1,'
    '"weeklyContribution":12,"memberIds":["eka"]}],'
    '"nationalCounterGrams":1284500,"joinHint":"34 teman bergabung"}';
const _fixtureRewards =
    '{"vouchers":[{"id":"v1","title":"Diskon 20%","partner":"Kafe Barokah",'
    '"condition":"Bawa tumbler","quotaTotal":50,"quotaLeft":12}],'
    '"disclaimer":"Simulasi prototipe."}';
const _fixtureSpecies =
    '{"species":[{"id":"s1","name":"Karang Tanduk","rarity":"umum",'
    '"minActions":0},{"id":"s2","name":"Karang Otak","rarity":"langka",'
    '"minActions":30}]}';
const _fixtureFacts = '{"facts":[{"text":"Fakta A","source":"sumber"}]}';

Future<String> _fixtureReader(String path) async {
  if (path.endsWith('community.json')) return _fixtureCommunity;
  if (path.endsWith('rewards.json')) return _fixtureRewards;
  if (path.endsWith('species.json')) return _fixtureSpecies;
  // Bank soal Pilah Cepat (spec §15 T-14) diuji memakai aset JSON asli.
  // `rootBundle.loadString` di badan test kedua tidak pernah resolve di
  // fake-async, jadi baca berkas langsung dari cwd proyek.
  if (path.endsWith('quiz.json')) {
    return File('assets/mock/quiz.json').readAsStringSync();
  }
  return _fixtureFacts;
}

/// Bank soal Pilah Cepat dari aset JSON asli, dibaca sinkron (hindari
/// `rootBundle` di badan test fake-async).
List<QuizQuestion> quizBankFromAsset() => parseList(
  (jsonDecode(File('assets/mock/quiz.json').readAsStringSync())
      as Map<String, dynamic>)['questions'],
  QuizQuestion.fromJson,
);

/// Panggilan kanal SFX yang diterima selama pump terakhir (T-15/T-16):
/// tiap entri adalah nama aset yang diminta diputar.
final List<String> sfxLog = [];

void installSfxRecorder() {
  sfxLog.clear();
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(const MethodChannel('terumbu_kita/sfx'), (
        call,
      ) async {
        if (call.method == 'play' && call.arguments is Map) {
          sfxLog.add('${(call.arguments as Map)['name']}');
        }
        return true;
      });
}

/// Hasil ulang bootstrap app dengan nilai awal tertentu.
Future<LocalStorageRepository> pumpTerumbuApp(
  WidgetTester tester, {
  UserProfile? profile,
  Progress progress = const Progress(),
  AppSettings settings = const AppSettings(),
  List<ActionLog> actionLogs = const [],
  List<Quest> quests = const [],
  Collection collection = const Collection(),
}) async {
  SharedPreferences.setMockInitialValues({});
  // Kanal SFX nyata di Android selalu menjawab; tanpa mock ini, `await
  // SoundService().play(...)` menggantung selamanya di zona fake-async.
  installSfxRecorder();
  final repository = await LocalStorageRepository.create();
  // ReefScene (Unit B) menganimasi terus; matikan animasi agar
  // pumpAndSettle tetap berhenti seperti sebelumnya.
  tester.platformDispatcher.accessibilityFeaturesTestValue =
      const FakeAccessibilityFeatures(disableAnimations: true);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        storageRepositoryProvider.overrideWithValue(repository),
        mockDataProvider.overrideWithValue(
          MockDataLoader(reader: _fixtureReader),
        ),
        settingsProvider.overrideWith(
          () => SettingsNotifier(repository, settings),
        ),
        profileProvider.overrideWith(
          () => ProfileNotifier(repository, profile),
        ),
        progressProvider.overrideWith(
          () => ProgressNotifier(repository, progress),
        ),
        actionLogsProvider.overrideWith(
          () => ActionLogsNotifier(repository, actionLogs),
        ),
        collectionProvider.overrideWith(
          () => CollectionNotifier(repository, collection),
        ),
        questsProvider.overrideWith(() => QuestsNotifier(repository, quests)),
      ],
      child: const TerumbuApp(),
    ),
  );
  await tester.pumpAndSettle();
  return repository;
}
