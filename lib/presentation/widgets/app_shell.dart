import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../core/utils/responsive.dart';

class AppShell extends StatefulWidget {
  final Widget child;

  const AppShell({super.key, required this.child});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  static const _primaryBlue = Color(0xFF2351BE);
  static const _lightBlue = Color(0xFFE4E9FC);

  bool _sideNavExpanded = true;

  // ── Navigation items definition ──────────────────────────────────────────
  static const _navItems = [
    _NavItemData(
      icon: Icons.home_rounded,
      activeIcon: Icons.home_rounded,
      label: 'Accueil',
      route: '/dashboard',
    ),
    _NavItemData(
      icon: Icons.receipt_long_outlined,
      activeIcon: Icons.receipt_long_rounded,
      label: 'Commandes / Catalogue',
      route: '/orders',
    ),
    _NavItemData(
      icon: Icons.checkroom_outlined,
      activeIcon: Icons.checkroom_rounded,
      label: 'Modèles',
      route: '/products',
    ),
    _NavItemData(
      icon: Icons.people_outline_rounded,
      activeIcon: Icons.people_rounded,
      label: 'Clients',
      route: '/clients',
    ),
  ];

  int _calculateSelectedIndex(BuildContext context) {
    final location = GoRouterState.of(context).uri.path;
    if (location.startsWith('/dashboard') ||
        location.startsWith('/analytics') ||
        location.startsWith('/global-analysis')) {
      return 0;
    }
    if (location.startsWith('/orders')) return 1;
    if (location.startsWith('/products')) return 2;
    if (location.startsWith('/clients')) return 3;
    return 0;
  }

  void _onItemTapped(int index, BuildContext context) {
    context.go(_navItems[index].route);
  }

  @override
  Widget build(BuildContext context) {
    final isMobile = Responsive.isMobile(context);
    final currentIndex = _calculateSelectedIndex(context);

    if (isMobile) {
      return _buildMobileLayout(currentIndex);
    } else {
      return _buildDesktopLayout(context, currentIndex);
    }
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // MOBILE LAYOUT — Bottom navigation bar
  // ═══════════════════════════════════════════════════════════════════════════
  Widget _buildMobileLayout(int currentIndex) {
    return Scaffold(
      body: widget.child,
      bottomNavigationBar: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: Colors.white,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withAlpha(12),
              blurRadius: 12,
              offset: const Offset(0, -2),
            ),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: _navItems.asMap().entries.map((entry) {
            final i = entry.key;
            final item = entry.value;
            return _bottomNavItem(
              icon: i == currentIndex ? item.activeIcon : item.icon,
              label: item.label,
              isSelected: i == currentIndex,
              onTap: () => _onItemTapped(i, context),
            );
          }).toList(),
        ),
      ),
    );
  }

  Widget _bottomNavItem({
    required IconData icon,
    required String label,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: isSelected ? _lightBlue : Colors.transparent,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              icon,
              color: isSelected ? _primaryBlue : const Color(0xFF707A94),
              size: 22,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
              color: isSelected ? _primaryBlue : const Color(0xFF707A94),
            ),
          ),
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // DESKTOP / TABLET LAYOUT — Side navigation
  // ═══════════════════════════════════════════════════════════════════════════
  Widget _buildDesktopLayout(BuildContext context, int currentIndex) {
    final isDesktop = Responsive.isDesktop(context);
    // Auto-collapse on tablet, expanded on desktop
    final showLabels = isDesktop && _sideNavExpanded;
    final sideWidth = showLabels ? 240.0 : 72.0;

    return Scaffold(
      body: Row(
        children: [
          // ── Side Navigation ─────────────────────────────────────────────
          AnimatedContainer(
            duration: const Duration(milliseconds: 250),
            curve: Curves.easeInOutCubic,
            width: sideWidth,
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withAlpha(8),
                    blurRadius: 16,
                    offset: const Offset(2, 0),
                  ),
                ],
              ),
              child: Column(
                children: [
                  // ── Logo / Brand ─────────────────────────────────────
                  _buildSideBrand(showLabels),

                  const SizedBox(height: 8),
                  Divider(
                    height: 1,
                    color: Colors.grey.shade300,
                    indent: 16,
                    endIndent: 16,
                  ),
                  const SizedBox(height: 8),

                  // ── Nav items ────────────────────────────────────────
                  Expanded(
                    child: ListView(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 8),
                      children: _navItems.asMap().entries.map((entry) {
                        final i = entry.key;
                        final item = entry.value;
                        return _sideNavItem(
                          icon:
                              i == currentIndex ? item.activeIcon : item.icon,
                          label: item.label,
                          isSelected: i == currentIndex,
                          showLabel: showLabels,
                          onTap: () => _onItemTapped(i, context),
                        );
                      }).toList(),
                    ),
                  ),

                  // ── Collapse toggle (desktop only) ───────────────────
                  if (isDesktop) ...[
                    Divider(
                      height: 1,
                      color: Colors.grey.shade300,
                      indent: 16,
                      endIndent: 16,
                    ),
                    _buildCollapseToggle(showLabels),
                  ],
                ],
              ),
            ),
          ),

          // ── Content area ────────────────────────────────────────────────
          Expanded(
            child: Container(
              color: const Color(0xFFF4F7FF),
              child: widget.child,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSideBrand(bool showLabels) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      padding: EdgeInsets.symmetric(
        horizontal: showLabels ? 20 : 12,
        vertical: 20,
      ),
      child: Row(
        mainAxisAlignment:
            showLabels ? MainAxisAlignment.start : MainAxisAlignment.center,
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: _lightBlue,
              borderRadius: BorderRadius.circular(10),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: Image.asset(
                'assets/logo_etc.png',
                fit: BoxFit.contain,
                errorBuilder: (_, __, ___) => const Icon(
                  Icons.business_rounded,
                  color: _primaryBlue,
                  size: 22,
                ),
              ),
            ),
          ),
          if (showLabels) ...[
            const SizedBox(width: 12),
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'S4TRACK',
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w900,
                      color: _primaryBlue,
                      letterSpacing: 2,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    'ETC Group',
                    style: TextStyle(
                      fontSize: 13,
                      color: Color(0xFF5A637A),
                      fontWeight: FontWeight.w500,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _sideNavItem({
    required IconData icon,
    required String label,
    required bool isSelected,
    required bool showLabel,
    required VoidCallback onTap,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          hoverColor: _lightBlue.withAlpha(120),
          splashColor: _primaryBlue.withAlpha(30),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            padding: EdgeInsets.symmetric(
              horizontal: showLabel ? 16 : 0,
              vertical: 12,
            ),
            decoration: BoxDecoration(
              color: isSelected ? _lightBlue : Colors.transparent,
              borderRadius: BorderRadius.circular(12),
              border: isSelected
                  ? Border.all(color: _primaryBlue.withAlpha(30), width: 1)
                  : null,
            ),
            child: Row(
              mainAxisAlignment: showLabel
                  ? MainAxisAlignment.start
                  : MainAxisAlignment.center,
              children: [
                Icon(
                  icon,
                  color:
                      isSelected ? _primaryBlue : const Color(0xFF707A94),
                  size: 22,
                ),
                if (showLabel) ...[
                  const SizedBox(width: 14),
                  Expanded(
                    child: Text(
                      label,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight:
                            isSelected ? FontWeight.w700 : FontWeight.w500,
                        color:
                            isSelected ? _primaryBlue : const Color(0xFF475569),
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (isSelected)
                    Container(
                      width: 6,
                      height: 6,
                      decoration: const BoxDecoration(
                        color: _primaryBlue,
                        shape: BoxShape.circle,
                      ),
                    ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCollapseToggle(bool isExpanded) {
    return InkWell(
      onTap: () => setState(() => _sideNavExpanded = !_sideNavExpanded),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AnimatedRotation(
              turns: isExpanded ? 0.5 : 0,
              duration: const Duration(milliseconds: 250),
              child: const Icon(
                Icons.chevron_right_rounded,
                color: Color(0xFF707A94),
                size: 22,
              ),
            ),
            if (isExpanded) ...[
              const SizedBox(width: 8),
              const Flexible(
                child: Text(
                  'Réduire',
                  maxLines: 1,
                  softWrap: false,
                  overflow: TextOverflow.clip,
                  style: TextStyle(
                    fontSize: 14,
                    color: Color(0xFF707A94),
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _NavItemData {
  final IconData icon;
  final IconData activeIcon;
  final String label;
  final String route;

  const _NavItemData({
    required this.icon,
    required this.activeIcon,
    required this.label,
    required this.route,
  });
}
