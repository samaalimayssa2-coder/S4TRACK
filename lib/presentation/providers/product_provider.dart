import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/api_service.dart';
import '../../domain/entities.dart';
import '../../domain/production_models.dart';

// ── Shared service instance ───────────────────────────────────────────────────
final _apiServiceProvider = Provider<MockApiService>((ref) => MockApiService());

// ── Product list ──────────────────────────────────────────────────────────────
final productListProvider = FutureProvider<List<Product>>((ref) async {
  return ref.read(_apiServiceProvider).getProducts();
});

// ── Cost-alert products (variance > 0, sorted desc) ───────────────────────────
final productAlertsProvider = FutureProvider<List<Product>>((ref) async {
  final products = await ref.watch(productListProvider.future);
  final alerts = products
      .where((p) => p.costAnalysis != null && p.costAnalysis!.variance > 0)
      .toList()
    ..sort((a, b) =>
        b.costAnalysis!.variance.compareTo(a.costAnalysis!.variance));
  return alerts.take(5).toList();
});

// ── Single product detail ─────────────────────────────────────────────────────
final productDetailProvider =
    FutureProvider.family<Product, String>((ref, id) async {
  return ref.read(_apiServiceProvider).getProductDetails(id);
});

// ── BOM ───────────────────────────────────────────────────────────────────────
final bomProvider =
    FutureProvider.family<List<BOMItem>, String>((ref, id) async {
  return ref.read(_apiServiceProvider).getBOM(id);
});

// ── Routing ───────────────────────────────────────────────────────────────────
final routingProvider =
    FutureProvider.family<List<RoutingStep>, String>((ref, id) async {
  return ref.read(_apiServiceProvider).getRouting(id);
});

// ── Production orders ─────────────────────────────────────────────────────────
final productionOrdersProvider =
    FutureProvider.family<List<ProductionOrder>, String>((ref, id) async {
  return ref.read(_apiServiceProvider).getProductionOrders(id);
});

// ── Quality inspections ───────────────────────────────────────────────────────
final qualityInspectionsProvider =
    FutureProvider.family<List<QualityInspection>, String>((ref, id) async {
  return ref.read(_apiServiceProvider).getQualityInspections(id);
});

// ── Stock movements ───────────────────────────────────────────────────────────
final stockMovementsProvider =
    FutureProvider.family<List<StockMovement>, String>((ref, id) async {
  return ref.read(_apiServiceProvider).getStockMovements(id);
});

// ── Product versions ──────────────────────────────────────────────────────────
final productVersionsProvider =
    FutureProvider.family<List<ProductVersion>, String>((ref, id) async {
  return ref.read(_apiServiceProvider).getProductVersions(id);
});

// ── Sales orders for a specific product ───────────────────────────────────────
final productSalesProvider =
    FutureProvider.family<List<SalesOrder>, String>((ref, id) async {
  return ref.read(_apiServiceProvider).getSalesOrders(id);
});
