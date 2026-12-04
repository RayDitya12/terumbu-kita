import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;

import '../../core/utils/game_logic.dart';
import '../../core/utils/streak_rewards.dart';
import '../models/json_utils.dart';

/// Model ringan untuk data mock (spec.md §7.4) dan loader JSON aset.
///
/// Data ini hanya untuk demo: komunitas, voucher, dan spesies tidak nyata
/// (agent.md §8: semua hadiah berlabel simulasi).
class LeaderboardEntry {
  const LeaderboardEntry({
    required this.name,
    required this.xp,
    required this.avatarId,
    this.profileId = '',
  });

  factory LeaderboardEntry.fromJson(Map<String, dynamic> json) =>
      LeaderboardEntry(
        name: json['name'] as String? ?? '',
        xp: json['xp'] as int? ?? 0,
        avatarId: json['avatarId'] as int? ?? 0,
        // T-17 (spec §15): baris dapat diketuk bila punya data kunjungan.
        profileId: asString(json, 'profileId'),
      );

  final String name;
  final int xp;
  final int avatarId;

  /// Id [VisitProfile] orang ini; kosong bila datanya tidak tersedia.
  final String profileId;
}

/// Hewan pendamping milik orang lain beserta aksesoris yang ia pasang
/// (spec.md §15 T-17). [equipped] memakai key terenkoded yang sama dengan
/// `Collection.equipped`: `hewan:indeksDasar:warna`.
class VisitCompanion {
  const VisitCompanion({
    required this.animalId,
    required this.name,
    required this.equipped,
  });

  factory VisitCompanion.fromJson(Map<String, dynamic> json) => VisitCompanion(
    animalId: asString(json, 'animalId'),
    name: asString(json, 'name'),
    equipped: _stringList(json['equipped']),
  );

  final String animalId;
  final String name;
  final List<String> equipped;

  /// Nama bawaan jadwal streak bila data mock tidak menamai hewannya
  /// (spec.md §15 T-13: satu hewan satu nama di semua layar).
  String get displayName =>
      name.isNotEmpty ? name : companionName(animalId) ?? animalId;

  /// Key aksesoris milik hewan ini saja — painter terumbu menyaring
  /// berdasarkan awalan id hewan, tetapi daftar per hewan dibutuhkan untuk
  /// menyebut nama aksesorisnya.
  List<String> get worn => equipped
      .where((key) => key.startsWith('$animalId:'))
      .toList(growable: false);
}

/// Satu orang lengkap dengan isi terumbunya untuk halaman kunjungan
/// (spec.md §15 T-17). Semua nilainya fiktif — tidak ada akun, server, atau
/// profil sungguhan (spec.md §2.3).
class VisitProfile {
  const VisitProfile({
    required this.id,
    required this.name,
    required this.xp,
    required this.totalActions,
    required this.reefHealth,
    required this.badges,
    required this.companions,
  });

  factory VisitProfile.fromJson(Map<String, dynamic> json) => VisitProfile(
    id: asString(json, 'id'),
    name: asString(json, 'name'),
    xp: asInt(json, 'xp'),
    totalActions: asInt(json, 'totalActions'),
    reefHealth: asInt(json, 'reefHealth', fallback: 100),
    badges: _stringList(json['badges']),
    companions: parseList(json['companions'], VisitCompanion.fromJson),
  );

  final String id;
  final String name;

  /// XP kumulatif; level dihitung dengan aturan yang sama seperti milik
  /// pengguna sendiri (`levelFromTotalXp`).
  final int xp;

  /// Total aksi orang itu: menentukan tahap terumbu dan pertumbuhannya.
  final int totalActions;
  final int reefHealth;
  final List<String> badges;
  final List<VisitCompanion> companions;

  /// Key aksesoris terpasang semua hewan, bentuk yang diminta
  /// `ReefVisualState.accessories`.
  List<String> get equippedKeys => [
    for (final companion in companions) ...companion.worn,
  ];

  /// id hewan → nama tampil, bentuk yang diminta
  /// `ReefVisualState.companionNames`.
  Map<String, String> get companionNames => {
    for (final companion in companions)
      if (companion.name.isNotEmpty) companion.animalId: companion.name,
  };
}

class TeamInfo {
  const TeamInfo({
    required this.id,
    required this.name,
    required this.memberCount,
    required this.weeklyContribution,
    this.memberIds = const [],
  });

  factory TeamInfo.fromJson(Map<String, dynamic> json) => TeamInfo(
    id: json['id'] as String? ?? '',
    name: json['name'] as String? ?? '',
    memberCount: json['memberCount'] as int? ?? 0,
    weeklyContribution: json['weeklyContribution'] as int? ?? 0,
    memberIds: _stringList(json['memberIds']),
  );

  final String id;
  final String name;
  final int memberCount;
  final int weeklyContribution;

  /// Anggota yang profilnya bisa dibuka dari kartu tim (T-17).
  final List<String> memberIds;
}

class CommunityData {
  const CommunityData({
    required this.campus,
    required this.leaderboard,
    required this.teams,
    required this.nationalCounterGrams,
    required this.joinHint,
    this.profiles = const [],
  });

  factory CommunityData.fromJson(Map<String, dynamic> json) => CommunityData(
    campus: json['campus'] as String? ?? '',
    leaderboard: parseList(json['leaderboard'], LeaderboardEntry.fromJson),
    teams: parseList(json['teams'], TeamInfo.fromJson),
    nationalCounterGrams: (json['nationalCounterGrams'] as num?)?.toInt() ?? 0,
    joinHint: json['joinHint'] as String? ?? '',
    profiles: parseList(json['profiles'], VisitProfile.fromJson),
  );

  final String campus;

  /// CD5: peringkat teman/kampus (mock) memicu pengaruh sosial.
  final List<LeaderboardEntry> leaderboard;
  final List<TeamInfo> teams;

  /// CD1: counter kolektif "seluruh pengguna" (mock).
  final int nationalCounterGrams;
  final String joinHint;

  /// Profil mock yang bisa dikunjungi dari leaderboard dan kartu tim
  /// (spec.md §15 T-17).
  final List<VisitProfile> profiles;

  /// Cari profil mock lewat id; null bila id kosong atau tidak dikenal.
  VisitProfile? profileById(String id) {
    if (id.isEmpty) return null;
    for (final profile in profiles) {
      if (profile.id == id) return profile;
    }
    return null;
  }
}

class Voucher {
  const Voucher({
    required this.id,
    required this.title,
    required this.partner,
    required this.condition,
    required this.quotaTotal,
    required this.quotaLeft,
  });

  factory Voucher.fromJson(Map<String, dynamic> json) => Voucher(
    id: json['id'] as String? ?? '',
    title: json['title'] as String? ?? '',
    partner: json['partner'] as String? ?? '',
    condition: json['condition'] as String? ?? '',
    quotaTotal: json['quotaTotal'] as int? ?? 0,
    quotaLeft: json['quotaLeft'] as int? ?? 0,
  );

  final String id;
  final String title;
  final String partner;
  final String condition;

  /// CD6: kuota terbatas (mock) — selalu berlabel simulasi.
  final int quotaTotal;
  final int quotaLeft;
}

class RewardData {
  const RewardData({required this.vouchers, required this.disclaimer});

  factory RewardData.fromJson(Map<String, dynamic> json) => RewardData(
    vouchers: parseList(json['vouchers'], Voucher.fromJson),
    disclaimer: json['disclaimer'] as String? ?? '',
  );

  final List<Voucher> vouchers;
  final String disclaimer;
}

class ImpactFact {
  const ImpactFact({required this.text, required this.source});

  factory ImpactFact.fromJson(Map<String, dynamic> json) => ImpactFact(
    text: json['text'] as String? ?? '',
    source: json['source'] as String? ?? '',
  );

  final String text;
  final String source;
}

class CoralSpecies implements SpeciesThreshold {
  const CoralSpecies({
    required this.id,
    required this.name,
    required this.rarity,
    required this.minActions,
  });

  factory CoralSpecies.fromJson(Map<String, dynamic> json) => CoralSpecies(
    id: json['id'] as String? ?? '',
    name: json['name'] as String? ?? '',
    rarity: json['rarity'] as String? ?? 'umum',
    minActions: json['minActions'] as int? ?? 0,
  );

  final String id;
  final String name;

  /// "umum" | "langka" | "musiman" — musiman melayani CD6.
  final String rarity;
  @override
  final int minActions;
}

/// Soal mini-game Pilah Cepat dari bank mock terpisah (spec.md §15 T-14).
/// [recyclable] = bisa dipakai ulang (true) atau sekali pakai (false).
class QuizQuestion {
  const QuizQuestion({required this.label, required this.recyclable});

  factory QuizQuestion.fromJson(Map<String, dynamic> json) => QuizQuestion(
    label: asString(json, 'label'),
    recyclable: asBool(json, 'recyclable'),
  );

  final String label;
  final bool recyclable;
}

typedef JsonReader = Future<String> Function(String path);

class MockDataLoader {
  const MockDataLoader({JsonReader? reader})
    : _reader = reader ?? _rootBundleRead;

  final Future<String> Function(String path) _reader;

  static Future<String> _rootBundleRead(String path) =>
      rootBundle.loadString(path);

  Future<CommunityData> loadCommunity() async =>
      CommunityData.fromJson(await _readMap('assets/mock/community.json'));

  Future<RewardData> loadRewards() async =>
      RewardData.fromJson(await _readMap('assets/mock/rewards.json'));

  Future<List<ImpactFact>> loadFacts() async => parseList(
    (await _readMap('assets/mock/facts.json'))['facts'],
    ImpactFact.fromJson,
  );

  Future<List<CoralSpecies>> loadSpecies() async => parseList(
    (await _readMap('assets/mock/species.json'))['species'],
    CoralSpecies.fromJson,
  );

  /// Bank soal Pilah Cepat (spec.md §15 T-14): ≥ 40 item.
  Future<List<QuizQuestion>> loadQuizQuestions() async => parseList(
    (await _readMap('assets/mock/quiz.json'))['questions'],
    QuizQuestion.fromJson,
  );

  Future<Map<String, dynamic>> _readMap(String path) async {
    try {
      final decoded = jsonDecode(await _reader(path));
      return decoded is Map<String, dynamic> ? decoded : const {};
    } on Object {
      return const {};
    }
  }
}

List<T> parseList<T>(Object? value, T Function(Map<String, dynamic>) parse) =>
    value is List
    ? value.whereType<Map<String, dynamic>>().map(parse).toList(growable: false)
    : const [];

/// Daftar string toleran: entri bertipe lain dibuang, bukan crash.
List<String> _stringList(Object? value) => value is List
    ? value.whereType<String>().toList(growable: false)
    : const [];
