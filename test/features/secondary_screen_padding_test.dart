import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:terumbu_kita/core/constants/app_strings.dart';
import 'package:terumbu_kita/core/constants/game_rules.dart';
import 'package:terumbu_kita/data/models/user_profile.dart';
import 'package:terumbu_kita/shared/widgets/sea_app_bar.dart';

import '../helpers.dart';

void main() {
  UserProfile rani() => UserProfile(
    nickname: 'Rani',
    avatarId: 1,
    focusHabit: ActionType.tumbler,
    onboardingDone: true,
    createdAt: DateTime(2026, 11, 1),
  );

  double outerListTop(WidgetTester tester) => tester
      .widget<ListView>(find.byType(ListView).first)
      .padding!
      .resolve(TextDirection.ltr)
      .top;

  testWidgets('layar sekunder memakai satu nilai padding atas (R-04)', (
    tester,
  ) async {
    await pumpTerumbuApp(tester, profile: rani());

    for (final nav in [
      AppStrings.navQuest,
      AppStrings.navImpact,
      AppStrings.navCommunity,
      AppStrings.navProfile,
    ]) {
      await tester.tap(find.text(nav));
      await tester.pumpAndSettle();
      expect(
        outerListTop(tester),
        SeaAppBar.contentTopPadding,
        reason: 'padding atas layar $nav harus sama dengan SeaAppBar',
      );
    }
  });

  testWidgets('layar Catat Aksi tidak lagi menempel header (R-04)', (
    tester,
  ) async {
    await pumpTerumbuApp(tester, profile: rani());

    await tester.tap(find.text(AppStrings.homeLogAction));
    await tester.pumpAndSettle();

    final outer = tester.widget<Padding>(
      find
          .ancestor(of: find.byType(GridView), matching: find.byType(Padding))
          .first,
    );
    expect(
      outer.padding.resolve(TextDirection.ltr).top,
      SeaAppBar.contentTopPadding,
    );
  });
}
