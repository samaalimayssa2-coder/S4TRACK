class ApiConstants {
  ApiConstants._();

  // Change this to your real backend URL when ready
  static const String baseUrl = 'http://localhost:5000/api';

  // Auth
  static const String login = '$baseUrl/auth/login';
  static const String register = '$baseUrl/auth/register';
  static const String refreshToken = '$baseUrl/auth/refresh';

  // Products
  static const String products = '$baseUrl/products';
  static const String productAlerts = '$baseUrl/products/alerts';
  static String productById(String id) => '$baseUrl/products/$id';
  static String productBOM(String id) => '$baseUrl/products/$id/bom';
  static String productRouting(String id) => '$baseUrl/products/$id/routing';
  static String productProduction(String id) => '$baseUrl/products/$id/production';
  static String productQuality(String id) => '$baseUrl/products/$id/quality';
  static String productStock(String id) => '$baseUrl/products/$id/stock';
  static String productVersions(String id) => '$baseUrl/products/$id/versions';
  static String productSales(String id) => '$baseUrl/products/$id/sales';
  static String productTimeline(String id) => '$baseUrl/products/$id/timeline';

  // Orders
  static const String orders = '$baseUrl/orders';
  static String orderById(String id) => '$baseUrl/orders/$id';
  static String orderStatus(String id) => '$baseUrl/orders/$id/status';

  // Analytics
  static const String analyticsKpis = '$baseUrl/analytics/kpis';
  static const String analyticsVariance = '$baseUrl/analytics/variance';
}
