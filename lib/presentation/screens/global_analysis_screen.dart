import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:go_router/go_router.dart';
import '../../core/constants/app_colors.dart';
import '../../core/utils/responsive.dart';

class GlobalAnalysisScreen extends StatelessWidget {
  const GlobalAnalysisScreen({super.key});

  // Static mock data — replace with analyticsProvider call when backend ready
  static const _variances = [
    {'name': 'T-Shirt Coton Bio', 'variance': '+12%', 'reason': 'Hausse matière', 'bad': true},
    {'name': 'Pantalon Jeans', 'variance': '+5%', 'reason': 'Retouches couture', 'bad': true},
    {'name': 'Veste Hiver', 'variance': '-2%', 'reason': 'Optimisation OK', 'bad': false},
  ];

  @override
  Widget build(BuildContext context) {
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
                Text('Analyse Globale', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF1A1F36))),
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
      body: SingleChildScrollView(
        padding: EdgeInsets.all(Responsive.horizontalPadding(context)),
        child: Responsive.constrain(context, child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildHeader(),
            const SizedBox(height: 20),
            _buildProfitabilityCard(),
            const SizedBox(height: 20),
            _buildSectionTitle('🔍 Analyse des Écarts (Top Produits)'),
            const SizedBox(height: 12),
            _buildVarianceList(),
            const SizedBox(height: 20),
            _buildSectionTitle('📊 Visualisations'),
            const SizedBox(height: 12),
            LayoutBuilder(
              builder: (context, constraints) {
                if (constraints.maxWidth > 600) {
                  return Row(
                    children: [
                      Expanded(child: _buildBarChartCard()),
                      const SizedBox(width: 16),
                      Expanded(child: _buildPieChartCard()),
                    ],
                  );
                }
                return Row(
                  children: [
                    Expanded(child: _buildBarChartCard()),
                    const SizedBox(width: 12),
                    Expanded(child: _buildPieChartCard()),
                  ],
                );
              },
            ),
            const SizedBox(height: 12),
            _buildLineChartCard(),
            const SizedBox(height: 20),
            _buildRecommendationsCard(),
          ],
        )),
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [AppColors.phaseFinition, AppColors.phaseFinition.withAlpha(180)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
      ),
      child: const Row(
        children: [
          Icon(Icons.auto_graph, color: Colors.white, size: 40),
          SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Rapport de Performance',
                    style: TextStyle(
                        color: Colors.white,
                        fontSize: 19,
                        fontWeight: FontWeight.bold)),
                Text('Analyse de février 2026',
                    style: TextStyle(color: Colors.white70, fontSize: 14)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProfitabilityCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            const Text('Rentabilité Globale',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            const Divider(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _metric('Budget', '150 k€', AppColors.info),
                _metric('Réel', '162 k€', AppColors.warning),
                _metric('Écart', '+8%', AppColors.danger),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _metric(String label, String value, Color color) {
    return Column(
      children: [
        Text(value,
            style: TextStyle(
                fontSize: 22, fontWeight: FontWeight.bold, color: color)),
        Text(label, style: const TextStyle(color: Colors.grey, fontSize: 14)),
      ],
    );
  }

  Widget _buildVarianceList() {
    return Column(
      children: _variances.map((p) {
        final isBad = p['bad'] as bool;
        return Card(
          child: ListTile(
            leading: CircleAvatar(
              backgroundColor:
                  isBad ? AppColors.dangerSurface : AppColors.successSurface,
              child: Icon(
                isBad ? Icons.trending_up : Icons.trending_down,
                color: isBad ? AppColors.danger : AppColors.success,
                size: 20,
              ),
            ),
            title: Text(p['name'] as String,
                style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
            subtitle: Text('Cause: ${p['reason']}',
                style: const TextStyle(fontSize: 13)),
            trailing: Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: isBad ? AppColors.dangerSurface : AppColors.successSurface,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                p['variance'] as String,
                style: TextStyle(
                    color: isBad ? AppColors.danger : AppColors.success,
                    fontWeight: FontWeight.bold,
                    fontSize: 14),
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  // ── Bar chart (fl_chart) ───────────────────────────────────────────────────
  Widget _buildBarChartCard() {
    final data = [0.4, 0.6, 0.3, 0.8];
    final labels = ['9h', '11h', '13h', '15h'];

    return Container(
      height: 180,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(color: Colors.grey.shade200, blurRadius: 4)
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Ventes par valeur',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          Expanded(
            child: BarChart(
              BarChartData(
                alignment: BarChartAlignment.spaceAround,
                maxY: 1.0,
                barGroups: data.asMap().entries.map((e) {
                  return BarChartGroupData(
                    x: e.key,
                    barRods: [
                      BarChartRodData(
                        toY: e.value,
                        color: AppColors.info,
                        width: 16,
                        borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(4)),
                      ),
                    ],
                  );
                }).toList(),
                titlesData: FlTitlesData(
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      getTitlesWidget: (v, _) => Text(
                        labels[v.toInt()],
                        style: const TextStyle(fontSize: 11),
                      ),
                    ),
                  ),
                  leftTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false)),
                  topTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false)),
                  rightTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false)),
                ),
                gridData: const FlGridData(show: false),
                borderData: FlBorderData(show: false),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ── Pie chart (fl_chart) ───────────────────────────────────────────────────
  Widget _buildPieChartCard() {
    return Container(
      height: 180,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: Colors.grey.shade200, blurRadius: 4)],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Répartition',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
          const SizedBox(height: 4),
          Expanded(
            child: PieChart(
              PieChartData(
                sections: [
                  PieChartSectionData(
                      value: 60,
                      title: '60%',
                      color: AppColors.success,
                      radius: 50,
                      titleStyle: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: Colors.white)),
                  PieChartSectionData(
                      value: 40,
                      title: '40%',
                      color: AppColors.warning,
                      radius: 50,
                      titleStyle: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: Colors.white)),
                ],
                sectionsSpace: 2,
                centerSpaceRadius: 20,
              ),
            ),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _legend(AppColors.success, 'Cash'),
              const SizedBox(width: 12),
              _legend(AppColors.warning, 'Crédit'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _legend(Color color, String label) {
    return Row(
      children: [
        Container(
            width: 8,
            height: 8,
            decoration:
                BoxDecoration(color: color, shape: BoxShape.circle)),
        const SizedBox(width: 4),
        Text(label, style: const TextStyle(fontSize: 11)),
      ],
    );
  }

  // ── Line chart (fl_chart) ──────────────────────────────────────────────────
  Widget _buildLineChartCard() {
    return Container(
      height: 120,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: Colors.grey.shade200, blurRadius: 4)],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Top Ventes (Mois)',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
          const SizedBox(height: 4),
          Expanded(
            child: LineChart(
              LineChartData(
                lineBarsData: [
                  LineChartBarData(
                    spots: const [
                      FlSpot(0, 3), FlSpot(1, 5), FlSpot(2, 2),
                      FlSpot(3, 7), FlSpot(4, 4), FlSpot(5, 8),
                    ],
                    isCurved: true,
                    color: AppColors.info,
                    barWidth: 2,
                    dotData: const FlDotData(show: false),
                    belowBarData: BarAreaData(
                        show: true,
                        color: AppColors.info.withAlpha(30)),
                  ),
                  LineChartBarData(
                    spots: const [
                      FlSpot(0, 1), FlSpot(1, 3), FlSpot(2, 4),
                      FlSpot(3, 5), FlSpot(4, 3), FlSpot(5, 6),
                    ],
                    isCurved: true,
                    color: AppColors.primary,
                    barWidth: 2,
                    dotData: const FlDotData(show: false),
                    belowBarData: BarAreaData(
                        show: true,
                        color: AppColors.primary.withAlpha(30)),
                  ),
                ],
                titlesData: const FlTitlesData(
                  bottomTitles: AxisTitles(
                      sideTitles: SideTitles(showTitles: false)),
                  leftTitles: AxisTitles(
                      sideTitles: SideTitles(showTitles: false)),
                  topTitles: AxisTitles(
                      sideTitles: SideTitles(showTitles: false)),
                  rightTitles: AxisTitles(
                      sideTitles: SideTitles(showTitles: false)),
                ),
                gridData: const FlGridData(show: false),
                borderData: FlBorderData(show: false),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRecommendationsCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.infoSurface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.info.withAlpha(80)),
      ),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.lightbulb_outline_rounded, color: AppColors.info),
              SizedBox(width: 8),
              Text("Pistes d'Amélioration",
                  style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                      color: AppColors.info)),
            ],
          ),
          SizedBox(height: 12),
          Text(
            "1. Négociation Fournisseur : Le coût du coton a augmenté de 5%. "
            "Lancer un appel d'offres pour diversifier les sources d'approvisionnement.\n\n"
            "2. Formation Qualité : Les retouches sur le 'Pantalon Jeans' sont fréquentes "
            "au poste de montage. Une formation flash est recommandée pour l'équipe B.",
            style: TextStyle(height: 1.5, fontSize: 14),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Text(title,
        style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold));
  }
}
