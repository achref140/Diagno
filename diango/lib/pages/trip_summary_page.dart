import 'package:flutter/material.dart';
import '../models/trip.dart';
import '../models/driving_event.dart';
import '../services/scoring_service.dart';

/// Page de résumé du trajet
/// 
/// Affiche après l'arrêt d'un trajet :
/// - Les scores finaux (sécurité et éco-conduite)
/// - La liste des événements détectés
/// - Les statistiques du trajet
/// - Les conseils personnalisés
class TripSummaryPage extends StatelessWidget {
  final Trip trip;
  final ScoringService _scoringService = ScoringService();

  TripSummaryPage({super.key, required this.trip});

  @override
  Widget build(BuildContext context) {
    final advice = _scoringService.getAdvice(trip.events);
    final summary = _scoringService.getScoreSummary(trip.scores);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Résumé du trajet'),
        backgroundColor: Colors.blue.shade700,
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Résumé général
            _buildSummaryCard(summary),
            
            const SizedBox(height: 20),
            
            // Scores détaillés
            _buildScoresCard(),
            
            const SizedBox(height: 20),
            
            // Statistiques du trajet
            _buildStatsCard(),
            
            const SizedBox(height: 20),
            
            // Liste des événements
            if (trip.events.isNotEmpty) ...[
              _buildEventsCard(),
              const SizedBox(height: 20),
            ],
            
            // Conseils
            _buildAdviceCard(advice),
            
            const SizedBox(height: 20),
            
            // Bouton retour
            ElevatedButton(
              onPressed: () => Navigator.pop(context),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.blue,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 16),
              ),
              child: const Text(
                'Retour à l\'accueil',
                style: TextStyle(fontSize: 16),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Carte de résumé général
  Widget _buildSummaryCard(String summary) {
    return Card(
      color: Colors.blue.shade50,
      child: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          children: [
            const Icon(
              Icons.assessment,
              size: 48,
              color: Colors.blue,
            ),
            const SizedBox(height: 12),
            Text(
              summary,
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Colors.blue,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              'Score global: ${trip.scores.overallScore.toStringAsFixed(1)}/100',
              style: TextStyle(
                fontSize: 16,
                color: Colors.grey.shade700,
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Carte des scores détaillés
  Widget _buildScoresCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Scores détaillés',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: _buildScoreCircle(
                    'Sécurité',
                    trip.scores.safetyScore,
                    Colors.red,
                    Icons.shield,
                  ),
                ),
                Expanded(
                  child: _buildScoreCircle(
                    'Éco-conduite',
                    trip.scores.ecoScore,
                    Colors.green,
                    Icons.eco,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  /// Cercle de score
  Widget _buildScoreCircle(String label, double score, Color color, IconData icon) {
    return Column(
      children: [
        Stack(
          alignment: Alignment.center,
          children: [
            SizedBox(
              width: 100,
              height: 100,
              child: CircularProgressIndicator(
                value: score / 100,
                strokeWidth: 8,
                backgroundColor: Colors.grey.shade200,
                valueColor: AlwaysStoppedAnimation<Color>(color),
              ),
            ),
            Column(
              children: [
                Icon(icon, color: color, size: 24),
                const SizedBox(height: 4),
                Text(
                  score.toStringAsFixed(0),
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: color,
                  ),
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          label,
          style: TextStyle(
            fontSize: 14,
            color: Colors.grey.shade700,
          ),
        ),
      ],
    );
  }

  /// Carte des statistiques
  Widget _buildStatsCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Statistiques du trajet',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            _buildStatItem(Icons.access_time, 'Durée', trip.formattedDuration),
            _buildStatItem(Icons.straighten, 'Distance', '${trip.distanceKm.toStringAsFixed(2)} km'),
            _buildStatItem(Icons.speed, 'Vitesse moyenne', '${trip.averageSpeed.toStringAsFixed(1)} km/h'),
            _buildStatItem(Icons.trending_up, 'Vitesse max', '${trip.maxSpeed.toStringAsFixed(1)} km/h'),
            _buildStatItem(Icons.warning, 'Événements détectés', '${trip.events.length}'),
          ],
        ),
      ),
    );
  }

  /// Item de statistique
  Widget _buildStatItem(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Row(
        children: [
          Icon(icon, color: Colors.blue, size: 24),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                fontSize: 16,
                color: Colors.grey.shade700,
              ),
            ),
          ),
          Text(
            value,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  /// Carte des événements
  Widget _buildEventsCard() {
    // Grouper les événements par type
    final eventsByType = <EventType, List<DrivingEvent>>{};
    for (final event in trip.events) {
      eventsByType.putIfAbsent(event.type, () => []).add(event);
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Événements détectés',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            ...eventsByType.entries.map((entry) {
              return _buildEventTypeSection(entry.key, entry.value);
            }),
          ],
        ),
      ),
    );
  }

  /// Section d'un type d'événement
  Widget _buildEventTypeSection(EventType type, List<DrivingEvent> events) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                type.icon,
                style: const TextStyle(fontSize: 24),
              ),
              const SizedBox(width: 8),
              Text(
                '${type.displayName} (${events.length})',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ...events.take(5).map((event) => Padding(
            padding: const EdgeInsets.only(left: 32.0, top: 4.0),
            child: Text(
              '• ${event.message}',
              style: TextStyle(
                fontSize: 14,
                color: Colors.grey.shade700,
              ),
            ),
          )),
          if (events.length > 5)
            Padding(
              padding: const EdgeInsets.only(left: 32.0, top: 4.0),
              child: Text(
                '... et ${events.length - 5} autre(s)',
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.grey.shade600,
                  fontStyle: FontStyle.italic,
                ),
              ),
            ),
        ],
      ),
    );
  }

  /// Carte des conseils
  Widget _buildAdviceCard(List<String> advice) {
    return Card(
      color: Colors.green.shade50,
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.lightbulb, color: Colors.green.shade700),
                const SizedBox(width: 8),
                const Text(
                  'Conseils personnalisés',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            ...advice.map((adviceText) => Padding(
              padding: const EdgeInsets.only(bottom: 12.0),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('💡 ', style: TextStyle(fontSize: 16)),
                  Expanded(
                    child: Text(
                      adviceText,
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.grey.shade800,
                      ),
                    ),
                  ),
                ],
              ),
            )),
          ],
        ),
      ),
    );
  }
}

