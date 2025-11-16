import 'dart:async';
import 'package:geolocator/geolocator.dart';
import '../models/sensor_data.dart';
import '../models/driving_event.dart';

/// Service pour détecter les événements de conduite
/// 
/// Ce service analyse les données des capteurs en temps réel pour détecter :
/// - Freinage brusque (décélération forte)
/// - Accélération forte
/// - Virage serré (rotation importante)
/// - Excès de vitesse
class EventDetectionService {
  // Historique des données pour calculer les variations
  final List<SensorData> _dataHistory = [];
  final int _historySize = 10; // Garder les 10 dernières mesures
  
  // Seuils de détection (ajustables)
  // Note: _hardBrakingThreshold et _hardAccelerationThreshold sont des références
  // Les valeurs réelles utilisées dans le code (20.0 km/h) sont adaptées pour une meilleure détection
  // ignore: unused_field
  static const double _hardBrakingThreshold = -0.5; // Décélération > 0.5g (référence)
  // ignore: unused_field
  static const double _hardAccelerationThreshold = 0.5; // Accélération > 0.5g (référence)
  static const double _sharpTurnThreshold = 2.0; // Rotation > 2.0 rad/s
  static const double _speedingThreshold = 130.0; // Vitesse > 130 km/h (limite autoroute)
  
  // Contrôleur pour émettre les événements détectés
  final StreamController<DrivingEvent> _eventController = StreamController<DrivingEvent>.broadcast();
  
  // Position de départ pour calculer la distance
  double? _startLatitude;
  double? _startLongitude;

  /// Stream des événements détectés
  Stream<DrivingEvent> get eventStream => _eventController.stream;

  /// Traiter une nouvelle donnée de capteur
  /// 
  /// Cette méthode analyse la donnée et détecte les événements
  void processSensorData(SensorData data) {
    // Ajouter à l'historique
    _dataHistory.add(data);
    if (_dataHistory.length > _historySize) {
      _dataHistory.removeAt(0);
    }
    
    // Détecter les différents types d'événements
    _detectHardBraking(data);
    _detectHardAcceleration(data);
    _detectSharpTurn(data);
    _detectSpeeding(data);
    
    // Initialiser la position de départ si nécessaire
    if (_startLatitude == null && data.latitude != null) {
      _startLatitude = data.latitude;
      _startLongitude = data.longitude;
    }
  }

  /// Détecter un freinage brusque
  /// 
  /// Un freinage brusque est détecté quand :
  /// - La décélération (accélération négative) dépasse un seuil
  /// - La variation de vitesse est importante
  void _detectHardBraking(SensorData data) {
    if (_dataHistory.length < 2) return;
    
    // Calculer la décélération moyenne sur les dernières mesures
    double avgDeceleration = 0.0;
    int count = 0;
    
    for (int i = 1; i < _dataHistory.length; i++) {
      final current = _dataHistory[i];
      final previous = _dataHistory[i - 1];
      
      // Décélération = variation négative de la vitesse
      if (current.speedKmh != null && previous.speedKmh != null) {
        final speedDiff = current.speedKmh! - previous.speedKmh!;
        // Si la vitesse diminue (décélération)
        if (speedDiff < 0) {
          avgDeceleration += speedDiff.abs();
          count++;
        }
      }
    }
    
    if (count > 0) {
      avgDeceleration = avgDeceleration / count;
      
      // Vérifier aussi l'accélération verticale (freinage = accélération vers l'avant)
      // En freinant, l'accéléromètre détecte une accélération positive sur l'axe X
      // (le téléphone "avance" vers l'avant)
      final accelMagnitude = data.accelerationMagnitude;
      
      // Détecter si c'est un freinage brusque
      // Condition : décélération importante OU accélération verticale forte
      if (avgDeceleration > 20.0 || // Décélération de plus de 20 km/h rapidement
          (accelMagnitude > 0.4 && data.speedKmh != null && data.speedKmh! > 30)) {
        final intensity = (avgDeceleration / 50.0).clamp(0.0, 1.0); // Normaliser entre 0 et 1
        
        _emitEvent(DrivingEvent(
          type: EventType.hardBraking,
          timestamp: data.timestamp,
          intensity: intensity,
          speed: data.speedKmh ?? 0.0,
          latitude: data.latitude,
          longitude: data.longitude,
          message: 'Freinage brusque détecté à ${(data.speedKmh ?? 0).toStringAsFixed(0)} km/h',
        ));
      }
    }
  }

  /// Détecter une accélération forte
  /// 
  /// Une accélération forte est détectée quand :
  /// - L'accélération dépasse un seuil
  /// - La variation de vitesse est importante
  void _detectHardAcceleration(SensorData data) {
    if (_dataHistory.length < 2) return;
    
    // Calculer l'accélération moyenne
    double avgAcceleration = 0.0;
    int count = 0;
    
    for (int i = 1; i < _dataHistory.length; i++) {
      final current = _dataHistory[i];
      final previous = _dataHistory[i - 1];
      
      if (current.speedKmh != null && previous.speedKmh != null) {
        final speedDiff = current.speedKmh! - previous.speedKmh!;
        if (speedDiff > 0) {
          avgAcceleration += speedDiff;
          count++;
        }
      }
    }
    
    if (count > 0) {
      avgAcceleration = avgAcceleration / count;
      
      // Détecter si c'est une accélération forte
      // Condition : accélération rapide OU magnitude d'accélération élevée
      if (avgAcceleration > 20.0 || // Accélération de plus de 20 km/h rapidement
          data.accelerationMagnitude > 0.5) {
        final intensity = (avgAcceleration / 50.0).clamp(0.0, 1.0);
        
        _emitEvent(DrivingEvent(
          type: EventType.hardAcceleration,
          timestamp: data.timestamp,
          intensity: intensity,
          speed: data.speedKmh ?? 0.0,
          latitude: data.latitude,
          longitude: data.longitude,
          message: 'Accélération forte détectée à ${(data.speedKmh ?? 0).toStringAsFixed(0)} km/h',
        ));
      }
    }
  }

  /// Détecter un virage serré
  /// 
  /// Un virage serré est détecté quand :
  /// - La rotation (gyroscope) dépasse un seuil
  /// - La vitesse est suffisante (on ne détecte pas les virages à l'arrêt)
  void _detectSharpTurn(SensorData data) {
    // Utiliser la magnitude de rotation du gyroscope
    final rotationMagnitude = data.rotationMagnitude;
    
    // Détecter un virage serré si :
    // - La rotation est importante
    // - La vitesse est suffisante (> 20 km/h pour éviter les faux positifs)
    if (rotationMagnitude > _sharpTurnThreshold && 
        data.speedKmh != null && 
        data.speedKmh! > 20.0) {
      final intensity = (rotationMagnitude / 5.0).clamp(0.0, 1.0);
      
      _emitEvent(DrivingEvent(
        type: EventType.sharpTurn,
        timestamp: data.timestamp,
        intensity: intensity,
        speed: data.speedKmh ?? 0.0,
        latitude: data.latitude,
        longitude: data.longitude,
        message: 'Virage serré détecté à ${(data.speedKmh ?? 0).toStringAsFixed(0)} km/h',
      ));
    }
  }

  /// Détecter un excès de vitesse
  /// 
  /// Un excès de vitesse est détecté quand :
  /// - La vitesse dépasse la limite autorisée
  void _detectSpeeding(SensorData data) {
    if (data.speedKmh == null) return;
    
    // Pour simplifier, on utilise une limite fixe de 130 km/h
    // Dans une vraie app, on pourrait utiliser les données de limite de vitesse
    // selon la localisation (API de cartographie)
    if (data.speedKmh! > _speedingThreshold) {
      final intensity = ((data.speedKmh! - _speedingThreshold) / 50.0).clamp(0.0, 1.0);
      
      _emitEvent(DrivingEvent(
        type: EventType.speeding,
        timestamp: data.timestamp,
        intensity: intensity,
        speed: data.speedKmh!,
        latitude: data.latitude,
        longitude: data.longitude,
        message: 'Excès de vitesse : ${data.speedKmh!.toStringAsFixed(0)} km/h (limite: ${_speedingThreshold.toStringAsFixed(0)} km/h)',
      ));
    }
  }

  /// Émettre un événement détecté
  void _emitEvent(DrivingEvent event) {
    _eventController.add(event);
  }

  /// Calculer la distance parcourue depuis le départ
  /// 
  /// Utilise la formule de Haversine pour calculer la distance entre deux points GPS
  double calculateDistance(double? currentLat, double? currentLon) {
    if (_startLatitude == null || 
        _startLongitude == null || 
        currentLat == null || 
        currentLon == null) {
      return 0.0;
    }
    
    return Geolocator.distanceBetween(
      _startLatitude!,
      _startLongitude!,
      currentLat,
      currentLon,
    ) / 1000.0; // Convertir en kilomètres
  }

  /// Réinitialiser le service (pour un nouveau trajet)
  void reset() {
    _dataHistory.clear();
    _startLatitude = null;
    _startLongitude = null;
  }

  /// Nettoyer les ressources
  void dispose() {
    _eventController.close();
  }
}

