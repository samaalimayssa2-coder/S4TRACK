import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/utils/pdf_generator.dart';
import '../../domain/entities.dart';
import '../providers/product_provider.dart';

class ProductDetailScreen extends ConsumerStatefulWidget {
  final String productId;
  const ProductDetailScreen({super.key, required this.productId});

  @override
  ConsumerState<ProductDetailScreen> createState() => _ProductDetailScreenState();
}

class _ProductDetailScreenState extends ConsumerState<ProductDetailScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 8, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final productAsync = ref.watch(productDetailProvider(widget.productId));

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.white,
        title: productAsync.when(
          data: (product) => Row(
            children: [
              Image.asset('assets/logo_etc.png', height: 28, fit: BoxFit.contain),
              const SizedBox(width: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('S4TRACK', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w900, color: Color(0xFF2351BE), letterSpacing: 1.5)),
                  Text(product.code, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Color(0xFF1A1F36))),
                ],
              ),
            ],
          ),
          loading: () => const Text('Chargement...'),
          error: (_, __) => const Text('Erreur'),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded),
          tooltip: 'Retour',
          onPressed: () {
            if (context.canPop()) {
              context.pop();
            } else {
              context.go('/products');
            }
          },
        ),
        actions: [
          _buildPdfAction(productAsync),
          IconButton(
            icon: const Icon(Icons.timeline),
            onPressed: () => context.push('/products/${widget.productId}/timeline'),
            tooltip: 'Voir Timeline',
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          isScrollable: true,
          tabs: const [
            Tab(text: 'Infos'),
            Tab(text: 'Coûts & Rentabilité'),
            Tab(text: 'Nomenclature (BOM)'),
            Tab(text: 'Gammes'),
            Tab(text: 'Production (OF)'),
            Tab(text: 'Qualité'),
            Tab(text: 'Stocks'),
            Tab(text: 'Commandes'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildInfoTab(productAsync),
          _buildCostTab(productAsync),
          _buildBOMTab(),
          _buildRoutingTab(),
          _buildProductionTab(),
          _buildQualityTab(),
          _buildStockTab(),
          _buildSalesTab(),
        ],
      ),
    );
  }

  Widget _buildPdfAction(AsyncValue<Product> productAsync) {
    return productAsync.when(
      data: (product) => IconButton(
        icon: const Icon(Icons.picture_as_pdf_outlined),
        tooltip: 'Exporter PDF',
        onPressed: () async {
          final bom = await ref.read(bomProvider(widget.productId).future);
          final routing = await ref.read(routingProvider(widget.productId).future);
          if (!context.mounted) return;
          await PdfGenerator.generateProductPDF(
            product: product,
            bom: bom,
            routing: routing,
          );
        },
      ),
      loading: () => const IconButton(icon: Icon(Icons.hourglass_empty), onPressed: null),
      error: (_, __) => const SizedBox.shrink(),
    );
  }

  // --- TABS ---

  Widget _buildInfoTab(AsyncValue<Product> productAsync) {
    return productAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('Erreur: $e')),
      data: (product) => SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _sectionHeader('Informations Générales'),
            _infoRow('Code', product.code),
            _infoRow('Description', product.description),
            _infoRow('Phase actuelle', product.phase),
            _infoRow('Statut', product.status),
            const SizedBox(height: 20),
            _sectionHeader('Spécifications Techniques'),
            _infoRow('Matière Principale', 'Coton Peigné 100%'),
            _infoRow('Poids/m²', '180g'),
            _infoRow('Type de Maille', 'Jersey'),
          ],
        ),
      ),
    );
  }

  Widget _buildCostTab(AsyncValue<Product> productAsync) {
    return productAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('Erreur: $e')),
      data: (product) {
        final ca = product.costAnalysis;
        if (ca == null) return const Center(child: Text('Pas de données de coût'));
        return SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildMetricCard('Coût Total Réel', '${ca.totalRealCost.toStringAsFixed(2)} €', 
                ca.variance > 0 ? Colors.red : Colors.green),
              const SizedBox(height: 16),
              _sectionHeader('Comparaison Théorique vs Réel'),
              _costComparisonRow('Total', ca.totalTheoreticalCost, ca.totalRealCost),
              const Divider(),
              _costComparisonRow('Matières', 4.50, ca.totalRealCost * 0.45),
              _costComparisonRow('Main d\'œuvre', 3.20, ca.totalRealCost * 0.35),
              _costComparisonRow('Frais Généraux', 1.20, ca.totalRealCost * 0.20),
            ],
          ),
        );
      },
    );
  }

  Widget _buildBOMTab() {
    final bomAsync = ref.watch(bomProvider(widget.productId));
    return bomAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('Erreur: $e')),
      data: (items) => ListView.builder(
        itemCount: items.length,
        itemBuilder: (context, index) {
          final item = items[index];
          return ListTile(
            leading: const Icon(Icons.inventory_2),
            title: Text(item.componentCode),
            subtitle: Text('Quantité: ${item.quantity} ${item.unit}'),
            trailing: Text('${item.theoreticalCost.toStringAsFixed(2)} €/u'),
          );
        },
      ),
    );
  }

  Widget _buildRoutingTab() {
    final routingAsync = ref.watch(routingProvider(widget.productId));
    return routingAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('Erreur: $e')),
      data: (steps) => ListView.builder(
        itemCount: steps.length,
        itemBuilder: (context, index) {
          final step = steps[index];
          return ListTile(
            leading: CircleAvatar(child: Text((index + 1).toString())),
            title: Text(step.description),
            subtitle: Text('${step.workCenter} - ${step.theoreticalTime} min'),
          );
        },
      ),
    );
  }

  Widget _buildProductionTab() {
     final ordersAsync = ref.watch(productionOrdersProvider(widget.productId));
     return ordersAsync.when(
       loading: () => const Center(child: CircularProgressIndicator()),
       error: (e, _) => Center(child: Text('Erreur: $e')),
       data: (orders) => ListView.builder(
         itemCount: orders.length,
         itemBuilder: (context, index) {
           final order = orders[index];
           return ListTile(
             title: Text(order.id),
             subtitle: Text('Produit: ${order.producedQuantity} / Prov: ${order.plannedQuantity}'),
             trailing: Text(order.status),
           );
         },
       ),
     );
  }

  Widget _buildQualityTab() {
    final qualityAsync = ref.watch(qualityInspectionsProvider(widget.productId));
    return qualityAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('Erreur: $e')),
      data: (inspections) => ListView.builder(
        itemCount: inspections.length,
        itemBuilder: (context, index) {
          final insp = inspections[index];
          final isOK = insp.result == 'Pass' || insp.result == 'Conforme';
          return ListTile(
            leading: Icon(isOK ? Icons.check_circle : Icons.warning, 
              color: isOK ? Colors.green : Colors.orange),
            title: Text('Inspection ${insp.id}'),
            subtitle: Text('${insp.date.toIso8601String().substring(0, 10)} - OF: ${insp.orderId}'),
            trailing: Text(insp.result, style: TextStyle(color: isOK ? Colors.green : Colors.red, fontWeight: FontWeight.bold)),
          );
        },
      ),
    );
  }

  Widget _buildStockTab() {
    final stockAsync = ref.watch(stockMovementsProvider(widget.productId));
    return stockAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('Erreur: $e')),
      data: (movements) => ListView.builder(
        itemCount: movements.length,
        itemBuilder: (context, index) {
          final move = movements[index];
          final isIN = move.type == 'Entrée' || move.type == 'Inbound';
          return ListTile(
            leading: Icon(isIN ? Icons.arrow_downward : Icons.arrow_upward, 
              color: isIN ? Colors.blue : Colors.orange),
            title: Text('${move.type} - ${move.quantity} unités'),
            subtitle: Text('Emplacement: ${move.location}'),
            trailing: Text(move.date.toIso8601String().substring(0, 10)),
          );
        },
      ),
    );
  }

  Widget _buildSalesTab() {
    final salesAsync = ref.watch(productSalesProvider(widget.productId));
    return salesAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('Erreur: $e')),
      data: (orders) => ListView.builder(
        itemCount: orders.length,
        itemBuilder: (context, index) {
          final order = orders[index];
          return ListTile(
            title: Text(order.id),
            subtitle: Text('Client: ${order.customerName}'),
            trailing: Text('${order.totalAmount.toStringAsFixed(2)} €'),
          );
        },
      ),
    );
  }

  // --- HELPERS ---

  Widget _sectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Text(title, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.bold, color: Colors.blue)),
    );
  }

  Widget _infoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(width: 120, child: Text('$label:', style: const TextStyle(fontWeight: FontWeight.bold))),
          Expanded(child: Text(value)),
        ],
      ),
    );
  }

  Widget _costComparisonRow(String label, double theoretical, double real) {
    final variance = real - theoretical;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Row(
        children: [
          Expanded(child: Text(label)),
          const Spacer(),
          Text('${theoretical.toStringAsFixed(2)} €', style: const TextStyle(color: Colors.grey)),
          const SizedBox(width: 16),
          Text('${real.toStringAsFixed(2)} €', style: const TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(width: 16),
          Container(
            width: 80,
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: variance <= 0 ? Colors.green.shade50 : Colors.red.shade50,
              borderRadius: BorderRadius.circular(4),
            ),
            child: Text(
              '${variance > 0 ? '+' : ''}${variance.toStringAsFixed(2)} €',
              style: TextStyle(color: variance <= 0 ? Colors.green.shade800 : Colors.red.shade800, fontWeight: FontWeight.bold, fontSize: 14),
              textAlign: TextAlign.center,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMetricCard(String label, String value, Color color) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label, style: const TextStyle(fontSize: 17)),
            Text(value, style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: color)),
          ],
        ),
      ),
    );
  }
}