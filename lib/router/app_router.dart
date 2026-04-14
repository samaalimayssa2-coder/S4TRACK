import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../presentation/screens/login_screen.dart';
import '../presentation/screens/dashboard_screen.dart';
import '../presentation/screens/product_list_screen.dart';
import '../presentation/screens/product_detail_screen.dart';
import '../presentation/screens/order_list_screen.dart';
import '../presentation/screens/order_detail_screen.dart';
import '../presentation/screens/order_timeline_screen.dart';
import '../presentation/screens/analytics_dashboard_screen.dart';
import '../presentation/screens/global_analysis_screen.dart';
import '../presentation/screens/timeline_screen.dart';
import '../presentation/screens/client_list_screen.dart';
import '../presentation/providers/auth_provider.dart';
import '../presentation/providers/order_provider.dart';
import '../presentation/widgets/app_shell.dart';

final routerProvider = Provider<GoRouter>((ref) {
  final authState = ref.watch(authProvider);

  return GoRouter(
    initialLocation: '/',
    redirect: (context, state) {
      final isLoggedIn = authState.isLoggedIn;
      final isLoginPage = state.matchedLocation == '/';

      if (!isLoggedIn && !isLoginPage) return '/';
      if (isLoggedIn && isLoginPage) return '/dashboard';
      return null;
    },
    routes: [
      // Login
      GoRoute(
        path: '/',
        name: 'login',
        builder: (context, state) => const LoginScreen(),
      ),

      // Application Shell for Bottom Navigation Bar
      ShellRoute(
        builder: (context, state, child) => AppShell(child: child),
        routes: [
          // Dashboard
          GoRoute(
            path: '/dashboard',
            name: 'dashboard',
            builder: (context, state) => const DashboardScreen(),
          ),

          // Product list
          GoRoute(
            path: '/products',
            name: 'products',
            builder: (context, state) => const ProductListScreen(),
          ),

          // Product detail
          GoRoute(
            path: '/products/:id',
            name: 'product-detail',
            builder: (context, state) {
              final id = state.pathParameters['id']!;
              return ProductDetailScreen(productId: id);
            },
          ),

          // Timeline
          GoRoute(
            path: '/products/:id/timeline',
            name: 'timeline',
            builder: (context, state) {
              final id = state.pathParameters['id']!;
              return TimelineScreen(productId: id);
            },
          ),

          // Orders
          GoRoute(
            path: '/orders',
            name: 'orders',
            builder: (context, state) => const OrderListScreen(),
          ),

          // Order detail
          GoRoute(
            path: '/orders/:id',
            name: 'order-detail',
            builder: (context, state) {
              final id = state.pathParameters['id']!;
              return OrderDetailScreen(cmdId: id);
            },
          ),

          // Order timeline
          GoRoute(
            path: '/orders/:id/timeline',
            name: 'order-timeline',
            builder: (context, state) {
              final id = state.pathParameters['id']!;
              final order = state.extra as CmdEntry?;
              if (order == null) {
                // Fallback si extra non fourni
                return OrderDetailScreen(cmdId: id);
              }
              return OrderTimelineScreen(cmdId: id, order: order);
            },
          ),

          // Analytics
          GoRoute(
            path: '/analytics',
            name: 'analytics',
            builder: (context, state) => const AnalyticsDashboardScreen(),
          ),

          // Clients
          GoRoute(
            path: '/clients',
            name: 'clients',
            builder: (context, state) => const ClientListScreen(),
          ),

          // Global analysis
          GoRoute(
            path: '/global-analysis',
            name: 'global-analysis',
            builder: (context, state) => const GlobalAnalysisScreen(),
          ),
        ],
      ),
    ],
    errorBuilder: (context, state) => Scaffold(
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.error_outline, size: 64, color: Colors.red),
            const SizedBox(height: 16),
            Text('Page introuvable: ${state.uri}'),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: () => context.go('/dashboard'),
              child: const Text('Retour au tableau de bord'),
            ),
          ],
        ),
      ),
    ),
  );
});
