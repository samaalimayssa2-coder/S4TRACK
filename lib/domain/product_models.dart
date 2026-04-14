class Product {
  final String id;
  final String code;
  final String sapCode;
  final String description;
  final String category;
  final String phase; // e.g., Conception, Industrialisation, Production, Obsolète
  final String status;
  final Map<String, dynamic> technicalSpecs;
  final CostAnalysis? costAnalysis;

  Product({
    required this.id,
    required this.code,
    required this.sapCode,
    required this.description,
    required this.category,
    required this.phase,
    required this.status,
    required this.technicalSpecs,
    this.costAnalysis,
  });
}

class ProductVersion {
  final String versionId;
  final String changeDescription;
  final DateTime date;
  final String author;
  final String type; // e.g., "BOM Update", "Spec Change"

  ProductVersion({
    required this.versionId,
    required this.changeDescription,
    required this.date,
    required this.author,
    required this.type,
  });
}

class CostAnalysis {
  final String productId;
  final double theoreticalMaterialCost;
  final double theoreticalLaborCost;
  final double theoreticalOverheadCost;
  
  final double realMaterialCost;
  final double realLaborCost;
  final double realOverheadCost;

  double get totalTheoreticalCost => theoreticalMaterialCost + theoreticalLaborCost + theoreticalOverheadCost;
  double get totalRealCost => realMaterialCost + realLaborCost + realOverheadCost;
  double get variance => totalRealCost - totalTheoreticalCost;

  CostAnalysis({
    required this.productId,
    required this.theoreticalMaterialCost,
    required this.theoreticalLaborCost,
    required this.theoreticalOverheadCost,
    required this.realMaterialCost,
    required this.realLaborCost,
    required this.realOverheadCost,
  });
}

class BOMItem {
  final String componentId;
  final String componentCode;
  final String description;
  final double quantity;
  final String unit;
  final double theoreticalCost;

  double get totalCost => quantity * theoreticalCost;

  BOMItem({
    required this.componentId,
    required this.componentCode,
    required this.description,
    required this.quantity,
    required this.unit,
    required this.theoreticalCost,
  });
}

class RoutingStep {
  final String operationId;
  final String description;
  final String workCenter;
  final double theoreticalTime; // in minutes
  final double hourlyRate;

  double get cost => (theoreticalTime / 60) * hourlyRate;

  RoutingStep({
    required this.operationId,
    required this.description,
    required this.workCenter,
    required this.theoreticalTime,
    required this.hourlyRate,
  });
}

class QualityInspection {
  final String id;
  final String productId;
  final String orderId;
  final String result;
  final DateTime date;
  final int scrapQuantity;
  final int reworkQuantity;
  final double costImpact;
  final Map<String, dynamic> findings;

  QualityInspection({
    required this.id,
    required this.productId,
    required this.orderId,
    required this.result,
    required this.date,
    this.scrapQuantity = 0,
    this.reworkQuantity = 0,
    this.costImpact = 0.0,
    required this.findings,
  });
}

class StockMovement {
  final String id;
  final String productId;
  final double quantity;
  final String type;
  final String location;
  final DateTime date;
  final double unitValue;

  double get totalValue => quantity * unitValue;

  StockMovement({
    required this.id,
    required this.productId,
    required this.quantity,
    required this.type,
    required this.location,
    required this.date,
    this.unitValue = 0.0,
  });
}

class SalesOrder {
  final String id;
  final String customerName;
  final List<String> productIds;
  final String status;
  final DateTime deliveryDate;
  final bool isExport;
  final double totalAmount;
  final double margin;

  SalesOrder({
    required this.id,
    required this.customerName,
    required this.productIds,
    required this.status,
    required this.deliveryDate,
    this.isExport = false,
    this.totalAmount = 0.0,
    this.margin = 0.0,
  });
}