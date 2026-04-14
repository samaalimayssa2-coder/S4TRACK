import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../providers/auth_provider.dart';
import '../providers/dashboard_kpi_provider.dart';
import '../providers/product_provider.dart';
import '../../domain/entities.dart';
import '../../core/utils/responsive.dart';

class DashboardScreen extends ConsumerStatefulWidget {
  const DashboardScreen({super.key});

  @override
  ConsumerState<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends ConsumerState<DashboardScreen> {

  static const _primaryBlue = Color(0xFF1A56DB);
  static const _bgColor = Color(0xFFF0F4FF);
  static const _purple = Color(0xFF7C3AED);
  static const _amber = Color(0xFFD97706);
  static const _red = Color(0xFFDC2626);

  @override
  Widget build(BuildContext context) {
    final kpiAsync = ref.watch(dashboardKpiProvider);
    final alertsAsync = ref.watch(productAlertsProvider);

    return Scaffold(
      backgroundColor: _bgColor,
      // ── AppBar ────────────────────────────────────────────────────────────
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 1,
        leadingWidth: 180,
        leading: Padding(
          padding: const EdgeInsets.only(left: 16),
          child: Row(
            children: [
              Image.asset('assets/logo_etc.png',
                  height: 32, fit: BoxFit.contain),
              const SizedBox(width: 6),
              const Text(
                'S4TRACK',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w900,
                  color: _primaryBlue,
                  letterSpacing: 2,
                ),
              ),
            ],
          ),
        ),
        title: const Text(
          'Tableau de Bord',
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.bold,
            color: Color(0xFF1A1F36),
          ),
        ),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.bar_chart_rounded, color: _primaryBlue),
            tooltip: 'Analytics',
            onPressed: () => context.push('/analytics'),
          ),
          IconButton(
            icon: const Icon(Icons.logout_rounded, color: Color(0xFFDC2626)),
            tooltip: 'Déconnexion',
            onPressed: () async {
              await ref.read(authProvider.notifier).logout();
              if (context.mounted) context.go('/');
            },
          ),
        ],
      ),

      // ── Body ──────────────────────────────────────────────────────────────
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(dashboardKpiProvider);
        },
        color: _primaryBlue,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.fromLTRB(
            Responsive.horizontalPadding(context),
            16,
            Responsive.horizontalPadding(context),
            24,
          ),
          child: Responsive.constrain(context, child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── Accès Rapide ─────────────────────────────────────────────
              const Text(
                'ACCÈS RAPIDE',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF475569),
                  letterSpacing: 1.2,
                ),
              ),
              const SizedBox(height: 12),
              LayoutBuilder(
                builder: (context, constraints) {
                  final isWide = constraints.maxWidth > 500;
                  final cards = [
                    Expanded(
                      child: _QuickAccessCard(
                        label: 'Catalogue\nCommandes',
                        icon: Icons.shopping_cart_outlined,
                        iconBg: const Color(0xFFEFF6FF),
                        iconColor: _primaryBlue,
                        onTap: () => context.push('/orders'),
                      ),
                    ),
                    SizedBox(width: isWide ? 16 : 12),
                    Expanded(
                      child: _QuickAccessCard(
                        label: 'Modèles',
                        icon: Icons.checkroom_rounded,
                        iconBg: const Color(0xFFF3E8FF),
                        iconColor: _purple,
                        onTap: () => context.push('/products'),
                      ),
                    ),
                    if (isWide) ...[
                      const SizedBox(width: 16),
                      Expanded(
                        child: _QuickAccessCard(
                          label: 'Clients',
                          icon: Icons.people_rounded,
                          iconBg: const Color(0xFFFFF3E0),
                          iconColor: _amber,
                          onTap: () => context.push('/clients'),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: _QuickAccessCard(
                          label: 'Analyse\nGlobale',
                          icon: Icons.bar_chart_rounded,
                          iconBg: const Color(0xFFE8F5E9),
                          iconColor: const Color(0xFF2E7D32),
                          onTap: () => context.push('/analytics'),
                        ),
                      ),
                    ],
                  ];
                  return Row(children: cards);
                },
              ),
              const SizedBox(height: 24),

              // ── KPIs Globaux ─────────────────────────────────────────────
              const Text(
                'KPIS GLOBAUX',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF475569),
                  letterSpacing: 1.2,
                ),
              ),
              const SizedBox(height: 12),
              kpiAsync.when(
                loading: () => _buildKpiSkeleton(),
                error: (e, _) => _buildKpiError(e.toString()),
                data: (kpi) => _buildKpiGrid(kpi),
              ),
              const SizedBox(height: 24),

              // ── Production & Alertes ─────────────────────────────────────
              LayoutBuilder(
                builder: (context, constraints) {
                  final isWide = constraints.maxWidth > 800;
                  final productionWidget = _buildProductionChart();
                  final alertesWidget = _buildAlertsBlock(context, alertsAsync);
                  
                  if (isWide) {
                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(flex: 6, child: productionWidget),
                        const SizedBox(width: 20),
                        Expanded(flex: 3, child: alertesWidget),
                      ],
                    );
                  } else {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        productionWidget,
                        const SizedBox(height: 20),
                        alertesWidget,
                      ],
                    );
                  }
                },
              ),
            ],
          )),
        ),
      ),

    );
  }

  // ── Widgets internes ────────────────────────────────────────────────────────

  Widget _buildProductionChart() {
    return Container(
      height: 360,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE4E9FC), width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.trending_up, color: _primaryBlue, size: 22),
              SizedBox(width: 8),
              Text(
                'Production mensuelle',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: Color(0xFF1A1F36)),
              ),
            ],
          ),
          const SizedBox(height: 30),
          Expanded(
            child: LineChart(
              LineChartData(
                gridData: FlGridData(
                  show: true,
                  drawVerticalLine: false,
                  horizontalInterval: 800,
                  getDrawingHorizontalLine: (value) {
                    return const FlLine(color: Color(0xFFF1F5F9), strokeWidth: 1, dashArray: [4, 4]);
                  },
                ),
                titlesData: FlTitlesData(
                  show: true,
                  rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 42,
                      interval: 800,
                      getTitlesWidget: (value, meta) {
                        return Text(value.toInt().toString(), style: const TextStyle(color: Color(0xFF5A637A), fontSize: 13));
                      },
                    ),
                  ),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      interval: 1,
                      getTitlesWidget: (value, meta) {
                        const months = ['Jan', 'Fév', 'Mar', 'Avr', 'Mai', 'Juin', 'Juil'];
                        if (value >= 0 && value < months.length) {
                          return Padding(
                            padding: const EdgeInsets.only(top: 10),
                            child: Text(months[value.toInt()], style: const TextStyle(color: Color(0xFF5A637A), fontSize: 13)),
                          );
                        }
                        return const Text('');
                      },
                    ),
                  ),
                ),
                borderData: FlBorderData(show: false),
                minX: 0,
                maxX: 6,
                minY: 0,
                maxY: 3200,
                lineBarsData: [
                  LineChartBarData(
                    spots: const [
                      FlSpot(0, 1200),
                      FlSpot(1, 1800),
                      FlSpot(2, 2400),
                      FlSpot(3, 2100),
                      FlSpot(4, 2800),
                      FlSpot(5, 3200),
                      FlSpot(6, 2900),
                    ],
                    isCurved: true,
                    color: _primaryBlue,
                    barWidth: 3,
                    isStrokeCapRound: true,
                    dotData: const FlDotData(show: true),
                    belowBarData: BarAreaData(show: false),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAlertsBlock(BuildContext context, AsyncValue<List<Product>> alertsAsync) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE4E9FC), width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Alertes récentes',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: Color(0xFF1A1F36)),
          ),
          const SizedBox(height: 16),
          _mockAlertItem(color: _amber, text: 'Écart de coût +12% sur modèle TK-2024-A'),
          const SizedBox(height: 12),
          _mockAlertItem(color: _red, text: 'Stock tissu jersey < seuil minimum'),
          const SizedBox(height: 12),
          _mockAlertItem(color: _primaryBlue, text: "Qualité: 3 lots en attente d'inspection"),
          const SizedBox(height: 12),
          _mockAlertItem(color: _amber, text: 'Livraison retardée — commande CMD-0892'),
        ],
      ),
    );
  }

  Widget _mockAlertItem({required Color color, required String text}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: const Color(0xFFF9FAFB),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 4.0),
            child: CircleAvatar(radius: 3.5, backgroundColor: color),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(fontSize: 14, color: Color(0xFF334155), height: 1.4),
            ),
          ),
        ],
      ),
    );
  }

  // ── Grille KPI ──────────────────────────────────────────────────────────────
  Widget _buildKpiGrid(DashboardKpi kpi) {
    final revenuStr = kpi.revenuTotalK >= 1000
        ? '${(kpi.revenuTotalK / 1000).toStringAsFixed(0)}M€'
        : '${kpi.revenuTotalK.toStringAsFixed(0)}k€';

    return GridView.count(
      crossAxisCount: Responsive.kpiColumns(context),
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisSpacing: Responsive.isWide(context) ? 16 : 12,
      mainAxisSpacing: Responsive.isWide(context) ? 16 : 12,
      childAspectRatio: Responsive.kpiAspectRatio(context),
      children: [
        _KpiCard(
          value: _formatNumber(kpi.totalProduits),
          label: 'Total Produits',
          icon: Icons.receipt_long_outlined,
          iconColor: _primaryBlue,
          badge: '+4%',
          badgeColor: _primaryBlue,
        ),
        _KpiCard(
          value: _formatNumber(kpi.modelesActifs),
          label: 'Modèles Actifs',
          icon: Icons.checkroom_outlined,
          iconColor: _purple,
          badge: 'Actif',
          badgeColor: _purple,
          badgeIsText: true,
        ),
        _KpiCard(
          value: revenuStr,
          label: 'Revenu Total',
          icon: Icons.euro_rounded,
          iconColor: _primaryBlue,
          badge: '+12%',
          badgeColor: _primaryBlue,
        ),
        _KpiCard(
          value: '${kpi.tauxAlerte.toStringAsFixed(1)}%',
          label: 'Taux d\'Alerte',
          icon: Icons.warning_amber_rounded,
          iconColor: _amber,
          badge: _getAlertLevel(kpi.tauxAlerte),
          badgeColor: _red,
          badgeIsText: true,
        ),
      ],
    );
  }

  String _getAlertLevel(double rate) {
    if (rate < 10) return 'Faible';
    if (rate < 30) return 'Modéré';
    return 'Haute';
  }

  String _formatNumber(int n) {
    if (n >= 1000000) return '${(n / 1000000).toStringAsFixed(1)}M';
    if (n >= 1000) {
      final s = n.toString();
      // Insert comma separator
      final buf = StringBuffer();
      for (int i = 0; i < s.length; i++) {
        if (i > 0 && (s.length - i) % 3 == 0) buf.write(',');
        buf.write(s[i]);
      }
      return buf.toString();
    }
    return n.toString();
  }

  Widget _buildKpiSkeleton() {
    return GridView.count(
      crossAxisCount: Responsive.kpiColumns(context),
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisSpacing: Responsive.isWide(context) ? 16 : 12,
      mainAxisSpacing: Responsive.isWide(context) ? 16 : 12,
      childAspectRatio: Responsive.kpiAspectRatio(context),
      children: List.generate(
        4,
        (_) => Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
          ),
          child: const Center(
            child: SizedBox(
              width: 24,
              height: 24,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: _primaryBlue,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildKpiError(String msg) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFFEF2F2),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          const Icon(Icons.error_outline, color: _red, size: 22),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'Erreur de chargement des KPIs: $msg',
              style: const TextStyle(color: _red, fontSize: 14),
            ),
          ),
        ],
      ),
    );
  }

}

// ─────────────────────────────────────────────────────────────────────────────
// Widget : Carte Accès Rapide
// ─────────────────────────────────────────────────────────────────────────────
class _QuickAccessCard extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color iconBg;
  final Color iconColor;
  final VoidCallback onTap;

  const _QuickAccessCard({
    required this.label,
    required this.icon,
    required this.iconBg,
    required this.iconColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withAlpha(12),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 54,
              height: 54,
              decoration: BoxDecoration(
                color: iconBg,
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: iconColor, size: 28),
            ),
            const SizedBox(height: 12),
            Text(
              label,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: iconColor,
                height: 1.3,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Widget : Carte KPI
// ─────────────────────────────────────────────────────────────────────────────
class _KpiCard extends StatelessWidget {
  final String value;
  final String label;
  final IconData icon;
  final Color iconColor;
  final String badge;
  final Color badgeColor;
  final bool badgeIsText;

  const _KpiCard({
    required this.value,
    required this.label,
    required this.icon,
    required this.iconColor,
    required this.badge,
    required this.badgeColor,
    this.badgeIsText = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha(10),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: iconColor.withAlpha(20),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(icon, color: iconColor, size: 20),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 7, vertical: 3),
                decoration: BoxDecoration(
                  color: badgeColor.withAlpha(20),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  badge,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: badgeColor,
                  ),
                ),
              ),
            ],
          ),
          const Spacer(),
          Text(
            value,
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w900,
              color: Color(0xFF1A1F36),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: const TextStyle(
              fontSize: 13,
              color: Color(0xFF475569),
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}