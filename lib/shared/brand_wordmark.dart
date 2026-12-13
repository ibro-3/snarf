import 'package:material_ui/material_ui.dart';

import '../core/theme/app_tokens.dart';
import '../core/theme/brand.dart';
import 'brand_mark.dart';

/// The Snarf mark and wordmark.
///
/// The mark is the bitten-play pebble from [SnarfMark]; the wordmark uses the
/// M3 title large emphasized type token.
class BrandWordmark extends StatelessWidget {
  const BrandWordmark({super.key, this.iconSize = 24, this.showText = true});

  /// Optical size of the mark, in logical pixels.
  final double iconSize;

  /// Whether the "Snarf" wordmark is shown next to the mark.
  final bool showText;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        SnarfMark(size: iconSize),
        if (showText) ...[
          const SizedBox(width: 12),
          Text(
            Brand.name,
            style: AppType.titleLargeEmphasized.copyWith(
              color: scheme.onSurface,
            ),
          ),
        ],
      ],
    );
  }
}
