/// Modèle représentant un événement de conduite détecté
/// 
/// Un événement peut être : freinage brusque, accélération forte,
/// virage serré, ou excès de vitesse
class DrivingEvent {
  /// Type d'événement détecté
  final EventType type;
  
  /// Timestamp de l'événement
  final DateTime timestamp;
  
  /// Intensité de l'événement (pour calculer la pénalité)
  final double intensity;
  
  /// Vitesse au moment de l'événement (en km/h)
  final double speed;
  
  /// Localisation GPS au moment de l'événement
  final double? latitude;
  final double? longitude;
  
  /// Message descriptif de l'événement
  final String message;

  DrivingEvent({
    required this.type,
    required this.timestamp,
    required this.intensity,
    required this.speed,
    this.latitude,
    this.longitude,
    required this.message,
  });

  /// Convertir l'événement en Map pour le stockage
  Map<String, dynamic> toMap() {
    return {
      'type': type.toString(),
      'timestamp': timestamp.toIso8601String(),
      'intensity': intensity,
      'speed': speed,
      'latitude': latitude,
      'longitude': longitude,
      'message': message,
    };
  }

  /// Créer un événement depuis une Map
  factory DrivingEvent.fromMap(Map<String, dynamic> map) {
    return DrivingEvent(
      type: EventType.values.firstWhere(
        (e) => e.toString() == map['type'],
        orElse: () => EventType.hardBraking,
      ),
      timestamp: DateTime.parse(map['timestamp']),
      intensity: map['intensity']?.toDouble() ?? 0.0,
      speed: map['speed']?.toDouble() ?? 0.0,
      latitude: map['latitude']?.toDouble(),
      longitude: map['longitude']?.toDouble(),
      message: map['message'] ?? '',
    );
  }
}

/// Types d'événements de conduite détectables
enum EventType {
  /// Freinage brusque détecté
  hardBraking,
  
  /// Accélération forte détectée
  hardAcceleration,
  
  /// Virage serré détecté
  sharpTurn,
  
  /// Excès de vitesse détecté
  speeding,
}

/// Extension pour obtenir le nom lisible de l'événement
extension EventTypeExtension on EventType {
  String get displayName {
    switch (this) {
      case EventType.hardBraking:
        return 'Freinage brusque';
      case EventType.hardAcceleration:
        return 'Accélération forte';
      case EventType.sharpTurn:
        return 'Virage serré';
      case EventType.speeding:
        return 'Excès de vitesse';
    }
  }
  
  /// Icône associée à l'événement
  String get icon {
    switch (this) {
      case EventType.hardBraking:
        return '🛑';
      case EventType.hardAcceleration:
        return '⚡';
      case EventType.sharpTurn:
        return '🔄';
      case EventType.speeding:
        return '⚠️';
    }
  }
}

