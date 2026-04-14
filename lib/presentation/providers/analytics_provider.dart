import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/api_service.dart';

final _apiServiceProvider = Provider<MockApiService>((ref) => MockApiService());

// ── Analytics data provider ────────────────────────────────────────────────────
final analyticsDataProvider = FutureProvider<Map<String, dynamic>>((ref) async {
  final api = ref.read(_apiServiceProvider);
  final products = await api.getProducts();
  final orders = await api.getAllSalesOrders();

  final totalRevenue =
      orders.fold<double>(0, (sum, o) => sum + o.totalAmount);
  final activeOrders =
      orders.where((o) => o.status == 'En cours').length;
  final avgMargin = orders.isEmpty
      ? 0.0
      : orders.fold<double>(0, (s, o) => s + o.margin) / orders.length;

  // Cost by phase — derived from product costAnalysis
  final costByPhase = <String, double>{
    'Développement': 0,
    'Production': 0,
    'Finition': 0,
    'Contrôle': 0,
  };
  for (final p in products) {
    if (p.costAnalysis != null) {
      final ca = p.costAnalysis!;
      costByPhase['Développement'] =
          (costByPhase['Développement'] ?? 0) + ca.theoreticalOverheadCost * 0.2;
      costByPhase['Production'] =
          (costByPhase['Production'] ?? 0) + ca.totalRealCost * 0.4;
      costByPhase['Finition'] =
          (costByPhase['Finition'] ?? 0) + ca.realLaborCost * 0.25;
      costByPhase['Contrôle'] =
          (costByPhase['Contrôle'] ?? 0) + ca.realOverheadCost * 0.15;
    }
  }

  // Phase distribution (count by phase)
  final phaseCounts = <String, int>{};
  for (final p in products) {
    phaseCounts[p.phase] = (phaseCounts[p.phase] ?? 0) + 1;
  }

  // Variance top list
  final variances = products
      .where((p) => p.costAnalysis != null)
      .map((p) => {
            'product': p,
            'variance': p.costAnalysis!.variance,
            'variancePct': p.costAnalysis!.totalTheoreticalCost > 0
                ? (p.costAnalysis!.variance /
                        p.costAnalysis!.totalTheoreticalCost *
                        100)
                    .toStringAsFixed(1)
                : '0.0',
          })
      .toList()
    ..sort((a, b) =>
        (b['variance'] as double).compareTo(a['variance'] as double));

  return {
    'totalProducts': products.length,
    'totalOrders': orders.length,
    'totalRevenue': totalRevenue,
    'activeOrders': activeOrders,
    'avgMargin': avgMargin,
    'costByPhase': costByPhase,
    'phaseCounts': phaseCounts,
    'topVariances': variances.take(5).toList(),
  };
});
