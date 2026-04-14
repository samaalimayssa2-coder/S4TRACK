import 'package:flutter/material.dart';

/// Breakpoints for responsive design
class Responsive {
  static const double mobileBreakpoint = 600;
  static const double tabletBreakpoint = 900;
  static const double desktopBreakpoint = 1200;

  static bool isMobile(BuildContext context) =>
      MediaQuery.of(context).size.width < mobileBreakpoint;

  static bool isTablet(BuildContext context) {
    final w = MediaQuery.of(context).size.width;
    return w >= mobileBreakpoint && w < desktopBreakpoint;
  }

  static bool isDesktop(BuildContext context) =>
      MediaQuery.of(context).size.width >= desktopBreakpoint;

  /// True for any screen wider than mobile
  static bool isWide(BuildContext context) =>
      MediaQuery.of(context).size.width >= mobileBreakpoint;

  /// Returns adaptive horizontal padding
  static double horizontalPadding(BuildContext context) {
    final w = MediaQuery.of(context).size.width;
    if (w >= desktopBreakpoint) return 32;
    if (w >= mobileBreakpoint) return 24;
    return 16;
  }

  /// Returns KPI grid cross axis count
  static int kpiColumns(BuildContext context) {
    final w = MediaQuery.of(context).size.width;
    if (w >= desktopBreakpoint) return 4;
    if (w >= mobileBreakpoint) return 4;
    return 2;
  }

  /// Returns KPI child aspect ratio
  static double kpiAspectRatio(BuildContext context) {
    final w = MediaQuery.of(context).size.width;
    if (w >= desktopBreakpoint) return 2.0;
    if (w >= mobileBreakpoint) return 1.7;
    return 1.45;
  }

  /// Max content width for centering on large screens (Removed for full width)
  static double? maxContentWidth(BuildContext context) {
    return null; // Forces full width everywhere
  }

  /// Wrap content with centered max-width constraint on wide screens
  static Widget constrain(BuildContext context, {required Widget child}) {
    // Return child directly so it occupies the full width of the screen, 
    // without empty spaces.
    return child;
  }
}
