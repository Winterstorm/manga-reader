/// The application widget: themes, routes and the one place the screens
/// are named.
///
/// Screens are handed to the router as builders rather than imported by it
/// (see `lib/ui/shell/routes.dart`), so this file is the only one that
/// knows both which screens exist and which routing package is in use.
library;

import 'package:flutter/material.dart' hide Title;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../data/settings/appearance_store.dart';
import '../data/source/registry/source_registry.dart';
import '../ui/shell/density.dart';
import '../ui/shell/focus.dart';
import '../domain/model/chapter.dart';
import '../domain/model/identifiers.dart';
import '../domain/model/title.dart';
import '../ui/browse/browse_screen.dart';
import '../ui/detail/detail_screen.dart';
import '../ui/browse/highlights.dart';
import '../ui/reader/reader_screen.dart';
import '../ui/search/search_screen.dart';
import '../ui/settings/appearance_settings.dart';
import '../ui/settings/providers.dart';
import '../ui/settings/cache_settings.dart';
import '../ui/settings/capability_log.dart';
import '../ui/settings/content_settings.dart';
import '../ui/settings/settings_screen.dart';
import '../ui/settings/source_settings.dart';
import '../ui/settings/sources_screen.dart';
import '../ui/shell/product.dart';
import '../ui/shell/routes.dart';
import 'di.dart';

class MangaReaderApp extends ConsumerStatefulWidget {
  const MangaReaderApp({required this.components, super.key});

  final AppComponents components;

  @override
  ConsumerState<MangaReaderApp> createState() => _MangaReaderAppState();
}

class _MangaReaderAppState extends ConsumerState<MangaReaderApp> {
  late final GoRouter _router = buildRouter(
    browse: (BuildContext context) => BrowseScreen(
      onOpenTitle: (Title title, String placement) => context.push(
        Routes.titlePath(
          sourceId: title.id.source.value,
          titleId: title.id.value,
          from: placement,
        ),
      ),
      onOpenSearch: () => context.push(Routes.search),
      // The same route feature 003's resume takes: the reader restores
      // the stored page itself, and a next chapter has none to restore.
      onContinueReading: (ContinueReadingCell cell) => context.push(
        Routes.readerPath(
          sourceId: cell.chapter.title.source.value,
          titleId: cell.chapter.title.value,
          chapterId: cell.chapter.value,
        ),
      ),
      onOpenSettings: () => context.push(Routes.settingsSources),
    ),
    search: (BuildContext context) => SearchScreen(
      onOpenTitle: (Title title, String placement) => context.push(
        Routes.titlePath(
          sourceId: title.id.source.value,
          titleId: title.id.value,
          from: placement,
        ),
      ),
    ),
    reader: (
      BuildContext context,
      String sourceId,
      String titleId,
      String chapterId,
    ) =>
        ReaderScreen(
          chapter: ChapterId(
            TitleId(SourceId(sourceId), titleId),
            chapterId,
          ),
          onClose: () => context.pop(),
        ),
    settings: (BuildContext context) => SettingsScreen(
      onOpenSources: () => context.push(Routes.settingsSources),
      onOpenContent: () => context.push(Routes.settingsContent),
      onOpenAppearance: () => context.push(Routes.settingsAppearance),
      onOpenStorage: () => context.push(Routes.settingsStorage),
      onOpenBlocked: () => context.push(Routes.settingsBlocked),
    ),
    settingsPages: <String, WidgetBuilder>{
      Routes.settingsContent: (BuildContext context) =>
          const ContentSettingsScreen(),
      Routes.settingsAppearance: (BuildContext context) =>
          const AppearanceSettingsScreen(),
      Routes.settingsStorage: (BuildContext context) =>
          const CacheSettingsScreen(),
      Routes.settingsBlocked: (BuildContext context) =>
          const CapabilityLogScreen(),
      Routes.settingsSources: (BuildContext context) => SourcesScreen(
            onOpenSource: (RegisteredSource source) => context.push(
              Routes.sourceSettingsPath(source.id.value),
            ),
          ),
    },
    sourceSettings: (BuildContext context, String sourceId) =>
        SourceSettingsScreen(sourceId: SourceId(sourceId)),
    title: (
      BuildContext context,
      String sourceId,
      String titleId,
      String? from,
    ) =>
        DetailScreen(
          titleId: TitleId(SourceId(sourceId), titleId),
          onOpenChapter: (Chapter chapter) => context.push(
            Routes.readerPath(
              sourceId: sourceId,
              titleId: titleId,
              chapterId: chapter.id.value,
            ),
          ),
          // The cover flies only when the route says where it came from.
          heroTag: from == null
              ? null
              : coverHeroTag(from, sourceId, titleId),
        ),
  );

  @override
  Widget build(BuildContext context) => MaterialApp.router(
        title: productName,
        debugShowCheckedModeBanner: false,
        // Following the platform until the reader says otherwise, and
        // following it again the moment they set it back (FR-003d).
        themeMode: _forcedMode ?? ref.watch(appearanceProvider).when(
              data: _modeFor,
              // Never guess mid-read: while the stored choice is being
              // read, the platform's own answer is the right one.
              loading: () => ThemeMode.system,
              error: (Object e, StackTrace s) => ThemeMode.system,
            ),
        // A starting point only. The real profile needs a MediaQuery and
        // the mouse tracker, neither of which exists above MaterialApp,
        // so DensityScope re-themes underneath it.
        theme: widget.components.themeFor(Brightness.light),
        darkTheme: widget.components.themeFor(Brightness.dark),
        builder: (BuildContext context, Widget? child) => DensityScope(
          components: widget.components,
          child: DirectionalFocus(child: child ?? const SizedBox.shrink()),
        ),
        routerConfig: _router,
      );

  /// A development aid: `--dart-define=APPEARANCE=light` (or `dark`) pins
  /// the theme for a build, to look at one theme on a device without
  /// touching the reader's stored choice. Unset in every release that
  /// ships, where the stored choice rules (FR-003d).
  static const String _forcedAppearance =
      String.fromEnvironment('APPEARANCE');

  static ThemeMode? get _forcedMode => switch (_forcedAppearance) {
        'light' => ThemeMode.light,
        'dark' => ThemeMode.dark,
        _ => null,
      };

  static ThemeMode _modeFor(AppearanceChoice choice) => switch (choice) {
        AppearanceChoice.followPlatform => ThemeMode.system,
        AppearanceChoice.alwaysLight => ThemeMode.light,
        AppearanceChoice.alwaysDark => ThemeMode.dark,
      };
}
