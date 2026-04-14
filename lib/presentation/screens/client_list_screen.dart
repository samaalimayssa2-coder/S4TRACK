import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:fl_chart/fl_chart.dart';
import '../../core/utils/responsive.dart';
import '../../data/s4track_api_service.dart';
import '../widgets/api_fallback_widget.dart';

// ── Modèle agrégé par client ──────────────────────────────────────────────────
class ClientSummary {
  final String client;
  final int totalModeles;     // nb de modèles distincts pour l'année
  final int totalQte;         // qté totale pour l'année sélectionnée
  final Map<String, int> qteByYear; // qte par année (toutes)
  final List<String> topModeles;    // top 3 modèles pour l'année sélectionnée

  const ClientSummary({
    required this.client,
    required this.totalModeles,
    required this.totalQte,
    required this.qteByYear,
    required this.topModeles,
  });
}

// ── Écran liste clients ───────────────────────────────────────────────────────
class ClientListScreen extends StatefulWidget {
  const ClientListScreen({super.key});

  @override
  State<ClientListScreen> createState() => _ClientListScreenState();
}

class _ClientListScreenState extends State<ClientListScreen> {
  static const _primaryBlue = Color(0xFF2351BE);
  static const _lightBlue = Color(0xFFE4E9FC);
  static const _bgColor = Color(0xFFF4F7FF);

  late Future<List<dynamic>> _futureRawData;
  List<dynamic> _rawData = [];
  List<ClientSummary> _clients = [];
  List<String> _availableYears = [];

  String _searchQuery = '';
  final TextEditingController _searchCtrl = TextEditingController();
  bool _showAllClients = false;
  String _selectedYear = '';

  // Couleurs cycliques
  static const _palette = [
    Color(0xFF2351BE),
    Color(0xFF9C27B0),
    Color(0xFF00897B),
    Color(0xFFE65100),
    Color(0xFF1565C0),
    Color(0xFF558B2F),
    Color(0xFFC62828),
    Color(0xFF4527A0),
  ];
  static const _paletteBg = [
    Color(0xFFE4E9FC),
    Color(0xFFF3E5F5),
    Color(0xFFE0F2F1),
    Color(0xFFFFF3E0),
    Color(0xFFE3F2FD),
    Color(0xFFF1F8E9),
    Color(0xFFFFEBEE),
    Color(0xFFEDE7F6),
  ];

  @override
  void initState() {
    super.initState();
    _futureRawData = _loadRawData();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  String _formatQte(int q) {
    if (q >= 1000000) return '${(q / 1000000).toStringAsFixed(1)}M';
    if (q >= 1000) return '${(q / 1000).toStringAsFixed(1)}k';
    return '$q';
  }

  Future<List<dynamic>> _loadRawData() async {
    final service = S4TrackDataService();
    final raw = await service.getModeles();
    
    // Extract unique available years
    final years = <String>{};
    for (var item in raw) {
      final date = ((item['DATE'] ?? '') as String).trim();
      if (date.isNotEmpty && date != 'Sans date') {
        years.add(date);
      }
    }
    
    _availableYears = years.toList()..sort((a, b) => b.compareTo(a));
    if (_availableYears.isNotEmpty) {
      _selectedYear = _availableYears.first;
    } else {
      _selectedYear = DateTime.now().year.toString();
    }
    
    _rawData = raw;
    _aggregateClients(); 
    return raw;
  }

  void _aggregateClients() {
    final Map<String, Map<String, int>> qteByClientYear = {}; 
    
    // Year specific maps
    final Map<String, Set<String>> modelesByClient = {};
    final Map<String, int> qteByClientYearSpecific = {};
    final Map<String, Map<String, int>> qteByClientModele = {};

    for (final item in _rawData) {
      final client = ((item['CLIENT'] ?? '') as String).trim();
      if (client.isEmpty) continue;

      final date = ((item['DATE'] ?? '') as String).trim();
      final itemYear = date.isEmpty ? 'Sans date' : date;
      final qte = (item['QTE'] is int) ? item['QTE'] as int : int.tryParse(item['QTE'].toString()) ?? 0;

      // Track all years for the chart popup
      qteByClientYear.putIfAbsent(client, () => {});
      qteByClientYear[client]![itemYear] = (qteByClientYear[client]![itemYear] ?? 0) + qte;

      if (itemYear == _selectedYear) {
        final modele = ((item['MODELE'] ?? '') as String).trim();
        modelesByClient.putIfAbsent(client, () => <String>{}).add(modele);
        qteByClientYearSpecific[client] = (qteByClientYearSpecific[client] ?? 0) + qte;
        qteByClientModele.putIfAbsent(client, () => {});
        qteByClientModele[client]![modele] = (qteByClientModele[client]![modele] ?? 0) + qte;
      }
    }

    final summaries = modelesByClient.entries.map((e) {
      final client = e.key;
      final modelesMap = qteByClientModele[client]!;
      final sorted = modelesMap.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
      final top3 = sorted.take(3).map((x) => x.key).toList();

      return ClientSummary(
        client: client,
        totalModeles: e.value.length,
        totalQte: qteByClientYearSpecific[client] ?? 0,
        qteByYear: qteByClientYear[client] ?? {},
        topModeles: top3,
      );
    }).toList();

    summaries.sort((a, b) => b.totalQte.compareTo(a.totalQte));
    setState(() {
      _clients = summaries;
    });
  }

  int _getTotalQteForYear(String year) {
    int total = 0;
    for (var item in _rawData) {
      final date = ((item['DATE'] ?? '') as String).trim();
      if (date == year) {
        final qte = (item['QTE'] is int) ? item['QTE'] as int : int.tryParse(item['QTE'].toString()) ?? 0;
        total += qte;
      }
    }
    return total;
  }

  // Count active clients for the entire database (all years) just for the "clients distincts" KPI
  int _getTotalClientsInDb() {
    final clients = <String>{};
    for (final item in _rawData) {
      final client = ((item['CLIENT'] ?? '') as String).trim();
      if (client.isNotEmpty) clients.add(client);
    }
    return clients.length;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bgColor,
      body: SafeArea(
        child: Column(
          children: [
            _buildTopBar(context),
            Expanded(
              child: FutureBuilder<List<dynamic>>(
                future: _futureRawData,
                builder: (context, snap) {
                  if (snap.connectionState == ConnectionState.waiting) {
                    return const Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          CircularProgressIndicator(color: _primaryBlue),
                          SizedBox(height: 16),
                          Text('Chargement des clients…',
                              style: TextStyle(
                                  color: Color(0xFF6B7280), fontSize: 16)),
                        ],
                      ),
                    );
                  }
                  if (snap.hasError) {
                    return ApiFallbackWidget(
                      error: snap.error!,
                      onRetry: () {
                        setState(() {
                          S4TrackDataService().setFallbackState(FallbackState.none);
                          _futureRawData = _loadRawData();
                        });
                      },
                      onAcceptFallback: () {
                        setState(() {
                          S4TrackDataService().setFallbackState(FallbackState.accepted);
                          _futureRawData = _loadRawData();
                        });
                      },
                      onRefuseFallback: () {
                        setState(() {
                          S4TrackDataService().setFallbackState(FallbackState.refused);
                        });
                      },
                    );
                  }

                  final filtered = _searchQuery.isEmpty
                      ? _clients
                      : _clients
                          .where((c) => c.client
                              .toLowerCase()
                              .contains(_searchQuery.toLowerCase()))
                          .toList();

                  // Apply Top 10 limit (only when not searching)
                  final displayList = _searchQuery.isNotEmpty
                      ? filtered
                      : (_showAllClients
                          ? filtered
                          : filtered.take(10).toList());

                  final hPad = Responsive.horizontalPadding(context);
                  final isWide = Responsive.isWide(context);

                  return CustomScrollView(
                    slivers: [
                      // KPI
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: EdgeInsets.fromLTRB(hPad, 16, hPad, 0),
                          child: Responsive.constrain(context,
                              child: _buildKpiRow()),
                        ),
                      ),

                      // Recherche
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: EdgeInsets.fromLTRB(hPad, 14, hPad, 0),
                          child: Responsive.constrain(context,
                              child: _buildSearchBar()),
                        ),
                      ),

                      // Résumé
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: EdgeInsets.fromLTRB(hPad, 10, hPad, 4),
                          child: Responsive.constrain(
                              context,
                              child: Center(
                                child: Text(
                                  _searchQuery.isNotEmpty
                                      ? '${filtered.length} client(s) trouvé(s)'
                                      : (_showAllClients
                                          ? '${filtered.length} client(s) actif(s)'
                                          : 'Top 10 clients sur ${filtered.length}'),
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                      fontSize: 17,
                                      color: Color(0xFF475569), // Darker, cleaner color
                                      fontWeight: FontWeight.bold),
                                ),
                              )),
                        ),
                      ),

                      // Liste / Grid
                      if (displayList.isEmpty)
                        SliverToBoxAdapter(child: _buildEmptyState())
                      else
                        isWide
                            ? SliverPadding(
                                padding: EdgeInsets.fromLTRB(hPad, 0, hPad, 8),
                                sliver: _buildClientGridSliver(displayList),
                              )
                            : SliverPadding(
                                padding: EdgeInsets.fromLTRB(hPad, 0, hPad, 8),
                                sliver: SliverList(
                                  delegate: SliverChildBuilderDelegate(
                                    (ctx, i) => Padding(
                                      padding: const EdgeInsets.only(top: 10),
                                      child: _buildClientCard(displayList[i], i),
                                    ),
                                    childCount: displayList.length,
                                  ),
                                ),
                              ),

                      // Bouton "Voir plus" / "Voir moins"
                      if (_searchQuery.isEmpty && filtered.length > 10)
                        SliverToBoxAdapter(
                          child: Padding(
                            padding: EdgeInsets.fromLTRB(hPad, 4, hPad, 24),
                            child: Responsive.constrain(context,
                                child: _buildShowMoreButton()),
                          ),
                        ),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── Bouton Voir plus / Voir moins ─────────────────────────────────────────
  Widget _buildShowMoreButton() {
    return Center(
      child: TextButton.icon(
        onPressed: () => setState(() => _showAllClients = !_showAllClients),
        icon: Icon(
          _showAllClients
              ? Icons.keyboard_arrow_up_rounded
              : Icons.keyboard_arrow_down_rounded,
          color: _primaryBlue,
          size: 22,
        ),
        label: Text(
          _showAllClients ? 'Voir moins' : 'Voir plus',
          style: const TextStyle(
            color: _primaryBlue,
            fontWeight: FontWeight.w700,
            fontSize: 15,
          ),
        ),
        style: TextButton.styleFrom(
          backgroundColor: _lightBlue,
          padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
    );
  }

  // ── Responsive grid for clients on wide screens ────────────────────────
  Widget _buildClientGridSliver(List<ClientSummary> items) {
    final crossAxisCount = Responsive.isDesktop(context) ? 4 : 3;
    return SliverGrid(
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: crossAxisCount,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
        childAspectRatio: 2.1, // Reduced to accommodate top models
      ),
      delegate: SliverChildBuilderDelegate(
        (context, index) => _buildClientCard(items[index], index),
        childCount: items.length,
      ),
    );
  }

  // ── Top Bar ──────────────────────────────────────────────────────────────
  Widget _buildTopBar(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
              color: Colors.black.withAlpha(10),
              blurRadius: 8,
              offset: const Offset(0, 2)),
        ],
      ),
      child: Row(
        children: [
          GestureDetector(
            onTap: () => context.canPop()
                ? context.pop()
                : context.go('/dashboard'),
            child: Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                  color: _lightBlue,
                  borderRadius: BorderRadius.circular(10)),
              child: const Icon(Icons.arrow_back_ios_new_rounded,
                  color: _primaryBlue, size: 20),
            ),
          ),
          const SizedBox(width: 12),
          Image.asset('assets/logo_etc.png', height: 32, fit: BoxFit.contain),
          const SizedBox(width: 8),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('S4TRACK',
                    style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w900,
                        color: _primaryBlue,
                        letterSpacing: 1.5)),
                Text('Liste des Clients',
                    style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF1A1F36))),
              ],
            ),
          ),
          GestureDetector(
            onTap: () {
              setState(() {
                _futureRawData = _loadRawData();
              });
            },
            child: const Icon(Icons.refresh_rounded,
                color: Color(0xFF5A637A), size: 22),
          ),
        ],
      ),
    );
  }

  // ── KPI Row ──────────────────────────────────────────────────────────────
  Widget _buildKpiRow() {
    final totalClients = _getTotalClientsInDb();
    final activeCount = _clients.length;

    int previousYearInt;
    try {
      previousYearInt = int.parse(_selectedYear) - 1;
    } catch (_) {
      previousYearInt = DateTime.now().year - 1; 
    }
    final previousYearStr = previousYearInt.toString();

    final qteCurrentYear = _getTotalQteForYear(_selectedYear);
    final qtePreviousYear = _getTotalQteForYear(previousYearStr);

    final kpi1 = _kpiCard(
      icon: Icons.people_alt_rounded,
      label: 'CLIENTS\nDISTINCTS',
      value: '$totalClients',
      sub: 'dans la base',
      iconColor: const Color(0xFF9C27B0),
      bgColor: const Color(0xFFF3E5F5),
    );
    final kpi2 = _buildActiveClientsKpi(activeCount);
    final kpi3 = _buildGaugeKpi(qteCurrentYear, qtePreviousYear, _selectedYear, previousYearStr);

    if (Responsive.isMobile(context)) {
      return Column(
        children: [
          Row(
            children: [
              Expanded(child: kpi1),
              const SizedBox(width: 10),
              Expanded(child: kpi2),
            ],
          ),
          const SizedBox(height: 10),
          SizedBox(width: double.infinity, child: kpi3),
        ],
      );
    }

    return Row(
      children: [
        Expanded(child: kpi1),
        const SizedBox(width: 10),
        Expanded(child: kpi2),
        const SizedBox(width: 10),
        Expanded(child: kpi3),
      ],
    );
  }

  // ── KPI: Clients actifs par année (dynamique) ──────────────────────────
  Widget _buildActiveClientsKpi(int activeCount) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withAlpha(8),
              blurRadius: 6,
              offset: const Offset(0, 2)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(5),
                decoration: BoxDecoration(
                    color: const Color(0xFFE0F2F1),
                    borderRadius: BorderRadius.circular(8)),
                child: const Icon(Icons.trending_up_rounded,
                    color: Color(0xFF00897B), size: 16),
              ),
              const Spacer(),
              // Dropdown pour sélectionner l'année (sans 'Tous')
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: const Color(0xFFF4F7FF),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    value: _selectedYear.isEmpty || !_availableYears.contains(_selectedYear) 
                        ? (_availableYears.isNotEmpty ? _availableYears.first : null) 
                        : _selectedYear,
                    isDense: true,
                    style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF2351BE)),
                    icon: const Icon(Icons.arrow_drop_down,
                        size: 16, color: Color(0xFF2351BE)),
                    items: _availableYears.map((y) => DropdownMenuItem(value: y, child: Text(y))).toList(),
                    onChanged: (val) {
                      if (val != null) {
                        setState(() {
                          _selectedYear = val;
                          _aggregateClients(); 
                        });
                      }
                    },
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          const Text('CLIENTS\nACTIFS',
              style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF6B7280),
                  height: 1.2,
                  letterSpacing: 0.5)),
          const SizedBox(height: 4),
          Text('$activeCount',
              style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF1A1F36))),
          const SizedBox(height: 2),
          Text(
            'en $_selectedYear',
            style: const TextStyle(fontSize: 11, color: Color(0xFF6B7280)),
          ),
        ],
      ),
    );
  }

  // ── KPI: Gauge comparant année en cours vs année précédente ─────────────
  Widget _buildGaugeKpi(int qteCurrent, int qtePrevious, String currentYear, String previousYear) {
    if (qteCurrent == 0 && qtePrevious == 0) {
      qtePrevious = 1; // Prevent Div0 visually
    }

    final double maxValue = qtePrevious > 0 ? qtePrevious.toDouble() : (qteCurrent > 0 ? qteCurrent.toDouble() : 1.0);
    double ratio = qteCurrent / maxValue;
    
    // Scale down visual ratio logic
    // To have exactly the reference gauge appearance: we show an arc. 1.0 means full. 
    // In our context, if qteCurrent == 0 then ratio is 0. 
    // If qteCurrent > qtePrevious then ratio is > 1
    double displayRatio = ratio.clamp(0.0, 1.0); 

    // Handle percentage change
    double percentChange = 0;
    if (qtePrevious > 0) {
      percentChange = ((qteCurrent - qtePrevious) / qtePrevious) * 100;
    } else if (qteCurrent > 0) {
      percentChange = 100;
    }

    String statusText;
    Color statusColor;
    IconData trendIcon;

    if (percentChange > 0) {
      statusText = '+${percentChange.toStringAsFixed(0)}%';
      statusColor = const Color(0xFF16A34A); // Green
      trendIcon = Icons.trending_up_rounded;
    } else if (percentChange < 0) {
      statusText = '${percentChange.toStringAsFixed(0)}%';
      statusColor = const Color(0xFFDC2626); // Red
      trendIcon = Icons.trending_down_rounded;
    } else {
      statusText = '0%';
      statusColor = const Color(0xFFF59E0B); // Orange
      trendIcon = Icons.trending_flat_rounded;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withAlpha(8),
              blurRadius: 6,
              offset: const Offset(0, 2)),
        ],
      ),
      child: Column(
        children: [
          const Text('PRODUCTION', 
              style: TextStyle(
                  fontSize: 11, 
                  fontWeight: FontWeight.w800, 
                  color: Color(0xFF6B7280), 
                  letterSpacing: 0.8)),
          const SizedBox(height: 10),
          // Half-circle gauge
          SizedBox(
            height: 38,
            width: 76,
            child: CustomPaint(
              size: const Size(76, 38),
              painter: _SemiCircleGaugePainter(ratio: displayRatio, color: statusColor),
            ),
          ),
          const SizedBox(height: 6),
          Text(_formatQte(qteCurrent), 
              style: const TextStyle(
                  fontSize: 19, 
                  fontWeight: FontWeight.bold, 
                  color: Color(0xFF1A1F36), height: 1.0)),
          const SizedBox(height: 4),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(trendIcon, size: 10, color: statusColor),
              const SizedBox(width: 2),
              Text(statusText, 
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: statusColor)),
            ],
          ),
          const SizedBox(height: 2),
          Text('$currentYear vs $previousYear', 
              style: const TextStyle(fontSize: 10, color: Color(0xFF9CA3AF))),
        ],
      ),
    );
  }

  Widget _kpiCard({
    required IconData icon,
    required String label,
    required String value,
    required String sub,
    Color iconColor = _primaryBlue,
    Color bgColor = _lightBlue,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withAlpha(8),
              blurRadius: 6,
              offset: const Offset(0, 2)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(5),
            decoration: BoxDecoration(
                color: bgColor, borderRadius: BorderRadius.circular(8)),
            child: Icon(icon, color: iconColor, size: 16),
          ),
          const SizedBox(height: 6),
          Text(label,
              style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF6B7280),
                  height: 1.2,
                  letterSpacing: 0.5)),
          const SizedBox(height: 4),
          Text(value,
              style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF1A1F36))),
          const SizedBox(height: 2),
          Text(sub,
              style:
                  const TextStyle(fontSize: 11, color: Color(0xFF6B7280))),
        ],
      ),
    );
  }

  // ── Barre de recherche ───────────────────────────────────────────────────
  Widget _buildSearchBar() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withAlpha(8),
              blurRadius: 6,
              offset: const Offset(0, 2)),
        ],
      ),
      child: TextField(
        controller: _searchCtrl,
        onChanged: (v) => setState(() => _searchQuery = v),
        style: const TextStyle(fontSize: 16, color: Color(0xFF1A1F36), fontWeight: FontWeight.w500),
        decoration: InputDecoration(
          hintText: 'Rechercher un client…',
          hintStyle:
              const TextStyle(fontSize: 15, color: Color(0xFF707A94)),
          prefixIcon: const Icon(Icons.search_rounded,
              color: Color(0xFF5A637A), size: 22),
          suffixIcon: _searchQuery.isNotEmpty
              ? GestureDetector(
                  onTap: () => setState(() {
                    _searchCtrl.clear();
                    _searchQuery = '';
                  }),
                  child: const Icon(Icons.close_rounded,
                      color: Color(0xFF5A637A), size: 20),
                )
              : null,
          border: InputBorder.none,
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        ),
      ),
    );
  }

  // ── Modal compacte pour le graphe client ─────────────────────────────────
  void _showClientChartDialog(BuildContext context, ClientSummary c, Color color) {
    final years = c.qteByYear.entries
        .where((e) => e.key != 'Sans date' && e.value > 0)
        .toList()
      ..sort((a, b) => a.key.compareTo(b.key));

    final isMobile = Responsive.isMobile(context);

    showDialog(
      context: context,
      barrierColor: Colors.black54,
      builder: (ctx) {
        return Dialog(
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          insetPadding: isMobile
              ? const EdgeInsets.symmetric(horizontal: 20, vertical: 40)
              : const EdgeInsets.symmetric(horizontal: 80, vertical: 60),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: isMobile ? double.infinity : 520,
              maxHeight: isMobile ? 380 : 420,
            ),
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // ── Header ──
                  Row(
                    children: [
                      Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [color, color.withAlpha(180)],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Center(
                          child: Text(
                            c.client.isNotEmpty
                                ? c.client.trim().split(RegExp(r'\s+')).take(2)
                                    .map((w) => w[0].toUpperCase()).join()
                                : '?',
                            style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w800,
                                color: Colors.white),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              c.client,
                              style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFF1A1F36)),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            Text(
                              '${c.totalModeles} modèle(s) · ${_formatQte(c.totalQte)} qté',
                              style: const TextStyle(
                                  fontSize: 14,
                                  color: Color(0xFF6B7280),
                                  fontWeight: FontWeight.w500),
                            ),
                          ],
                        ),
                      ),
                      GestureDetector(
                        onTap: () => Navigator.of(ctx).pop(),
                        child: Container(
                          width: 30,
                          height: 30,
                          decoration: BoxDecoration(
                            color: const Color(0xFFF4F7FF),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Icon(Icons.close_rounded,
                              color: Color(0xFF5A637A), size: 20),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  const Divider(height: 1, color: Color(0xFFF0F0F0)),
                  const SizedBox(height: 16),
                  const Text(
                    'Évolution des quantités par année',
                    style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF6B7280)),
                  ),
                  const SizedBox(height: 16),
                  
                  // ── Chart ──
                  Expanded(
                    child: years.isEmpty
                        ? const Center(
                            child: Text('Aucune donnée par année',
                                style: TextStyle(
                                    color: Color(0xFF9CA3AF), fontSize: 14)))
                        : BarChart(
                            BarChartData(
                              barGroups: years.asMap().entries.map((e) {
                                return BarChartGroupData(
                                  x: e.key,
                                  barRods: [
                                    BarChartRodData(
                                      toY: e.value.value.toDouble(),
                                      gradient: LinearGradient(
                                        colors: [
                                          color,
                                          color.withAlpha(160),
                                        ],
                                        begin: Alignment.bottomCenter,
                                        end: Alignment.topCenter,
                                      ),
                                      width: isMobile ? 18 : 24,
                                      borderRadius: const BorderRadius.only(
                                        topLeft: Radius.circular(6),
                                        topRight: Radius.circular(6),
                                      ),
                                    )
                                  ],
                                );
                              }).toList(),
                              titlesData: FlTitlesData(
                                bottomTitles: AxisTitles(
                                  sideTitles: SideTitles(
                                    showTitles: true,
                                    getTitlesWidget: (value, meta) {
                                      if (value.toInt() >= 0 &&
                                          value.toInt() < years.length) {
                                        return Padding(
                                          padding:
                                              const EdgeInsets.only(top: 8.0),
                                          child: Text(
                                            years[value.toInt()].key,
                                            style: const TextStyle(
                                                fontSize: 13,
                                                fontWeight: FontWeight.w600,
                                                color: Color(0xFF6B7280)),
                                          ),
                                        );
                                      }
                                      return const SizedBox();
                                    },
                                  ),
                                ),
                                leftTitles: AxisTitles(
                                  sideTitles: SideTitles(
                                    showTitles: true,
                                    reservedSize: 44,
                                    getTitlesWidget: (value, meta) {
                                      if (value == 0) return const SizedBox();
                                      return Padding(
                                        padding:
                                            const EdgeInsets.only(right: 4.0),
                                        child: Text(
                                          _formatQte(value.toInt()),
                                          style: const TextStyle(
                                              fontSize: 12,
                                              fontWeight: FontWeight.w500,
                                              color: Color(0xFF9CA3AF)),
                                        ),
                                      );
                                    },
                                  ),
                                ),
                                topTitles: const AxisTitles(
                                    sideTitles:
                                        SideTitles(showTitles: false)),
                                rightTitles: const AxisTitles(
                                    sideTitles:
                                        SideTitles(showTitles: false)),
                              ),
                              borderData: FlBorderData(show: false),
                              gridData: FlGridData(
                                show: true,
                                drawVerticalLine: false,
                                getDrawingHorizontalLine: (value) =>
                                    const FlLine(
                                  color: Color(0xFFF4F7FF),
                                  strokeWidth: 1,
                                ),
                              ),
                              barTouchData: BarTouchData(
                                touchTooltipData: BarTouchTooltipData(
                                  getTooltipColor: (group) =>
                                      const Color(0xFF1A1F36),
                                  tooltipRoundedRadius: 8,
                                  getTooltipItem:
                                      (group, groupIndex, rod, rodIndex) {
                                    return BarTooltipItem(
                                      '${years[group.x].key}\n${_formatQte(rod.toY.toInt())}',
                                      const TextStyle(
                                          color: Colors.white,
                                          fontWeight: FontWeight.bold,
                                          fontSize: 14),
                                    );
                                  },
                                ),
                              ),
                            ),
                          ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  // ── Carte client (compacte) ──────────────────────────────────────────────
  Widget _buildClientCard(ClientSummary c, int index) {
    final color = _palette[index % _palette.length];
    final bg = _paletteBg[index % _paletteBg.length];
    final initials = c.client.isNotEmpty
        ? c.client.trim().split(RegExp(r'\s+')).take(2)
            .map((w) => w[0].toUpperCase())
            .join()
        : '?';

    return GestureDetector(
      onTap: () => _showClientChartDialog(context, c, color),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          boxShadow: [
            BoxShadow(
                color: color.withAlpha(12),
                blurRadius: 8,
                offset: const Offset(0, 2)),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Avatar initiales
              Container(
                width: 40,
                height: 40,
                margin: const EdgeInsets.only(top: 2),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [color, color.withAlpha(180)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Center(
                  child: Text(
                    initials,
                    style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: Colors.white),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              // Client name + models count + top 3 models
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      c.client,
                      style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF1A1F36)),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${c.totalModeles} modèle(s)',
                      style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                          color: Color(0xFF6B7280)),
                    ),
                    if (c.topModeles.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 4,
                        runSpacing: 4,
                        children: c.topModeles.map((m) {
                          return Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF4F7FF),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              m.length > 20 ? '${m.substring(0, 20)}...' : m,
                              style: const TextStyle(
                                fontSize: 11, 
                                color: Color(0xFF6B7280), 
                                fontWeight: FontWeight.w600),
                            ),
                          );
                        }).toList(),
                      ),
                    ],
                  ],
                ),
              ),
              // Badge QTÉ totale
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: bg,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  _formatQte(c.totalQte),
                  style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: color),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ── État vide ────────────────────────────────────────────────────────────
  Widget _buildEmptyState() {
    return const Padding(
      padding: EdgeInsets.all(48),
      child: Center(
        child: Column(
          children: [
            Icon(Icons.person_search_rounded,
                size: 56, color: Color(0xFF9AA6B8)),
            SizedBox(height: 12),
            Text('Aucun client trouvé',
                style: TextStyle(
                    color: Color(0xFF6B7280), fontSize: 16)),
          ],
        ),
      ),
    );
  }
}

// ── Custom painter for semi-circular gauge ──────────────────────────────
class _SemiCircleGaugePainter extends CustomPainter {
  final double ratio; // 0.0 to 1.0 (visual fill)
  final Color color;

  _SemiCircleGaugePainter({required this.ratio, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    // Gauge forms a half-circle on the bottom from Pi to 2*Pi
    final center = Offset(size.width / 2, size.height);
    final radius = size.width / 2 - 8; // Leave room for stroke/dot
    final strokeWidth = 8.0;

    final bgPaint = Paint()
      ..color = const Color(0xFFF0F0F0) // Light gray track
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    final rect = Rect.fromCircle(center: center, radius: radius);

    // Background arc (full semi-circle 180 degrees)
    canvas.drawArc(rect, math.pi, math.pi, false, bgPaint);

    final fillPaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    // Filled arc
    final sweepAngle = ratio * math.pi;
    if (sweepAngle > 0) {
      canvas.drawArc(rect, math.pi, sweepAngle, false, fillPaint);
    }

    // Needle indicator dot
    final needleAngle = math.pi + sweepAngle;
    final needleX = center.dx + radius * math.cos(needleAngle);
    final needleY = center.dy + radius * math.sin(needleAngle);

    final dotPaint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;
    canvas.drawCircle(Offset(needleX, needleY), strokeWidth, dotPaint);

    final innerDotPaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.fill;
    canvas.drawCircle(Offset(needleX, needleY), strokeWidth / 2.5, innerDotPaint);
  }

  @override
  bool shouldRepaint(covariant _SemiCircleGaugePainter oldDelegate) =>
      oldDelegate.ratio != ratio || oldDelegate.color != color;
}