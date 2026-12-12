import 'package:material_ui/material_ui.dart';

import '../core/theme/app_tokens.dart';
import '../core/theme/brand.dart';

/// The Snarf mark and wordmark.
///
/// The mark is a rounded container in the primary container role holding a
/// media icon; the wordmark uses the M3 title large emphasized type token.
class BrandWordmark extends StatelessWidget {
  const BrandWordmark({super.key, this.iconSize = 24, this.showText = true});

  /// Optical size of the mark's icon, in logical pixels.
  final double iconSize;

  /// Whether the "Snarf" wordmark is shown next to the mark.
  final bool showText;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppTokens.radiusSm),
            color: scheme.primaryContainer,
          ),
          child: Icon(
            Icons.movie_filter_rounded,
            size: iconSize,
            color: scheme.onPrimaryContainer,
          ),
        ),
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
