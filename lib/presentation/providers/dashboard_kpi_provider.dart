import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

// ─────────────────────────────────────────────────────────────────────────────
// Modèle KPI Dashboard
// ─────────────────────────────────────────────────────────────────────────────
class DashboardKpi {
  /// Nombre total de lignes de commandes (CMD)
  final int totalProduits;

  /// Nombre de modèles uniques (MODELE distinct dans modele1.json)
  final int modelesActifs;

  /// Somme des prix des commandes "Vente export" en EUR (en milliers)
  final double revenuTotalK;

  /// Taux d'alerte = commandes échantillons + patronages / total (%)
  final double tauxAlerte;

  const DashboardKpi({
    required this.totalProduits,
    required this.modelesActifs,
    required this.revenuTotalK,
    required this.tauxAlerte,
  });
}

// ─────────────────────────────────────────────────────────────────────────────
// Fonctions de parsing (dans un isolate via compute)
// ─────────────────────────────────────────────────────────────────────────────

/// Calcule les KPIs depuis cmd.json
Map<String, dynamic> _parseCmdKpi(String raw) {
  final Map<String, dynamic> decoded = jsonDecode(raw);
  final List<dynamic> tab = decoded['TAB'] as List<dynamic>;

  int totalProduits = tab.length;
  double revenuTotal = 0.0;
  int alertCount = 0;

  for (final item in tab) {
    final typeCmd = (item['TYPE_CMD'] as String? ?? '');
    final prix = (item['PRIX'] as num?)?.toDouble() ?? 0.0;
    final devise = (item['DEVISE'] as String? ?? 'EUR');

    // Revenu : on prend uniquement les commandes "Vente export" en EUR
    if (typeCmd == 'Vente export' && devise == 'EUR') {
      revenuTotal += prix;
    }

    // Alerte : commandes non-vente (échantillons, patronages, etc.)
    if (typeCmd != 'Vente export' && typeCmd != 'Prévision' &&
        typeCmd != 'PrÃ©vision' && typeCmd != 'Déclaration de vente' &&
        typeCmd != 'DÃ©claration de vente') {
      alertCount++;
    }
  }

  final tauxAlerte = totalProduits > 0
      ? (alertCount / totalProduits * 100)
      : 0.0;

  return {
    'totalProduits': totalProduits,
    'revenuTotalK': revenuTotal / 1000.0,
    'tauxAlerte': tauxAlerte,
  };
}

/// Calcule le nombre de modèles actifs depuis modele1.json
int _parseModelesActifs(String raw) {
  final List<dynamic> list = jsonDecode(raw);
  final uniqueModeles = <String>{};
  for (final item in list) {
    final modele = (item['MODELE'] as String? ?? '').trim();
    final qte = (item['QTE'] as num?)?.toInt() ?? 0;
    if (modele.isNotEmpty && modele != '**' && modele != '****' && qte > 0) {
      uniqueModeles.add(modele);
    }
  }
  return uniqueModeles.length;
}

// ─────────────────────────────────────────────────────────────────────────────
// Provider principal
// ─────────────────────────────────────────────────────────────────────────────
final dashboardKpiProvider = FutureProvider<DashboardKpi>((ref) async {
  // Chargement parallèle des deux fichiers JSON
  final results = await Future.wait([
    rootBundle.loadString('assets/cmd.json'),
    rootBundle.loadString('assets/modele1.json'),
  ]);

  final cmdRaw = results[0];
  final modeleRaw = results[1];

  // Parsing en arrière-plan pour ne pas bloquer l'UI
  final cmdKpi = await compute(_parseCmdKpi, cmdRaw);
  final modelesActifs = await compute(_parseModelesActifs, modeleRaw);

  return DashboardKpi(
    totalProduits: cmdKpi['totalProduits'] as int,
    modelesActifs: modelesActifs,
    revenuTotalK: cmdKpi['revenuTotalK'] as double,
    tauxAlerte: cmdKpi['tauxAlerte'] as double,
  );
});
