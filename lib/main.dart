import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app.dart';
import 'core/providers.dart';
import 'core/utils/clock.dart';
import 'core/utils/game_logic.dart';
import 'data/models/action_log.dart';
import 'data/models/app_settings.dart';
import 'data/models/collection.dart';
import 'data/models/progress.dart';
import 'data/models/quest.dart';
import 'data/models/user_profile.dart';
import 'data/repositories/local_storage_repository.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Semua layar berbagian atas gelap (scene Home atau pita header gradien),
  // jadi ikon status bar terang.
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      statusBarBrightness: Brightness.dark,
    ),
  );

  final repository = await LocalStorageRepository.create();
  // R-11 (spec.md §14.2): muat paralel; tiap kunci data punya fallback default
  // sehingga satu nilai korup tidak menghentikan runApp.
  Future<(T, bool)> guarded<T>(Future<T> load, T fallback) async {
    try {
      return (await load, false);
    } catch (error, stack) {
      debugPrint('Boot: data gagal dimuat, pakai default: $error\n$stack');
      return (fallback, true);
    }
  }

  final loaded = await Future.wait([
    guarded(repository.loadSettings(), const AppSettings()),
    guarded<UserProfile?>(repository.loadProfile(), null),
    guarded(repository.loadProgress(), const Progress()),
    guarded<List<ActionLog>>(repository.loadActionLogs(), const []),
    guarded(repository.loadCollection(), const Collection()),
    guarded<List<Quest>>(repository.loadQuests(), const []),
    guarded<Map<String, dynamic>?>(repository.loadActionSnapshot(), null),
  ]);
  var corrupt = 0;
  T take<T>(int index) {
    final (value, failed) = loaded[index] as (T, bool);
    if (failed) corrupt++;
    return value;
  }

  final settings = take<AppSettings>(0);
  final profile = take<UserProfile?>(1);
  final progress = take<Progress>(2);
  final actionLogs = take<List<ActionLog>>(3);
  final collection = take<Collection>(4);
  final quests = take<List<Quest>>(5);
  final snapshotRaw = take<Map<String, dynamic>?>(6);
  if (corrupt > 0) {
    debugPrint('Boot: $corrupt bagian data memakai nilai default.');
  }
  final snapshot = snapshotRaw == null
      ? null
      : LastActionSnapshot.fromJson(snapshotRaw);

  // R-10 (spec.md §14.2): ActionLog adalah sumber kebenaran — XP, level,
  // streak, dan totalActions dihitung ulang dari log saat boot. Hanya
  // freezes dan kesehatan karang (hasil chest/decay) dipertahankan dari
  // state tersimpan, lalu decay dihitung ulang (CD8, mendukung Demo Mode).
  final clock = Clock(offsetDays: settings.simulatedDateOffsetDays);
  final rebuilt = progressFromLogs(
    actionLogs,
    freezes: progress.freezes,
    reefHealth: progress.reefHealth,
  );
  final decayedProgress = rebuilt.copyWith(
    reefHealth: reefHealthOn(
      lastActionDate: rebuilt.lastActionDate,
      today: clock.today,
    ),
  );
  if (decayedProgress != progress) {
    await repository.saveProgress(decayedProgress);
  }

  runApp(
    ProviderScope(
      overrides: [
        storageRepositoryProvider.overrideWithValue(repository),
        settingsProvider.overrideWith(
          () => SettingsNotifier(repository, settings),
        ),
        profileProvider.overrideWith(
          () => ProfileNotifier(repository, profile),
        ),
        progressProvider.overrideWith(
          () => ProgressNotifier(repository, decayedProgress, snapshot),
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
}
