import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:procap/core/theme/app_theme.dart';
import 'package:procap/features/groups/community_group.dart';
import 'package:procap/features/groups/community_join_button.dart';
import 'package:procap/l10n/app_localizations.dart';

/// A button given its own text style must keep the app's font. A plain TextStyle replaces the theme's style whole,
/// so the label fell back to the phone's default font (Roboto on Android) instead of Poppins.
void main() {
  testWidgets('the Join button on a community writes its label in the app font', (tester) async {
    await tester.pumpWidget(ProviderScope(
      child: MaterialApp(
        theme: lightTheme,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: const Scaffold(
          body: CommunityJoinButton(group: CommunityGroup(id: 'g1', name: 'Vaishali Nagar', memberCount: 1), isMember: true),
        ),
      ),
    ));

    final label = tester.widget<RichText>(find.descendant(of: find.text('Joined'), matching: find.byType(RichText)));
    expect(label.text.style?.fontFamily, 'Poppins');
  });
}
