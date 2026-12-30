import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:nail_polish_vault/main.dart';

void main() {
  testWidgets('VaultHomePage renders empty state and FAB', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const NailPolishVaultApp());

    expect(find.text('Nail Polish Vault'), findsOneWidget);
    expect(find.text('Deine Nagellack-Sammlung'), findsOneWidget);
    expect(find.text('100 % Lokal · Offline'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.add));
    await tester.pump();

    expect(
      find.text(
        'Grundgerüst bereit – als Nächstes bauen wir die lokale Sammlung!',
      ),
      findsOneWidget,
    );
  });
}
