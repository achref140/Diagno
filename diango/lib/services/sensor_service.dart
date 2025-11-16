import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import 'package:sensors_plus/sensors_plus.dart';
import '../models/sensor_data.dart';

/// Service pour collecter les données des capteurs du smartphone
/// 
/// Ce service gère :
/// - La géolocalisation GPS (position, vitesse)
/// - L'accéléromètre (détection des accélérations/décélérations)
/// - Le gyroscope (détection des virages)
class SensorService {
  // Streams pour les capteurs
  StreamSubscription<AccelerometerEvent>? _accelerometerSubscription;
  StreamSubscription<GyroscopeEvent>? _gyroscopeSubscription;
  StreamSubscription<Position>? _positionSubscription;
  
  // Contrôleur pour émettre les données combinées
  final StreamController<SensorData> _sensorDataController = StreamController<SensorData>.broadcast();
  
  // Dernières valeurs des capteurs
  double _lastAccelX = 0.0;
  double _lastAccelY = 0.0;
  double _lastAccelZ = 0.0;
  double _lastGyroX = 0.0;
  double _lastGyroY = 0.0;
  double _lastGyroZ = 0.0;
  
  Position? _lastPosition;
  
  // Indique si le service est actif
  bool _isActive = false;

  /// Stream des données de capteurs combinées
  Stream<SensorData> get sensorDataStream => _sensorDataController.stream;

  /// Vérifier et demander les permissions nécessaires
  /// 
  /// Retourne true si toutes les permissions sont accordées
  Future<bool> requestPermissions() async {
    // Vérifier les permissions de localisation
    LocationPermission locationPermission = await Geolocator.checkPermission();
    
    if (locationPermission == LocationPermission.denied) {
      locationPermission = await Geolocator.requestPermission();
      if (locationPermission == LocationPermission.denied) {
        return false;
      }
    }
    
    if (locationPermission == LocationPermission.deniedForever) {
      return false;
    }
    
    // Les capteurs (accéléromètre, gyroscope) ne nécessitent pas de permission
    return true;
  }

  /// Démarrer la collecte des données des capteurs
  /// 
  /// Cette méthode démarre l'écoute de tous les capteurs disponibles
  Future<void> start() async {
    if (_isActive) return;
    
    // Vérifier les permissions
    final hasPermission = await requestPermissions();
    if (!hasPermission) {
      throw Exception('Permissions non accordées. Veuillez autoriser la localisation.');
    }
    
    _isActive = true;
    
    // Démarrer l'accéléromètre
    // L'accéléromètre mesure l'accélération en m/s²
    // Les valeurs sont relatives à la gravité (g = 9.81 m/s²)
    _accelerometerSubscription = accelerometerEventStream().listen(
      (AccelerometerEvent event) {
        _lastAccelX = event.x;
        _lastAccelY = event.y;
        _lastAccelZ = event.z;
        _emitSensorData();
      },
      onError: (error) {
        if (kDebugMode) {
          debugPrint('Erreur accéléromètre: $error');
        }
      },
    );
    
    // Démarrer le gyroscope
    // Le gyroscope mesure la vitesse de rotation en rad/s
    _gyroscopeSubscription = gyroscopeEventStream().listen(
      (GyroscopeEvent event) {
        _lastGyroX = event.x;
        _lastGyroY = event.y;
        _lastGyroZ = event.z;
        _emitSensorData();
      },
      onError: (error) {
        if (kDebugMode) {
          debugPrint('Erreur gyroscope: $error');
        }
      },
    );
    
    // Démarrer le GPS
    // Configuration pour une précision élevée et des mises à jour fréquentes
    LocationSettings locationSettings = const LocationSettings(
      accuracy: LocationAccuracy.high, // Précision élevée
      distanceFilter: 5, // Mise à jour tous les 5 mètres
    );
    
    _positionSubscription = Geolocator.getPositionStream(
      locationSettings: locationSettings,
    ).listen(
      (Position position) {
        _lastPosition = position;
        _emitSensorData();
      },
      onError: (error) {
        if (kDebugMode) {
          debugPrint('Erreur GPS: $error');
        }
      },
    );
  }

  /// Émettre les données combinées de tous les capteurs
  void _emitSensorData() {
    if (!_isActive) return;
    
    final sensorData = SensorData(
      accelX: _lastAccelX,
      accelY: _lastAccelY,
      accelZ: _lastAccelZ,
      gyroX: _lastGyroX,
      gyroY: _lastGyroY,
      gyroZ: _lastGyroZ,
      latitude: _lastPosition?.latitude,
      longitude: _lastPosition?.longitude,
      altitude: _lastPosition?.altitude,
      speed: _lastPosition?.speed, // en m/s
      heading: _lastPosition?.heading,
      timestamp: DateTime.now(),
    );
    
    _sensorDataController.add(sensorData);
  }

  /// Arrêter la collecte des données
  Future<void> stop() async {
    if (!_isActive) return;
    
    _isActive = false;
    
    await _accelerometerSubscription?.cancel();
    await _gyroscopeSubscription?.cancel();
    await _positionSubscription?.cancel();
    
    _accelerometerSubscription = null;
    _gyroscopeSubscription = null;
    _positionSubscription = null;
  }

  /// Obtenir la position actuelle (une seule fois)
  /// 
  /// Utile pour obtenir la position initiale avant de démarrer le stream
  Future<Position?> getCurrentPosition() async {
    try {
      return await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
        ),
      );
    } catch (e) {
      if (kDebugMode) {
        debugPrint('Erreur lors de la récupération de la position: $e');
      }
      return null;
    }
  }

  /// Vérifier si le service est actif
  bool get isActive => _isActive;

  /// Nettoyer les ressources
  void dispose() {
    stop();
    _sensorDataController.close();
  }
}

