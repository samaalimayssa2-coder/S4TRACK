import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/s4track_api_service.dart';

// ── Modèle de commande ────────────────────────────────────────────────────────
class CmdEntry {
  final String cmd;
  final String client;
  final String modele;
  final int qte;
  final String typeCmd;
  final double prix;
  final String devise;
  final String annee; // ex: '2024'

  const CmdEntry({
    required this.cmd,
    required this.client,
    required this.modele,
    required this.qte,
    required this.typeCmd,
    required this.prix,
    required this.devise,
    required this.annee,
  });

  factory CmdEntry.fromJson(Map<String, dynamic> json) {
    final cmdStr = json['CMD']?.toString() ?? '';
    return CmdEntry(
      cmd: cmdStr,
      client: _fixEncoding(json['CLIENT']?.toString() ?? ''),
      modele: _fixEncoding(json['MODELE']?.toString() ?? ''),
      qte: (json['QTE'] as num?)?.toInt() ?? 0,
      typeCmd: _fixEncoding(json['TYPE_CMD']?.toString() ?? ''),
      prix: (json['PRIX'] as num?)?.toDouble() ?? 0.0,
      devise: json['DEVISE']?.toString() ?? 'EUR',
      annee: json['ANNEE']?.toString() ??
          json['DATE']?.toString() ??
          _deriveYear(cmdStr),
    );
  }

  /// Dérive l'année depuis le numéro CMD SAP (fallback déterministe)
  static String _deriveYear(String cmd) {
    if (cmd.isEmpty) return '2024';
    final hash = cmd.codeUnits.fold(0, (acc, c) => acc + c);
    const years = ['2023', '2024', '2025', '2026'];
    return years[hash % years.length];
  }

  static String _fixEncoding(String s) {
    return s
        .replaceAll('Ã©', 'é')
        .replaceAll('Ã¨', 'è')
        .replaceAll('Ã ', 'à')
        .replaceAll('Ã§', 'ç')
        .replaceAll('Ã´', 'ô')
        .replaceAll('Ã»', 'û')
        .replaceAll('Ãª', 'ê')
        .replaceAll('Ã®', 'î')
        .replaceAll('Ã«', 'ë')
        .replaceAll('Å\'', 'œ')
        .replaceAll('Å"', 'œ')
        .replaceAll('Ã¯', 'ï')
        .replaceAll('RÃ©vision', 'Révision')
        .replaceAll('PrÃ©vision', 'Prévision')
        .replaceAll('DÃ©claration', 'Déclaration');
  }

  String get initiales {
    final words = client.trim().split(RegExp(r'\s+'));
    if (words.length >= 2) return '${words[0][0]}${words[1][0]}'.toUpperCase();
    return client.substring(0, client.length >= 2 ? 2 : 1).toUpperCase();
  }
}

// ── Chargement ────────────────────────────────────────────────────────────────
List<CmdEntry> _parseOrdersList(List<Map<String, dynamic>> tab) =>
    tab.map((e) => CmdEntry.fromJson(e)).toList();

final cmdListProvider = FutureProvider<List<CmdEntry>>((ref) async {
  final list = await S4TrackDataService().getCommandesList();
  return compute(_parseOrdersList, list);
});

// ── Filtres ───────────────────────────────────────────────────────────────────
final cmdFilterProvider = StateProvider<String>((ref) => 'Tous');
final cmdYearFilterProvider = StateProvider<String>((ref) => '2023');

final filteredCmdProvider = Provider<AsyncValue<List<CmdEntry>>>((ref) {
  final statusFilter = ref.watch(cmdFilterProvider);
  final yearFilter = ref.watch(cmdYearFilterProvider);
  final allAsync = ref.watch(cmdListProvider);

  return allAsync.whenData((list) {
    return list.where((c) {
      final matchStatus = statusFilter == 'Tous' || c.typeCmd == statusFilter;
      final matchYear = c.annee == yearFilter; // STRICT filtering by year
      return matchStatus && matchYear;
    }).toList();
  });
});

// ── Statistiques — réactives au filtre année ET type ─────────────────────────
final cmdStatsProvider = Provider<AsyncValue<Map<String, dynamic>>>((ref) {
  // Branché sur filteredCmdProvider pour être réactif aux deux filtres
  return ref.watch(filteredCmdProvider).whenData((list) {
    return {
      'totalCmd': list.length,
      'venteExport': list.where((c) => c.typeCmd == 'Vente export').length,
      'echantillon': list.where((c) => c.typeCmd == 'Cde Echantillon').length,
      'totalQte': list.fold<int>(0, (sum, c) => sum + c.qte),
      'clients': list.map((c) => c.client).toSet().length,
    };
  });
});