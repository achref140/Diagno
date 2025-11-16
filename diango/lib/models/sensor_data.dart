/// Modèle représentant les données des capteurs à un instant T
/// 
/// Contient les données de l'accéléromètre, du gyroscope et du GPS
class SensorData {
  /// Données de l'accéléromètre (m/s²)
  final double accelX;
  final double accelY;
  final double accelZ;
  
  /// Magnitude de l'accélération (norme du vecteur)
  final double accelerationMagnitude;
  
  /// Données du gyroscope (rad/s)
  final double gyroX;
  final double gyroY;
  final double gyroZ;
  
  /// Magnitude de la rotation (norme du vecteur)
  final double rotationMagnitude;
  
  /// Données GPS
  final double? latitude;
  final double? longitude;
  final double? altitude;
  final double? speed; // en m/s
  final double? heading; // direction en degrés (0-360)
  
  /// Timestamp de la mesure
  final DateTime timestamp;

  SensorData({
    required this.accelX,
    required this.accelY,
    required this.accelZ,
    required this.gyroX,
    required this.gyroY,
    required this.gyroZ,
    this.latitude,
    this.longitude,
    this.altitude,
    this.speed,
    this.heading,
    required this.timestamp,
  }) : accelerationMagnitude = _calculateMagnitude(accelX, accelY, accelZ),
       rotationMagnitude = _calculateMagnitude(gyroX, gyroY, gyroZ);

  /// Calculer la magnitude d'un vecteur 3D
  static double _calculateMagnitude(double x, double y, double z) {
    return (x * x + y * y + z * z) / 9.81; // Normalisé par g (gravité)
  }

  /// Obtenir la vitesse en km/h
  double? get speedKmh {
    if (speed == null) return null;
    return speed! * 3.6; // Conversion m/s vers km/h
  }

  /// Créer un SensorData vide
  factory SensorData.empty() {
    return SensorData(
      accelX: 0.0,
      accelY: 0.0,
      accelZ: 0.0,
      gyroX: 0.0,
      gyroY: 0.0,
      gyroZ: 0.0,
      timestamp: DateTime.now(),
    );
  }
}

