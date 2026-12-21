import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:procap/core/home_shell.dart';

import '../support/pump_app.dart';

void main() {
  // A Supabase sign-in link leaves "#sb" behind (2026-12-21), which showed go_router's "Page Not Found".
  testWidgets('an address the app does not know opens Home', (tester) async {
    await pumpProCapApp(tester);
    GoRouter.of(tester.element(find.byType(ProcapDock))).go('/sb');
    await tester.pumpAndSettle();

    expect(find.textContaining('Page Not Found'), findsNothing);
    expect(find.byType(ProcapDock), findsOneWidget);
  });
}
