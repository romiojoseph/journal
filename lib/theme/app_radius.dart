import 'package:material_ui/material_ui.dart';

/// Centralized border radius design tokens for consistent corner geometry.
class AppRadius {
  AppRadius._();

  static const double xxs = 2.0;
  static const double xs = 4.0;
  static const double sm = 6.0;
  static const double md = 8.0;
  static const double lg = 10.0;
  static const double xl = 12.0;
  static const double menu = 14.0;
  static const double card = 24.0;
  static const double modal = 32.0;
  static const double full = 100.0;

  // BorderRadius
  static const BorderRadius radiusXxs = BorderRadius.all(Radius.circular(xxs));
  static const BorderRadius radiusXs = BorderRadius.all(Radius.circular(xs));
  static const BorderRadius radiusSm = BorderRadius.all(Radius.circular(sm));
  static const BorderRadius radiusMd = BorderRadius.all(Radius.circular(md));
  static const BorderRadius radiusLg = BorderRadius.all(Radius.circular(lg));
  static const BorderRadius radiusXl = BorderRadius.all(Radius.circular(xl));
  static const BorderRadius radiusMenu = BorderRadius.all(
    Radius.circular(menu),
  );
  static const BorderRadius radiusCard = BorderRadius.all(
    Radius.circular(card),
  );
  static const BorderRadius radiusModal = BorderRadius.all(
    Radius.circular(modal),
  );
  static const BorderRadius radiusFull = BorderRadius.all(
    Radius.circular(full),
  );

  // Radius
  static const Radius rXxs = Radius.circular(xxs);
  static const Radius rXs = Radius.circular(xs);
  static const Radius rSm = Radius.circular(sm);
  static const Radius rMd = Radius.circular(md);
  static const Radius rLg = Radius.circular(lg);
  static const Radius rXl = Radius.circular(xl);
  static const Radius rMenu = Radius.circular(menu);
  static const Radius rCard = Radius.circular(card);
  static const Radius rModal = Radius.circular(modal);
  static const Radius rFull = Radius.circular(full);
}
