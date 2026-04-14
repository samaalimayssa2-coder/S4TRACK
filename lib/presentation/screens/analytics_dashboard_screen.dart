import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:go_router/go_router.dart';
import '../providers/analytics_provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/utils/responsive.dart';

class AnalyticsDashboardScreen extends ConsumerWidget {
  const AnalyticsDashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dataAsync = ref.watch(analyticsDataProvider);

    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      appBar: AppBar(
        title: Row(
          children: [
            Image.asset('assets/logo_etc.png', height: 32, fit: BoxFit.contain),
            const SizedBox(width: 8),
            const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('S4TRACK', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w900, color: Color(0xFF2351BE), letterSpacing: 1.5)),
                Text('Analytics SAP', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF1A1F36))),
              ],
            ),
          ],
        ),
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF1A1F36),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Color(0xFF2351BE)),
          tooltip: 'Retour',
          onPressed: () {
            if (context.canPop()) {
              context.pop();
            } else {
              context.go('/dashboard');
            }
          },
        ),
      ),
      body: dataAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Erreur: $e')),
        data: (data) {
          final hPad = Responsive.horizontalPadding(context);
          return SingleChildScrollView(
            padding: EdgeInsets.all(hPad),
            child: Responsive.constrain(context, child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildKpiGrid(context, data),
                const SizedBox(height: 24),
                _buildSectionTitle('Coût Moyen par Phase de Production'),
                const SizedBox(height: 12),
                _buildBarChart(data),
                const SizedBox(height: 24),
                _buildSectionTitle('Répartition par Phase'),
                const SizedBox(height: 12),
                _buildPieChart(data),
                const SizedBox(height: 24),
                _buildSectionTitle('Tendances Récentes'),
                const SizedBox(height: 12),
                _buildTrends(data),
              ],
            )),
          );
        },
      ),
    );
  }

  // ── KPI Grid ───────────────────────────────────────────────────────────────
  Widget _buildKpiGrid(BuildContext context, Map<String, dynamic> data) {
    return GridView.count(
      crossAxisCount: Responsive.kpiColumns(context),
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisSpacing: Responsive.isWide(context) ? 16 : 12,
      mainAxisSpacing: Responsive.isWide(context) ? 16 : 12,
      childAspectRatio: Responsive.isDesktop(context) ? 2.4 : 1.6,
      children: [
        _kpiCard('Total Produits', '${data['totalProducts']}',
            Icons.inventory_2_outlined, AppColors.info),
        _kpiCard('Total Commandes', '${data['totalOrders']}',
            Icons.shopping_cart_outlined, AppColors.phaseFinition),
        _kpiCard(
            'Revenu Total',
            '${(data['totalRevenue'] as double).toStringAsFixed(0)} €',
            Icons.euro_rounded,
            AppColors.primary),
        _kpiCard('Commandes Actives', '${data['activeOrders']}',
            Icons.pending_actions_outlined, AppColors.warning),
      ],
    );
  }

  Widget _kpiCard(String label, String value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border(left: BorderSide(color: color, width: 4)),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withAlpha(8),
              blurRadius: 6,
              offset: const Offset(0, 2))
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Icon(icon, color: color, size: 24),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  value,
                  style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: color),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  label,
                  style: const TextStyle(fontSize: 12, color: Colors.grey),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ── Bar Chart ──────────────────────────────────────────────────────────────
  Widget _buildBarChart(Map<String, dynamic> data) {
    final costByPhase = data['costByPhase'] as Map<String, double>;
    final phases = costByPhase.keys.toList();
    final colors = [
      AppColors.info,
      AppColors.primary,
      AppColors.phaseFinition,
      AppColors.warning,
    ];

    return Container(
      height: 220,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withAlpha(8),
              blurRadius: 6,
              offset: const Offset(0, 2))
        ],
      ),
      child: BarChart(
        BarChartData(
          alignment: BarChartAlignment.spaceAround,
          maxY: (costByPhase.values.reduce((a, b) => a > b ? a : b) * 1.3),
          barGroups: phases.asMap().entries.map((e) {
            return BarChartGroupData(
              x: e.key,
              barRods: [
                BarChartRodData(
                  toY: costByPhase[e.value] ?? 0,
                  color: colors[e.key % colors.length],
                  width: 28,
                  borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(6)),
                ),
              ],
            );
          }).toList(),
          titlesData: FlTitlesData(
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                getTitlesWidget: (v, _) {
                  final idx = v.toInt();
                  if (idx < 0 || idx >= phases.length) {
                    return const SizedBox.shrink();
                  }
                  return Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      phases[idx].split(' ').first,
                      style: const TextStyle(fontSize: 12),
                    ),
                  );
                },
              ),
            ),
            leftTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 44,
                getTitlesWidget: (v, _) => Text(
                  '${v.toStringAsFixed(0)}€',
                  style: const TextStyle(fontSize: 11, color: Colors.grey),
                ),
              ),
            ),
            topTitles:
                const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            rightTitles:
                const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          ),
          gridData:
              FlGridData(show: true, drawVerticalLine: false),
          borderData: FlBorderData(show: false),
        ),
      ),
    );
  }

  // ── Pie Chart ──────────────────────────────────────────────────────────────
  Widget _buildPieChart(Map<String, dynamic> data) {
    final phaseCounts = data['phaseCounts'] as Map<String, int>;
    if (phaseCounts.isEmpty) return const SizedBox.shrink();

    final total = phaseCounts.values.fold(0, (a, b) => a + b);
    final entries = phaseCounts.entries.toList();
    final colors = AppColors.chartColors;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withAlpha(8),
              blurRadius: 6,
              offset: const Offset(0, 2))
        ],
      ),
      child: Row(
        children: [
          SizedBox(
            height: 160,
            width: 160,
            child: PieChart(
              PieChartData(
                sections: entries.asMap().entries.map((e) {
                  final pct = e.value.value / total * 100;
                  return PieChartSectionData(
                    value: e.value.value.toDouble(),
                    title: '${pct.toStringAsFixed(0)}%',
                    color: colors[e.key % colors.length],
                    radius: 60,
                    titleStyle: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: Colors.white),
                  );
                }).toList(),
                sectionsSpace: 2,
                centerSpaceRadius: 30,
              ),
            ),
          ),
          const SizedBox(width: 20),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: entries.asMap().entries.map((e) {
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    children: [
                      Container(
                        width: 12,
                        height: 12,
                        decoration: BoxDecoration(
                          color: colors[e.key % colors.length],
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(e.value.key,
                            style: const TextStyle(fontSize: 14)),
                      ),
                      Text('${e.value.value}',
                          style: const TextStyle(
                              fontSize: 14, fontWeight: FontWeight.bold)),
                    ],
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }

  // ── Trends section ─────────────────────────────────────────────────────────
  Widget _buildTrends(Map<String, dynamic> data) {
    final topVariances =
        data['topVariances'] as List<Map<String, dynamic>>;
    if (topVariances.isEmpty) {
      return const Text('Aucune tendance disponible',
          style: TextStyle(color: Colors.grey));
    }

    return Column(
      children: topVariances.map((item) {
        final variance = item['variance'] as double;
        final pct = item['variancePct'] as String;
        final product = item['product'];
        final isBad = variance > 0;

        return Container(
          margin: const EdgeInsets.only(bottom: 8),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: const Color(0xFFE0E0E0)),
          ),
          child: Row(
            children: [
              Icon(
                isBad ? Icons.trending_up : Icons.trending_down,
                color: isBad ? AppColors.danger : AppColors.success,
              ),
              const SizedBox(width: 12),
              Expanded(
                  child: Text(product.description,
                      style: const TextStyle(
                          fontSize: 14, fontWeight: FontWeight.w500))),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: isBad
                      ? AppColors.dangerSurface
                      : AppColors.successSurface,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  '${isBad ? '+' : ''}$pct%',
                  style: TextStyle(
                      color: isBad ? AppColors.danger : AppColors.success,
                      fontSize: 14,
                      fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Text(title,
        style:
            const TextStyle(fontSize: 17, fontWeight: FontWeight.bold));
  }
}