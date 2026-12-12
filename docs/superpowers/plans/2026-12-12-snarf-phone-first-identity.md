# Snarf Phone-First Identity Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Make Snarf feel like one deliberate Android product on phones: icon-only top-right navigation with working back, a settings IA that makes sense with every option live, a de-flattened M3 Expressive phone UI, a real brand mark and launcher identity, and motion plus a media preview player that make it feel finished.

**Architecture:** Three layers change independently. The shell keeps `StatefulShellRoute.indexedStack` (per-branch state and the wide-window `NavigationRail` keep working) but drops the compact `NavigationBar`, adds top-right destination icons and an Android-back interceptor. Settings splits its one long options page into a hub of seven group pages driven by a shared `SettingsGroup` enum and extracted option widgets. Brand and motion are shared widgets under `lib/shared/`, with launcher assets generated from one SVG source. A final phase adds an Android-only in-app preview player to the library.

**Tech Stack:** Flutter (Material 3 Expressive via `material_ui`), Riverpod 3, go_router, freezed/json_serializable, ARB localization (`flutter gen-l10n`), Android Kotlin platform channel `com.ibro3.snarf/platform`, bundled yt-dlp/ffmpeg/aria2c, `video_player` (new, Android only), `rsvg-convert` + ImageMagick for launcher asset generation.

**Spec:** The Design section below (agreed in conversation on 2026-12-12) plus `README.md`. This plan is the spec of record for the changes below.

---

## Design

**Intent.** Snarf is already feature-complete as a downloader but reads as a stack of screens rather than a product on phones. The phone UI is flat, the bottom tab bar competes with in-screen actions, back from Settings exits the app, the options are an ungrouped wall with at least one dead toggle, and the launcher icon is a stock film glyph with no identity. This round makes the phone experience coherent, honest and branded without removing any power feature.

**Goals**
- One navigation model on phones: top-right destination icons, a real back path, state preserved.
- One settings IA: seven groups ordered by use, every visible option wired or gated, dead options gone.
- A phone UI with M3 Expressive hierarchy: tonal containment, emphasized type, spring motion.
- A distinct Snarf mark used in-app and as launcher/themed/monochrome icons plus splash.
- A new feature that completes the loop: preview downloaded media inside the app on Android.

**Non-goals**
- No rename: the product stays **Snarf**.
- No power feature or screen is removed (a confirmed dead toggle is removed, its persisted field stays).
- No iOS/web targets. Desktop keeps working and keeps its rail, keyboard shortcuts and desktop-only options.
- No download-engine changes and no new yt-dlp capabilities.
- No in-app player on desktop (external open stays); no background audio playback.

**Anti-goals**
- An animation that delays or blocks the download path.
- Hiding a power feature so well it cannot be found: every group page is reachable from Settings.
- A branding pass that breaks Material You dynamic color.
- An icon that only works at large sizes or only in color.

**Approaches considered**
- **Navigation:** (A) keep `StatefulShellRoute` and hide the compact bar, adding top-right icons plus a `PopScope` back interceptor; (B) replace the shell with one plain stack. A preserves per-branch state (the pasted URL survives a trip to Library) and the wide rail; B gives a natural stack but loses state and complicates the rail. **A chosen.**
- **Settings:** (A) hub + seven group pages; (B) one reordered long page; (C) search only. A fits phones, keeps each group short, and gives search a place to grow; B is a small win for a big scroll; C searches chaos. **A chosen.**
- **Brand:** (A) evolve the current blue film-strip mark; (B) a new "bitten play" mark; (C) wordmark only. B is meaningful (snarf = bite + media), ownable and legible at 24dp in monochrome; A is the generic glyph the user rejected; C fails the launcher requirement. **B chosen.**
- **New feature:** (A) in-app preview player; (B) home-screen widget; (C) Quick Settings tile. A completes download → watch, uses one dependency and reuses the library; B/C are Android-native busywork with no shared UI. **A chosen.**

**Decisions (mine unless the user corrects them)**
- Snarf Blue `0xFF2563EB` stays the seed; dynamic color stays default.
- Brand accent **Snarf Bite** `0xFFFF6B35` is for the mark and marketing only, never for text where contrast matters.
- Launcher: warm cream background `0xFFFFF3E4` (dark: ink `0xFF0B1220`), blue mark, orange bite crescent.
- Compact top bar: brand mark left; Library and Settings icons right on Download; back arrow plus remaining destination on Library/Settings. On ≥840dp the rail handles destinations and the back arrow is hidden.
- System back on a non-Download branch returns to Download instead of exiting.
- The dead **"Update formats on open"** toggle is removed from the UI; `FormatSettings.updateFormatsOnOpen` stays in the model so old backups load.
- **Cookies from browser** is hidden on Android (Android cannot read other apps' cookie databases); desktop keeps it.
- `video_player` is the only new dependency, used on Android only.

---

## Global Constraints

- Every new animation must respect `MediaQuery.disableAnimationsOf(context)` and use `AppMotion.spatial` / `AppMotion.effects`; never hand-author a duration where a spring token exists.
- M3 values come from the m3-expressive skill references. Anything not published by M3 is labelled **My design decision (not in M3)** in code and in the README.
- No power feature is removed. The one dead toggle goes, and its persisted field stays for backup compatibility.
- All user-facing strings go through ARB: `lib/l10n/app_en.arb` and `lib/l10n/app_es.arb`, then `flutter gen-l10n`. Copy rules: sentence case, second person, no exclamation marks, never blame the user. Spanish translations are required for every new key.
- Follow the existing structure: `features/<feature>/{data,application,presentation}`, shared widgets in `lib/shared`, tokens in `lib/core/theme`.
- Android-first, desktop unbroken: the wide layout, keyboard shortcuts and Linux binaries keep working.
- Touch targets are at least 48dp; text uses M3 role pairs; `outline variant` for dividers.
- Old `settings.json` and backups without new keys must load (freezed defaults).
- Launcher assets are generated from `assets/brand/snarf_mark.svg` by `tool/brand/generate_icons.sh`; never hand-edit a generated PNG.
- Each task must pass `flutter analyze` and its own tests; the branch ends with `QUICK=1 ./tool/check.sh`.

## Review Focus

- Android system back on the Settings or Library branch: returns to Download, never exits, and a pushed detail still pops normally first.
- Any option shown to the user: it is wired to a consumer or it is not shown; platform-inapplicable options never appear as working toggles.
- Reduce motion: every entrance and transition rests with identical layout and nothing stays hidden.
- Player on a missing, deleted or unsupported file: a clear message, no crash, controller disposed.
- Launcher mark at 24dp, in monochrome/themed mode and on the splash: still legible, no clipped bite or triangle.

---

## File Structure

New files:

```
lib/shared/brand_mark.dart                                  SnarfMark painter widget (in-app)
lib/shared/motion.dart                                      fade-through branch transition
lib/features/settings/presentation/settings_groups.dart     SettingsGroup enum + metadata
lib/features/settings/presentation/settings_group_screen.dart
lib/features/settings/presentation/settings_controls.dart   extracted section/toggle/choice/text/number widgets
lib/features/settings/presentation/option_visibility.dart   pure platform-visibility predicates
lib/features/settings/presentation/sections/downloads_options.dart
lib/features/settings/presentation/sections/processing_options.dart
lib/features/settings/presentation/sections/network_options.dart
lib/features/settings/presentation/sections/format_options.dart
lib/features/settings/presentation/sections/updating_options.dart
lib/features/library/application/media_playback.dart        canPreview(path) + extension set
lib/features/library/presentation/media_player_screen.dart
assets/brand/snarf_mark.svg
tool/brand/generate_icons.sh
test/settings_groups_test.dart
test/media_playback_test.dart
android/app/src/main/res/drawable/ic_launcher_monochrome.xml (generated reference; PNGs generated per density)
```

Modified areas:

```
lib/shared/app_shell.dart                    compact bar removal, PopScope, top bar wiring
lib/features/download/presentation/download_screen.dart   hero/composer/cards + AppBar actions
lib/features/library/presentation/library_screen.dart     AppBar back, phone cards, player action
lib/features/settings/presentation/settings_screen.dart   becomes the group hub
lib/features/settings/presentation/options_screen.dart    split, then deleted
lib/core/router.dart                         group route, player route, remove allOptions
lib/core/theme/brand.dart                    mark colors
lib/core/theme/app_tokens.dart               tonal/spacing tokens if needed
lib/core/theme/app_theme.dart                component themes for the de-flattened UI
lib/shared/brand_wordmark.dart               use SnarfMark
lib/l10n/app_en.arb, lib/l10n/app_es.arb
android/app/src/main/res/{mipmap-*,mipmap-anydpi-v26,values,values-night,drawable*}  launcher + splash
fastlane/metadata/android/en-US/images/icon.png
pubspec.yaml                                video_player
README.md
```

---

### Task 1: Compact shell navigation with working back

**Files:**
- Modify: `lib/shared/app_shell.dart` (compact `NavigationBar` block at ~219-236; add `PopScope` around the `Scaffold`)
- Modify: `lib/features/download/presentation/download_screen.dart` (AppBar actions at ~587-644)
- Modify: `lib/features/library/presentation/library_screen.dart` (AppBar at ~135-141)
- Modify: `lib/features/settings/presentation/settings_screen.dart` (AppBar at ~182-187)
- Modify: `lib/l10n/app_en.arb`, `lib/l10n/app_es.arb`
- Test: `test/routing_test.dart` (append to the existing `main`, reusing `pumpApp` and `_overrides`)

**Interfaces:**
- Consumes: `routerProvider`, `StatefulNavigationShell` (`currentIndex`, `goBranch`).
- Produces: no new public API. Screens navigate with `context.go('/library' | '/settings' | '/download')`, which switches shell branches and keeps their state.

- [ ] **Step 1: Write the failing tests**

Append to `test/routing_test.dart`:

```dart
testWidgets('compact shell has no bottom bar and offers top-right destinations', (tester) async {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(pumpApp());
  await tester.pumpAndSettle();

  expect(find.byType(NavigationBar), findsNothing);
  expect(find.byIcon(Icons.video_library_outlined), findsOneWidget);
  expect(find.byIcon(Icons.settings_outlined), findsOneWidget);
});

testWidgets('system back from Settings returns to Download instead of exiting', (tester) async {
  await tester.pumpWidget(pumpApp());
  await tester.pumpAndSettle();

  router.go('/settings');
  await tester.pumpAndSettle();
  expect(find.byType(SettingsScreen), findsOneWidget);

  await tester.binding.handlePopRoute();
  await tester.pumpAndSettle();

  expect(find.byType(DownloadScreen), findsOneWidget);
  expect(router.state.uri.path, '/download');
});

testWidgets('wide shell keeps the navigation rail', (tester) async {
  tester.view.physicalSize = const Size(1200, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(pumpApp());
  await tester.pumpAndSettle();

  expect(find.byType(NavigationRail), findsOneWidget);
  expect(find.byType(NavigationBar), findsNothing);
});
```

- [ ] **Step 2: Run the tests to verify they fail**

Run: `flutter test test/routing_test.dart`
Expected: the compact test fails because a `NavigationBar` exists; the back test fails because back leaves `/settings`.

- [ ] **Step 3: Implement**

In `app_shell.dart`:
- Wrap the returned `Scaffold` in `PopScope(canPop: navigationShell.currentIndex == 0, onPopInvokedWithResult: (didPop, _) { if (!didPop) _onDestinationSelected(0); })`.
- Delete the compact `NavigationBar` (`bottomNavigationBar` becomes `null` unconditionally when not wide; keep the rail branch untouched).
- Keep the rail at ≥840dp with all destinations.

In `download_screen.dart` AppBar actions, before the settings icon add:

```dart
IconButton(
  tooltip: l10n.library,
  icon: const Icon(Icons.video_library_outlined),
  onPressed: () => context.go('/library'),
),
```

and change the settings action from `context.go('/settings')` (already a go, so no behavior change, but keep it symmetric) to remain `context.go('/settings')`.

In `library_screen.dart` and `settings_screen.dart` AppBars:
- On compact (`MediaQuery.sizeOf(context).width < AppTokens.wideBreakpoint`) set `automaticallyImplyLeading: false` and pass `leading: IconButton(tooltip: l10n.download, icon: const Icon(Icons.arrow_back), onPressed: () => context.go('/download'))`.
- On wide, keep no leading (the rail is the way back).
- Library gets a settings action on compact (`context.go('/settings')`); Settings needs no extra action.

Add any missing ARB keys (the existing `l10n.download`, `l10n.library`, `l10n.settings` should cover it; add nothing if they exist).

- [ ] **Step 4: Run the tests to verify they pass**

Run: `flutter test test/routing_test.dart`
Expected: PASS (all routing tests, old and new).

- [ ] **Step 5: Analyze and commit**

Run: `flutter analyze`
Expected: no issues.

```bash
git add lib/shared/app_shell.dart lib/features/download/presentation/download_screen.dart lib/features/library/presentation/library_screen.dart lib/features/settings/presentation/settings_screen.dart lib/l10n test/routing_test.dart
git commit -m "feat(android): icon-only top navigation with working back"
```

---

### Task 2: Settings hub and seven group pages

**Files:**
- Create: `lib/features/settings/presentation/settings_groups.dart`
- Create: `lib/features/settings/presentation/settings_group_screen.dart`
- Create: `lib/features/settings/presentation/settings_controls.dart`
- Create: `lib/features/settings/presentation/sections/downloads_options.dart`
- Create: `lib/features/settings/presentation/sections/processing_options.dart`
- Create: `lib/features/settings/presentation/sections/network_options.dart`
- Create: `lib/features/settings/presentation/sections/format_options.dart`
- Create: `lib/features/settings/presentation/sections/updating_options.dart`
- Modify: `lib/features/settings/presentation/settings_screen.dart` (becomes the hub)
- Modify: `lib/features/settings/presentation/options_screen.dart` (move sections out, then delete the file)
- Modify: `lib/core/router.dart` (remove `allOptions` route at ~77-82; add the group route)
- Modify: `lib/l10n/app_en.arb`, `lib/l10n/app_es.arb`
- Test: `test/settings_groups_test.dart`

**Interfaces:**
- Produces:

```dart
enum SettingsGroup { downloads, quality, network, appearance, storage, engine, advanced }

extension SettingsGroupX on SettingsGroup {
  String label(AppLocalizations l10n);
  String description(AppLocalizations l10n);
  IconData get icon;
}

class SettingsGroupScreen extends ConsumerWidget {
  const SettingsGroupScreen({super.key, required this.group});
  final SettingsGroup group;
}
```

- Route: `/settings/group/:group` (`parentNavigatorKey: rootNavigatorKey`), parsed with `SettingsGroup.values.byName`; an unknown name renders `_NotFoundScreen`.
- Produces in `settings_controls.dart` (top-level, `BuildContext` first):

```dart
Widget settingsSection(BuildContext context, {required String title, VoidCallback? onReset, required List<Widget> children});
Widget settingsToggle(BuildContext context, {required String title, String? description, required bool value, required ValueChanged<bool> onChanged});
Widget settingsChoice(BuildContext context, {required String label, required String value, required List<(String, String)> options, required ValueChanged<String> onChanged});
Widget settingsText(BuildContext context, {required String label, required String value, required ValueChanged<String> onChanged, String? helper});
Widget settingsNumber(BuildContext context, {required String label, required int value, required ValueChanged<int> onChanged, String? helper});
```

- Content mapping (move widgets, do not rewrite their logic):

| Existing content | New group |
|---|---|
| "Download settings" (options) + "Downloads" and "Queue" (settings) | Downloads |
| "Processing settings" + "Format settings" (options) | Quality & processing |
| "Network settings" (options) | Network & access |
| "Appearance" (settings) + nav order editor | Appearance |
| Backup & restore, files manager, logs, cleanup cadence | Storage |
| "Engine" (settings) + "Updating settings" (options) + update manager + PO token | Engine & updates |
| Command templates, filename template, terminal, search prefs, welcome replay | Advanced |

- [ ] **Step 1: Write the failing test**

```dart
// test/settings_groups_test.dart
testWidgets('settings hub opens the quality group', (tester) async {
  await tester.pumpWidget(pumpApp());
  await tester.pumpAndSettle();

  router.go('/settings');
  await tester.pumpAndSettle();

  await tester.tap(find.text('Quality & processing'));
  await tester.pumpAndSettle();

  expect(find.byType(SettingsGroupScreen), findsOneWidget);
  expect(find.text('Embed metadata'), findsOneWidget);
});

test('an unknown group name is not silently mapped', () {
  expect(() => SettingsGroup.values.byName('nope'), throwsArgumentError);
});
```

Reuse the app/container setup from `test/routing_test.dart` (copy `pumpApp` and `_overrides` into this file's own setup, or extract them if the copy grows).

- [ ] **Step 2: Run the test to verify it fails**

Run: `flutter test test/settings_groups_test.dart`
Expected: FAIL because `SettingsGroupScreen` does not exist.

- [ ] **Step 3: Extract the controls and section widgets**

Move the local helpers from `options_screen.dart` (`section`, `toggle`, `choice`, `text`, `number`) into `settings_controls.dart`, preserving their current styling. Move each option block into its section file as a `ConsumerWidget` with a `build` that returns `settingsSection(...)` with the same `l10n` titles and the same `notifier.update` calls. Keep every existing reset action.

- [ ] **Step 4: Build the hub and group screen**

`SettingsScreen` becomes a `Column` with its AppBar and a `ListView` of seven `ListTile`s: leading icon in a tonal container, `title: Text(group.label(l10n))`, `subtitle: Text(group.description(l10n))`, `trailing: const Icon(Icons.chevron_right)`, `onTap: () => context.push('/settings/group/${group.name}')`.

`SettingsGroupScreen` is a `Scaffold` with an AppBar (`title: Text(group.label(l10n))`, back arrow) and a `SingleChildScrollView` that switches on `group` to render the moved sections for that group.

Add ARB keys for the group labels/descriptions that have no existing key (suggested ids: `groupDownloads`, `groupQuality`, `groupNetwork`, `groupAppearance`, `groupStorage`, `groupEngine`, `groupAdvanced`, each with a one-line description). Reuse existing keys (`downloadSettings`, `processingSettings`, `networkSettings`, `appearance`, `engine`) where they match. Spanish translations required.

- [ ] **Step 5: Update the router and delete the old page**

Remove the `allOptions` route. Add:

```dart
GoRoute(
  name: 'settingsGroup',
  path: '/settings/group/:group',
  parentNavigatorKey: rootNavigatorKey,
  builder: (context, state) {
    final group = SettingsGroup.values.asNameMap()[state.pathParameters['group']];
    return group == null
        ? _NotFoundScreen(state: state)
        : SettingsGroupScreen(group: group);
  },
),
```

Delete `options_screen.dart` after its sections are moved.

- [ ] **Step 6: Run the tests to verify they pass**

Run: `flutter test test/settings_groups_test.dart test/routing_test.dart`
Expected: PASS.

- [ ] **Step 7: Analyze and commit**

Run: `flutter analyze`
Expected: no issues.

```bash
git add lib/features/settings lib/core/router.dart lib/l10n test/settings_groups_test.dart
git commit -m "feat(settings): seven-group hub replacing the all-options wall"
```

---

### Task 3: Options audit — dead toggle, Android gating, plain-language helpers

**Files:**
- Create: `lib/features/settings/presentation/option_visibility.dart`
- Modify: `lib/features/settings/presentation/sections/format_options.dart` (remove the `updateFormatsOnOpen` toggle)
- Modify: `lib/features/settings/presentation/sections/network_options.dart` (gate `cookiesFromBrowser`)
- Modify: `lib/features/settings/presentation/settings_controls.dart` (description support)
- Modify: `lib/features/download/data/app_settings.dart` only if a doc comment is needed (keep the field)
- Test: `test/settings_groups_test.dart` (append)

**Interfaces:**
- Produces:

```dart
bool showCookiesFromBrowser(TargetPlatform platform) => platform != TargetPlatform.android;
bool showBinaryPaths(TargetPlatform platform) => platform != TargetPlatform.android;
```

Call sites pass `defaultTargetPlatform` (already imported from `material_ui`).

- [ ] **Step 1: Write the failing tests**

```dart
testWidgets('the dead format toggle is not offered', (tester) async {
  // pump app, go to /settings/group/quality
  expect(find.text('Update formats on open'), findsNothing);
});

test('backups without the removed toggle still decode', () {
  final settings = FormatSettings.fromJson(const {});
  expect(settings.updateFormatsOnOpen, isFalse);
});

test('cookies from browser is hidden only on Android', () {
  expect(showCookiesFromBrowser(TargetPlatform.android), isFalse);
  expect(showCookiesFromBrowser(TargetPlatform.linux), isTrue);
});
```

- [ ] **Step 2: Run the tests to verify they fail**

Run: `flutter test test/settings_groups_test.dart`
Expected: the toggle test and the visibility test fail (functions/behavior missing).

- [ ] **Step 3: Implement**

- Delete the `updateFormatsOnOpen` `settingsToggle` from `format_options.dart`. Keep `FormatSettings.updateFormatsOnOpen` and its default so old JSON still loads.
- Wrap the "Cookies from browser" text field in `if (showCookiesFromBrowser(defaultTargetPlatform))`.
- Add `description`/`helper` support to `settingsToggle`, `settingsText`, `settingsNumber` (`subtitle` on the switch list tile, `helperText` on the input decoration).
- Add one-line descriptions to the options whose meaning is not obvious: YouTube player client, extractor arguments, custom headers, match filters, playlist items, socket timeout, concurrent fragments, buffer size, PO token port.
- Audit rule for the implementer: every visible option must either be read outside `features/settings/presentation` or be explicitly gated as platform-only. `grep -rn "<field>" lib | grep -v features/settings/presentation` is the check; document the result for the option in its code comment.

- [ ] **Step 4: Run the tests to verify they pass**

Run: `flutter test test/settings_groups_test.dart`
Expected: PASS.

- [ ] **Step 5: Analyze and commit**

Run: `flutter analyze`
Expected: no issues.

```bash
git add lib/features/settings lib/l10n test/settings_groups_test.dart
git commit -m "fix(settings): remove dead toggle and gate platform-only options"
```

---

### Task 4: Phone download screen with expressive hierarchy

**Files:**
- Modify: `lib/features/download/presentation/download_screen.dart` (`_primaryPane` at ~753, `_activityPane` at ~1024, `_ResultsPane` at ~1269, `_resultTile` at ~1415, `_MetadataCard` at ~1628)
- Modify: `lib/core/theme/app_theme.dart` (card/text-field/snackbar component themes if needed)
- Modify: `lib/core/theme/app_tokens.dart` (only if a real M3 value is missing)
- Modify: `lib/l10n/app_en.arb`, `lib/l10n/app_es.arb`
- Test: `test/screens_smoke_test.dart`, `test/responsive_layout_test.dart` (append), plus an assertion-level test in `test/expressive_features_test.dart`

**Interfaces:**
- Consumes: `AppMotion`, `AppType`, `SpringIn`/`SpringStagger` from `lib/shared/spring_in.dart`.
- Produces: no public API; widget structure only.

- [ ] **Step 1: Write the failing tests**

```dart
testWidgets('phone download screen uses one full-width primary action', (tester) async {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(pumpApp());
  await tester.pumpAndSettle();

  final button = find.widgetWithText(FilledButton, 'Download');
  expect(button, findsOneWidget);
  expect(tester.getSize(button).width, greaterThan(300));
});
```

- [ ] **Step 2: Run the test to verify it fails**

Run: `flutter test test/screens_smoke_test.dart`
Expected: FAIL while the action row is still a `Wrap` of small buttons.

- [ ] **Step 3: Implement**

In `_primaryPane` on compact:
- Keep the 28dp hero container but set it on `surfaceContainerLow`; set the URL field fill to `surfaceContainerHighest` (M3 filled text field), inner radius stays `outer − padding`.
- Hero headline stays `headlineSmallEmphasized` on compact; supporting text stays one line.
- Replace the `Wrap` action row on compact with: a full-width `FilledButton.icon` Download (56dp tall is **My design decision (not in M3)** if the default 40dp feels small; prefer the M3 40dp default first), a `TextButton.icon` Inspect above it, and the tune action as `IconButton.filledTonal` beside the button.
- Add a section header above results (`titleMediumEmphasized`) and above in-progress downloads, with `outlineVariant` dividers.
- Results: card surface `surfaceContainerLow`, 12dp radius, thumbnail 16:9 with `thumbnailRadius`, title 2 lines `titleMedium`, author/duration `labelMedium` on `onSurfaceVariant`, selection uses `secondaryContainer`.
- Active download cards: `surfaceContainer` container, progress indicator + speed/ETA `bodySmall`, pause/cancel as 48dp icon buttons.
- Add `EdgeInsets.only(bottom: MediaQuery.viewPaddingOf(context).bottom + 24)` to the phone scroll padding.
- Wrap the hero, recent chips, results and active list with `SpringStagger` (existing 40ms/12 cap) so the phone enters in sequence; reduce motion keeps it static.

- [ ] **Step 4: Run the tests to verify they pass**

Run: `flutter test test/screens_smoke_test.dart test/responsive_layout_test.dart test/expressive_features_test.dart`
Expected: PASS.

- [ ] **Step 5: Analyze and commit**

Run: `flutter analyze`
Expected: no issues.

```bash
git add lib/features/download lib/core/theme lib/l10n test
git commit -m "feat(ui): expressive phone download screen"
```

---

### Task 5: Phone library and settings hub visuals

**Files:**
- Modify: `lib/features/library/presentation/library_screen.dart` (`_list` at ~368, `_LibraryItem` at ~642)
- Modify: `lib/features/settings/presentation/settings_screen.dart` (group tiles from Task 2)
- Modify: `lib/features/settings/presentation/settings_group_screen.dart`
- Modify: `lib/core/theme/app_theme.dart` if a component theme is needed
- Test: `test/library_screen_test.dart`, `test/library_compact_test.dart` (append)

**Interfaces:**
- Consumes: `SettingsGroup` from Task 2; existing library providers.
- Produces: no public API.

- [ ] **Step 1: Write the failing test**

```dart
testWidgets('library card uses the tonal card surface and 12dp radius', (tester) async {
  // pump the library with one completed task (existing helper)
  final card = tester.widget<Card>(find.byType(Card).first);
  expect(card.elevation, 0);
  expect((card.shape! as RoundedRectangleBorder).borderRadius, BorderRadius.circular(12));
});
```

- [ ] **Step 2: Run the test to verify it fails**

Run: `flutter test test/library_screen_test.dart`
Expected: FAIL if the card is currently unstyled or differently shaped.

- [ ] **Step 3: Implement**
- Library rows/cards: `surfaceContainerLow`, 12dp radius, 12dp inner padding, 16:9 thumbnail, title `titleMedium` (2 lines), meta `labelMedium` on `onSurfaceVariant`, trailing quick action 48dp.
- Empty and error states use the existing `StateView` with a large icon in a `secondaryContainer` circle.
- Settings hub tiles: leading icon in a 40dp `secondaryContainer` rounded square (`radiusMd` nested with 8dp padding → inner 4dp per `inner = outer − padding`), title `titleMedium`, subtitle `bodySmall`, 24dp section gaps, `outlineVariant` dividers between tiles.
- Group pages: same section widget styling everywhere; max content width 800dp centered on wide windows.
- Filters/sort stay icon buttons with tooltips.

- [ ] **Step 4: Run the tests to verify they pass**

Run: `flutter test test/library_screen_test.dart test/library_compact_test.dart test/settings_groups_test.dart`
Expected: PASS.

- [ ] **Step 5: Analyze and commit**

Run: `flutter analyze`
Expected: no issues.

```bash
git add lib/features/library lib/features/settings lib/core/theme test
git commit -m "feat(ui): tonal library cards and grouped settings hub"
```

---

### Task 6: Snarf brand mark and wordmark

**Files:**
- Create: `lib/shared/brand_mark.dart`
- Modify: `lib/core/theme/brand.dart`
- Modify: `lib/shared/brand_wordmark.dart`
- Modify: `lib/shared/app_shell.dart` (rail leading icon at ~175-179)
- Test: `test/brand_test.dart`

**Interfaces:**
- Produces:

```dart
class SnarfMark extends StatelessWidget {
  const SnarfMark({super.key, this.size = 24, this.markColor, this.biteColor, this.monochrome = false});
  final double size;
  final Color? markColor;   // defaults to colorScheme.primary
  final Color? biteColor;   // defaults to Brand.bite
  final bool monochrome;    // single color silhouette for themed contexts
}
```

- `Brand` adds `static const Color bite = Color(0xFFFF6B35);` and `static const Color canvas = Color(0xFFFFF3E4);`.

- [ ] **Step 1: Write the failing test**

```dart
testWidgets('mark renders at 24 and 96 without overflow', (tester) async {
  for (final size in [24.0, 96.0]) {
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: Center(child: SnarfMark(size: size)))));
    expect(tester.takeException(), isNull);
    expect(find.byType(SnarfMark), findsOneWidget);
  }
});

testWidgets('wordmark uses the mark instead of a stock icon', (tester) async {
  await tester.pumpWidget(const MaterialApp(home: Scaffold(body: BrandWordmark())));
  expect(find.byType(SnarfMark), findsOneWidget);
  expect(find.byIcon(Icons.movie_filter_rounded), findsNothing);
});
```

- [ ] **Step 2: Run the test to verify it fails**

Run: `flutter test test/brand_test.dart`
Expected: FAIL because `SnarfMark` does not exist.

- [ ] **Step 3: Implement the mark**

`SnarfMark` is a `SizedBox.square(size)` with a `CustomPaint` painter. The mark is **My design decision (not in M3)**; draw in normalized coordinates:
1. Orange bite disc: circle centered `(0.78, 0.22)`, radius `0.20`, filled `biteColor` (skip when `monochrome`).
2. Blue pebble: `RRect.fromRectAndRadius(Rect.fromLTWH(0.08, 0.08, 0.84, 0.84), Radius.circular(0.26))`, filled `markColor`; subtract the bite circle with `Path.combine(PathOperation.difference, pebble, biteCircle)`.
3. Play triangle as negative space: subtract the rounded triangle `(0.38, 0.34) → (0.38, 0.70) → (0.68, 0.52)` from the pebble path.
Use `Path.combine` and `Paint()..isAntiAlias = true`. `monochrome` draws only the final silhouette in `markColor`.

Replace the `Icons.movie_filter_rounded` in `BrandWordmark` and in the `NavigationRail` leading with `SnarfMark(size: iconSize)` (rail: `SnarfMark(size: 32)`).

- [ ] **Step 4: Run the test to verify it passes**

Run: `flutter test test/brand_test.dart`
Expected: PASS.

- [ ] **Step 5: Analyze and commit**

Run: `flutter analyze`
Expected: no issues.

```bash
git add lib/shared/brand_mark.dart lib/shared/brand_wordmark.dart lib/core/theme/brand.dart lib/shared/app_shell.dart test/brand_test.dart
git commit -m "feat(brand): bitten-play Snarf mark"
```

---

### Task 7: Launcher icon, themed icon and splash identity

**Files:**
- Create: `assets/brand/snarf_mark.svg`
- Create: `tool/brand/generate_icons.sh`
- Modify: `android/app/src/main/res/mipmap-anydpi-v26/ic_launcher.xml`, `ic_launcher_round.xml`
- Modify: `android/app/src/main/res/mipmap-{m,h,x,xx,xxx}dpi/ic_launcher.png` (generated)
- Create: `android/app/src/main/res/drawable-{m,h,x,xx,xxx}dpi/ic_launcher_foreground.png` (generated; the existing xxxhdpi file is replaced)
- Create: `android/app/src/main/res/drawable-{m,h,x,xx,xxx}dpi/ic_launcher_monochrome.png` (generated)
- Modify: `android/app/src/main/res/values/colors.xml`, create `values-night/colors.xml`
- Modify: `android/app/src/main/res/values-v31/styles.xml`, `values-night-v31/styles.xml`, `drawable/launch_background.xml`, `drawable-v21/launch_background.xml`
- Modify: `fastlane/metadata/android/en-US/images/icon.png` (generated, 512×512)
- Test: shell verification in the script

**Interfaces:**
- Produces: `tool/brand/generate_icons.sh [--check]`. Without flags it regenerates every PNG; with `--check` it generates into a temp dir and exits non-zero on any difference.

- [ ] **Step 1: Write the failing check**

Run: `./tool/brand/generate_icons.sh --check`
Expected: FAIL (`No such file or directory`).

- [ ] **Step 2: Author the SVG source**

`assets/brand/snarf_mark.svg` is a 108×108 viewBox vector of the same geometry as Task 6: cream background is *not* part of the mark file (the adaptive background is a color resource); the SVG contains the orange bite disc, the blue pebble with the bite and play triangle subtracted. Keep the mark inside the 66dp safe zone (18dp margin) so adaptive masking never clips it.

- [ ] **Step 3: Write the generation script**

`tool/brand/generate_icons.sh`:

```bash
#!/usr/bin/env bash
set -euo pipefail
root="$(cd "$(dirname "$0")/../.." && pwd)"
src="$root/assets/brand/snarf_mark.svg"
res="$root/android/app/src/main/res"
out="${1:-}"; check=0
if [[ "${1:-}" == "--check" ]]; then check=1; out="$(mktemp -d)"; trap 'rm -rf "$out"' EXIT; else out="$res"; fi
render() { rsvg-convert -w "$2" -h "$2" "$src" -o "$1"; }
for pair in "mdpi 48" "hdpi 72" "xhdpi 96" "xxhdpi 144" "xxxhdpi 192"; do
  set -- $pair; render "$out/mipmap-$1/ic_launcher.png" "$2"
done
for pair in "mdpi 108" "hdpi 162" "xhdpi 216" "xxhdpi 324" "xxxhdpi 432"; do
  set -- $pair
  render "$out/drawable-$1/ic_launcher_foreground.png" "$2"
done
# monochrome: same silhouette in white on transparent
rsvg-convert -w 432 -h 432 "$src" -o "$out/drawable-xxxhdpi/ic_launcher_monochrome.png"
mkdir -p "$out/fastlane"
rsvg-convert -w 512 -h 512 "$src" -o "$out/fastlane/icon.png"
if (( check )); then
  diff -r "$out" "$res" >/dev/null && diff "$out/fastlane/icon.png" "$root/fastlane/metadata/android/en-US/images/icon.png" >/dev/null
fi
```

(Adjust the monochrome rendering if the SVG keeps colors: use a white-fill copy via `magick` or a second SVG group. The final monochrome PNG must be a single-color silhouette, not the colored mark.)

- [ ] **Step 4: Wire Android resources**

- `values/colors.xml`: `ic_launcher_background` → `#FFF3E4`, `snarf_brand` → `#FFF3E4`.
- `values-night/colors.xml`: same names → `#0B1220`.
- `ic_launcher.xml` and `ic_launcher_round.xml` add `<monochrome android:drawable="@drawable/ic_launcher_monochrome" />`.
- `values-v31/styles.xml` keeps `windowSplashScreenBackground: @color/snarf_brand` and `windowSplashScreenAnimatedIcon: @mipmap/ic_launcher`.
- `drawable/launch_background.xml` and `drawable-v21/launch_background.xml`: layer-list with the brand color plus the mark centered (use `@mipmap/ic_launcher` as the bitmap item; it is a PNG on legacy densities).
- Regenerate with `./tool/brand/generate_icons.sh`.

- [ ] **Step 5: Verify**

Run: `./tool/brand/generate_icons.sh --check`
Expected: exit 0, no diff.

Run: `magick identify android/app/src/main/res/mipmap-xxxhdpi/ic_launcher.png fastlane/metadata/android/en-US/images/icon.png`
Expected: `192x192` and `512x512`.

- [ ] **Step 6: Commit**

```bash
git add assets/brand tool/brand android/app/src/main/res fastlane/metadata/android/en-US/images/icon.png
git commit -m "feat(brand): generated launcher, themed and splash identity"
```

---

### Task 8: Motion — branch fade-through and completion moment

**Files:**
- Create: `lib/shared/motion.dart`
- Modify: `lib/shared/app_shell.dart` (wrap `navigationShell`, completion listener at ~64-94)
- Modify: `lib/shared/spring_in.dart` if a reusable primitive is missing
- Test: `test/motion_application_test.dart`, `test/spring_widgets_test.dart` (append)

**Interfaces:**
- Produces:

```dart
class FadeThroughSwitcher extends StatelessWidget {
  const FadeThroughSwitcher({super.key, required this.index, required this.child});
  final int index;      // change triggers the transition
  final Widget child;
}
```

- [ ] **Step 1: Write the failing tests**

```dart
testWidgets('branch switch fades through and settles', (tester) async {
  await tester.pumpWidget(_host(const FadeThroughSwitcher(index: 0, child: Text('A'))));
  await tester.pumpWidget(_host(const FadeThroughSwitcher(index: 1, child: Text('B'))));
  await tester.pump();
  expect(find.text('B'), findsOneWidget);
  await tester.pumpAndSettle();
  expect(find.text('A'), findsNothing);
});

testWidgets('reduce motion swaps instantly', (tester) async {
  tester.platformDispatcher.accessibilityFeaturesTestValue = FakeAccessibilityFeatures(disableAnimations: true);
  addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
  await tester.pumpWidget(_host(const FadeThroughSwitcher(index: 0, child: Text('A'))));
  await tester.pumpWidget(_host(const FadeThroughSwitcher(index: 1, child: Text('B'))));
  await tester.pump();
  expect(find.text('A'), findsNothing);
  expect(find.text('B'), findsOneWidget);
});
```

- [ ] **Step 2: Run the tests to verify they fail**

Run: `flutter test test/motion_application_test.dart`
Expected: FAIL because `FadeThroughSwitcher` does not exist.

- [ ] **Step 3: Implement**
- `FadeThroughSwitcher`: `AnimatedSwitcher` keyed by `index`; outgoing child fades out, incoming fades in with a 0.96 → 1 scale using an effects spring (opacity/color never overshoot). When `MediaQuery.disableAnimationsOf(context)` is true, return `child` directly.
- Wrap `navigationShell` in `AppShell` with `FadeThroughSwitcher(index: navigationShell.currentIndex, child: navigationShell)`.
- Completion moment: keep the shell snackbar, but lead its content with a `SpringStatusIcon` (existing) in the done state and shorten the message to the downloaded title; haptic stays Android-only. No new duration.
- Leave the existing 40ms list stagger and hero entrance untouched.

- [ ] **Step 4: Run the tests to verify they pass**

Run: `flutter test test/motion_application_test.dart test/spring_widgets_test.dart`
Expected: PASS.

- [ ] **Step 5: Analyze and commit**

Run: `flutter analyze`
Expected: no issues.

```bash
git add lib/shared test/motion_application_test.dart test/spring_widgets_test.dart
git commit -m "feat(motion): fade-through destinations and completion moment"
```

---

### Task 9: In-app media preview player (new feature)

**Files:**
- Modify: `pubspec.yaml` (`video_player: ^2.10.0`; use the latest 2.x resolved by `flutter pub add video_player`)
- Create: `lib/features/library/application/media_playback.dart`
- Create: `lib/features/library/presentation/media_player_screen.dart`
- Modify: `lib/core/router.dart` (add `/library/:id/player`)
- Modify: `lib/features/library/presentation/library_detail_screen.dart` (add the Play action)
- Test: `test/media_playback_test.dart`

**Interfaces:**
- Produces:

```dart
/// Extensions ExoPlayer can preview on Android.
const Set<String> kPreviewExtensions = {'mp4', 'mkv', 'webm', 'm4a', 'mp3', 'ogg', 'opus', 'flac', 'wav'};
bool canPreview(String path); // lowercases the extension and checks the set
```

- `MediaPlayerScreen({super.key, required this.task})` is a `ConsumerStatefulWidget` pushed on the root navigator. It is only reachable when `AppPlatform.isAndroid` and `canPreview(task.filePath)`.

- [ ] **Step 1: Write the failing tests**

```dart
test('canPreview accepts ExoPlayer media and rejects documents', () {
  expect(canPreview('/tmp/a.MP4'), isTrue);
  expect(canPreview('/tmp/a.mkv'), isTrue);
  expect(canPreview('/tmp/a.pdf'), isFalse);
  expect(canPreview('/tmp/a'), isFalse);
});
```

- [ ] **Step 2: Run the test to verify it fails**

Run: `flutter test test/media_playback_test.dart`
Expected: FAIL because `canPreview` does not exist.

- [ ] **Step 3: Implement the helper**

`media_playback.dart`: split on `.` with `path.extension`-style logic (no new dependency; `package:path` is already a dependency), lowercase, check the set. Empty extension → false.

- [ ] **Step 4: Implement the screen**

- `late final VideoPlayerController _controller = VideoPlayerController.file(File(task.filePath!));`
- `initState`: `_controller.initialize().then(...)` guarded by `mounted`; on error set `_error = true`.
- Body: when `_error`, `StateView` with a friendly message and a "Open with another app" action (`AppPlatform.openFile`). Else `AspectRatio(aspectRatio: _controller.value.aspectRatio, child: VideoPlayer(_controller))`, a `VideoProgressIndicator` (or `Slider`) seeking, a play/pause `IconButton.filled`, and elapsed/total `labelMedium` labels.
- AppBar: the task title, one line, ellipsized.
- `dispose`: `_controller.dispose()`.
- Route: `GoRoute(name: 'mediaPlayer', path: 'player', parentNavigatorKey: rootNavigatorKey, builder: ...)` nested under the library detail route so the path is `/library/:id/player`.
- Library detail: show `FilledButton.tonalIcon(icon: Icon(Icons.play_arrow), label: Text(l10n.preview))` only when `AppPlatform.isAndroid && canPreview(path)`; otherwise keep the existing Open action.

Add ARB keys `preview`, `previewUnavailable`, `openWithAnotherApp` in English and Spanish.

- [ ] **Step 5: Run the tests to verify they pass**

Run: `flutter test test/media_playback_test.dart`
Expected: PASS.

Run: `flutter test` on Linux
Expected: the player widget is never initialized in tests; no plugin exception.

- [ ] **Step 6: README + full verification**

Update `README.md` Features (preview player, phone navigation) and Design decisions (mark geometry, icon generation, top-right navigation as a user-chosen departure from M3's compact navigation bar).

Run: `flutter analyze && QUICK=1 ./tool/check.sh`
Expected: no issues; all checks pass.

- [ ] **Step 7: Commit**

```bash
git add pubspec.yaml pubspec.lock lib/features/library lib/core/router.dart lib/l10n README.md test/media_playback_test.dart
git commit -m "feat(android): in-app media preview player"
```

---

## Self-Review Notes

- **Spec coverage:** navigation (Task 1), flat phone UI (Tasks 4-5), options order/grouping/dead options (Tasks 2-3), icon/identity (Tasks 6-7), animations (Task 8), new feature (Task 9).
- **Open values:** exact tonal container pairings are M3 roles, not invented numbers; the only product-level numbers are the mark geometry (labelled a design decision) and the 24dp list padding, which the implementer can settle against the existing tokens.
- **Type consistency:** `SettingsGroup`, `SettingsGroupScreen`, `SnarfMark`, `FadeThroughSwitcher`, `canPreview` are defined once and consumed by later tasks with the same names.
