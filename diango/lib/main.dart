import 'package:flutter/material.dart';
import 'pages/home_page.dart';

/// Point d'entrée de l'application Diagno
/// 
/// Application d'analyse du comportement du conducteur :
/// - Collecte des données des capteurs (GPS, accéléromètre, gyroscope)
/// - Détection des événements de conduite (freinage, accélération, virage, vitesse)
/// - Calcul des scores de sécurité et d'éco-conduite
/// - Affichage en temps réel et résumé du trajet
void main() {
  runApp(const DiagnoApp());
}

/// Widget racine de l'application
class DiagnoApp extends StatelessWidget {
  const DiagnoApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Diagno - Analyse de Conduite',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.blue,
          brightness: Brightness.light,
        ),
        useMaterial3: true,
        appBarTheme: const AppBarTheme(
          centerTitle: true,
          elevation: 2,
        ),
        cardTheme: CardThemeData(
          elevation: 2,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
          ),
        ),
      ),
      home: const HomePage(),
    );
  }
}
