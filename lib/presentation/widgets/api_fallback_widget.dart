import 'package:flutter/material.dart';
import '../../data/s4track_api_service.dart';

class ApiFallbackWidget extends StatelessWidget {
  final Object error;
  final VoidCallback onRetry;
  final VoidCallback onAcceptFallback;
  final VoidCallback onRefuseFallback;

  const ApiFallbackWidget({
    super.key,
    required this.error,
    required this.onRetry,
    required this.onAcceptFallback,
    required this.onRefuseFallback,
  });

  @override
  Widget build(BuildContext context) {
    final state = S4TrackDataService().fallbackState;

    if (state == FallbackState.refused) {
      return Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.cloud_off, color: Colors.grey, size: 48),
              const SizedBox(height: 12),
              const Text(
                'Aucune donnée disponible',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF1A1F36),
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Connexion à l\'API impossible et mode hors ligne refusé.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Color(0xFF5A637A)),
              ),
              const SizedBox(height: 16),
              ElevatedButton.icon(
                onPressed: onRetry,
                icon: const Icon(Icons.refresh),
                label: const Text('Réessayer l\'API'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF2351BE),
                  foregroundColor: Colors.white,
                ),
              ),
            ],
          ),
        ),
      );
    }

    // Default error / prompt fallback
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline, color: Colors.red, size: 48),
            const SizedBox(height: 12),
            const Text(
              'Erreur de connexion API',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Colors.red,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              error.toString(),
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.redAccent, fontSize: 13),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 24),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFFFFF8E1),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFFFD54F)),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'Voulez-vous charger les données depuis le fichier JSON (mode hors ligne) ?',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      color: Color(0xFFF57F17),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 16,
                    runSpacing: 8,
                    children: [
                      OutlinedButton(
                        onPressed: onRefuseFallback,
                        style: OutlinedButton.styleFrom(
                          foregroundColor: const Color(0xFFF57F17),
                          side: const BorderSide(color: Color(0xFFFFD54F)),
                        ),
                        child: const Text('Non'),
                      ),
                      ElevatedButton(
                        onPressed: onAcceptFallback,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFFF57F17),
                          foregroundColor: Colors.white,
                        ),
                        child: const Text('Oui'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            TextButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh),
              label: const Text('Réessayer l\'API'),
            ),
          ],
        ),
      ),
    );
  }
}
