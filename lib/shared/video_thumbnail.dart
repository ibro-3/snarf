import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../core/theme/app_tokens.dart';
import '../features/settings/application/settings_controller.dart';

/// Small, reusable thumbnail with an M3-coloured fallback and a network-error
/// placeholder. Respects the global "hide thumbnails" preference.
///
/// [size] is the square edge used when [width] / [height] are not given; a
/// caller that needs a non-square tile (the library's 16:9 row thumbnail)
/// passes both instead.
class VideoThumbnail extends StatelessWidget {
  const VideoThumbnail({
    super.key,
    this.url,
    this.size = 56,
    this.width,
    this.height,
    this.icon = Icons.movie_outlined,
  });

  final String? url;
  final double size;
  final double? width;
  final double? height;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final w = width ?? size;
    final h = height ?? size;
    bool hidden;
    try {
      hidden = ProviderScope.containerOf(context)
          .read(settingsProvider)
          .behavior
          .hideThumbnails;
    } on Object {
      hidden = false;
    }
    final placeholder = Container(
      width: w,
      height: h,
      decoration: BoxDecoration(
        color: scheme.primaryContainer,
        borderRadius: BorderRadius.circular(AppTokens.thumbnailRadius),
      ),
      child: Icon(icon, color: scheme.onPrimaryContainer),
    );
    if (hidden || url == null || url!.isEmpty) return placeholder;
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppTokens.thumbnailRadius),
      child: Image.network(
        url!,
        width: w,
        height: h,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => placeholder,
      ),
    );
  }
}
