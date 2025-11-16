import '../models/driving_event.dart';
import '../models/driving_scores.dart';

/// Service pour calculer les scores de conduite
/// 
/// Ce service calcule :
/// - Score de sécurité (basé sur les événements dangereux)
/// - Score d'éco-conduite (basé sur l'efficacité énergétique)
class ScoringService {
  // Pénalités par type d'événement (en points)
  static const double _hardBrakingPenalty = 5.0; // Pénalité pour freinage brusque
  static const double _hardAccelerationPenalty = 3.0; // Pénalité pour accélération forte
  static const double _sharpTurnPenalty = 4.0; // Pénalité pour virage serré
  static const double _speedingPenalty = 8.0; // Pénalité pour excès de vitesse (plus grave)
  
  // Coefficients pour le score d'éco-conduite
  static const double _ecoBrakingPenalty = 4.0; // Freinage brusque = consommation élevée
  static const double _ecoAccelerationPenalty = 6.0; // Accélération forte = consommation élevée
  static const double _ecoSpeedingPenalty = 5.0; // Vitesse élevée = consommation élevée

  /// Calculer les scores à partir d'une liste d'événements
  /// 
  /// Le score de départ est 100, puis on soustrait des pénalités
  /// selon les événements détectés
  DrivingScores calculateScores(List<DrivingEvent> events) {
    double safetyScore = 100.0;
    double ecoScore = 100.0;
    
    // Parcourir tous les événements et appliquer les pénalités
    for (final event in events) {
      // Calculer la pénalité en fonction de l'intensité de l'événement
      // Plus l'intensité est élevée, plus la pénalité est importante
      final intensityMultiplier = 1.0 + event.intensity; // Entre 1.0 et 2.0
      
      switch (event.type) {
        case EventType.hardBraking:
          // Pénalité sécurité : freinage brusque = danger
          safetyScore -= _hardBrakingPenalty * intensityMultiplier;
          // Pénalité éco : freinage brusque = gaspillage d'énergie
          ecoScore -= _ecoBrakingPenalty * intensityMultiplier;
          break;
          
        case EventType.hardAcceleration:
          // Pénalité sécurité : accélération forte = risque
          safetyScore -= _hardAccelerationPenalty * intensityMultiplier;
          // Pénalité éco : accélération forte = consommation élevée
          ecoScore -= _ecoAccelerationPenalty * intensityMultiplier;
          break;
          
        case EventType.sharpTurn:
          // Pénalité sécurité : virage serré = risque de perte de contrôle
          safetyScore -= _sharpTurnPenalty * intensityMultiplier;
          // Pénalité éco : virage serré = moins d'impact mais légère pénalité
          ecoScore -= 1.0 * intensityMultiplier;
          break;
          
        case EventType.speeding:
          // Pénalité sécurité : excès de vitesse = danger important
          safetyScore -= _speedingPenalty * intensityMultiplier;
          // Pénalité éco : vitesse élevée = consommation élevée
          ecoScore -= _ecoSpeedingPenalty * intensityMultiplier;
          break;
      }
    }
    
    // S'assurer que les scores restent entre 0 et 100
    safetyScore = safetyScore.clamp(0.0, 100.0);
    ecoScore = ecoScore.clamp(0.0, 100.0);
    
    return DrivingScores(
      safetyScore: safetyScore,
      ecoScore: ecoScore,
    );
  }

  /// Obtenir des conseils personnalisés basés sur les événements
  /// 
  /// Retourne une liste de conseils pour améliorer la conduite
  List<String> getAdvice(List<DrivingEvent> events) {
    final advice = <String>[];
    
    // Compter les événements par type
    final eventCounts = <EventType, int>{};
    for (final event in events) {
      eventCounts[event.type] = (eventCounts[event.type] ?? 0) + 1;
    }
    
    // Conseils pour freinage brusque
    if (eventCounts[EventType.hardBraking] != null && 
        eventCounts[EventType.hardBraking]! > 0) {
      advice.add('🛑 Anticipez davantage : ${eventCounts[EventType.hardBraking]} freinage(s) brusque(s) détecté(s). Ralentissez progressivement avant les intersections.');
    }
    
    // Conseils pour accélération forte
    if (eventCounts[EventType.hardAcceleration] != null && 
        eventCounts[EventType.hardAcceleration]! > 0) {
      advice.add('⚡ Accélérez en douceur : ${eventCounts[EventType.hardAcceleration]} accélération(s) forte(s) détectée(s). Une accélération progressive réduit la consommation.');
    }
    
    // Conseils pour virage serré
    if (eventCounts[EventType.sharpTurn] != null && 
        eventCounts[EventType.sharpTurn]! > 0) {
      advice.add('🔄 Ralentissez avant les virages : ${eventCounts[EventType.sharpTurn]} virage(s) serré(s) détecté(s). Réduisez votre vitesse avant de tourner.');
    }
    
    // Conseils pour excès de vitesse
    if (eventCounts[EventType.speeding] != null && 
        eventCounts[EventType.speeding]! > 0) {
      advice.add('⚠️ Respectez les limitations : ${eventCounts[EventType.speeding]} excès de vitesse détecté(s). La vitesse excessive augmente les risques et la consommation.');
    }
    
    // Si aucun événement, féliciter
    if (events.isEmpty) {
      advice.add('✅ Excellente conduite ! Aucun événement dangereux détecté. Continuez ainsi !');
    } else if (advice.isEmpty) {
      advice.add('💡 Votre conduite est globalement bonne. Continuez à être attentif !');
    }
    
    // Conseils généraux d'éco-conduite
    advice.add('💚 Éco-conduite : Maintenez une vitesse constante, évitez les accélérations et freinages brusques.');
    advice.add('🔋 Économie : Une conduite souple peut réduire votre consommation de carburant jusqu\'à 20%.');
    
    return advice;
  }

  /// Obtenir un résumé textuel du score
  String getScoreSummary(DrivingScores scores) {
    if (scores.overallScore >= 90) {
      return 'Excellent conducteur ! 🏆';
    } else if (scores.overallScore >= 75) {
      return 'Bon conducteur ! 👍';
    } else if (scores.overallScore >= 60) {
      return 'Conduite correcte, mais peut être améliorée. 📈';
    } else if (scores.overallScore >= 40) {
      return 'Conduite à améliorer. Soyez plus prudent. ⚠️';
    } else {
      return 'Conduite dangereuse. Veuillez revoir vos habitudes. 🚨';
    }
  }
}

