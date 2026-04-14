import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;

/// Flexible data service that prioritizes API calls and falls back to local JSON files.
///
/// Usage:
///   final service = S4TrackDataService();
///   final modeles = await service.getModeles();
///   final commandes = await service.getCommandes();
///   final detailCmd = await service.getDetailCommande('3000021693');
///   final historique = await service.getHistoriqueCommande('3000021693');

enum FallbackState { none, accepted, refused }

class S4TrackDataService {
  static final S4TrackDataService _instance = S4TrackDataService._internal();
  factory S4TrackDataService() => _instance;
  S4TrackDataService._internal();

  // ── Configuration des URLs Web vs Mobile ───────────────────────────────────
  // Sur le Web (Chrome/Edge) et Windows, on utilise le Proxy Node.js pour éviter les erreurs CORS/Réseau.
  // Sur Mobile (Android/iOS), on attaque le serveur SAP directement.

  static bool get _useProxy {
    if (kIsWeb) return true;
    if (defaultTargetPlatform == TargetPlatform.windows) return true;
    return false;
  }

  static const String _sapBase = 'http://10.200.0.4:8800';
  static const String _proxyBase = 'http://localhost:3000/api';

  static String get _modelesApiUrl => _useProxy 
      ? '$_proxyBase/modeles' 
      : '$_sapBase/zs4track/zs4track_global/ZS4TRACK?sap-client=500&SECTION=MODELE';

  static String get _commandesApiUrl => _useProxy 
      ? '$_proxyBase/commandes' 
      : '$_sapBase/zs4track/zs4track_global/ZS4TRACK?sap-client=500&SECTION=CMD';

  static String get _detailCmdBaseUrl => _useProxy 
      ? '$_proxyBase/detail/' 
      : '$_sapBase/zdata_cmd/ZCMD?sap-client=500&CMD=';

  static String get _historiqueCmdBaseUrl => _useProxy 
      ? '$_proxyBase/historique/' 
      : '$_sapBase/zdata_cmd/ZCMD?sap-client=500&HISTORIQUE_CMD=';

  // ── Fallback JSON file paths ───────────────────────────────────────────────
  static const String _modelesFallback    = 'assets/modele1.json';
  static const String _commandesFallback  = 'assets/cmd.json';
  static const String _detailCmdFallback  = 'assets/data_cmd.json';
  static const String _historiqueCmdFallback = 'assets/historique_commande.json';

  // ── Timeout ────────────────────────────────────────────────────────────────
  static const Duration _apiTimeout = Duration(seconds: 15);

  // ── Cache ──────────────────────────────────────────────────────────────────
  List<dynamic>? _cachedModeles;
  Map<String, dynamic>? _cachedCommandes;
  final Map<String, Map<String, dynamic>> _cachedDetailCmd = {};
  final Map<String, Map<String, dynamic>> _cachedHistoriqueCmd = {};
  
  // Track data source for debugging/UI
  String _modelesSource = '';
  String _commandesSource = '';
  String get modelesSource => _modelesSource;
  String get commandesSource => _commandesSource;

  // Global Fallback State
  FallbackState fallbackState = FallbackState.none;

  void setFallbackState(FallbackState state) {
    fallbackState = state;
  }

  /// Clear all caches to force fresh data fetch
  void clearCache() {
    _cachedModeles = null;
    _cachedCommandes = null;
    _cachedDetailCmd.clear();
    _cachedHistoriqueCmd.clear();
  }

  // ── MODELES ────────────────────────────────────────────────────────────────

  /// Fetch modeles data: API first, then JSON fallback based on user consent.
  /// Returns a List<dynamic> of raw modele records.
  Future<List<dynamic>> getModeles({bool forceRefresh = false}) async {
    if (!forceRefresh && _cachedModeles != null) return _cachedModeles!;

    if (fallbackState != FallbackState.accepted) {
      // Try API
      final data = await _fetchFromApi(_modelesApiUrl);
      if (data is List) {
        _cachedModeles = data;
        _modelesSource = 'API';
        debugPrint('[S4TrackDataService] Modeles loaded from API (${data.length} records)');
        return data;
      }
      if (data is Map && data.containsKey('TAB')) {
        final list = data['TAB'] as List<dynamic>;
        _cachedModeles = list;
        _modelesSource = 'API';
        debugPrint('[S4TrackDataService] Modeles loaded from API/TAB (${list.length} records)');
        return list;
      }
      throw Exception('Format inattendu depuis l\'API modeles');
    }

    if (fallbackState == FallbackState.accepted) {
      // Load from JSON
      final jsonStr = await rootBundle.loadString(_modelesFallback);
      final decoded = json.decode(jsonStr);
      if (decoded is List) {
        _cachedModeles = decoded;
        _modelesSource = 'JSON (fallback)';
        debugPrint('[S4TrackDataService] Modeles loaded from JSON fallback (${decoded.length} records)');
        return decoded;
      }
      throw Exception('Format inattendu dans JSON modeles');
    }

    throw Exception('Data source resolution failed in getModeles');
  }

  // ── COMMANDES ──────────────────────────────────────────────────────────────

  /// Fetch commandes data: API first, then JSON fallback based on user consent.
  /// Returns raw decoded JSON (usually a Map with 'TAB' key).
  Future<Map<String, dynamic>> getCommandes({bool forceRefresh = false}) async {
    if (!forceRefresh && _cachedCommandes != null) return _cachedCommandes!;

    if (fallbackState != FallbackState.accepted) {
      // Try API
      final data = await _fetchFromApi(_commandesApiUrl);
      if (data is Map<String, dynamic>) {
        _cachedCommandes = data;
        _commandesSource = 'API';
        debugPrint('[S4TrackDataService] Commandes loaded from API');
        return data;
      }
      throw Exception('Format inattendu depuis l\'API commandes');
    }

    if (fallbackState == FallbackState.accepted) {
      // Load from JSON
      final jsonStr = await rootBundle.loadString(_commandesFallback);
      final decoded = json.decode(jsonStr) as Map<String, dynamic>;
      _cachedCommandes = decoded;
      _commandesSource = 'JSON (fallback)';
      debugPrint('[S4TrackDataService] Commandes loaded from JSON fallback');
      return decoded;
    }

    throw Exception('Data source resolution failed in getCommandes');
  }

  /// Get parsed list of commands (CmdEntry-compatible maps)
  Future<List<Map<String, dynamic>>> getCommandesList({bool forceRefresh = false}) async {
    final data = await getCommandes(forceRefresh: forceRefresh);
    if (data.containsKey('TAB')) {
      return (data['TAB'] as List<dynamic>).cast<Map<String, dynamic>>();
    }
    return [];
  }

  // ── DETAIL COMMANDE ────────────────────────────────────────────────────────

  /// Fetch detail for a specific commande.
  Future<Map<String, dynamic>> getDetailCommande(String cmdId, {bool forceRefresh = false}) async {
    if (!forceRefresh && _cachedDetailCmd.containsKey(cmdId)) {
      return _cachedDetailCmd[cmdId]!;
    }

    if (fallbackState != FallbackState.accepted) {
      final url = '$_detailCmdBaseUrl$cmdId';
      final data = await _fetchFromApi(url);
      if (data is Map<String, dynamic>) {
        _cachedDetailCmd[cmdId] = data;
        debugPrint('[S4TrackDataService] Detail CMD $cmdId loaded from API');
        return data;
      }
      throw Exception('Format inattendu depuis l\'API detail');
    }

    if (fallbackState == FallbackState.accepted) {
      final jsonStr = await rootBundle.loadString(_detailCmdFallback);
      final decoded = json.decode(jsonStr) as Map<String, dynamic>;
      _cachedDetailCmd[cmdId] = decoded;
      debugPrint('[S4TrackDataService] Detail CMD loaded from JSON fallback');
      return decoded;
    }

    throw Exception('Data source resolution failed in getDetailCommande');
  }

  // ── HISTORIQUE COMMANDE ────────────────────────────────────────────────────

  /// Fetch history for a specific commande.
  Future<Map<String, dynamic>> getHistoriqueCommande(String cmdId, {bool forceRefresh = false}) async {
    if (!forceRefresh && _cachedHistoriqueCmd.containsKey(cmdId)) {
      return _cachedHistoriqueCmd[cmdId]!;
    }

    if (fallbackState != FallbackState.accepted) {
      final url = '$_historiqueCmdBaseUrl$cmdId';
      final data = await _fetchFromApi(url);
      if (data is Map<String, dynamic>) {
        _cachedHistoriqueCmd[cmdId] = data;
        debugPrint('[S4TrackDataService] Historique CMD $cmdId loaded from API');
        return data;
      }
      throw Exception('Format inattendu depuis l\'API historique');
    }

    if (fallbackState == FallbackState.accepted) {
      final jsonStr = await rootBundle.loadString(_historiqueCmdFallback);
      final decoded = json.decode(jsonStr) as Map<String, dynamic>;
      _cachedHistoriqueCmd[cmdId] = decoded;
      debugPrint('[S4TrackDataService] Historique CMD loaded from JSON fallback');
      return decoded;
    }

    throw Exception('Data source resolution failed in getHistoriqueCommande');
  }

  // ── Internal HTTP helper ───────────────────────────────────────────────────

  Future<dynamic> _fetchFromApi(String url) async {
    final uri = Uri.parse(url);
    debugPrint('[S4TrackDataService] Sending GET request to: $url');
    
    http.Response response;
    try {
      response = await http.get(
        uri,
        headers: {
          'Accept': 'application/json',
          'Content-Type': 'application/json',
        },
      ).timeout(_apiTimeout);
    } catch (e) {
      debugPrint('[S4TrackDataService] Network/CORS Error before getting status code: $e');
      rethrow;
    }

    debugPrint('[S4TrackDataService] response.statusCode: ${response.statusCode}');
    
    if (response.statusCode == 200) {
      return json.decode(response.body);
    } else {
      throw Exception('API returned status ${response.statusCode}: ${response.reasonPhrase}');
    }
  }
}