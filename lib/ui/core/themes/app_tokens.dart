import 'package:flutter/animation.dart';

/// Tokens de espaciado, radios y movimiento sobre grid estricto de 8pt.
abstract final class AppSpacing {
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 16;
  static const double pageHorizontal = 20;
  static const double lg = 24;
  static const double xl = 32;
  static const double xxl = 40;
  static const double minTouchTarget = 48;
  static const double primaryCtaHeight = 54;
}

abstract final class AppRadius {
  static const double control = 8;
  static const double card = 16;
  static const double pill = 9999;
}

abstract final class AppMotion {
  static const Duration fast = Duration(milliseconds: 120);
  static const Duration normal = Duration(milliseconds: 220);
  static const Curve standard = Curves.easeOutCubic;
}
