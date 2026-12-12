import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../shared/brand_wordmark.dart';

/// First-run welcome sheet: a short tour of the download flow.
///
/// From M3 (containment.md): 28dp top corners, surfaceContainerLow,
/// max-width 640dp, drag handle.
Future<void> showWelcomeSheet(
  BuildContext context, {
  required VoidCallback onDone,
}) {
  final scheme = Theme.of(context).colorScheme;
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    useSafeArea: true,
    backgroundColor: scheme.surfaceContainerLow,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(
        top: Radius.circular(AppTokens.bottomSheetRadius),
      ),
    ),
    constraints: const BoxConstraints(maxWidth: AppTokens.sheetMaxWidth),
    builder: (context) => _WelcomeSheet(onDone: onDone),
  );
}

class _WelcomeSheet extends StatelessWidget {
  const _WelcomeSheet({required this.onDone});

  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final theme = Theme.of(context).textTheme;
    final l10n = l10nOf(context);
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const BrandWordmark(),
            const SizedBox(height: 16),
            Text(
              l10n.welcomeTitle,
              style: AppType.headlineSmallEmphasized.copyWith(
                color: scheme.onSurface,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              l10n.welcomeBody,
              style: theme.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
            ),
            const SizedBox(height: 16),
            _WelcomeStep(
              icon: Icons.link,
              title: l10n.welcomeStepPasteTitle,
              body: l10n.welcomeStepPasteBody,
            ),
            _WelcomeStep(
              icon: Icons.download,
              title: l10n.welcomeStepDownloadTitle,
              body: l10n.welcomeStepDownloadBody,
            ),
            _WelcomeStep(
              icon: Icons.video_library_outlined,
              title: l10n.welcomeStepLibraryTitle,
              body: l10n.welcomeStepLibraryBody,
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: () {
                Navigator.of(context).pop();
                onDone();
              },
              child: Text(l10n.welcomeStart),
            ),
          ],
        ),
      ),
    );
  }
}

class _WelcomeStep extends StatelessWidget {
  const _WelcomeStep({
    required this.icon,
    required this.title,
    required this.body,
  });

  final IconData icon;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final theme = Theme.of(context).textTheme;
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: CircleAvatar(
        backgroundColor: scheme.secondaryContainer,
        foregroundColor: scheme.onSecondaryContainer,
        child: Icon(icon, size: 20),
      ),
      title: Text(
        title,
        style: theme.titleSmall?.copyWith(color: scheme.onSurface),
      ),
      subtitle: Text(
        body,
        style: theme.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
      ),
    );
  }
}
