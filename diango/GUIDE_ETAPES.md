# Guide Étape par Étape - Application Diagno

Ce document explique chaque étape de création de l'application et la logique derrière chaque composant.

## 📚 Table des Matières

1. [Configuration Initiale](#1-configuration-initiale)
2. [Structure des Modèles](#2-structure-des-modèles)
3. [Services de Collecte](#3-services-de-collecte)
4. [Détection d'Événements](#4-détection-dévénements)
5. [Système de Scoring](#5-système-de-scoring)
6. [Interface Utilisateur](#6-interface-utilisateur)
7. [Détection Fatigue/Distraction](#7-détection-fatiguedistraction)

---

## 1. Configuration Initiale

### 1.1 Dépendances (pubspec.yaml)

**Pourquoi ces packages ?**

- `geolocator` : Package officiel pour accéder au GPS Android/iOS
- `sensors_plus` : Package pour accéder aux capteurs (accéléromètre, gyroscope)
- `permission_handler` : Gestion des permissions Android
- `provider` : Gestion d'état (préparé pour évolutions futures)
- `fl_chart` : Graphiques (optionnel, pour visualisations futures)
- `camera` : Accès à la caméra (pour détection fatigue)

### 1.2 Permissions Android (AndroidManifest.xml)

**Explication des permissions :**

```xml
<uses-permission android:name="android.permission.ACCESS_FINE_LOCATION" />
```
- **FINE_LOCATION** : GPS précis (précision ~5m)
- **COARSE_LOCATION** : Localisation approximative (réseau cellulaire/WiFi)
- **BACKGROUND_LOCATION** : Localisation même quand l'app est en arrière-plan
- **CAMERA** : Pour la caméra frontale (détection fatigue)

### 1.3 Configuration minSdk

```kotlin
minSdk = 21  // Android 5.0 minimum
```

**Pourquoi 21 ?**
- Les capteurs et GPS fonctionnent bien à partir d'Android 5.0
- Compatible avec la majorité des smartphones

---

## 2. Structure des Modèles

### 2.1 SensorData

**Rôle :** Représente les données brutes des capteurs à un instant T.

**Données collectées :**
- Accéléromètre (X, Y, Z) : Mesure l'accélération en m/s²
- Gyroscope (X, Y, Z) : Mesure la rotation en rad/s
- GPS (latitude, longitude, vitesse, direction)

**Calcul de la magnitude :**
```dart
accelerationMagnitude = sqrt(x² + y² + z²) / 9.81
```
- Normalisé par g (gravité terrestre) pour avoir une valeur relative

### 2.2 DrivingEvent

**Rôle :** Représente un événement de conduite détecté.

**Types d'événements :**
- `hardBraking` : Freinage brusque
- `hardAcceleration` : Accélération forte
- `sharpTurn` : Virage serré
- `speeding` : Excès de vitesse

**Intensité :**
- Valeur entre 0.0 et 1.0
- Plus l'intensité est élevée, plus l'événement est grave
- Utilisée pour calculer les pénalités de score

### 2.3 DrivingScores

**Rôle :** Stocke les scores de conduite.

**Deux scores :**
- **Sécurité** : Basé sur les événements dangereux
- **Éco-conduite** : Basé sur l'efficacité énergétique

**Score global :** Moyenne des deux scores

### 2.4 Trip

**Rôle :** Représente un trajet complet.

**Données stockées :**
- Durée, distance, vitesses (moyenne, max)
- Liste des événements
- Scores finaux
- Position de départ/arrivée

---

## 3. Services de Collecte

### 3.1 SensorService

**Fonctionnement :**

1. **Demande des permissions**
   ```dart
   LocationPermission permission = await Geolocator.checkPermission();
   ```

2. **Démarrage des streams**
   - `accelerometerEventStream()` : Stream continu de l'accéléromètre
   - `gyroscopeEventStream()` : Stream continu du gyroscope
   - `Geolocator.getPositionStream()` : Stream continu du GPS

3. **Combinaison des données**
   - Chaque fois qu'une donnée arrive, on combine toutes les données disponibles
   - Émission d'un `SensorData` complet

**Fréquence de mise à jour :**
- Accéléromètre/Gyroscope : ~50-100 Hz (très rapide)
- GPS : Tous les 5 mètres ou selon la précision

### 3.2 Pourquoi des streams ?

**Avantages :**
- Mises à jour en temps réel
- Pas besoin de polling (interroger périodiquement)
- Efficace en ressources

**Exemple :**
```dart
sensorService.sensorDataStream.listen((data) {
  // Traiter les données en temps réel
});
```

---

## 4. Détection d'Événements

### 4.1 EventDetectionService

**Principe :** Analyser les données des capteurs pour détecter des patterns.

### 4.2 Détection de Freinage Brusque

**Algorithme :**

1. **Historique** : Garder les 10 dernières mesures
2. **Calcul de décélération** : Comparer les vitesses successives
3. **Seuil** : Si décélération > 20 km/h rapidement OU accélération verticale > 0.4g

**Exemple :**
```
Vitesse à T0 : 60 km/h
Vitesse à T1 : 40 km/h (0.5s plus tard)
→ Décélération de 20 km/h en 0.5s = freinage brusque
```

### 4.3 Détection d'Accélération Forte

**Similaire au freinage, mais :**
- Détecte les augmentations rapides de vitesse
- Seuil : Accélération > 20 km/h rapidement OU magnitude > 0.5g

### 4.4 Détection de Virage Serré

**Algorithme :**
- Utilise le gyroscope (rotation)
- Seuil : Rotation > 2.0 rad/s ET vitesse > 20 km/h
- Pourquoi vitesse > 20 km/h ? Éviter les faux positifs (téléphone qui bouge à l'arrêt)

### 4.5 Détection d'Excès de Vitesse

**Algorithme simple :**
- Comparer la vitesse actuelle avec une limite (130 km/h par défaut)
- Dans une vraie app : Utiliser une API de cartographie pour connaître la limite réelle

**Amélioration possible :**
```dart
// Utiliser une API comme Google Maps pour obtenir la limite de vitesse
final speedLimit = await getSpeedLimitFromLocation(lat, lon);
if (speed > speedLimit) {
  // Excès de vitesse détecté
}
```

---

## 5. Système de Scoring

### 5.1 ScoringService

**Principe :** Score initial de 100, puis soustraction de pénalités.

### 5.2 Calcul des Pénalités

**Pénalités de sécurité :**
- Freinage brusque : -5 points
- Accélération forte : -3 points
- Virage serré : -4 points
- Excès de vitesse : -8 points (le plus grave)

**Pénalités d'éco-conduite :**
- Freinage brusque : -4 points (gaspillage d'énergie)
- Accélération forte : -6 points (consommation élevée)
- Virage serré : -1 point (impact faible)
- Excès de vitesse : -5 points (consommation élevée)

**Multiplicateur d'intensité :**
```dart
penalty = basePenalty * (1.0 + intensity)
```
- Si intensité = 0.5, pénalité × 1.5
- Si intensité = 1.0, pénalité × 2.0

### 5.3 Génération de Conseils

**Logique :**
1. Compter les événements par type
2. Générer un conseil pour chaque type problématique
3. Ajouter des conseils généraux d'éco-conduite

**Exemple :**
```
3 freinages brusques détectés
→ "Anticipez davantage : 3 freinage(s) brusque(s) détecté(s). 
   Ralentissez progressivement avant les intersections."
```

---

## 6. Interface Utilisateur

### 6.1 HomePage

**Composants :**

1. **Carte de statut**
   - Indique si un trajet est en cours
   - Affiche la durée du trajet

2. **Carte de vitesse**
   - Affichage grand format de la vitesse GPS
   - Mise à jour en temps réel

3. **Carte d'accélération**
   - Affichage de l'accélération actuelle
   - En unités de gravité (g)

4. **Statistiques du trajet**
   - Distance, vitesses, nombre d'événements
   - Scores en temps réel

5. **Événements récents**
   - Liste des 5 derniers événements
   - Icône et message pour chaque événement

6. **Boutons de contrôle**
   - Démarrer/Arrêter trajet
   - États activés/désactivés selon le contexte

### 6.2 TripSummaryPage

**Affichage après l'arrêt :**

1. **Résumé général**
   - Score global et message de synthèse

2. **Scores détaillés**
   - Cercles de progression pour sécurité et éco
   - Scores numériques

3. **Statistiques complètes**
   - Toutes les métriques du trajet

4. **Liste des événements**
   - Groupés par type
   - Limités à 5 par type pour la lisibilité

5. **Conseils personnalisés**
   - Basés sur les événements détectés
   - Conseils généraux d'éco-conduite

### 6.3 Gestion d'État

**Streams :**
- `tripStream` : Mises à jour du trajet
- `speedStream` : Mises à jour de la vitesse
- `newEventStream` : Nouveaux événements

**Pourquoi des streams ?**
- Mises à jour automatiques de l'UI
- Pas besoin de rafraîchir manuellement
- Réactif et performant

---

## 7. Détection Fatigue/Distraction

### 7.1 FatigueDetectionService

**Structure préparée :**

1. **Initialisation de la caméra**
   - Détection de la caméra frontale
   - Configuration de la résolution

2. **Analyse périodique**
   - Prise d'image toutes les 2 secondes
   - Analyse avec modèle d'IA (à implémenter)

3. **Détection (à implémenter) :**
   - Détection faciale
   - Détection des yeux (ouverts/fermés)
   - Détection de la direction du regard
   - Détection des bâillements

### 7.2 Comment Implémenter la Détection

**Option 1 : ML Kit (Google)**
```dart
import 'package:google_ml_kit/google_ml_kit.dart';

final faceDetector = FaceDetector(
  options: FaceDetectorOptions(
    enableLandmarks: true,
    enableClassification: true,
  ),
);

final faces = await faceDetector.processImage(inputImage);
// Analyser les landmarks pour détecter les yeux fermés
```

**Option 2 : TensorFlow Lite**
```dart
import 'package:tflite_flutter/tflite_flutter.dart';

final interpreter = await Interpreter.fromAsset('model.tflite');
// Charger un modèle pré-entraîné pour la détection faciale
```

**Option 3 : API Cloud**
- Utiliser une API comme AWS Rekognition ou Azure Face API
- Plus simple mais nécessite une connexion Internet

### 7.3 Intégration dans le Trajet

**Actuellement :**
- Service préparé mais non intégré au `TripService`

**Pour intégrer :**
```dart
// Dans TripService.startTrip()
await _fatigueService.start();
_fatigueSubscription = _fatigueService.alertStream.listen((alert) {
  // Ajouter l'alerte au trajet
  // Réduire le score de sécurité
});
```

---

## 🔍 Points d'Attention

### Précision des Capteurs

**Accéléromètre :**
- Sensible aux vibrations du véhicule
- Peut détecter des faux positifs (nids-de-poule, etc.)
- Solution : Filtrer les événements de faible intensité

**GPS :**
- Précision variable selon l'environnement (tunnels, immeubles)
- Délai de mise à jour possible
- Solution : Utiliser un filtre de Kalman pour lisser les données

**Gyroscope :**
- Dérive possible (erreur cumulative)
- Solution : Réinitialiser périodiquement

### Performance

**Optimisations possibles :**
- Réduire la fréquence d'analyse si nécessaire
- Utiliser des isolats pour les calculs lourds
- Mettre en cache les calculs répétitifs

### Batterie

**Consommation élevée :**
- GPS continu
- Capteurs actifs
- Solution : Permettre à l'utilisateur de réduire la fréquence

---

## 📖 Ressources pour Aller Plus Loin

1. **Documentation Flutter**
   - https://flutter.dev/docs

2. **Packages utilisés**
   - Geolocator : https://pub.dev/packages/geolocator
   - Sensors Plus : https://pub.dev/packages/sensors_plus
   - Camera : https://pub.dev/packages/camera

3. **Détection faciale**
   - ML Kit : https://developers.google.com/ml-kit/vision/face-detection
   - TensorFlow Lite : https://www.tensorflow.org/lite

4. **Éco-conduite**
   - Techniques d'éco-conduite : https://www.ecoconduite.org

---

**Bon développement ! 🚀**

