import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../core/utils/responsive.dart';
import '../../data/s4track_api_service.dart';
import '../widgets/api_fallback_widget.dart';

// ── Modèle de données depuis modele1.json ─────────────────────────────────────
class ModeleItem {
  final String client;
  final String modele;
  final int qte;
  final String date;

  const ModeleItem({
    required this.client,
    required this.modele,
    required this.qte,
    required this.date,
  });

  factory ModeleItem.fromJson(Map<String, dynamic> json) {
    return ModeleItem(
      client: (json['CLIENT'] ?? '').toString().trim(),
      modele: (json['MODELE'] ?? '').toString().trim(),
      qte: (json['QTE'] is int)
          ? json['QTE'] as int
          : int.tryParse(json['QTE'].toString()) ?? 0,
      date: (json['DATE'] ?? '').toString().trim(),
    );
  }

  String get anneeLabel => date.isEmpty ? 'Sans date' : date;
}

// ── Clé composite modèle+client ───────────────────────────────────────────────
class ModelClientKey {
  final String modele;
  final String client;
  const ModelClientKey(this.modele, this.client);

  @override
  bool operator ==(Object other) =>
      other is ModelClientKey &&
      other.modele == modele &&
      other.client == client;

  @override
  int get hashCode => Object.hash(modele, client);
}

// ── Chargement API ────────────────────────────────────────────────────────────
Future<List<ModeleItem>> fetchModeles() async {
  final list = await S4TrackDataService().getModeles();
  return list.map((e) => ModeleItem.fromJson(e as Map<String, dynamic>)).toList();
}

// ── Page principale ───────────────────────────────────────────────────────────
class ProductListScreen extends StatefulWidget {
  const ProductListScreen({super.key});

  @override
  State<ProductListScreen> createState() => _ProductListScreenState();
}

class _ProductListScreenState extends State<ProductListScreen> {
  static const _primaryBlue = Color(0xFF2351BE);
  static const _lightBlue = Color(0xFFE4E9FC);
  static const _bgColor = Color(0xFFF4F7FF);

  late Future<List<ModeleItem>> _futurModeles;

  String _searchQuery = '';
  // 'Tous' = toutes les années visibles comme colonnes
  String _selectedYear = 'Tous';

  static const int _pageSize = 30;
  int _currentPage = 1;

  final TextEditingController _searchController = TextEditingController();

  // Couleurs cycliques par année
  static const _yearColors = [
    Color(0xFF2351BE),
    Color(0xFF00897B),
    Color(0xFF9C27B0),
    Color(0xFFE65100),
    Color(0xFF1565C0),
    Color(0xFF558B2F),
  ];
  static const _yearBgColors = [
    Color(0xFFE4E9FC),
    Color(0xFFE0F2F1),
    Color(0xFFF3E5F5),
    Color(0xFFFFF3E0),
    Color(0xFFE3F2FD),
    Color(0xFFF1F8E9),
  ];

  @override
  void initState() {
    super.initState();
    _futurModeles = fetchModeles();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  // ── Mode sélection (Comparaison) ─────────────────────────────────────────
  bool _isSelectionMode = false;
  final List<Map<String, dynamic>> _selectedRows = [];

  void _toggleSelection(Map<String, dynamic> row) {
    setState(() {
      final exists = _selectedRows.any((r) => r['modele'] == row['modele'] && r['client'] == row['client']);
      if (exists) {
        _selectedRows.removeWhere((r) => r['modele'] == row['modele'] && r['client'] == row['client']);
        if (_selectedRows.isEmpty) _isSelectionMode = false;
      } else {
        _selectedRows.add(row);
        _isSelectionMode = true;
      }
    });
  }

  void _showComparisonDialog() {
    if (_selectedRows.length < 2) return;
    
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        height: MediaQuery.of(context).size.height * 0.85,
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
        ),
        child: Column(
          children: [
            // Handle bar
            const SizedBox(height: 12),
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey.shade300,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 8),
            
            // Header
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
              child: Row(
                children: [
                  GestureDetector(
                    onTap: () => Navigator.pop(ctx),
                    child: const Icon(Icons.close, color: Colors.grey, size: 24),
                  ),
                  const Expanded(
                    child: Text(
                      'Comparaison Produits (2)',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold, color: Color(0xFF1A1F36)),
                    ),
                  ),
                  const SizedBox(width: 24),
                ],
              ),
            ),
            const Divider(height: 1),

            Expanded(
              child: SingleChildScrollView(
                child: Column(
                  children: [
                    // Comparison Table
                    Table(
                      columnWidths: const {
                        0: FlexColumnWidth(1),
                        1: FlexColumnWidth(1),
                      },
                      children: [
                        // Row 1: INDICATEURS / Produit A
                        TableRow(
                          children: [
                            Container(
                              height: 60,
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(color: Colors.grey.shade50),
                              child: const Text('INDICATEURS', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF5A637A), letterSpacing: 0.5)),
                            ),
                            Container(
                              height: 60,
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(color: Colors.blue.withAlpha(5)),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(_selectedRows[0]['modele'], style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: _primaryBlue)),
                                  Text('REF: IND-8829-X', style: TextStyle(fontSize: 12, color: Colors.grey.shade700)),
                                ],
                              ),
                            ),
                          ],
                        ),
                        // Row 2: Coût Théo. Matière
                        _buildComparisonRow('Coût Théo. Matière', '1.250,50 €'),
                        // Row 3: Réel Matière
                        _buildComparisonRow('Réel Matière', '1.300,00 €', trend: '↗+3.9%'),
                        // Row 4: Coût Total Théo.
                        _buildComparisonRow('Coût Total Théo.', '5.000,00 €', isBold: true),
                        // Row 5: Coût Total Réel
                        _buildComparisonRow('Coût Total Réel', '5.200,00 €'),
                        // Row 6: Écart
                        _buildComparisonRow('Écart', '+200,00 €', highlight: 'ALERTE'),
                      ],
                    ),

                    const SizedBox(height: 32),
                    
                    // Chart Section
                    const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 20),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: Text('RÉPARTITION DES ÉCARTS', style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Color(0xFF5A637A), letterSpacing: 0.8)),
                      ),
                    ),
                    const SizedBox(height: 40),
                    
                    // Placeholder for chart as in image
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        _buildChartPlaceholder('Prod A'),
                        _buildChartPlaceholder('Prod B'),
                      ],
                    ),
                    
                    const SizedBox(height: 40),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: Text(
                        '* Les données d\'écarts sont calculées sur la base de la production brute des 30 derniers jours.',
                        style: TextStyle(fontSize: 13, fontStyle: FontStyle.italic, color: Colors.grey.shade700, height: 1.4),
                      ),
                    ),
                    const SizedBox(height: 30),
                  ],
                ),
              ),
            ),

            // Footer Buttons
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 30),
              child: Column(
                children: [
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(ctx),
                      style: OutlinedButton.styleFrom(
                        side: BorderSide(color: Colors.grey.shade300),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      child: const Text('Fermer', style: TextStyle(color: Color(0xFF1A1F36), fontWeight: FontWeight.bold)),
                    ),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: ElevatedButton.icon(
                      onPressed: () {},
                      icon: const Icon(Icons.picture_as_pdf, color: Colors.white, size: 22),
                      label: const Text('Exporter PDF', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _primaryBlue,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        elevation: 0,
                      ),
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

  TableRow _buildComparisonRow(String label, String value, {String? trend, bool isBold = false, String? highlight}) {
    return TableRow(
      children: [
        Container(
          height: 60,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(border: Border(bottom: BorderSide(color: Colors.grey.shade300))),
          child: Text(label, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: Color(0xFF3D4566))),
        ),
        Container(
          height: 60,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: highlight != null ? Colors.blue.withAlpha(2) : Colors.transparent,
            border: Border(bottom: BorderSide(color: Colors.grey.shade300)),
          ),
          child: Row(
            children: [
              Text(value, style: TextStyle(fontSize: 15, fontWeight: isBold || highlight != null ? FontWeight.bold : FontWeight.w500, color: highlight != null ? Colors.red.shade700 : const Color(0xFF1A1F36))),
              if (trend != null) ...[
                const SizedBox(width: 8),
                Text(trend, style: TextStyle(fontSize: 13, color: Colors.red.shade700, fontWeight: FontWeight.bold)),
              ],
              if (highlight != null) ...[
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(color: Colors.red.shade50, borderRadius: BorderRadius.circular(6)),
                  child: Text(highlight, style: TextStyle(fontSize: 11, color: Colors.red.shade700, fontWeight: FontWeight.bold)),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildChartPlaceholder(String label) {
    return Column(
      children: [
        Container(
          width: 80,
          height: 80,
          decoration: BoxDecoration(
            color: Colors.grey.shade50,
            shape: BoxShape.circle,
            border: Border.all(color: Colors.grey.shade200, width: 2),
          ),
          child: const Center(child: Icon(Icons.pie_chart_outline, color: Colors.grey)),
        ),
        const SizedBox(height: 12),
        Text(label, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Color(0xFF3D4566))),
      ],
    );
  }


  // ── Tri ──────────────────────────────────────────────────────────────────
  String _sortColumn = 'modele';
  bool _sortAscending = true;

  // ── Années disponibles (triées décroissant, "Sans date" en dernier) ──────
  List<String> _extractYears(List<ModeleItem> all) {
    final years = all
        .map((m) => m.anneeLabel)
        .where((y) => y != 'Sans date')
        .toSet()
        .toList();
    if (!years.contains('2022')) years.add('2022');
    years.sort((a, b) => b.compareTo(a));
    return years;
  }

  // ── Années à afficher selon le filtre sélectionné ────────────────────────
  List<String> _visibleYears(List<String> allYears) {
    if (_selectedYear == 'Tous') return allYears;
    return allYears.where((y) => y == _selectedYear).toList();
  }

  // ── Tableau pivot (modèle+client) → {année: qte} ─────────────────────────
  List<Map<String, dynamic>> _buildPivotRows(
    List<ModeleItem> searchFiltered,
    List<String> visibleYears,
  ) {
    final filtered = searchFiltered.where((m) {
      final matchYear = _selectedYear == 'Tous' ||
          m.anneeLabel == _selectedYear;
      return matchYear;
    }).toList();

    final Map<ModelClientKey, Map<String, int>> pivot = {};
    for (final m in filtered) {
      final key = ModelClientKey(m.modele, m.client);
      pivot.putIfAbsent(key, () => {});
      pivot[key]![m.anneeLabel] = (pivot[key]![m.anneeLabel] ?? 0) + m.qte;
    }

    final rows = pivot.entries.map((e) {
      int totalQte = 0;
      for (final v in e.value.values) {
        totalQte += v;
      }
      return <String, dynamic>{
        'modele': e.key.modele,
        'client': e.key.client,
        'totalQte': totalQte,
        ...{for (final y in visibleYears) y: e.value[y] ?? 0},
        if (e.value.containsKey('Sans date'))
          'Sans date': e.value['Sans date']!,
      };
    }).toList();

    rows.sort((a, b) {
      if (_sortColumn == 'modele') {
        int cmp = (a['modele'] as String).compareTo(b['modele'] as String);
        return _sortAscending ? cmp : -cmp;
      } else if (_sortColumn == 'qte') {
        int cmp = (a['totalQte'] as int).compareTo(b['totalQte'] as int);
        return _sortAscending ? cmp : -cmp;
      } else if (visibleYears.contains(_sortColumn)) {
        int cmp = ((a[_sortColumn] as int?) ?? 0).compareTo((b[_sortColumn] as int?) ?? 0);
        return _sortAscending ? cmp : -cmp;
      }
      return 0;
    });

    return rows;
  }

  // ── KPIs ──────────────────────────────────────────────────────────────────
  int _totalModeles(List<ModeleItem> items) =>
      items.map((m) => m.modele).toSet().length;

  int _totalClients(List<ModeleItem> items) =>
      items.map((m) => m.client).toSet().length;

  int _totalQte(List<ModeleItem> items) =>
      items.fold(0, (sum, m) => sum + m.qte);

  String _formatQte(int q) {
    if (q >= 1000000) return '${(q / 1000000).toStringAsFixed(1)}M';
    if (q >= 1000) return '${(q / 1000).toStringAsFixed(1)}k';
    return '$q';
  }

  // ─────────────────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bgColor,
      floatingActionButton: _isSelectionMode && _selectedRows.length >= 2
          ? FloatingActionButton.extended(
              onPressed: _showComparisonDialog,
              backgroundColor: _primaryBlue,
              icon: const Icon(Icons.compare_arrows_rounded, color: Colors.white),
              label: Text('Comparer (${_selectedRows.length})', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
            )
          : null,
      body: SafeArea(
        child: Column(
          children: [
            if (_isSelectionMode)
              Container(
                color: _lightBlue,
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      '${_selectedRows.length} sélectionnés',
                      style: const TextStyle(color: _primaryBlue, fontWeight: FontWeight.bold),
                    ),
                    IconButton(
                        onPressed: () => setState(() {
                              _selectedRows.clear();
                              _isSelectionMode = false;
                            }),
                        icon: const Icon(Icons.close, color: _primaryBlue)),
                  ],
                ),
              )
            else
              _buildTopBar(context),
            Expanded(
              child: FutureBuilder<List<ModeleItem>>(
                future: _futurModeles,
                builder: (context, snap) {
                  if (snap.connectionState == ConnectionState.waiting) {
                    return const Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          CircularProgressIndicator(color: _primaryBlue),
                          SizedBox(height: 16),
                          Text(
                            'Chargement des modèles…',
                            style: TextStyle(
                                color: Color(0xFF5A637A), fontSize: 15),
                          ),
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
                          _futurModeles = fetchModeles();
                          _currentPage = 1;
                        });
                      },
                      onAcceptFallback: () {
                        setState(() {
                          S4TrackDataService().setFallbackState(FallbackState.accepted);
                          _futurModeles = fetchModeles();
                          _currentPage = 1;
                        });
                      },
                      onRefuseFallback: () {
                        setState(() {
                          S4TrackDataService().setFallbackState(FallbackState.refused);
                        });
                      },
                    );
                  }

                  final all = snap.data!;
                  
                  // items contextuelles (respectent la recherche)
                  final searchFiltered = all.where((m) {
                    return _searchQuery.isEmpty ||
                        m.modele.toLowerCase().contains(_searchQuery.toLowerCase()) ||
                        m.client.toLowerCase().contains(_searchQuery.toLowerCase());
                  }).toList();

                  // items filtrés par année ET recherche (pour KPIs dynamiques)
                  final yearAndSearchFiltered = searchFiltered.where((m) {
                    return _selectedYear == 'Tous' || m.anneeLabel == _selectedYear;
                  }).toList();

                  final allYears = _extractYears(all);
                  final filterOptions = ['Tous', ...allYears];
                  final visibleYears = _visibleYears(allYears);
                  
                  // On passe le filtre de recherche déjà appliqué pour les lignes du tableau
                  final allRows = _buildPivotRows(searchFiltered, visibleYears);
                  final totalRows = allRows.length;
                  final pageRows =
                      allRows.take(_currentPage * _pageSize).toList();
                  final hasMore = pageRows.length < totalRows;

                  final hPad = Responsive.horizontalPadding(context);

                  return CustomScrollView(
                    slivers: [
                      // ── KPI Cards ────────────────────────────────────
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: EdgeInsets.fromLTRB(hPad, 16, hPad, 0),
                          child: Responsive.constrain(context, child: _buildKpiRow(searchFiltered, yearAndSearchFiltered)),
                        ),
                      ),

                      // ── Barre de recherche ───────────────────────────
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: EdgeInsets.fromLTRB(hPad, 16, hPad, 0),
                          child: Responsive.constrain(context, child: _buildSearchBar()),
                        ),
                      ),

                      // ── Filtre horizontal par année ──────────────────
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: EdgeInsets.fromLTRB(hPad, 12, hPad, 0),
                          child: Responsive.constrain(context, child: _buildYearFilter(filterOptions)),
                        ),
                      ),

                      // ── Résumé ───────────────────────────────────────
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: EdgeInsets.fromLTRB(hPad, 10, hPad, 4),
                          child: Responsive.constrain(context, child: Text(
                            '$totalRows résultat(s) trouvé(s)',
                            style: const TextStyle(
                              fontSize: 14,
                              color: Color(0xFF5A637A),
                              fontWeight: FontWeight.w500,
                            ),
                          )),
                        ),
                      ),

                      // ── Tableau multi-colonnes ───────────────────────
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: EdgeInsets.fromLTRB(hPad, 4, hPad, 0),
                          child: Responsive.constrain(context, child: allRows.isEmpty
                              ? _buildEmptyState()
                              : _buildYearColumnsTable(
                                  visibleYears,
                                  pageRows,
                                  hasMore,
                                  totalRows,
                                )),
                        ),
                      ),

                      const SliverToBoxAdapter(child: SizedBox(height: 24)),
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

  // ── Top Bar ───────────────────────────────────────────────────────────────
  Widget _buildTopBar(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha(10),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          GestureDetector(
            onTap: () {
              if (context.canPop()) {
                context.pop();
              } else {
                context.go('/dashboard');
              }
            },
            child: Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: _lightBlue,
                borderRadius: BorderRadius.circular(10),
              ),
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
                Text(
                  'S4TRACK',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w900,
                    color: _primaryBlue,
                    letterSpacing: 1.5,
                  ),
                ),
                Text(
                  'Liste des Modèles',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF1A1F36),
                  ),
                ),
              ],
            ),
          ),
          GestureDetector(
            onTap: () {
              setState(() {
                _futurModeles = fetchModeles();
                _currentPage = 1;
              });
            },
            child: const Icon(Icons.refresh_rounded,
                color: Color(0xFF5A637A), size: 22),
          ),
        ],
      ),
    );
  }

  // ── KPI Row ───────────────────────────────────────────────────────────────
  Widget _buildKpiRow(List<ModeleItem> contextFiltered, List<ModeleItem> yearFiltered) {
    final totalUniqueModels = contextFiltered.map((m) => m.modele).toSet().length;
    final activeUniqueModels = yearFiltered.where((m) => m.qte > 0).map((m) => m.modele).toSet().length;
    final inactiveCount = totalUniqueModels - activeUniqueModels;

    return Row(
      children: [
        Expanded(
          child: _kpiCard(
            icon: Icons.layers_rounded,
            label: 'MODÈLES\nUNIQUES',
            value: '${_totalModeles(yearFiltered)}',
            sub: '$inactiveCount modèles inactifs',
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _kpiCard(
            icon: Icons.people_alt_rounded,
            label: 'CLIENTS',
            value: '${_totalClients(yearFiltered)}',
            sub: 'clients distincts',
            iconColor: const Color(0xFF9C27B0),
            bgColor: const Color(0xFFF3E5F5),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _kpiCard(
            icon: Icons.inventory_2_rounded,
            label: 'QTÉ\nTOTALE',
            value: _formatQte(_totalQte(yearFiltered)),
            sub: 'pièces total',
            iconColor: const Color(0xFF00897B),
            bgColor: const Color(0xFFE0F2F1),
          ),
        ),
      ],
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
                  color: Color(0xFF5A637A),
                  height: 1.2,
                  letterSpacing: 0.5)),
          const SizedBox(height: 4),
          Text(value,
              style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF1A1F36))),
          const SizedBox(height: 2),
          Text(sub,
              style:
                  const TextStyle(fontSize: 11, color: Color(0xFF5A637A))),
        ],
      ),
    );
  }

  // ── Barre de recherche ────────────────────────────────────────────────────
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
        controller: _searchController,
        onChanged: (v) => setState(() {
          _searchQuery = v;
          _currentPage = 1;
        }),
        style: const TextStyle(fontSize: 15, color: Color(0xFF1A1F36)),
        decoration: InputDecoration(
          hintText: 'Rechercher modèle ou client…',
          hintStyle:
              const TextStyle(fontSize: 14, color: Color(0xFF707A94)),
          prefixIcon: const Icon(Icons.search_rounded,
              color: Color(0xFF5A637A), size: 22),
          suffixIcon: _searchQuery.isNotEmpty
              ? GestureDetector(
                  onTap: () => setState(() {
                    _searchController.clear();
                    _searchQuery = '';
                    _currentPage = 1;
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

  // ── Filtre horizontal par année ───────────────────────────────────────────
  Widget _buildYearFilter(List<String> filterOptions) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: filterOptions.map((y) {
          final isSelected = _selectedYear == y;
          // Couleur associée à l'année (Tous = primaryBlue)
          final int colorIdx = y == 'Tous'
              ? 0
              : (filterOptions.indexOf(y) - 1) % _yearColors.length;
          final color = isSelected
              ? (y == 'Tous' ? _primaryBlue : _yearColors[colorIdx])
              : const Color(0xFF5A637A);
          final bgColor = isSelected
              ? (y == 'Tous'
                  ? _primaryBlue
                  : _yearColors[colorIdx])
              : Colors.white;

          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: GestureDetector(
              onTap: () => setState(() {
                _selectedYear = y;
                _currentPage = 1;
              }),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                padding: const EdgeInsets.symmetric(
                    horizontal: 16, vertical: 8),
                decoration: BoxDecoration(
                  color: bgColor,
                  borderRadius: BorderRadius.circular(20),
                  border: isSelected
                      ? null
                      : Border.all(color: const Color(0xFFE0E6F0), width: 1),
                  boxShadow: [
                    BoxShadow(
                      color: isSelected
                          ? (y == 'Tous'
                                  ? _primaryBlue
                                  : _yearColors[colorIdx])
                              .withAlpha(60)
                          : Colors.black.withAlpha(6),
                      blurRadius: 6,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Text(
                  y,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: isSelected ? Colors.white : color,
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  // ── État vide ─────────────────────────────────────────────────────────────
  Widget _buildEmptyState() {
    return const Padding(
      padding: EdgeInsets.all(48),
      child: Center(
        child: Column(
          children: [
            Icon(Icons.search_off_rounded, size: 56, color: Color(0xFF9AA6B8)),
            SizedBox(height: 12),
            Text('Aucun modèle trouvé',
                style:
                    TextStyle(color: Color(0xFF5A637A), fontSize: 15)),
          ],
        ),
      ),
    );
  }

  // ── Tableau avec années en colonnes ───────────────────────────────────────
  Widget _buildYearColumnsTable(
    List<String> visibleYears,
    List<Map<String, dynamic>> rows,
    bool hasMore,
    int totalRows,
  ) {
    const double yearColWidthMobile = 66.0;
    const double modeleColWidthMobile = 130.0;
    const double clientColWidthMobile = 90.0;

    // Use wider columns on desktop
    final isWide = Responsive.isWide(context);
    final double yearColWidth = isWide ? 90.0 : yearColWidthMobile;
    final double modeleColWidth = isWide ? 200.0 : modeleColWidthMobile;
    final double clientColWidth = isWide ? 150.0 : clientColWidthMobile;

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withAlpha(8),
              blurRadius: 8,
              offset: const Offset(0, 2)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Column(
              children: [
                _buildMultiYearHeader(
                    visibleYears, modeleColWidth, clientColWidth, yearColWidth),
                const Divider(
                    height: 1, thickness: 1.5, color: Color(0xFFE4E9FC)),
                ...rows.asMap().entries.map((e) {
                  final isLast = e.key == rows.length - 1 && !hasMore;
                  return _buildMultiYearRow(
                    e.value,
                    visibleYears,
                    modeleColWidth,
                    clientColWidth,
                    yearColWidth,
                    isLast: isLast,
                  );
                }),
              ],
            ),
          ),
          if (hasMore)
            GestureDetector(
              onTap: () => setState(() => _currentPage++),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 12),
                decoration: const BoxDecoration(
                  border: Border(
                      top: BorderSide(color: Color(0xFFE4E9FC), width: 1)),
                  borderRadius:
                      BorderRadius.vertical(bottom: Radius.circular(14)),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.expand_more_rounded,
                        color: _primaryBlue, size: 18),
                    const SizedBox(width: 4),
                    Text(
                      'Voir plus (${totalRows - rows.length} restants)',
                      style: const TextStyle(
                          fontSize: 14,
                          color: _primaryBlue,
                          fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  // ── En-tête du tableau multi-années ──────────────────────────────────────
  Widget _buildMultiYearHeader(
    List<String> years,
    double modeleW,
    double clientW,
    double yearW,
  ) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      child: Row(
        children: [
          SizedBox(
            width: modeleW,
            child: GestureDetector(
              onTap: () {
                setState(() {
                  if (_sortColumn == 'modele') {
                    _sortAscending = !_sortAscending;
                  } else {
                    _sortColumn = 'modele';
                    _sortAscending = true;
                  }
                  _currentPage = 1; // back to page 1
                });
              },
              child: Row(
                children: [
                  const Text('MODÈLE',
                      style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF5A637A),
                          letterSpacing: 0.8)),
                  if (_sortColumn == 'modele') ...[
                    const SizedBox(width: 4),
                    Icon(
                      _sortAscending ? Icons.arrow_upward : Icons.arrow_downward,
                      size: 14,
                      color: _primaryBlue,
                    )
                  ]
                ],
              ),
            ),
          ),
          SizedBox(
            width: clientW,
            child: GestureDetector(
              onTap: () {
                 setState(() {
                  if (_sortColumn == 'qte') {
                    _sortAscending = !_sortAscending;
                  } else {
                    _sortColumn = 'qte';
                    _sortAscending = false;
                  }
                  _currentPage = 1;
                });
              },
              child: Row(
                children: [
                   const Text('CLIENT',
                      style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF5A637A),
                          letterSpacing: 0.8)),
                   if (_sortColumn == 'qte') ...[
                    const SizedBox(width: 4),
                    Icon(
                      _sortAscending ? Icons.arrow_upward : Icons.arrow_downward,
                      size: 14,
                      color: _primaryBlue,
                    )
                  ]
                ],
              ),
            ),
          ),
          ...years.asMap().entries.map((e) {
            final color = _yearColors[e.key % _yearColors.length];
            final bg = _yearBgColors[e.key % _yearBgColors.length];
            final year = e.value;
            final isSorted = _sortColumn == year;

            return SizedBox(
              width: yearW,
              child: GestureDetector(
                onTap: () {
                  setState(() {
                    if (_sortColumn == year) {
                      _sortAscending = !_sortAscending;
                    } else {
                      _sortColumn = year;
                      _sortAscending = false; // Descending by default for quantities
                    }
                    _currentPage = 1;
                  });
                },
                child: Container(
                  margin: const EdgeInsets.only(right: 4),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
                  decoration:
                      BoxDecoration(color: bg, borderRadius: BorderRadius.circular(6)),
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: Text(year,
                            style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                                color: color,
                                letterSpacing: 0.5),
                            textAlign: TextAlign.center),
                      ),
                      if (isSorted)
                        Positioned(
                          right: -2,
                          child: Icon(
                            _sortAscending ? Icons.arrow_drop_up : Icons.arrow_drop_down,
                            size: 16,
                            color: color,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            );
          }),
        ],
      ),
    );
  }

  // ── Ligne du tableau multi-années ─────────────────────────────────────────
  Widget _buildMultiYearRow(
    Map<String, dynamic> row,
    List<String> years,
    double modeleW,
    double clientW,
    double yearW, {
    bool isLast = false,
  }) {
    final bool isSelected = _selectedRows.any((r) => r['modele'] == row['modele'] && r['client'] == row['client']);
    
    return GestureDetector(
      onLongPress: () => _toggleSelection(row),
      onTap: () {
        if (_isSelectionMode) {
          _toggleSelection(row);
        } else {
           // context.push('/products/${row['modele']}'); // ou autre action
        }
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        decoration: BoxDecoration(
          color: isSelected ? _lightBlue.withAlpha(150) : Colors.transparent,
          border: isLast
              ? null
              : const Border(
                  bottom: BorderSide(color: Color(0xFFF4F7FF), width: 1)),
        ),
        child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          SizedBox(
            width: modeleW,
            child: Text(
              (row['modele'] as String).isEmpty ? '—' : row['modele'] as String,
              style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF1A1F36),
                  height: 1.3),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          SizedBox(
            width: clientW,
            child: Text(
              (row['client'] as String).isEmpty ? '—' : row['client'] as String,
              style: const TextStyle(
                  fontSize: 13,
                  color: Color(0xFF3D4566),
                  fontWeight: FontWeight.w500),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          ...years.asMap().entries.map((e) {
            final idx = e.key;
            final year = e.value;
            final qty = (row[year] as int?) ?? 0;
            final bg = _yearBgColors[idx % _yearBgColors.length];
            final textColor = _yearColors[idx % _yearColors.length];

            return SizedBox(
              width: yearW,
              child: qty == 0
                  ? Center(
                      child: Text('—',
                          style: TextStyle(
                              fontSize: 14, color: Colors.grey.shade600),
                          textAlign: TextAlign.center))
                  : Container(
                      margin: const EdgeInsets.only(right: 4),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 6, vertical: 3),
                      decoration: BoxDecoration(
                          color: bg,
                          borderRadius: BorderRadius.circular(6)),
                      child: Text('$qty',
                          style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: textColor),
                          textAlign: TextAlign.center),
                    ),
            );
          }),
        ],
      ),
    ),
  );
}

}
