import 'package:flutter/material.dart';

class AppColors {
  AppColors._();

  // Primary brand – BLEU S4TRACK
  static const Color primary = Color(0xFF2351BE);
  static const Color primaryLight = Color(0xFF4A72E8);
  static const Color primaryDark = Color(0xFF1A3990);
  static const Color primarySurface = Color(0xFFE4E9FC);

  // Status
  static const Color success = Color(0xFF388E3C);
  static const Color warning = Color(0xFFFF8F00);
  static const Color danger = Color(0xFFC62828);
  static const Color info = Color(0xFF1565C0);

  // Status surfaces
  static const Color successSurface = Color(0xFFE8F5E9);
  static const Color warningSurface = Color(0xFFFFF3E0);
  static const Color dangerSurface = Color(0xFFFFEBEE);
  static const Color infoSurface = Color(0xFFE3F2FD);

  // Neutrals
  static const Color background = Color(0xFFF4F7FF);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color border = Color(0xFFE0E0E0);
  static const Color textPrimary = Color(0xFF111424); // Darker
  static const Color textSecondary = Color(0xFF2B324D); // Darker
  static const Color textHint = Color(0xFF5A637A); // Much darker than previous

  // Order status colours
  static const Color statusLivre = Color(0xFF388E3C);
  static const Color statusEnCours = Color(0xFF2351BE);
  static const Color statusExpedie = Color(0xFF00838F);
  static const Color statusEnTransit = Color(0xFFE65100);
  static const Color statusPlanifie = Color(0xFF616161);

  // Phase badge colours
  static const Color phaseDev = Color(0xFF2351BE);
  static const Color phaseProduction = Color(0xFFE65100);
  static const Color phaseSerie = Color(0xFF2351BE);
  static const Color phaseFinition = Color(0xFF6A1B9A);

  // Chart palette
  static const List<Color> chartColors = [
    Color(0xFF2351BE),
    Color(0xFF1565C0),
    Color(0xFFE65100),
    Color(0xFF6A1B9A),
    Color(0xFF00838F),
    Color(0xFFFF8F00),
  ];
}
