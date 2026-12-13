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

  /// Snarf Orange, the bite disc in the brand mark.
  ///
  /// My design decision (not in M3): a warm accent against Snarf Blue so the
  /// bite reads as a bite even at 24dp.
  static const Color bite = Color(0xFFFF6B35);

  /// Warm off-white used behind the mark where a neutral canvas is needed
  /// (launcher icon and splash in Task 7).
  ///
  /// My design decision (not in M3): brand surface, not an M3 color role.
  static const Color canvas = Color(0xFFFFF3E4);
}
