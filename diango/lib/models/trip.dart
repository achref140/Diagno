import 'driving_event.dart';
import 'driving_scores.dart';

/// Modèle représentant un trajet complet
/// 
/// Contient toutes les informations d'un trajet : durée, distance,
/// événements détectés, scores finaux, etc.
class Trip {
  /// Identifiant unique du trajet
  final String id;
  
  /// Date et heure de début du trajet
  final DateTime startTime;
  
  /// Date et heure de fin du trajet
  final DateTime? endTime;
  
  /// Durée du trajet en secondes
  final int durationSeconds;
  
  /// Distance parcourue en kilomètres
  final double distanceKm;
  
  /// Vitesse moyenne en km/h
  final double averageSpeed;
  
  /// Vitesse maximale atteinte en km/h
  final double maxSpeed;
  
  /// Liste des événements détectés pendant le trajet
  final List<DrivingEvent> events;
  
  /// Scores finaux du trajet
  final DrivingScores scores;
  
  /// Indique si le trajet est en cours
  final bool isActive;

  Trip({
    required this.id,
    required this.startTime,
    this.endTime,
    required this.durationSeconds,
    required this.distanceKm,
    required this.averageSpeed,
    required this.maxSpeed,
    required this.events,
    required this.scores,
    this.isActive = false,
  });

  /// Créer un nouveau trajet vide
  factory Trip.createNew() {
    return Trip(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      startTime: DateTime.now(),
      durationSeconds: 0,
      distanceKm: 0.0,
      averageSpeed: 0.0,
      maxSpeed: 0.0,
      events: [],
      scores: DrivingScores.initial(),
      isActive: true,
    );
  }

  /// Obtenir la durée formatée (HH:MM:SS)
  String get formattedDuration {
    final hours = durationSeconds ~/ 3600;
    final minutes = (durationSeconds % 3600) ~/ 60;
    final seconds = durationSeconds % 60;
    
    if (hours > 0) {
      return '${hours.toString().padLeft(2, '0')}:${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
    }
    return '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
  }

  /// Convertir en Map pour le stockage
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'startTime': startTime.toIso8601String(),
      'endTime': endTime?.toIso8601String(),
      'durationSeconds': durationSeconds,
      'distanceKm': distanceKm,
      'averageSpeed': averageSpeed,
      'maxSpeed': maxSpeed,
      'events': events.map((e) => e.toMap()).toList(),
      'scores': scores.toMap(),
      'isActive': isActive,
    };
  }

  /// Créer depuis une Map
  factory Trip.fromMap(Map<String, dynamic> map) {
    return Trip(
      id: map['id'] ?? '',
      startTime: DateTime.parse(map['startTime']),
      endTime: map['endTime'] != null ? DateTime.parse(map['endTime']) : null,
      durationSeconds: map['durationSeconds'] ?? 0,
      distanceKm: map['distanceKm']?.toDouble() ?? 0.0,
      averageSpeed: map['averageSpeed']?.toDouble() ?? 0.0,
      maxSpeed: map['maxSpeed']?.toDouble() ?? 0.0,
      events: (map['events'] as List<dynamic>?)
          ?.map((e) => DrivingEvent.fromMap(e as Map<String, dynamic>))
          .toList() ?? [],
      scores: DrivingScores.fromMap(map['scores'] as Map<String, dynamic>),
      isActive: map['isActive'] ?? false,
    );
  }
}

