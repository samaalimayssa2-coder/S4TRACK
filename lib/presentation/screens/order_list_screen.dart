import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../providers/order_provider.dart';
import '../../core/utils/responsive.dart';
import '../widgets/api_fallback_widget.dart';
import '../../data/s4track_api_service.dart';

// Palette de couleurs pour les avatars (attribuée de façon déterministe)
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

class OrderListScreen extends ConsumerStatefulWidget {
  const OrderListScreen({super.key});

  @override
  ConsumerState<OrderListScreen> createState() => _OrderListScreenState();
}

class _OrderListScreenState extends ConsumerState<OrderListScreen> {
  String _searchQuery = '';

  static const _primaryBlue = Color(0xFF2351BE);
  static const _lightBlue = Color(0xFFE4E9FC);
  static const _bgColor = Color(0xFFF4F7FF);

  static const _filters = [
    'Tous',
    'Vente export',
    'Cde Echantillon',
    'Prévision',
  ];

  bool _isSelectionMode = false;
  final List<CmdEntry> _selectedOrders = [];

  void _toggleSelection(CmdEntry order) {
    setState(() {
      if (_selectedOrders.any((o) => o.cmd == order.cmd)) {
        _selectedOrders.removeWhere((o) => o.cmd == order.cmd);
        if (_selectedOrders.isEmpty) _isSelectionMode = false;
      } else {
        _selectedOrders.add(order);
        _isSelectionMode = true;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final selectedFilter = ref.watch(cmdFilterProvider);
    final filteredAsync = ref.watch(filteredCmdProvider);
    final statsAsync = ref.watch(cmdStatsProvider);

    return Scaffold(
      backgroundColor: _bgColor,
      floatingActionButton: _isSelectionMode && _selectedOrders.length >= 2
          ? FloatingActionButton.extended(
              onPressed: _showComparisonDialog,
              backgroundColor: _primaryBlue,
              icon: const Icon(Icons.compare_arrows_rounded,
                  color: Colors.white),
              label: Text(
                'Comparer (${_selectedOrders.length})',
                style: const TextStyle(
                    color: Colors.white, fontWeight: FontWeight.bold),
              ),
            )
          : null,
      body: SafeArea(
        child: Column(
          children: [
            // ── Top bar / Selection bar ──
            if (_isSelectionMode)
              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 16, vertical: 12),
                decoration: const BoxDecoration(
                  color: Colors.white,
                  border: Border(
                      bottom: BorderSide(color: Color(0xFFE4E9FC))),
                ),
                child: Row(
                  children: [
                    IconButton(
                      icon: const Icon(Icons.close, color: _primaryBlue),
                      onPressed: () => setState(() {
                        _selectedOrders.clear();
                        _isSelectionMode = false;
                      }),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '${_selectedOrders.length} sélectionnés',
                      style: const TextStyle(
                          color: _primaryBlue,
                          fontWeight: FontWeight.bold,
                          fontSize: 17),
                    ),
                  ],
                ),
              )
            else
              _buildTopBar(context),

            // ── Scrollable body ──
            Expanded(
              child: filteredAsync.when(
                loading: () => const Center(
                  child: CircularProgressIndicator(color: _primaryBlue),
                ),
                error: (e, _) => ApiFallbackWidget(
                  error: e,
                  onRetry: () async {
                    S4TrackDataService().setFallbackState(FallbackState.none);
                    ref.invalidate(cmdListProvider);
                    await ref.read(cmdListProvider.future);
                  },
                  onAcceptFallback: () async {
                    S4TrackDataService().setFallbackState(FallbackState.accepted);
                    ref.invalidate(cmdListProvider);
                    await ref.read(cmdListProvider.future);
                  },
                  onRefuseFallback: () {
                    setState(() {
                      S4TrackDataService().setFallbackState(FallbackState.refused);
                    });
                  },
                ),
                data: (allItems) {
                  // Filtrage par recherche
                  final filtered = allItems.where((c) {
                    if (_searchQuery.isEmpty) return true;
                    return c.cmd.toLowerCase().contains(_searchQuery) ||
                        c.client.toLowerCase().contains(_searchQuery) ||
                        c.modele.toLowerCase().contains(_searchQuery);
                  }).toList();

                  final hPad = Responsive.horizontalPadding(context);
                  final isWide = Responsive.isWide(context);

                  return RefreshIndicator(
                    onRefresh: () async {
                      ref.invalidate(cmdListProvider);
                      await ref.read(cmdListProvider.future);
                    },
                    color: _primaryBlue,
                    backgroundColor: Colors.white,
                    child: CustomScrollView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      slivers: [
                        SliverToBoxAdapter(
                          child: Padding(
                            padding:
                                EdgeInsets.symmetric(horizontal: hPad),
                            child: Responsive.constrain(
                              context,
                              child: Column(
                                crossAxisAlignment:
                                    CrossAxisAlignment.start,
                                children: [
                                  const SizedBox(height: 14),

                                  // KPI Stats
                                  statsAsync.when(
                                    loading: () =>
                                        const SizedBox.shrink(),
                                    error: (_, __) =>
                                        const SizedBox.shrink(),
                                    data: (stats) =>
                                        _buildStatsRow(stats),
                                  ),
                                  const SizedBox(height: 14),

                                  // Barre de recherche
                                  _buildSearchBar(),
                                  const SizedBox(height: 14),

                                  // Filtres statut
                                  _buildFilterChips(selectedFilter),
                                  const SizedBox(height: 12),

                                  // Compteur résultats
                                  Padding(
                                    padding: const EdgeInsets.only(
                                        left: 4, bottom: 8),
                                    child: Text(
                                      '${filtered.length} commande(s)',
                                      style: const TextStyle(
                                        fontSize: 14,
                                        color: Color(0xFF5A637A),
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ),

                                  // Empty state
                                  if (filtered.isEmpty) _buildEmpty(),
                                ],
                              ),
                            ),
                          ),
                        ),

                        // Liste / grille
                        if (filtered.isNotEmpty)
                          isWide
                              ? SliverPadding(
                                  padding: EdgeInsets.symmetric(
                                      horizontal: hPad),
                                  sliver:
                                      _buildOrderGridSliver(filtered),
                                )
                              : SliverPadding(
                                  padding: EdgeInsets.symmetric(
                                      horizontal: hPad),
                                  sliver: SliverList(
                                    delegate:
                                        SliverChildBuilderDelegate(
                                      (context, index) =>
                                          _buildCommandeCard(
                                              filtered[index]),
                                      childCount: filtered.length,
                                    ),
                                  ),
                                ),

                        const SliverToBoxAdapter(
                            child: SizedBox(height: 24)),
                      ],
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── Responsive grid ────────────────────────────────────────────────────────
  Widget _buildOrderGridSliver(List<CmdEntry> items) {
    return SliverGrid(
      gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
        maxCrossAxisExtent: 420,
        mainAxisExtent: 225, // Enough height for all card content including price + 2-line models
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
      ),
      delegate: SliverChildBuilderDelegate(
        (context, index) => _buildCommandeCard(items[index]),
        childCount: items.length,
      ),
    );
  }

  // ── Top bar ────────────────────────────────────────────────────────────────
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
          // Bouton retour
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
          const SizedBox(width: 10),

          // Logo ETC
          Image.asset(
            'assets/logo_etc.png',
            height: 32,
            fit: BoxFit.contain,
          ),
          const SizedBox(width: 8),

          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'S4TRACK',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w900,
                    color: _primaryBlue,
                    letterSpacing: 1.5,
                  ),
                ),
                Text(
                  'Catalogue Commandes',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF1A1F36),
                  ),
                ),
              ],
            ),
          ),

          // Refresh
          GestureDetector(
            onTap: () async {
              ref.invalidate(cmdListProvider);
              await ref.read(cmdListProvider.future);
            },
            child: const Icon(Icons.refresh_rounded,
                color: Color(0xFF5A637A), size: 22),
          ),
        ],
      ),
    );
  }

  // ── KPI Stats ──────────────────────────────────────────────────────────────
  Widget _buildStatsRow(Map<String, dynamic> stats) {
    return Row(
      children: [
        Expanded(
          child: _buildTotalCommandesKpi(stats),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _kpiCard(
            icon: Icons.local_shipping_rounded,
            label: 'VENTE\nEXPORT',
            value: '${stats['venteExport']}',
            sub: 'Échantillons: ${stats['echantillon']}',
            badgeColor: _primaryBlue,
          ),
        ),
      ],
    );
  }

  Widget _buildTotalCommandesKpi(Map<String, dynamic> stats) {
    final selectedYear = ref.watch(cmdYearFilterProvider);
    const years = ['2023', '2024', '2025', '2026'];

    // On force la sélection actuelle
    final displayYear = years.contains(selectedYear) ? selectedYear : '2023';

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
                    color: _lightBlue,
                    borderRadius: BorderRadius.circular(8)),
                child: const Icon(Icons.receipt_long_rounded,
                    color: _primaryBlue, size: 16),
              ),
              const Spacer(),
              // Dropdown pour sélectionner l'année
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                decoration: BoxDecoration(
                  color: const Color(0xFFEEF2FF),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    value: displayYear,
                    isDense: true,
                    style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w900,
                        color: _primaryBlue),
                    icon: const Padding(
                      padding: EdgeInsets.only(left: 4.0),
                      child: Icon(Icons.arrow_drop_down,
                          size: 20, color: _primaryBlue),
                    ),
                    items: years.map((y) => DropdownMenuItem(value: y, child: Text(y))).toList(),
                    onChanged: (val) {
                      if (val != null) {
                        ref.read(cmdYearFilterProvider.notifier).state = val;
                      }
                    },
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          const Text('TOTAL\nCOMMANDES',
              style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF5A637A),
                  height: 1.2,
                  letterSpacing: 0.3)),
          const SizedBox(height: 4),
          Text('${stats['totalCmd']}',
              style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF1A1F36))),
          const SizedBox(height: 2),
          Text(
            '${stats['clients']} clients',
            style: const TextStyle(fontSize: 12, color: Color(0xFF5A637A)),
          ),
        ],
      ),
    );
  }

  Widget _kpiCard({
    required IconData icon,
    required String label,
    required String value,
    required String sub,
    Color? badgeColor,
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
                color: _lightBlue,
                borderRadius: BorderRadius.circular(8)),
            child: Icon(icon, color: _primaryBlue, size: 16),
          ),
          const SizedBox(height: 6),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: badgeColor ?? const Color(0xFF5A637A),
              height: 1.2,
              letterSpacing: 0.3,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: Color(0xFF1A1F36),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            sub,
            style: const TextStyle(
                fontSize: 12, color: Color(0xFF5A637A)),
          ),
        ],
      ),
    );
  }

  // ── Search bar ─────────────────────────────────────────────────────────────
  Widget _buildSearchBar() {
    return Container(
      height: 46,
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
      child: TextField(
        style: const TextStyle(fontSize: 14),
        onChanged: (v) => setState(() => _searchQuery = v.toLowerCase()),
        decoration: InputDecoration(
          hintText: 'Rechercher par numéro, client ou modèle...',
          hintStyle:
              const TextStyle(color: Color(0xFF707A94), fontSize: 14),
          prefixIcon: const Icon(Icons.search_rounded,
              color: Color(0xFF707A94), size: 22),
          suffixIcon: _searchQuery.isNotEmpty
              ? IconButton(
                  icon: const Icon(Icons.clear_rounded,
                      color: Color(0xFF707A94), size: 20),
                  onPressed: () => setState(() => _searchQuery = ''),
                )
              : null,
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(vertical: 13),
        ),
      ),
    );
  }

  // ── Filter chips ───────────────────────────────────────────────────────────
  Widget _buildFilterChips(String selected) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: _filters.map((f) {
          final isSelected = selected == f;
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: GestureDetector(
              onTap: () =>
                  ref.read(cmdFilterProvider.notifier).state = f,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.symmetric(
                    horizontal: 16, vertical: 9),
                decoration: BoxDecoration(
                  color: isSelected ? _primaryBlue : Colors.white,
                  borderRadius: BorderRadius.circular(22),
                  boxShadow: isSelected
                      ? [
                          BoxShadow(
                              color: _primaryBlue.withAlpha(70),
                              blurRadius: 8,
                              offset: const Offset(0, 3))
                        ]
                      : [
                          BoxShadow(
                              color: Colors.black.withAlpha(8),
                              blurRadius: 4,
                              offset: const Offset(0, 1))
                        ],
                ),
                child: Text(
                  f,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: isSelected
                        ? Colors.white
                        : const Color(0xFF5A637A),
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  // ── Order card ─────────────────────────────────────────────────────────────
  // Simple tap → toggle selection for comparison
  // "Voir Détails" button → navigates to full detail page
  Widget _buildCommandeCard(CmdEntry commande) {
    final avatarColor = _colorForClient(commande.client);
    final statusInfo = _statusInfo(commande.typeCmd);
    final isSelected = _selectedOrders.any((o) => o.cmd == commande.cmd);

    return GestureDetector(
      onTap: () => _toggleSelection(commande),
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        decoration: BoxDecoration(
          color: isSelected ? _lightBlue : Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: isSelected
              ? Border.all(color: _primaryBlue.withAlpha(80), width: 1.5)
              : null,
          boxShadow: [
            BoxShadow(
                color: Colors.black.withAlpha(7),
                blurRadius: 8,
                offset: const Offset(0, 2)),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min, // shrink to content, never overflow
            children: [
              // ── Upper section: avatar + info ──
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Avatar (fixed, compact)
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: avatarColor.withAlpha(25),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Center(
                      child: Text(
                        commande.initiales,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: avatarColor,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),

                  // Infos — wrapped in Expanded so they never push outside
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // Modèle (1 line max in grid, 2 in list)
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Text(
                                commande.modele.isEmpty ? '(sans modèle)' : commande.modele,
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF1A1F36),
                                ),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            // Qté badge — only when qte > 0
                            if (commande.qte > 0) ...[
                              const SizedBox(width: 6),
                              Container(
                                constraints: const BoxConstraints(maxWidth: 80),
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 7, vertical: 2),
                                decoration: BoxDecoration(
                                  color: _lightBlue,
                                  borderRadius: BorderRadius.circular(7),
                                ),
                                child: Text(
                                  'Qté: ${commande.qte}',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                    color: _primaryBlue,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: 3),

                        // CMD + client (1 line, ellipsis)
                        Text(
                          'CMD: ${commande.cmd} • ${commande.client}',
                          style: const TextStyle(
                              fontSize: 11,
                              color: Color(0xFF5A637A)),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),

                        // Prix (only when > 0, 1 line)
                        if (commande.prix > 0) ...[
                          const SizedBox(height: 2),
                          Text(
                            '${commande.prix.toStringAsFixed(2)} ${commande.devise}',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: _primaryBlue,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],

                        const SizedBox(height: 6),

                        // Type + GOTS badge — row allows multiple badges, wraps if too large
                        Wrap(
                          spacing: 6,
                          runSpacing: 4,
                          children: [
                            Container(
                              constraints: const BoxConstraints(maxWidth: 180),
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 7, vertical: 2),
                              decoration: BoxDecoration(
                                color: statusInfo.$2,
                                borderRadius: BorderRadius.circular(5),
                              ),
                              child: Text(
                                commande.typeCmd.toUpperCase(),
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                  color: statusInfo.$1,
                                  letterSpacing: 0.3,
                                ),
                                overflow: TextOverflow.ellipsis,
                                maxLines: 1,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 10),
              const Divider(height: 1, color: Color(0xFFE4E9FC)),
              const SizedBox(height: 8),

              // ── Bottom row ──
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  // Sélection indicator
                  if (isSelected)
                    Flexible(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 7, vertical: 3),
                        decoration: BoxDecoration(
                          color: _primaryBlue.withAlpha(15),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.check_circle,
                                size: 14, color: _primaryBlue),
                            SizedBox(width: 4),
                            Flexible(
                              child: Text(
                                'Sélectionnée',
                                style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    color: _primaryBlue),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                  else
                    const SizedBox.shrink(),

                  // Bouton "Voir Détails"
                  TextButton(
                    onPressed: () => context.push('/orders/${commande.cmd}'),
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                      backgroundColor: const Color(0xFFF4F7FF),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                        side: BorderSide(color: _primaryBlue.withAlpha(50), width: 1),
                      ),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    child: const Text(
                      'Voir détails',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: _primaryBlue,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ── Empty state ────────────────────────────────────────────────────────────
  Widget _buildEmpty() {
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: 60),
      child: Center(
        child: Column(
          children: [
            Icon(Icons.receipt_long_outlined,
                size: 48, color: Color(0xFF9AA6B8)),
            SizedBox(height: 12),
            Text(
              'Aucune commande trouvée',
              style:
                  TextStyle(color: Color(0xFF5A637A), fontSize: 14),
            ),
          ],
        ),
      ),
    );
  }

  // ── Status badge colors ────────────────────────────────────────────────────
  (Color, Color) _statusInfo(String type) {
    switch (type) {
      case 'Vente export':
        return (const Color(0xFF1565C0), const Color(0xFFE3F2FD));
      case 'Cde Echantillon':
        return (const Color(0xFF2351BE), const Color(0xFFE4E9FC));
      case 'Prévision':
      case 'PrÃ©vision':
        return (const Color(0xFFE65100), const Color(0xFFFFF3E0));
      case 'Cde Patronage':
        return (const Color(0xFF6A1B9A), const Color(0xFFF3E5F5));
      case 'Déclaration de vente':
      case 'DÃ©claration de vente':
        return (const Color(0xFF37474F), const Color(0xFFECEFF1));
      case 'GOTS':
        return (const Color(0xFF00695C), const Color(0xFFE0F2F1));
      default:
        return (const Color(0xFF616161), const Color(0xFFF5F5F5));
    }
  }

  // ── Comparison dialog ──────────────────────────────────────────────────────
  void _showComparisonDialog() {
    if (_selectedOrders.length < 2) return;

    final a = _selectedOrders[0];
    final b = _selectedOrders[1];

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _ComparisonSheet(a: a, b: b),
    );
  }
}

// ═════════════════════════════════════════════════════════════════════════════
// COMPARISON SHEET — tableau comparatif avec flèches ↑↓
// ═════════════════════════════════════════════════════════════════════════════
class _ComparisonSheet extends StatelessWidget {
  final CmdEntry a;
  final CmdEntry b;
  const _ComparisonSheet({required this.a, required this.b});

  static const _primaryBlue = Color(0xFF2351BE);
  static const _green = Color(0xFF2E7D32);
  static const _red = Color(0xFFC62828);

  @override
  Widget build(BuildContext context) {
    return Container(
      height: MediaQuery.of(context).size.height * 0.88,
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: Column(
        children: [
          // Handle
          const SizedBox(height: 12),
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
                color: Colors.grey.shade300,
                borderRadius: BorderRadius.circular(2)),
          ),

          // Title bar
          Padding(
            padding: const EdgeInsets.symmetric(
                horizontal: 20, vertical: 16),
            child: Row(
              children: [
                GestureDetector(
                  onTap: () => Navigator.pop(context),
                  child: const Icon(Icons.close,
                      color: Colors.grey, size: 24),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Text(
                    'Comparaison Commandes',
                    style: TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.w900,
                        color: Color(0xFF1A1F36)),
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1),

          // Table
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  // Header row
                  _buildHeader(a, b),
                  const SizedBox(height: 8),

                  // Data rows
                  _buildRow('Modèle', a.modele, b.modele,
                      compareType: _CompareType.text),
                  _buildRow(
                    'Prix unitaire',
                    '${a.prix.toStringAsFixed(2)} ${a.devise}',
                    '${b.prix.toStringAsFixed(2)} ${b.devise}',
                    numA: a.prix,
                    numB: b.prix,
                    compareType: _CompareType.higherBetter,
                  ),
                  _buildRow(
                    'Quantité',
                    '${a.qte} pcs',
                    '${b.qte} pcs',
                    numA: a.qte.toDouble(),
                    numB: b.qte.toDouble(),
                    compareType: _CompareType.higherBetter,
                  ),
                  _buildRow(
                    'Montant Total',
                    '${(a.prix * a.qte).toStringAsFixed(0)} ${a.devise}',
                    '${(b.prix * b.qte).toStringAsFixed(0)} ${b.devise}',
                    numA: a.prix * a.qte,
                    numB: b.prix * b.qte,
                    compareType: _CompareType.higherBetter,
                  ),
                  _buildRow('Devise', a.devise, b.devise,
                      compareType: _CompareType.text),
                  _buildRow('Type', a.typeCmd, b.typeCmd,
                      compareType: _CompareType.text),
                  _buildRow('Année', a.annee, b.annee,
                      compareType: _CompareType.text),

                  const SizedBox(height: 28),

                  // Légende
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      _legendItem('↑', _green, 'Meilleure performance'),
                      const SizedBox(width: 20),
                      _legendItem('↓', _red, 'Performance inférieure'),
                    ],
                  ),
                  const SizedBox(height: 20),
                ],
              ),
            ),
          ),

          // Action buttons
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
            child: Column(
              children: [
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(context),
                    style: OutlinedButton.styleFrom(
                      side: BorderSide(color: Colors.grey.shade300),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                    ),
                    child: const Text('Fermer',
                        style: TextStyle(
                            color: Color(0xFF1A1F36),
                            fontWeight: FontWeight.bold)),
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton.icon(
                    onPressed: () {},
                    icon: const Icon(Icons.picture_as_pdf,
                        color: Colors.white, size: 22),
                    label: const Text('Exporter PDF',
                        style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold)),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _primaryBlue,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                      elevation: 0,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader(CmdEntry a, CmdEntry b) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFFF4F7FF),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFDDE3F5)),
      ),
      child: Row(
        children: [
          // Label column
          Container(
            width: 110,
            padding: const EdgeInsets.all(12),
            child: const Text('CHAMP',
                style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF5A637A),
                    letterSpacing: 0.5)),
          ),
          // Order A
          Expanded(
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: _primaryBlue.withAlpha(15),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('COMMANDE A',
                      style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          color: _primaryBlue,
                          letterSpacing: 0.5)),
                  const SizedBox(height: 3),
                  Text(a.modele,
                      style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF1A1F36)),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis),
                  Text('CMD: ${a.cmd}',
                      style: const TextStyle(
                          fontSize: 11, color: Color(0xFF5A637A))),
                ],
              ),
            ),
          ),
          const SizedBox(width: 4),
          // Order B
          Expanded(
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.teal.withAlpha(18),
                borderRadius: const BorderRadius.only(
                    topRight: Radius.circular(12)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('COMMANDE B',
                      style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          color: Colors.teal.shade700,
                          letterSpacing: 0.5)),
                  const SizedBox(height: 3),
                  Text(b.modele,
                      style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF1A1F36)),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis),
                  Text('CMD: ${b.cmd}',
                      style: const TextStyle(
                          fontSize: 11, color: Color(0xFF5A637A))),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRow(
    String label,
    String valA,
    String valB, {
    double? numA,
    double? numB,
    required _CompareType compareType,
  }) {
    String? arrowA;
    String? arrowB;
    Color? colorA;
    Color? colorB;

    if (compareType == _CompareType.higherBetter &&
        numA != null &&
        numB != null) {
      if (numA > numB) {
        arrowA = '↑';
        colorA = _green;
        arrowB = '↓';
        colorB = _red;
      } else if (numB > numA) {
        arrowB = '↑';
        colorB = _green;
        arrowA = '↓';
        colorA = _red;
      }
    }

    return Container(
      margin: const EdgeInsets.only(top: 4),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFE4E9FC)),
      ),
      child: Row(
        children: [
          Container(
            width: 110,
            padding: const EdgeInsets.all(12),
            child: Text(label,
                style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF3D4566))),
          ),
          Expanded(child: _cellValue(valA, arrowA, colorA)),
          Container(
              width: 1,
              height: 40,
              color: const Color(0xFFE4E9FC)),
          Expanded(child: _cellValue(valB, arrowB, colorB)),
        ],
      ),
    );
  }

  Widget _cellValue(String value, String? arrow, Color? color) {
    return Padding(
      padding:
          const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      child: Row(
        children: [
          Expanded(
            child: Text(value,
                style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF1A1F36)),
                maxLines: 2,
                overflow: TextOverflow.ellipsis),
          ),
          if (arrow != null) ...[
            const SizedBox(width: 4),
            Container(
              padding: const EdgeInsets.symmetric(
                  horizontal: 5, vertical: 2),
              decoration: BoxDecoration(
                color: (color ?? Colors.grey).withAlpha(25),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                arrow,
                style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w900,
                    color: color ?? Colors.grey),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _legendItem(String icon, Color color, String label) {
    return Row(
      children: [
        Container(
          padding:
              const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
          decoration: BoxDecoration(
            color: color.withAlpha(25),
            borderRadius: BorderRadius.circular(6),
          ),
          child: Text(icon,
              style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w900,
                  color: color)),
        ),
        const SizedBox(width: 6),
        Text(label,
            style: const TextStyle(
                fontSize: 13, color: Color(0xFF5A637A))),
      ],
    );
  }
}

enum _CompareType { text, higherBetter }