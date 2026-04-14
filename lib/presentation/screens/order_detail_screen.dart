
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/utils/pdf_generator.dart';
import '../../core/utils/responsive.dart';
import '../../data/s4track_api_service.dart';
import '../providers/order_provider.dart';
import 'order_timeline_screen.dart';

// ── Palette avatar (identique à la liste) ─────────────────────────────────────
const _avatarColors = [
  Color(0xFF5C6BC0),
  Color(0xFF42A5F5),
  Color(0xFF26A69A),
  Color(0xFFEF5350),
  Color(0xFFAB47BC),
  Color(0xFFEC407A),
  Color(0xFF26C6DA),
  Color(0xFF8D6E63),
  Color(0xFF66BB6A),
  Color(0xFFFF7043),
];

Color _colorForClient(String client) {
  final hash = client.codeUnits.fold(0, (acc, c) => acc + c);
  return _avatarColors[hash % _avatarColors.length];
}

// ── Écran de détail ────────────────────────────────────────────────────────────
class OrderDetailScreen extends ConsumerStatefulWidget {
  final String cmdId;
  const OrderDetailScreen({super.key, required this.cmdId});

  @override
  ConsumerState<OrderDetailScreen> createState() => _OrderDetailScreenState();
}

class _OrderDetailScreenState extends ConsumerState<OrderDetailScreen>
    with SingleTickerProviderStateMixin {
  static const _primaryBlue = Color(0xFF2351BE);
  static const _lightBlue = Color(0xFFEEF2FF);
  static const _bgColor = Color(0xFFF4F7FF);

  late TabController _tabController;
  late Future<Map<String, dynamic>?> _detailFuture;

  final _tabs = const [
    Tab(text: 'Infos'),
    Tab(text: 'Coûts'),
    Tab(text: 'Nomenclature'),
    Tab(text: 'Gammes'),
    Tab(text: 'Production'),
    Tab(text: 'Qualité'),
    Tab(text: 'Stocks'),
    Tab(text: 'Historique'),
  ];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: _tabs.length, vsync: this);
    _detailFuture = _fetchDetail();
  }

  Future<Map<String, dynamic>?> _fetchDetail() async {
    try {
      return await S4TrackDataService().getDetailCommande(widget.cmdId);
    } catch (_) {
      return null;
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final allAsync = ref.watch(cmdListProvider);

    return allAsync.when(
      loading: () => Scaffold(
        backgroundColor: _bgColor,
        body: const Center(
          child: CircularProgressIndicator(color: _primaryBlue),
        ),
      ),
      error: (e, _) => Scaffold(
        backgroundColor: _bgColor,
        body: Center(child: Text('Erreur: $e')),
      ),
      data: (list) {
        // Trouver la commande par son numéro
        CmdEntry? order;
        try {
          order = list.firstWhere((c) => c.cmd == widget.cmdId);
        } catch (_) {
          order = null;
        }

        if (order == null) {
          return Scaffold(
            backgroundColor: _bgColor,
            body: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(
                    Icons.search_off_rounded,
                    size: 64,
                    color: Color(0xFFCDD5E0),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Commande "${widget.cmdId}" introuvable',
                    style: const TextStyle(color: Color(0xFF8A93A6)),
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton.icon(
                    onPressed: () => context.pop(),
                    icon: const Icon(Icons.arrow_back),
                    label: const Text('Retour'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _primaryBlue,
                      foregroundColor: Colors.white,
                    ),
                  ),
                ],
              ),
            ),
          );
        }

        return FutureBuilder<Map<String, dynamic>?>(
          future: _detailFuture,
          builder: (context, snap) {
            return _buildDetail(context, order!, snap.data);
          },
        );
      },
    );
  }

  Widget _buildDetail(
    BuildContext context,
    CmdEntry order,
    Map<String, dynamic>? data,
  ) {
    final avatarColor = _colorForClient(order.client);
    final statusInfo = _statusInfo(order.typeCmd);

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: SafeArea(
        child: Column(
          children: [
            // ── Header ───────────────────────────────────────────────────────
            _buildHeader(context, order, avatarColor, statusInfo),

            // ── TabBar ───────────────────────────────────────────────────────
            Container(
              color: Colors.white,
              child: TabBar(
                controller: _tabController,
                isScrollable: true,
                tabAlignment: TabAlignment.center,
                dividerColor: Colors
                    .transparent, // prevents top/bottom borders on tab bar
                labelColor: _primaryBlue,
                unselectedLabelColor: const Color(0xFF8A93A6),
                labelStyle: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 0.3,
                ),
                unselectedLabelStyle: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w500,
                ),
                indicatorColor: _primaryBlue,
                indicatorWeight: 4,
                labelPadding: const EdgeInsets.symmetric(horizontal: 24),
                tabs: _tabs,
              ),
            ),

            // ── TabBarView ───────────────────────────────────────────────────
            Expanded(
              child: TabBarView(
                controller: _tabController,
                children: [
                  _buildInfosTab(order, data),
                  _buildCoutsTab(order, data),
                  _buildNomenclatureTab(order, data),
                  _buildGammesTab(order, data),
                  _buildProductionTab(order, data),
                  _buildQualiteTab(order, data),
                  _buildStocksTab(order, data),
                  _buildCommandesTab(order, data),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── Header avec infos résumées ───────────────────────────────────────────────
  Widget _buildHeader(
    BuildContext context,
    CmdEntry order,
    Color avatarColor,
    (Color, Color) statusInfo,
  ) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
      decoration: BoxDecoration(
        color: Theme.of(context).brightness == Brightness.dark ? const Color(0xFF1A1A27) : Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha(10),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          // Barre supérieure
          Row(
            children: [
              GestureDetector(
                onTap: () => context.pop(),
                child: Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: _lightBlue,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.arrow_back_ios_new_rounded,
                    color: _primaryBlue,
                    size: 18,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Image.asset(
                'assets/logo_etc.png',
                height: 32,
                fit: BoxFit.contain,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                      const Text(
                        'S4TRACK',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w900,
                          color: _primaryBlue,
                          letterSpacing: 1.5,
                        ),
                      ),
                      const Text(
                        'Détail Commande',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF1A1F36),
                        ),
                      ),
                    ],
                ),
              ),

              // ── Bouton PDF ────────────────────────────────────────
              GestureDetector(
                onTap: () async {
                  await PdfGenerator.generateOrderPDF(order: order);
                },
                child: Tooltip(
                  message: 'Exporter en PDF',
                  child: Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFF0F0),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.picture_as_pdf_rounded,
                      color: Color(0xFFDC2626),
                      size: 18,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Carte résumée
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Theme.of(context).brightness == Brightness.dark ? const Color(0xFF12121A) : _bgColor,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Avatar
                Container(
                  width: 50,
                  height: 50,
                  decoration: BoxDecoration(
                    color: avatarColor.withAlpha(30),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Center(
                    child: Text(
                      order.initiales,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: avatarColor,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        order.modele.isEmpty ? 'Sans modèle' : order.modele,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF1A1F36),
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        order.client,
                        style: const TextStyle(
                          fontSize: 12,
                          color: Color(0xFF8A93A6),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: statusInfo.$2,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              order.typeCmd.toUpperCase(),
                              style: TextStyle(
                                fontSize: 9,
                                fontWeight: FontWeight.w700,
                                color: statusInfo.$1,
                                letterSpacing: 0.4,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          if (order.qte > 0)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: _lightBlue,
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                'Qté: ${order.qte}',
                                style: const TextStyle(
                                  fontSize: 9,
                                  fontWeight: FontWeight.w700,
                                  color: _primaryBlue,
                                ),
                              ),
                            ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFDDE8FF),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              'N°: ${order.cmd}',
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF2351BE),
                                letterSpacing: 0.2,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                if (order.prix > 0)
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        order.prix.toStringAsFixed(2),
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: _primaryBlue,
                        ),
                      ),
                      Text(
                        order.devise,
                        style: const TextStyle(
                          fontSize: 11,
                          color: Color(0xFF8A93A6),
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ── TAB 1 : Informations générales + Spécifications techniques ───────────────
  Widget _buildInfosTab(CmdEntry order, Map<String, dynamic>? data) {
    return SingleChildScrollView(
      padding: EdgeInsets.all(Responsive.horizontalPadding(context)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionCard(
            title: 'Informations Générales',
            icon: Icons.info_outline_rounded,
            iconColor: _primaryBlue,
            children: [
              _infoRow('Numéro de commande', order.cmd),
              _infoRow('Client', order.client),
              _infoRow('Modèle', order.modele.isEmpty ? '—' : order.modele),
              _infoRow(
                'Type de commande',
                '',
                customBadge: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: _statusInfo(order.typeCmd).$2,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    order.typeCmd,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: _statusInfo(order.typeCmd).$1,
                    ),
                  ),
                ),
              ),
              _infoRow(
                'Quantité',
                order.qte > 0
                    ? '${order.qte} pièce${order.qte > 1 ? 's' : ''}'
                    : '—',
              ),
              _infoRow(
                'Prix unitaire',
                order.prix > 0
                    ? '${order.prix.toStringAsFixed(2)} ${order.devise}'
                    : '—',
              ),
              _infoRow('Devise', order.devise, noBorder: true),
            ],
          ),
          const SizedBox(height: 16),
          _sectionCard(
            title: 'Spécifications Techniques',
            icon: Icons.settings_outlined,
            iconColor: const Color(0xFF00897B),
            children: [
              _infoRow('Matière Principale', '—'),
              _infoRow('Poids/m²', '—'),
              _infoRow('Type de Maille', '—'),
              _infoRow('Finition', '—'),
              _infoRow('Certification', '—', noBorder: true),
              _placeholderNote(
                'Les spécifications techniques seront disponibles après connexion avec le module SAP MM.',
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ── TAB 2 : Coûts & Rentabilité ──────────────────────────────────────────────
  Widget _buildCoutsTab(CmdEntry order, Map<String, dynamic>? data) {
    if (data == null) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text(
            'Aucune donnée détaillée disponible',
            style: TextStyle(color: Color(0xFF8A93A6)),
          ),
        ),
      );
    }

    final totalCmd = order.prix * order.qte;

    // Calcul costs
    final coutList = data['COUT'] as List<dynamic>? ?? [];
    double totalMatiere = 0.0;
    for (var c in coutList) {
      totalMatiere += ((c['PRIX'] ?? 0) as num).toDouble();
    }

    final prixConf = ((data['PRIX_CONF'] ?? 0) as num).toDouble();
    final prixLava = ((data['PRIX_LAVA'] ?? 0) as num).toDouble();
    final prixFin = ((data['PRIX_FINISS'] ?? 0) as num).toDouble();
    final mainOeuvre = prixConf + prixLava + prixFin;

    final coutTotal = totalMatiere + mainOeuvre;
    final margeBrute = totalCmd - coutTotal;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(32),
      child: Container(
        color: Colors.white,
        padding: const EdgeInsets.all(32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header stats
            Padding(
              padding: const EdgeInsets.only(bottom: 48),
              child: Container(
                decoration: BoxDecoration(
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                  borderRadius: BorderRadius.circular(8),
                ),
                padding: const EdgeInsets.symmetric(vertical: 24),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    Expanded(
                      child: _headerCol(
                        'PRIX UNITAIRE',
                        order.prix > 0
                            ? '${order.prix.toStringAsFixed(2)} €'
                            : '—',
                      ),
                    ),
                    Container(
                      height: 40,
                      width: 1,
                      color: const Color(0xFFE2E8F0),
                    ),
                    Expanded(child: _headerCol('QUANTITÉ', '${order.qte} pcs')),
                    Container(
                      height: 40,
                      width: 1,
                      color: const Color(0xFFE2E8F0),
                    ),
                    Expanded(
                      child: _headerCol(
                        'DEVISE',
                        order.devise.isNotEmpty ? order.devise : 'EUR',
                      ),
                    ),
                  ],
                ),
              ),
            ),

            _buildDotTitle('Coûts & Rentabilité', const Color(0xFF9C27B0)),
            const SizedBox(height: 24),

            Container(
              decoration: BoxDecoration(
                border: Border.all(color: const Color(0xFFE2E8F0)),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Container(
                          padding: const EdgeInsets.all(20),
                          decoration: const BoxDecoration(
                            border: Border(
                              right: BorderSide(color: Color(0xFFE2E8F0)),
                              bottom: BorderSide(color: Color(0xFFE2E8F0)),
                            ),
                          ),
                          child: _headerCol(
                            'COÛT MATIÈRE THÉORIQUE',
                            totalMatiere > 0
                                ? '${totalMatiere.toStringAsFixed(2)} EUR'
                                : '—',
                          ),
                        ),
                      ),
                      Expanded(
                        child: Container(
                          padding: const EdgeInsets.all(20),
                          decoration: const BoxDecoration(
                            border: Border(
                              bottom: BorderSide(color: Color(0xFFE2E8F0)),
                            ),
                          ),
                          child: _headerCol(
                            'COÛT MAIN D\'ŒUVRE',
                            mainOeuvre > 0
                                ? '${mainOeuvre.toStringAsFixed(2)} EUR'
                                : '—',
                          ),
                        ),
                      ),
                    ],
                  ),
                  Row(
                    children: [
                      Expanded(
                        child: Container(
                          padding: const EdgeInsets.all(20),
                          decoration: const BoxDecoration(
                            border: Border(
                              right: BorderSide(color: Color(0xFFE2E8F0)),
                              bottom: BorderSide(color: Color(0xFFE2E8F0)),
                            ),
                          ),
                          child: _headerCol('FRAIS GÉNÉRAUX', '—'),
                        ),
                      ),
                      Expanded(
                        child: Container(
                          padding: const EdgeInsets.all(20),
                          decoration: const BoxDecoration(
                            border: Border(
                              bottom: BorderSide(color: Color(0xFFE2E8F0)),
                            ),
                          ),
                          child: _headerCol(
                            'COÛT TOTAL THÉORIQUE',
                            coutTotal > 0
                                ? '${coutTotal.toStringAsFixed(2)} EUR'
                                : '—',
                          ),
                        ),
                      ),
                    ],
                  ),
                  Row(
                    children: [
                      Expanded(
                        child: Container(
                          padding: const EdgeInsets.all(20),
                          decoration: const BoxDecoration(
                            border: Border(
                              right: BorderSide(color: Color(0xFFE2E8F0)),
                              bottom: BorderSide(color: Color(0xFFE2E8F0)),
                            ),
                          ),
                          child: _headerCol('COÛT RÉEL', '—'),
                        ),
                      ),
                      Expanded(
                        child: Container(
                          padding: const EdgeInsets.all(20),
                          decoration: const BoxDecoration(
                            border: Border(
                              bottom: BorderSide(color: Color(0xFFE2E8F0)),
                            ),
                          ),
                          child: _headerCol('ÉCART (VARIANCE)', '—'),
                        ),
                      ),
                    ],
                  ),
                  Row(
                    children: [
                      Expanded(
                        child: Container(
                          padding: const EdgeInsets.all(24),
                          decoration: const BoxDecoration(
                            borderRadius: BorderRadius.vertical(
                              bottom: Radius.circular(8),
                            ),
                          ),
                          child: _headerCol(
                            'MARGE BRUTE',
                            coutTotal > 0
                                ? '${margeBrute.toStringAsFixed(2)} EUR'
                                : '—',
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            const SizedBox(height: 32),
            _placeholderNote(
              'Les données de rentabilité seront calculées à partir des modules CO/FI SAP.',
            ),
          ],
        ),
      ),
    );
  }

  Widget _headerCol(String label, String value) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.bold,
            color: Color(0xFF64748B),
            letterSpacing: 0.5,
          ),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 8),
        Text(
          value,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.bold,
            color: Color(0xFF1A1F36),
          ),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }

  // ── TAB 3 : Nomenclature (BOM) ────────────────────────────────────────────────
  Widget _buildNomenclatureTab(CmdEntry order, Map<String, dynamic>? data) {
    if (data == null) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text(
            'Aucune donnée détaillée disponible',
            style: TextStyle(color: Color(0xFF8A93A6)),
          ),
        ),
      );
    }

    final coutList = data['COUT'] as List<dynamic>? ?? [];

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          _sectionCard(
            title: 'Nomenclature (BOM : ${coutList.length} articles)',
            icon: Icons.account_tree_outlined,
            iconColor: const Color(0xFFE65100),
            children: [
              _tableHeader(['Article', 'Qté', 'Prix Total']),
              for (var i = 0; i < coutList.length; i++)
                _dataRow([
                  ((coutList[i]['CODE_ARTICLE'] ?? coutList[i]['ID_ARTICLE'] ?? '') != ''
                      ? '[${coutList[i]['CODE_ARTICLE'] ?? coutList[i]['ID_ARTICLE']}] '
                      : '') + (coutList[i]['ARTICLE'] ?? '').toString(),
                  '${(coutList[i]['QTE'] ?? 0)}',
                  '${((coutList[i]['PRIX'] ?? 0) as num).toDouble().toStringAsFixed(2)} EUR'
                ]),
              if (coutList.isEmpty)
                _placeholderNote(
                  'Aucune nomenclature trouvée pour cette commande.',
                ),
            ],
          ),
        ],
      ),
    );
  }

  // ── TAB 4 : Gammes ────────────────────────────────────────────────────────────
  Widget _buildGammesTab(CmdEntry order, Map<String, dynamic>? data) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          _sectionCard(
            title: 'Gammes de Fabrication',
            icon: Icons.timeline_rounded,
            iconColor: const Color(0xFF1565C0),
            children: [
              _tableHeader(['N°', 'Opération', 'Poste de charge', 'Tps (min)']),
              _dataRow(['0010', 'Coupe', 'Atelier coupe', '—']),
              _dataRow(['0020', 'Assemblage', 'Atelier couture', '—']),
              _dataRow(['0030', 'Contrôle qualité', 'CQ', '—']),
              _dataRow(['0040', 'Repassage', 'Finition', '—']),
              _dataRow(['0050', 'Emballage', 'Conditionnement', '—']),
              _placeholderNote(
                'Les données de gammes seront disponibles depuis le module SAP PP.',
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ── TAB 5 : Production (OF) ───────────────────────────────────────────────────
  Widget _buildProductionTab(CmdEntry order, Map<String, dynamic>? data) {
    if (data == null) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text(
            'Aucune donnée détaillée disponible',
            style: TextStyle(color: Color(0xFF8A93A6)),
          ),
        ),
      );
    }

    final qteConf = ((data['CONFECTIONNEE'] ?? 0) as num).toInt();
    final qteLavee = ((data['LAVEE'] ?? 0) as num).toInt();
    final qteEmb = ((data['EMBALEE'] ?? 0) as num).toInt();
   
    final totalConf = ((data['PRIX_CONF'] ?? 0) as num).toDouble();
    final totalLava = ((data['PRIX_LAVA'] ?? 0) as num).toDouble();
    final totalFin = ((data['PRIX_FINISS'] ?? 0) as num).toDouble();
   
    final prixConf = qteConf > 0 ? totalConf / qteConf : 0.0;
    final prixLava = qteLavee > 0 ? totalLava / qteLavee : 0.0;
    final prixFin = qteEmb > 0 ? totalFin / qteEmb : 0.0;
   
    final totalOps = totalConf + totalLava + totalFin;

    final qteDemandee = ((data['DEMANDEE'] ?? order.qte) as num).toInt();
    final qteCoupee = ((data['COUPEE'] ?? 0) as num).toInt();

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Suivi de production ─────────────────────────────────────────
          _buildDotTitle('Suivi de production', const Color(0xFF00897B)),
          const SizedBox(height: 16),
          Container(
            decoration: BoxDecoration(
              border: Border.all(color: const Color(0xFFE2E8F0)),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.all(20),
                    decoration: const BoxDecoration(
                      border: Border(right: BorderSide(color: Color(0xFFE2E8F0))),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('DEMANDÉE', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Color(0xFF64748B), letterSpacing: 0.5)),
                        const SizedBox(height: 8),
                        RichText(text: TextSpan(children: [
                          TextSpan(text: '$qteDemandee', style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: Color(0xFF1A1F36))),
                          const TextSpan(text: ' pcs', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF334155))),
                        ])),
                      ],
                    ),
                  ),
                ),
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('COUPÉE', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Color(0xFF64748B), letterSpacing: 0.5)),
                        const SizedBox(height: 8),
                        RichText(text: TextSpan(children: [
                          TextSpan(text: '$qteCoupee', style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: Color(0xFF1A1F36))),
                          const TextSpan(text: ' pcs', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF334155))),
                        ])),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          // ── Opérations (vue simplifiée) ──────────────────────────────────
          _buildProdSection(
            badge: 'CON',
            badgeBg: const Color(0xFFE8F5E9),
            badgeFg: const Color(0xFF2E7D32),
            title: 'Façonné / Confectionné',
            subtitle: null,
            qte: qteConf,
            prixUnit: prixConf,
            total: totalConf,
          ),
          const SizedBox(height: 16),
          _buildProdSection(
            badge: 'LAV',
            badgeBg: const Color(0xFFE0F7FA),
            badgeFg: const Color(0xFF00838F),
            title: 'Lavée / Délavée',
            subtitle: null,
            qte: qteLavee,
            prixUnit: prixLava,
            total: totalLava,
          ),
          const SizedBox(height: 16),
          _buildProdSection(
            badge: 'FIN',
            badgeBg: const Color(0xFFFBE9E7),
            badgeFg: const Color(0xFFD84315),
            title: 'Finissage / Emballé',
            subtitle: 'Repassage, étiquettes, mise en sachet',
            qte: qteEmb,
            prixUnit: prixFin,
            total: totalFin,
          ),
          const SizedBox(height: 24),

          // ── Total ─────────────────────────────────────────────────────────
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(
              color: const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: Row(
              children: [
                const Expanded(
                  child: Text(
                    'Total opérations',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF1A1F36),
                    ),
                  ),
                ),
                Text(
                  '${totalOps.toStringAsFixed(2)} €',
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF1A1F36),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 32),
          // ── Expédition ────────────────────────────────────────────────────
          _buildDotTitle(
            'Expédition — dates & quantités',
            const Color(0xFFE64A19),
          ),
          const SizedBox(height: 16),
          _buildExpeditionTable(data),
        ],
      ),
    );
  }

  Widget _buildProdSection({
    required String badge,
    required Color badgeBg,
    required Color badgeFg,
    required String title,
    String? subtitle,
    required int qte,
    required double prixUnit,
    required double total,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Titre avec badge
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                decoration: BoxDecoration(
                  color: badgeBg,
                  borderRadius: BorderRadius.circular(4),
                  border: Border.all(color: badgeFg.withAlpha(50)),
                ),
                child: Text(
                  badge,
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    color: badgeFg,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF1A1F36),
                      ),
                    ),
                    if (subtitle != null)
                      Text(
                        subtitle,
                        style: const TextStyle(
                          fontSize: 12,
                          color: Color(0xFF8A93A6),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          const Divider(height: 1, color: Color(0xFFF1F5F9)),
          const SizedBox(height: 12),
          // Ligne de données : Quantité, Prix unit., Total
          Row(
            children: [
              Expanded(
                child: _prodCell('Quantité', qte > 0 ? '$qte pcs' : '0 pcs'),
              ),
              Expanded(
                child: _prodCell(
                  'Prix unit.',
                  prixUnit > 0 ? '${prixUnit.toStringAsFixed(0)} €' : '0 €',
                ),
              ),
              Expanded(
                child: _prodCell(
                  'Total',
                  total > 0 ? '${total.toStringAsFixed(2)} €' : '0,00 €',
                  isBold: true,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _prodCell(String label, String value, {bool isBold = false}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 12, color: Color(0xFF8A93A6)),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: TextStyle(
            fontSize: 14,
            fontWeight: isBold ? FontWeight.bold : FontWeight.w600,
            color: const Color(0xFF1A1F36),
          ),
        ),
      ],
    );
  }

  Widget _buildDotTitle(String text, Color dotColor) {
    return Row(
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(shape: BoxShape.circle, color: dotColor),
        ),
        const SizedBox(width: 12),
        Text(
          text,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.bold,
            color: Color(0xFF1A1F36),
          ),
        ),
      ],
    );
  }

  Widget _buildBigNumber(String label, dynamic value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label.toUpperCase(),
          style: const TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.bold,
            color: Color(0xFF64748B),
            letterSpacing: 0.5,
          ),
        ),
        const SizedBox(height: 8),
        Row(
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Text(
              '${value ?? 0}',
              style: const TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.bold,
                color: Colors.black,
              ),
            ),
            const SizedBox(width: 4),
            const Text(
              'pcs',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: Color(0xFF334155),
              ),
            ),
          ],
        ),
      ],
    );
  }

  TextStyle get _tableHeaderStyle => const TextStyle(
    fontSize: 10,
    fontWeight: FontWeight.bold,
    color: Color(0xFF64748B),
    letterSpacing: 0.5,
  );

  Widget _buildExpeditionTable(Map<String, dynamic> data) {
    final saison = data['SAISON'] ?? '—';
    final dSouhaitee = data['DATE_EXP_SOUHAITE'] ?? '—';
    final dReelle = data['DATE_EXP_REELLE'] ?? '—';
    final qte = data['EMBALEE'] ?? 0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Container(
          decoration: BoxDecoration(
            border: Border.all(color: const Color(0xFFE2E8F0)),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Column(
            children: [
              Container(
                decoration: const BoxDecoration(
                  color: Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.vertical(top: Radius.circular(8)),
                  border: Border(bottom: BorderSide(color: Color(0xFFE2E8F0))),
                ),
                padding: const EdgeInsets.symmetric(
                  vertical: 12,
                  horizontal: 16,
                ),
                child: Row(
                  children: [
                    Expanded(
                      flex: 1,
                      child: Text('SAISON', style: _tableHeaderStyle),
                    ),
                    Expanded(
                      flex: 2,
                      child: Text('DATE SOUHAITÉE', style: _tableHeaderStyle),
                    ),
                    Expanded(
                      flex: 2,
                      child: Text('DATE RÉELLE', style: _tableHeaderStyle),
                    ),
                    Expanded(
                      flex: 1,
                      child: Text(
                        'QUANTITÉ',
                        style: _tableHeaderStyle,
                        textAlign: TextAlign.right,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  vertical: 16,
                  horizontal: 16,
                ),
                child: Row(
                  children: [
                    Expanded(
                      flex: 1,
                      child: Text(
                        saison,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF1A1F36),
                        ),
                      ),
                    ),
                    Expanded(
                      flex: 2,
                      child: Row(
                        children: [
                          Text(
                            dSouhaitee,
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF1A1F36),
                            ),
                          ),
                          const SizedBox(width: 8),
                          const Icon(
                            Icons.calendar_today_outlined,
                            size: 14,
                            color: Color(0xFF64748B),
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      flex: 2,
                      child: Row(
                        children: [
                          Text(
                            dReelle,
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF1A1F36),
                            ),
                          ),
                          const SizedBox(width: 8),
                          const Icon(
                            Icons.calendar_today_outlined,
                            size: 14,
                            color: Color(0xFF64748B),
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      flex: 1,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          Text(
                            '$qte',
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF1A1F36),
                            ),
                          ),
                          const SizedBox(width: 4),
                          const Text(
                            'pcs',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF1A1F36),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // ── TAB 6 : Qualité ───────────────────────────────────────────────────────────
  Widget _buildQualiteTab(CmdEntry order, Map<String, dynamic>? data) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          _sectionCard(
            title: 'Contrôle Qualité',
            icon: Icons.verified_outlined,
            iconColor: const Color(0xFF00838F),
            children: [
              _infoRow('Statut qualité', '—'),
              _infoRow('Lots inspectés', '—'),
              _infoRow('Lots conformes', '—'),
              _infoRow('Taux de rebut', '—'),
              _placeholderNote(
                'Les données de contrôle qualité seront disponibles depuis le module SAP QM.',
              ),
            ],
          ),
          const SizedBox(height: 16),
          _sectionCard(
            title: 'Notifications Qualité',
            icon: Icons.notification_important_outlined,
            iconColor: const Color(0xFFC62828),
            children: [
              _placeholderNote(
                'Aucune notification qualité associée à cette commande.',
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ── TAB 7 : Stocks ────────────────────────────────────────────────────────────
  Widget _buildStocksTab(CmdEntry order, Map<String, dynamic>? data) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(32),
      child: Container(
        color: Colors.white,
        padding: const EdgeInsets.all(32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'STOCKS',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: Color(0xFF1A1F36),
                letterSpacing: 0.5,
              ),
            ),
            const SizedBox(height: 32),
            _buildDotTitle('État des Stocks', const Color(0xFF9C27B0)),
            const SizedBox(height: 24),
            Container(
              decoration: BoxDecoration(
                border: Border.all(color: const Color(0xFFE2E8F0)),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Column(
                children: [
                  Container(
                    decoration: const BoxDecoration(
                      color: Color(0xFFF8FAFC),
                      borderRadius: BorderRadius.vertical(
                        top: Radius.circular(8),
                      ),
                      border: Border(
                        bottom: BorderSide(color: Color(0xFFE2E8F0)),
                      ),
                    ),
                    padding: const EdgeInsets.symmetric(
                      vertical: 12,
                      horizontal: 16,
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text('ARTICLE', style: _tableHeaderStyle),
                        ),
                        Expanded(
                          child: Text(
                            'STOCK DISPO.',
                            style: _tableHeaderStyle,
                            textAlign: TextAlign.center,
                          ),
                        ),
                        Expanded(
                          child: Text(
                            'STOCK RÉSERVÉ',
                            style: _tableHeaderStyle,
                            textAlign: TextAlign.right,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      vertical: 16,
                      horizontal: 16,
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            '—',
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF1A1F36),
                            ),
                          ),
                        ),
                        Expanded(
                          child: Text(
                            '—',
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF1A1F36),
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ),
                        Expanded(
                          child: Text(
                            '—',
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF1A1F36),
                            ),
                            textAlign: TextAlign.right,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            _placeholderNote(
              'Les données de stocks seront disponibles depuis le module SAP MM/WM.',
            ),

            const SizedBox(height: 48),

            _buildDotTitle('Mouvements de Stock', const Color(0xFF9C27B0)),
            const SizedBox(height: 24),
            Container(
              decoration: BoxDecoration(
                border: Border.all(color: const Color(0xFFE2E8F0)),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Column(
                children: [
                  Container(
                    decoration: const BoxDecoration(
                      color: Color(0xFFF8FAFC),
                      borderRadius: BorderRadius.vertical(
                        top: Radius.circular(8),
                      ),
                      border: Border(
                        bottom: BorderSide(color: Color(0xFFE2E8F0)),
                      ),
                    ),
                    padding: const EdgeInsets.symmetric(
                      vertical: 12,
                      horizontal: 16,
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text('ENTRÉES', style: _tableHeaderStyle),
                        ),
                        Expanded(
                          child: Text(
                            'SORTIES',
                            style: _tableHeaderStyle,
                            textAlign: TextAlign.center,
                          ),
                        ),
                        Expanded(
                          child: Text(
                            'STOCK FINAL',
                            style: _tableHeaderStyle,
                            textAlign: TextAlign.right,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      vertical: 16,
                      horizontal: 16,
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            '—',
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF1A1F36),
                            ),
                          ),
                        ),
                        Expanded(
                          child: Text(
                            '—',
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF1A1F36),
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ),
                        Expanded(
                          child: Text(
                            '—',
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF1A1F36),
                            ),
                            textAlign: TextAlign.right,
                          ),
                        ),
                      ],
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

  // ── TAB 8 : Historique ───────────────────────────────────────────────────
  Widget _buildCommandesTab(CmdEntry order, Map<String, dynamic>? data) {
    return OrderTimelineScreen(
      cmdId: order.cmd,
      order: order,
      isEmbedded: true,
    );
  }

  // ── Widgets utilitaires ───────────────────────────────────────────────────────

  Widget _sectionCard({
    required String title,
    required IconData icon, // Kept for compatibility but dot used instead
    required Color iconColor,
    required List<Widget> children,
    bool noPadding = true, // By default we remove padding to let rows bleed
  }) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Titre de section avec le point coloré
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: iconColor,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 12),
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF1E293B),
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1, color: Color(0xFFE2E8F0)),
          Padding(
            padding: EdgeInsets.all(noPadding ? 0 : 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: children,
            ),
          ),
        ],
      ),
    );
  }

  Widget _infoRow(
    String label,
    String value, {
    Widget? customBadge,
    bool noBorder = false,
  }) {
    return Container(
      decoration: BoxDecoration(
        border: noBorder
            ? null
            : const Border(
                bottom: BorderSide(color: Color(0xFFF1F5F9), width: 1),
              ),
      ),
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 14,
                color: Color(0xFF64748B),
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          const SizedBox(width: 16),
          if (customBadge != null)
            customBadge
          else
            Expanded(
              child: Text(
                value,
                style: const TextStyle(
                  fontSize: 14,
                  color: Color(0xFF1E293B),
                  fontWeight: FontWeight.bold,
                ),
                textAlign: TextAlign.right,
              ),
            ),
        ],
      ),
    );
  }

  Widget _tableHeader(List<String> cols) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
      decoration: const BoxDecoration(
        border: Border(
          bottom: BorderSide(color: Color(0xFFEEF2FF), width: 1.5),
        ),
      ),
      child: Row(
        children: cols
            .map(
              (col) => Expanded(
                child: Text(
                  col.toUpperCase(),
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF8A93A6),
                    letterSpacing: 0.5,
                  ),
                ),
              ),
            )
            .toList(),
      ),
    );
  }

  Widget _dataRow(List<String> columns) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
      child: Row(
        children: columns
            .map(
              (v) => Expanded(
                child: Text(
                  v,
                  style: const TextStyle(
                    fontSize: 12,
                    color: Color(0xFF3D4566),
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            )
            .toList(),
      ),
    );
  }

  Widget _placeholderNote(String message) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFF4F7FF),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFE0E6F0)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.info_outline_rounded,
            size: 16,
            color: Color(0xFF8A93A6),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(
                fontSize: 12,
                color: Color(0xFF8A93A6),
                height: 1.5,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _miniKpiCard({
    required String label,
    required String value,
    required IconData icon,
    required Color color,
    bool fullWidth = false,
  }) {
    return Container(
      width: fullWidth ? double.infinity : null,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha(8),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: color.withAlpha(20),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: color, size: 16),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 10,
                    color: Color(0xFF8A93A6),
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: color,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ── Couleurs par TYPE_CMD ─────────────────────────────────────────────────────
  (Color, Color) _statusInfo(String type) {
    switch (type) {
      case 'Vente export':
        return (const Color(0xFF1565C0), const Color(0xFFE3F2FD));
      case 'Cde Echantillon':
        return (const Color(0xFF2351BE), const Color(0xFFEEF2FF));
      case 'Prévision':
      case 'PrÃ©vision':
        return (const Color(0xFFE65100), const Color(0xFFFFF3E0));
      case 'Cde Patronage':
        return (
          const Color(0xFFB45309),
          const Color(0xFFFEF3C7),
        ); // Dark orange text, light amber bg
      case 'Déclaration de vente':
      case 'DÃ©claration de vente':
        return (const Color(0xFF37474F), const Color(0xFFECEFF1));
      case 'GOTS':
        return (const Color(0xFF00695C), const Color(0xFFE0F2F1));
      default:
        return (const Color(0xFF616161), const Color(0xFFF5F5F5));
    }
  }
}