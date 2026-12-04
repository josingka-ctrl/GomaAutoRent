import 'package:flutter_test/flutter_test.dart';

import 'package:gomaautorent/main.dart';

void main() {
  testWidgets('L’application affiche le formulaire de connexion', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const GomaAutoRent());

    expect(find.text('Connexion'), findsOneWidget);
    expect(find.text('Se connecter'), findsOneWidget);
  });
}
