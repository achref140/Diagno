// Test de base pour l'application Diagno
//
// Ce test vérifie que l'application se lance correctement

import 'package:flutter_test/flutter_test.dart';

import 'package:diango/main.dart';

void main() {
  testWidgets('Application Diagno se lance correctement', (WidgetTester tester) async {
    // Construire l'application et déclencher un frame
    await tester.pumpWidget(const DiagnoApp());

    // Vérifier que l'application contient le titre
    expect(find.text('Diagno - Analyse de Conduite'), findsOneWidget);
    
    // Vérifier que le bouton "Démarrer trajet" est présent
    expect(find.text('Démarrer trajet'), findsOneWidget);
  });
}
