class ProductionOrder {
  final String id;
  final String productCode;
  final double plannedQuantity;
  final double producedQuantity;
  final String status;
  final DateTime startDate;
  final List<MaterialConsumption> actualConsumptions;
  final List<TimeLog> actualTimes;

  ProductionOrder({
    required this.id,
    required this.productCode,
    required this.plannedQuantity,
    required this.producedQuantity,
    required this.status,
    required this.startDate,
    required this.actualConsumptions,
    required this.actualTimes,
  });
}

class MaterialConsumption {
  final String componentCode;
  final double quantity;
  final double actualUnitPrice;

  MaterialConsumption({
    required this.componentCode,
    required this.quantity,
    required this.actualUnitPrice,
  });
}

class TimeLog {
  final String operationId;
  final double durationHours;
  final double hourlyRate;

  TimeLog({
    required this.operationId,
    required this.durationHours,
    required this.hourlyRate,
  });
}