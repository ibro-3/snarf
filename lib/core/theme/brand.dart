import 'package:material_ui/material_ui.dart';

/// Snarf's brand identity.
///
/// My design decision (not in M3): M3 defines color roles, not a brand color.
/// Snarf uses one source color, Snarf Blue; secondary and tertiary are
/// generated from it by Material Theme Builder rather than hand-picked.
abstract final class Brand {
  static const String name = 'Snarf';

  /// Snarf Blue, the single source color for the seeded color scheme.
  static const Color seed = Color(0xFF2563EB);
}
