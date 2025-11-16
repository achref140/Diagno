import 'dart:async';
import '../models/trip.dart';
import '../models/sensor_data.dart';
import '../models/driving_event.dart';
import 'sensor_service.dart';
import 'event_detection_service.dart';
import 'scoring_service.dart';
import 'package:geolocator/geolocator.dart';

/// Service principal pour gérer un trajet complet
/// 
/// Ce service coordonne :
/// - La collecte des données des capteurs
/// - La détection des événements
/// - Le calcul des scores
/// - La gestion du trajet (démarrage, arrêt, statistiques)
class TripService {
  final SensorService _sensorService = SensorService();
  final EventDetectionService _eventDetectionService = EventDetectionService();
  final ScoringService _scoringService = ScoringService();
  
  // Trajet actuel
  Trip? _currentTrip;
  
  // Abonnements aux streams
  StreamSubscription<SensorData>? _sensorSubscription;
  StreamSubscription<DrivingEvent>? _eventSubscription;
  
  // Statistiques en temps réel
  double _currentSpeed = 0.0;
  double _maxSpeed = 0.0;
  double _totalDistance = 0.0;
  DateTime? _tripStartTime;
  
  // Position précédente pour calculer la distance
  double? _lastLatitude;
  double? _lastLongitude;
  
  // Contrôleurs pour notifier les changements
  final StreamController<Trip> _tripController = StreamController<Trip>.broadcast();
  final StreamController<double> _speedController = StreamController<double>.broadcast();
  final StreamController<DrivingEvent> _newEventController = StreamController<DrivingEvent>.broadcast();

  /// Stream du trajet actuel (mis à jour en temps réel)
  Stream<Trip> get tripStream => _tripController.stream;
  
  /// Stream de la vitesse actuelle
  Stream<double> get speedStream => _speedController.stream;
  
  /// Stream des nouveaux événements
  Stream<DrivingEvent> get newEventStream => _newEventController.stream;
  
  /// Obtenir le trajet actuel
  Trip? get currentTrip => _currentTrip;
  
  /// Vérifier si un trajet est en cours
  bool get isTripActive => _currentTrip?.isActive ?? false;

  /// Démarrer un nouveau trajet
  /// 
  /// Cette méthode :
  /// 1. Crée un nouveau trajet
  /// 2. Démarre la collecte des capteurs
  /// 3. Démarre la détection des événements
  Future<void> startTrip() async {
    if (_currentTrip != null && _currentTrip!.isActive) {
      throw Exception('Un trajet est déjà en cours');
    }
    
    // Créer un nouveau trajet
    _currentTrip = Trip.createNew();
    _tripStartTime = DateTime.now();
    _maxSpeed = 0.0;
    _totalDistance = 0.0;
    _lastLatitude = null;
    _lastLongitude = null;
    
    // Réinitialiser le service de détection
    _eventDetectionService.reset();
    
    // Démarrer la collecte des capteurs
    await _sensorService.start();
    
    // S'abonner aux données des capteurs
    _sensorSubscription = _sensorService.sensorDataStream.listen(
      (sensorData) {
        _processSensorData(sensorData);
      },
    );
    
    // S'abonner aux événements détectés
    _eventSubscription = _eventDetectionService.eventStream.listen(
      (event) {
        _handleNewEvent(event);
      },
    );
    
    // Émettre le trajet initial
    _emitTripUpdate();
  }

  /// Traiter les données des capteurs
  void _processSensorData(SensorData data) {
    if (_currentTrip == null || !_currentTrip!.isActive) return;
    
    // Mettre à jour la vitesse actuelle
    if (data.speedKmh != null) {
      _currentSpeed = data.speedKmh!;
      _speedController.add(_currentSpeed);
      
      // Mettre à jour la vitesse maximale
      if (_currentSpeed > _maxSpeed) {
        _maxSpeed = _currentSpeed;
      }
    }
    
    // Calculer la distance parcourue
    if (data.latitude != null && data.longitude != null) {
      if (_lastLatitude != null && _lastLongitude != null) {
        final distance = Geolocator.distanceBetween(
          _lastLatitude!,
          _lastLongitude!,
          data.latitude!,
          data.longitude!,
        ) / 1000.0; // Convertir en kilomètres
        
        _totalDistance += distance;
      }
      
      _lastLatitude = data.latitude;
      _lastLongitude = data.longitude;
    }
    
    // Envoyer les données au service de détection
    _eventDetectionService.processSensorData(data);
    
    // Mettre à jour le trajet périodiquement
    _updateTrip();
  }

  /// Gérer un nouvel événement détecté
  void _handleNewEvent(DrivingEvent event) {
    if (_currentTrip == null || !_currentTrip!.isActive) return;
    
    // Ajouter l'événement au trajet
    final events = List<DrivingEvent>.from(_currentTrip!.events)..add(event);
    
    // Recalculer les scores
    final scores = _scoringService.calculateScores(events);
    
    // Mettre à jour le trajet
    _currentTrip = Trip(
      id: _currentTrip!.id,
      startTime: _currentTrip!.startTime,
      endTime: _currentTrip!.endTime,
      durationSeconds: _currentTrip!.durationSeconds,
      distanceKm: _totalDistance,
      averageSpeed: _calculateAverageSpeed(),
      maxSpeed: _maxSpeed,
      events: events,
      scores: scores,
      isActive: true,
    );
    
    // Émettre l'événement
    _newEventController.add(event);
    _emitTripUpdate();
  }

  /// Mettre à jour le trajet avec les statistiques actuelles
  void _updateTrip() {
    if (_currentTrip == null || !_currentTrip!.isActive) return;
    
    final now = DateTime.now();
    final duration = now.difference(_tripStartTime!).inSeconds;
    
    // Recalculer les scores avec les événements actuels
    final scores = _scoringService.calculateScores(_currentTrip!.events);
    
    _currentTrip = Trip(
      id: _currentTrip!.id,
      startTime: _currentTrip!.startTime,
      endTime: _currentTrip!.endTime,
      durationSeconds: duration,
      distanceKm: _totalDistance,
      averageSpeed: _calculateAverageSpeed(),
      maxSpeed: _maxSpeed,
      events: _currentTrip!.events,
      scores: scores,
      isActive: true,
    );
    
    _emitTripUpdate();
  }

  /// Calculer la vitesse moyenne
  double _calculateAverageSpeed() {
    if (_totalDistance == 0.0 || _tripStartTime == null) return 0.0;
    
    final durationHours = DateTime.now().difference(_tripStartTime!).inSeconds / 3600.0;
    if (durationHours == 0) return 0.0;
    
    return _totalDistance / durationHours;
  }

  /// Arrêter le trajet en cours
  /// 
  /// Cette méthode :
  /// 1. Arrête la collecte des capteurs
  /// 2. Finalise le trajet avec les statistiques finales
  /// 3. Calcule les scores finaux
  Future<Trip> stopTrip() async {
    if (_currentTrip == null || !_currentTrip!.isActive) {
      throw Exception('Aucun trajet en cours');
    }
    
    // Arrêter la collecte des capteurs
    await _sensorService.stop();
    
    // Annuler les abonnements
    await _sensorSubscription?.cancel();
    await _eventSubscription?.cancel();
    _sensorSubscription = null;
    _eventSubscription = null;
    
    // Finaliser le trajet
    final now = DateTime.now();
    final duration = now.difference(_tripStartTime!).inSeconds;
    
    // Calculer les scores finaux
    final finalScores = _scoringService.calculateScores(_currentTrip!.events);
    
    _currentTrip = Trip(
      id: _currentTrip!.id,
      startTime: _currentTrip!.startTime,
      endTime: now,
      durationSeconds: duration,
      distanceKm: _totalDistance,
      averageSpeed: _calculateAverageSpeed(),
      maxSpeed: _maxSpeed,
      events: _currentTrip!.events,
      scores: finalScores,
      isActive: false,
    );
    
    _emitTripUpdate();
    
    final completedTrip = _currentTrip!;
    _currentTrip = null;
    
    return completedTrip;
  }

  /// Émettre une mise à jour du trajet
  void _emitTripUpdate() {
    if (_currentTrip != null) {
      _tripController.add(_currentTrip!);
    }
  }

  /// Obtenir la vitesse actuelle
  double get currentSpeed => _currentSpeed;

  /// Nettoyer les ressources
  void dispose() {
    _sensorSubscription?.cancel();
    _eventSubscription?.cancel();
    _sensorService.dispose();
    _eventDetectionService.dispose();
    _tripController.close();
    _speedController.close();
    _newEventController.close();
  }
}

