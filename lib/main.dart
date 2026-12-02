import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app.dart';
import 'core/providers.dart';
import 'core/utils/clock.dart';
import 'core/utils/game_logic.dart';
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
  final settings = await repository.loadSettings();
  final profile = await repository.loadProfile();
  final progress = await repository.loadProgress();
  final actionLogs = await repository.loadActionLogs();
  final collection = await repository.loadCollection();
  final quests = await repository.loadQuests();
  final snapshotRaw = await repository.loadActionSnapshot();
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
