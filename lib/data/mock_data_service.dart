import '../domain/entities.dart';
import '../domain/production_models.dart';

class MockApiService {
  // Stockage local simulé
  List<Product> _products = [];
  List<SalesOrder> _salesOrders = [];
  Map<String, dynamic> _analyticsData = {};

  MockApiService() {
    _initializeData();
  }

  void _initializeData() {
    // ================ PRODUITS AVEC ALERTES ================
    _products = [
      // PRODUIT 1 - GROS ÉCART SUR MATIÈRE
      Product(
        id: 'P001',
        code: 'TSHIRT-BIO',
        sapCode: 'MAT-TS-001',
        description: 'T-Shirt Coton Bio',
        category: 'Vêtements',
        phase: 'Production',
        status: 'Actif',
        technicalSpecs: {
          'Poids': '150g',
          'Couleur': 'Blanc',
          'Taille': 'M',
          'Composition': '100% coton bio',
        },
        costAnalysis: CostAnalysis(
          productId: 'P001',
          theoreticalMaterialCost: 8.50,
          theoreticalLaborCost: 3.20,
          theoreticalOverheadCost: 2.80,
          realMaterialCost: 10.20,  // +1.70€ (20% écart)
          realLaborCost: 3.80,      // +0.60€
          realOverheadCost: 3.00,   // +0.20€
        ),
      ),
      
      // PRODUIT 2 - ÉCART MOYEN
      Product(
        id: 'P002',
        code: 'JEANS-SLIM',
        sapCode: 'MAT-JN-002',
        description: 'Pantalon Jeans Slim',
        category: 'Vêtements',
        phase: 'Production',
        status: 'Actif',
        technicalSpecs: {
          'Poids': '400g',
          'Couleur': 'Bleu',
          'Taille': '32',
          'Composition': '98% coton, 2% élasthanne',
        },
        costAnalysis: CostAnalysis(
          productId: 'P002',
          theoreticalMaterialCost: 15.75,
          theoreticalLaborCost: 5.80,
          theoreticalOverheadCost: 4.20,
          realMaterialCost: 17.50,  // +1.75€
          realLaborCost: 6.30,      // +0.50€
          realOverheadCost: 4.50,   // +0.30€
        ),
      ),
      
      // PRODUIT 3 - PAS D'ALERTE (BONNE PERFORMANCE)
      Product(
        id: 'P003',
        code: 'VESTE-HIVER',
        sapCode: 'MAT-VH-003',
        description: 'Veste Hiver Doublée',
        category: 'Vêtements',
        phase: 'Développement',
        status: 'En Développement',
        technicalSpecs: {
          'Poids': '800g',
          'Couleur': 'Noir',
          'Taille': 'L',
          'Composition': 'Polyester 70%, Laine 30%',
        },
        costAnalysis: CostAnalysis(
          productId: 'P003',
          theoreticalMaterialCost: 25.00,
          theoreticalLaborCost: 8.50,
          theoreticalOverheadCost: 6.00,
          realMaterialCost: 24.50,  // -0.50€ (bon)
          realLaborCost: 8.20,      // -0.30€ (bon)
          realOverheadCost: 5.80,   // -0.20€ (bon)
        ),
      ),
      
      // PRODUIT 4 - GROS ÉCART SUR MATIÈRE
      Product(
        id: 'P004',
        code: 'PULL-LAINE',
        sapCode: 'MAT-PL-004',
        description: 'Pull en Laine Mérinos',
        category: 'Vêtements',
        phase: 'Production',
        status: 'Actif',
        technicalSpecs: {
          'Poids': '350g',
          'Couleur': 'Gris',
          'Taille': 'M',
          'Composition': '100% laine mérinos',
        },
        costAnalysis: CostAnalysis(
          productId: 'P004',
          theoreticalMaterialCost: 32.00,
          theoreticalLaborCost: 12.50,
          theoreticalOverheadCost: 8.00,
          realMaterialCost: 38.50,  // +6.50€ (20% écart)
          realLaborCost: 14.00,     // +1.50€
          realOverheadCost: 9.00,   // +1.00€
        ),
      ),
      
      // PRODUIT 5 - ÉCART SUR MAIN D'OEUVRE
      Product(
        id: 'P005',
        code: 'ECHARPE-CACHEMIRE',
        sapCode: 'MAT-EC-005',
        description: 'Écharpe en Cachemire',
        category: 'Accessoires',
        phase: 'Industrialisation',
        status: 'Actif',
        technicalSpecs: {
          'Poids': '120g',
          'Couleur': 'Bordeaux',
          'Taille': 'Unique',
          'Composition': '100% cachemire',
        },
        costAnalysis: CostAnalysis(
          productId: 'P005',
          theoreticalMaterialCost: 45.00,
          theoreticalLaborCost: 15.00,
          theoreticalOverheadCost: 10.00,
          realMaterialCost: 46.00,  // +1.00€
          realLaborCost: 18.00,     // +3.00€ (20% écart)
          realOverheadCost: 10.50,  // +0.50€
        ),
      ),
    ];

    // ================ COMMANDES ================
    _salesOrders = [
      SalesOrder(
        id: 'ORD-2026-001',
        customerName: 'Fashion Retail Co. Allemagne',
        productIds: ['P001', 'P002'],
        status: 'En transit',
        deliveryDate: DateTime(2026, 3, 15),
        isExport: true,
        totalAmount: 145200.00,
        margin: 0.32,
      ),
      SalesOrder(
        id: 'ORD-2026-002',
        customerName: 'Eco Wear Inc. USA',
        productIds: ['P001', 'P004'],
        status: 'En transit',
        deliveryDate: DateTime(2026, 2, 28),
        isExport: true,
        totalAmount: 289500.00,
        margin: 0.38,
      ),
      SalesOrder(
        id: 'ORD-2026-003',
        customerName: 'Style Paris',
        productIds: ['P002', 'P003'],
        status: 'Expédié',
        deliveryDate: DateTime(2026, 1, 20),
        isExport: false,
        totalAmount: 32400.00,
        margin: 0.35,
      ),
      SalesOrder(
        id: 'ORD-2026-004',
        customerName: 'Luxury Textiles Italy',
        productIds: ['P003', 'P004'],
        status: 'En cours',
        deliveryDate: DateTime(2026, 4, 10),
        isExport: true,
        totalAmount: 187600.00,
        margin: 0.42,
      ),
      SalesOrder(
        id: 'ORD-2026-005',
        customerName: 'Fast Fashion Spain',
        productIds: ['P001', 'P002', 'P005'],
        status: 'En cours',
        deliveryDate: DateTime(2026, 3, 5),
        isExport: true,
        totalAmount: 234800.00,
        margin: 0.28,
      ),
      SalesOrder(
        id: 'ORD-2026-006',
        customerName: 'Eco Textile France',
        productIds: ['P001', 'P003'],
        status: 'Expédié',
        deliveryDate: DateTime(2026, 1, 15),
        isExport: false,
        totalAmount: 89200.00,
        margin: 0.31,
      ),
      SalesOrder(
        id: 'ORD-2026-007',
        customerName: 'Winter Collection UK',
        productIds: ['P003', 'P004', 'P005'],
        status: 'En transit',
        deliveryDate: DateTime(2026, 3, 22),
        isExport: true,
        totalAmount: 328400.00,
        margin: 0.45,
      ),
    ];

    // ================ DONNÉES ANALYTIQUES ================
    _analyticsData = {
      'totalProducts': _products.length,
      'totalOrders': _salesOrders.length,
      'totalRevenue': 1257200.00,
      'activeOrders': _salesOrders.where((o) => o.status == 'En cours').length,
      'transitOrders': _salesOrders.where((o) => o.status == 'En transit').length,
    };
  }

  // ================ MÉTHODES PRODUITS ================
  Future<List<Product>> getProducts() async {
    await Future.delayed(const Duration(milliseconds: 500));
    return _products;
  }

  Future<Product> getProductDetails(String productId) async {
    await Future.delayed(const Duration(milliseconds: 300));
    return _products.firstWhere((p) => p.id == productId);
  }

  Future<List<Product>> getProductsByIds(List<String> productIds) async {
    await Future.delayed(const Duration(milliseconds: 400));
    return _products.where((product) => productIds.contains(product.id)).toList();
  }

  Future<List<Product>> getProductsWithCostAlerts() async {
    await Future.delayed(const Duration(milliseconds: 300));
    return _products
        .where((p) => p.costAnalysis != null && p.costAnalysis!.variance > 0)
        .toList();
  }

  // ================ MÉTHODES COMMANDES ================
  Future<List<SalesOrder>> getSalesOrders([String? productId]) async {
    await Future.delayed(const Duration(milliseconds: 500));
    if (productId != null) {
      return _salesOrders.where((order) => order.productIds.contains(productId)).toList();
    }
    return _salesOrders;
  }

  Future<List<SalesOrder>> getAllSalesOrders() async {
    await Future.delayed(const Duration(milliseconds: 400));
    return _salesOrders;
  }

  Future<List<SalesOrder>> getSalesOrdersByStatus(String status) async {
    await Future.delayed(const Duration(milliseconds: 300));
    return _salesOrders.where((order) => order.status == status).toList();
  }

  Future<SalesOrder> getSalesOrderDetails(String orderId) async {
    await Future.delayed(const Duration(milliseconds: 300));
    return _salesOrders.firstWhere((o) => o.id == orderId);
  }

  Future<void> updateOrderStatus(String orderId, String newStatus) async {
    await Future.delayed(const Duration(milliseconds: 400));
    final index = _salesOrders.indexWhere((o) => o.id == orderId);
    if (index != -1) {
      final order = _salesOrders[index];
      _salesOrders[index] = SalesOrder(
        id: order.id,
        customerName: order.customerName,
        productIds: order.productIds,
        status: newStatus,
        deliveryDate: order.deliveryDate,
        isExport: order.isExport,
        totalAmount: order.totalAmount,
        margin: order.margin,
      );
    }
  }

  // ================ MÉTHODES ANALYTIQUES ================
  Future<Map<String, dynamic>> getAnalyticsData() async {
    await Future.delayed(const Duration(milliseconds: 700));
    return _analyticsData;
  }

  Future<Map<String, double>> getCostVarianceAnalysis() async {
    await Future.delayed(const Duration(milliseconds: 600));
    final Map<String, double> analysis = {};
    for (var product in _products) {
      if (product.costAnalysis != null) {
        analysis[product.id] = product.costAnalysis!.variance;
      }
    }
    return analysis;
  }

  Future<double> getAverageCostVariance() async {
    await Future.delayed(const Duration(milliseconds: 300));
    final productsWithCost = _products.where((p) => p.costAnalysis != null).toList();
    if (productsWithCost.isEmpty) return 0;
    
    double sum = 0.0;
    for (var p in productsWithCost) {
      sum = sum + p.costAnalysis!.variance;
    }
    return sum / productsWithCost.length;
  }

  // ================ AUTRES MÉTHODES ================
  Future<List<BOMItem>> getBOM(String productId) async {
    await Future.delayed(const Duration(milliseconds: 500));
    return [
      BOMItem(
        componentId: 'C001',
        componentCode: 'COTON-BIO',
        description: 'Tissu Coton Bio',
        quantity: 0.8,
        unit: 'm',
        theoreticalCost: 12.50,
      ),
    ];
  }

  Future<List<RoutingStep>> getRouting(String productId) async {
    await Future.delayed(const Duration(milliseconds: 500));
    return [
      RoutingStep(
        operationId: 'OP001',
        description: 'Découpe',
        workCenter: 'DC-01',
        theoreticalTime: 5.0,
        hourlyRate: 25.00,
      ),
    ];
  }

  Future<List<ProductionOrder>> getProductionOrders(String productId) async {
    await Future.delayed(const Duration(milliseconds: 600));
    return [
      ProductionOrder(
        id: 'OF-1001',
        productCode: productId,
        plannedQuantity: 1000,
        producedQuantity: 980,
        status: 'Terminé',
        startDate: DateTime(2026, 1, 15),
        actualConsumptions: [
          MaterialConsumption(
            componentCode: 'COTON-BIO',
            quantity: 820,
            actualUnitPrice: 13.20,
          ),
        ],
        actualTimes: [
          TimeLog(
            operationId: 'OP001',
            durationHours: 82,
            hourlyRate: 25.00,
          ),
        ],
      ),
    ];
  }

  Future<List<QualityInspection>> getQualityInspections(String productId) async {
    await Future.delayed(const Duration(milliseconds: 500));
    return [
      QualityInspection(
        id: 'Q001',
        productId: productId,
        orderId: 'OF-1001',
        result: 'Pass',
        date: DateTime(2026, 1, 25),
        scrapQuantity: 5,
        reworkQuantity: 15,
        costImpact: 120.00,
        findings: {'Défaut': 'Couture'},
      ),
    ];
  }

  Future<List<StockMovement>> getStockMovements(String productId) async {
    await Future.delayed(const Duration(milliseconds: 500));
    return [
      StockMovement(
        id: 'SM001',
        productId: productId,
        quantity: 1000,
        type: 'Inbound',
        location: 'Entrepôt A',
        date: DateTime(2026, 1, 10),
        unitValue: 18.50,
      ),
    ];
  }

  Future<List<ProductVersion>> getProductVersions(String productId) async {
    await Future.delayed(const Duration(milliseconds: 500));
    return [
      ProductVersion(
        versionId: 'V1.0',
        changeDescription: 'Version initiale',
        date: DateTime(2025, 10, 1),
        author: 'J. Dupont',
        type: 'Création',
      ),
    ];
  }

  Future<Map<String, dynamic>> getDashboardKPIs() async {
    await Future.delayed(const Duration(milliseconds: 500));
    
    double totalRevenue = 0.0;
    for (var order in _salesOrders) {
      totalRevenue = totalRevenue + order.totalAmount;
    }
    
    return {
      'totalProducts': _products.length,
      'activeProducts': _products.where((p) => p.status == 'Actif').length,
      'totalOrders': _salesOrders.length,
      'totalRevenue': totalRevenue,
    };
  }

  Future<List<Product>> searchProducts(String query) async {
    await Future.delayed(const Duration(milliseconds: 300));
    if (query.isEmpty) return _products;
    
    final lowerQuery = query.toLowerCase();
    return _products.where((product) {
      return product.code.toLowerCase().contains(lowerQuery) ||
             product.description.toLowerCase().contains(lowerQuery);
    }).toList();
  }
}