/// Modèle représentant les scores de conduite
/// 
/// Contient le score de sécurité et le score d'éco-conduite
/// Chaque score est sur une échelle de 0 à 100
class DrivingScores {
  /// Score de sécurité (0-100)
  /// Plus le score est élevé, plus la conduite est sûre
  final double safetyScore;
  
  /// Score d'éco-conduite (0-100)
  /// Plus le score est élevé, plus la conduite est écologique
  final double ecoScore;
  
  /// Score global (moyenne des deux scores)
  final double overallScore;

  DrivingScores({
    required this.safetyScore,
    required this.ecoScore,
  }) : overallScore = (safetyScore + ecoScore) / 2;

  /// Créer des scores par défaut (100/100)
  factory DrivingScores.initial() {
    return DrivingScores(
      safetyScore: 100.0,
      ecoScore: 100.0,
    );
  }

  /// Convertir en Map pour le stockage
  Map<String, dynamic> toMap() {
    return {
      'safetyScore': safetyScore,
      'ecoScore': ecoScore,
      'overallScore': overallScore,
    };
  }

  /// Créer depuis une Map
  factory DrivingScores.fromMap(Map<String, dynamic> map) {
    return DrivingScores(
      safetyScore: map['safetyScore']?.toDouble() ?? 100.0,
      ecoScore: map['ecoScore']?.toDouble() ?? 100.0,
    );
  }

  /// Obtenir la couleur associée au score global
  /// Vert pour bon score, orange pour moyen, rouge pour mauvais
  String get scoreColor {
    if (overallScore >= 80) return 'green';
    if (overallScore >= 60) return 'orange';
    return 'red';
  }
}

