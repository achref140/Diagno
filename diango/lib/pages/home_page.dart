import 'dart:async';
import 'package:flutter/material.dart';
import '../services/trip_service.dart';
import '../models/trip.dart';
import '../models/driving_event.dart';
import 'trip_summary_page.dart';

/// Page principale de l'application
/// 
/// Affiche :
/// - La vitesse GPS en temps réel
/// - L'accélération en temps réel
/// - Les boutons Démarrer/Arrêter trajet
/// - Les événements détectés en temps réel
class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  late TripService _tripService;
  Trip? _currentTrip;
  double _currentSpeed = 0.0;
  double _currentAcceleration = 0.0;
  List<DrivingEvent> _recentEvents = [];
  
  StreamSubscription<Trip>? _tripSubscription;
  StreamSubscription<double>? _speedSubscription;
  StreamSubscription<DrivingEvent>? _eventSubscription;

  @override
  void initState() {
    super.initState();
    _tripService = TripService();
    _subscribeToStreams();
  }

  /// S'abonner aux streams du service de trajet
  void _subscribeToStreams() {
    // S'abonner aux mises à jour du trajet
    _tripSubscription = _tripService.tripStream.listen((trip) {
      if (mounted) {
        setState(() {
          _currentTrip = trip;
        });
      }
    });
    
    // S'abonner à la vitesse
    _speedSubscription = _tripService.speedStream.listen((speed) {
      if (mounted) {
        setState(() {
          _currentSpeed = speed;
        });
      }
    });
    
    // S'abonner aux nouveaux événements
    _eventSubscription = _tripService.newEventStream.listen((event) {
      if (mounted) {
        setState(() {
          _recentEvents.insert(0, event);
          // Garder seulement les 5 derniers événements
          if (_recentEvents.length > 5) {
            _recentEvents.removeLast();
          }
        });
      }
    });
  }

  /// Démarrer un nouveau trajet
  Future<void> _startTrip() async {
    try {
      await _tripService.startTrip();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Trajet démarré ! 🚗'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erreur : $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  /// Arrêter le trajet en cours
  Future<void> _stopTrip() async {
    try {
      final completedTrip = await _tripService.stopTrip();
      if (mounted) {
        // Naviguer vers la page de résumé
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => TripSummaryPage(trip: completedTrip),
          ),
        );
        
        // Réinitialiser l'état
        setState(() {
          _recentEvents.clear();
          _currentSpeed = 0.0;
          _currentAcceleration = 0.0;
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erreur : $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isTripActive = _tripService.isTripActive;
    
    return Scaffold(
      appBar: AppBar(
        title: const Text('Diagno - Analyse de Conduite'),
        backgroundColor: Colors.blue.shade700,
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Indicateur de statut du trajet
            _buildStatusCard(isTripActive),
            
            const SizedBox(height: 20),
            
            // Affichage de la vitesse en temps réel
            _buildSpeedCard(),
            
            const SizedBox(height: 20),
            
            // Affichage de l'accélération
            _buildAccelerationCard(),
            
            const SizedBox(height: 20),
            
            // Statistiques du trajet
            if (isTripActive && _currentTrip != null) ...[
              _buildTripStatsCard(),
              const SizedBox(height: 20),
            ],
            
            // Événements récents
            if (_recentEvents.isNotEmpty) ...[
              _buildRecentEventsCard(),
              const SizedBox(height: 20),
            ],
            
            // Boutons de contrôle
            _buildControlButtons(isTripActive),
          ],
        ),
      ),
    );
  }

  /// Carte d'indicateur de statut
  Widget _buildStatusCard(bool isActive) {
    return Card(
      color: isActive ? Colors.green.shade50 : Colors.grey.shade200,
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Row(
          children: [
            Icon(
              isActive ? Icons.directions_car : Icons.pause_circle_outline,
              color: isActive ? Colors.green : Colors.grey,
              size: 32,
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    isActive ? 'Trajet en cours' : 'Aucun trajet',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: isActive ? Colors.green.shade700 : Colors.grey.shade700,
                    ),
                  ),
                  if (isActive && _currentTrip != null)
                    Text(
                      'Durée: ${_currentTrip!.formattedDuration}',
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.grey.shade600,
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Carte d'affichage de la vitesse
  Widget _buildSpeedCard() {
    return Card(
      elevation: 4,
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          children: [
            const Text(
              'Vitesse GPS',
              style: TextStyle(
                fontSize: 16,
                color: Colors.grey,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              _currentSpeed.toStringAsFixed(1),
              style: const TextStyle(
                fontSize: 48,
                fontWeight: FontWeight.bold,
                color: Colors.blue,
              ),
            ),
            const Text(
              'km/h',
              style: TextStyle(
                fontSize: 18,
                color: Colors.grey,
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Carte d'affichage de l'accélération
  Widget _buildAccelerationCard() {
    return Card(
      elevation: 4,
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          children: [
            const Text(
              'Accélération',
              style: TextStyle(
                fontSize: 16,
                color: Colors.grey,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              _currentAcceleration.toStringAsFixed(2),
              style: const TextStyle(
                fontSize: 36,
                fontWeight: FontWeight.bold,
                color: Colors.orange,
              ),
            ),
            const Text(
              'g (gravité)',
              style: TextStyle(
                fontSize: 14,
                color: Colors.grey,
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Carte des statistiques du trajet
  Widget _buildTripStatsCard() {
    if (_currentTrip == null) return const SizedBox.shrink();
    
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
            const SizedBox(height: 12),
            _buildStatRow('Distance', '${_currentTrip!.distanceKm.toStringAsFixed(2)} km'),
            _buildStatRow('Vitesse max', '${_currentTrip!.maxSpeed.toStringAsFixed(1)} km/h'),
            _buildStatRow('Vitesse moy.', '${_currentTrip!.averageSpeed.toStringAsFixed(1)} km/h'),
            _buildStatRow('Événements', '${_currentTrip!.events.length}'),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: _buildScoreIndicator(
                    'Sécurité',
                    _currentTrip!.scores.safetyScore,
                    Colors.red,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildScoreIndicator(
                    'Éco',
                    _currentTrip!.scores.ecoScore,
                    Colors.green,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  /// Ligne de statistique
  Widget _buildStatRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              color: Colors.grey.shade700,
            ),
          ),
          Text(
            value,
            style: const TextStyle(
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  /// Indicateur de score
  Widget _buildScoreIndicator(String label, double score, Color color) {
    return Column(
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            color: Colors.grey.shade600,
          ),
        ),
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
    );
  }

  /// Carte des événements récents
  Widget _buildRecentEventsCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Événements récents',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            ..._recentEvents.map((event) => _buildEventItem(event)),
          ],
        ),
      ),
    );
  }

  /// Item d'événement
  Widget _buildEventItem(DrivingEvent event) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Row(
        children: [
          Text(
            event.type.icon,
            style: const TextStyle(fontSize: 24),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  event.type.displayName,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  event.message,
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey.shade600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Boutons de contrôle
  Widget _buildControlButtons(bool isActive) {
    return Column(
      children: [
        SizedBox(
          width: double.infinity,
          height: 56,
          child: ElevatedButton(
            onPressed: isActive ? null : _startTrip,
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.green,
              foregroundColor: Colors.white,
              disabledBackgroundColor: Colors.grey,
            ),
            child: const Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.play_arrow),
                SizedBox(width: 8),
                Text(
                  'Démarrer trajet',
                  style: TextStyle(fontSize: 18),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          width: double.infinity,
          height: 56,
          child: ElevatedButton(
            onPressed: isActive ? _stopTrip : null,
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
              disabledBackgroundColor: Colors.grey,
            ),
            child: const Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.stop),
                SizedBox(width: 8),
                Text(
                  'Arrêter trajet',
                  style: TextStyle(fontSize: 18),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  @override
  void dispose() {
    _tripSubscription?.cancel();
    _speedSubscription?.cancel();
    _eventSubscription?.cancel();
    _tripService.dispose();
    super.dispose();
  }
}

