# Diagno - Application d'Analyse de Conduite

Application mobile Flutter pour analyser le comportement du conducteur, calculer des scores de conduite, détecter les événements dangereux et proposer des conseils d'éco-conduite.

## 📋 Fonctionnalités

### ✅ Fonctionnalités implémentées

1. **Collecte des données des capteurs**
   - GPS (position, vitesse, direction)
   - Accéléromètre (détection des accélérations/décélérations)
   - Gyroscope (détection des virages)

2. **Détection d'événements**
   - 🛑 Freinage brusque
   - ⚡ Accélération forte
   - 🔄 Virage serré
   - ⚠️ Excès de vitesse

3. **Système de scoring**
   - Score de sécurité (0-100)
   - Score d'éco-conduite (0-100)
   - Score global

4. **Interface utilisateur**
   - Affichage de la vitesse GPS en temps réel
   - Affichage de l'accélération en temps réel
   - Statistiques du trajet (distance, durée, vitesse moyenne/max)
   - Liste des événements détectés
   - Résumé du trajet avec conseils personnalisés

5. **Structure préparée pour**
   - Détection de fatigue par caméra frontale
   - Détection de distraction par analyse faciale

## 🚀 Installation et Configuration

### Prérequis

- Flutter SDK (version 3.10.0 ou supérieure)
- Android Studio ou VS Code avec extensions Flutter
- Un smartphone Android ou un émulateur Android

### Étapes d'installation

1. **Installer les dépendances**
   ```bash
   cd diango
   flutter pub get
   ```

2. **Configurer les permissions Android**
   Les permissions sont déjà configurées dans `android/app/src/main/AndroidManifest.xml` :
   - `ACCESS_FINE_LOCATION` : pour le GPS précis
   - `ACCESS_COARSE_LOCATION` : pour la localisation approximative
   - `ACCESS_BACKGROUND_LOCATION` : pour la localisation en arrière-plan
   - `CAMERA` : pour la détection fatigue/distraction (futur)

3. **Compiler et lancer l'application**
   ```bash
   flutter run
   ```

## 📱 Utilisation

### Démarrer un trajet

1. Ouvrir l'application
2. L'application demandera automatiquement les permissions de localisation
3. Cliquer sur **"Démarrer trajet"**
4. L'application commence à collecter les données des capteurs

### Pendant le trajet

- La vitesse GPS s'affiche en temps réel
- L'accélération est affichée en temps réel
- Les événements détectés apparaissent automatiquement
- Les statistiques du trajet sont mises à jour en continu

### Arrêter un trajet

1. Cliquer sur **"Arrêter trajet"**
2. L'application calcule les scores finaux
3. Une page de résumé s'affiche avec :
   - Les scores (sécurité et éco-conduite)
   - La liste des événements détectés
   - Les statistiques complètes
   - Les conseils personnalisés

## 🧪 Tests

### Sur émulateur Android

1. **Démarrer un émulateur Android**
   ```bash
   flutter emulators --launch <nom_emulateur>
   ```

2. **Lancer l'application**
   ```bash
   flutter run
   ```

3. **Simuler le mouvement**
   - L'émulateur peut simuler le GPS via les paramètres de localisation
   - Les capteurs peuvent être simulés via les outils de développement Android

### Sur smartphone réel

1. **Activer le mode développeur**
   - Aller dans Paramètres > À propos du téléphone
   - Taper 7 fois sur "Numéro de build"
   - Activer "Options de développement"
   - Activer "Débogage USB"

2. **Connecter le téléphone**
   - Brancher le téléphone en USB
   - Autoriser le débogage USB sur le téléphone

3. **Lancer l'application**
   ```bash
   flutter run
   ```

4. **Tester en conduisant**
   - Placer le téléphone dans un support
   - Démarrer un trajet
   - Conduire normalement
   - Observer la détection des événements en temps réel

## 📁 Structure du Projet

```
lib/
├── main.dart                    # Point d'entrée de l'application
├── models/                      # Modèles de données
│   ├── driving_event.dart       # Modèle d'événement de conduite
│   ├── driving_scores.dart      # Modèle des scores
│   ├── sensor_data.dart         # Modèle des données de capteurs
│   └── trip.dart                # Modèle de trajet
├── services/                    # Services métier
│   ├── sensor_service.dart      # Collecte des capteurs
│   ├── event_detection_service.dart  # Détection des événements
│   ├── scoring_service.dart     # Calcul des scores
│   ├── trip_service.dart        # Gestion des trajets
│   └── fatigue_detection_service.dart  # Détection fatigue/distraction (structure)
└── pages/                       # Pages de l'interface
    ├── home_page.dart           # Page principale
    └── trip_summary_page.dart   # Page de résumé
```

## 🔧 Configuration des Seuils de Détection

Les seuils de détection peuvent être ajustés dans `lib/services/event_detection_service.dart` :

```dart
static const double _hardBrakingThreshold = -0.5;      // Décélération > 0.5g
static const double _hardAccelerationThreshold = 0.5;  // Accélération > 0.5g
static const double _sharpTurnThreshold = 2.0;         // Rotation > 2.0 rad/s
static const double _speedingThreshold = 130.0;        // Vitesse > 130 km/h
```

## 📊 Système de Scoring

### Score de Sécurité
- Score initial : 100 points
- Pénalités :
  - Freinage brusque : -5 points × intensité
  - Accélération forte : -3 points × intensité
  - Virage serré : -4 points × intensité
  - Excès de vitesse : -8 points × intensité

### Score d'Éco-conduite
- Score initial : 100 points
- Pénalités :
  - Freinage brusque : -4 points × intensité
  - Accélération forte : -6 points × intensité
  - Virage serré : -1 point × intensité
  - Excès de vitesse : -5 points × intensité

## 🔮 Évolutions Futures

### Détection de Fatigue/Distraction

Le service `fatigue_detection_service.dart` est préparé pour intégrer :
- Détection faciale avec ML Kit ou TensorFlow Lite
- Détection des yeux (ouverts/fermés)
- Détection de la direction du regard
- Détection des bâillements

Pour implémenter :
1. Ajouter un modèle d'IA (TensorFlow Lite ou ML Kit)
2. Intégrer la détection faciale dans `_analyzeFrame()`
3. Connecter les alertes au service de trajet

### Améliorations possibles
- Historique des trajets
- Graphiques de progression
- Comparaison avec d'autres conducteurs
- Intégration avec des APIs de cartographie pour les limites de vitesse
- Notifications en temps réel pour les événements critiques

## ⚠️ Notes Importantes

1. **Permissions** : L'application nécessite les permissions de localisation. Assurez-vous de les accorder lors du premier lancement.

2. **Batterie** : L'utilisation continue du GPS et des capteurs peut consommer beaucoup de batterie. Pensez à charger votre téléphone.

3. **Précision** : La précision de la détection dépend de la qualité des capteurs du smartphone et de la position du téléphone dans le véhicule.

4. **Sécurité** : Cette application est destinée à l'analyse et à l'amélioration de la conduite. Ne l'utilisez pas pendant la conduite si cela vous distrait.

## 📝 Licence

Ce projet est fourni à des fins éducatives et de démonstration.

## 🤝 Contribution

Pour améliorer l'application :
1. Ajuster les seuils de détection selon vos besoins
2. Améliorer l'algorithme de scoring
3. Ajouter de nouveaux types d'événements
4. Intégrer la détection de fatigue avec de l'IA

---

**Bon développement et bonne conduite ! 🚗💨**

