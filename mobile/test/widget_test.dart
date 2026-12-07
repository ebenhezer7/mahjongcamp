import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:mahjongcamp_app/main.dart';

void main() {
  testWidgets('MahjongCampApp renders MainShell with bottom navigation tabs',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      const ProviderScope(
        child: MahjongCampApp(),
      ),
    );

    // Verify main title in scanner tab
    expect(find.text('AR Scan-to-Score'), findsOneWidget);
    expect(find.text('AR Scan'), findsOneWidget);
    expect(find.text('Panduan Ubin'), findsOneWidget);

    // Tap on Panduan Ubin tab
    await tester.tap(find.text('Panduan Ubin'));
    await tester.pumpAndSettle();

    // Verify Cheat Sheet Screen title is visible
    expect(find.text('Panduan Ubin & Pola Mahjong'), findsOneWidget);
  });
}
