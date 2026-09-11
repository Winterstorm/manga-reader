/// The application widget: themes, routes and the one place the screens
/// are named.
///
/// Screens are handed to the router as builders rather than imported by it
/// (see `lib/ui/shell/routes.dart`), so this file is the only one that
/// knows both which screens exist and which routing package is in use.
library;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart' hide Title;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../design/theme/app_theme.dart';
import '../design/tokens/density_tokens.dart';
import '../domain/model/identifiers.dart';
import '../domain/model/title.dart';
import '../ui/browse/browse_screen.dart';
import '../ui/detail/detail_screen.dart';
import '../ui/search/search_screen.dart';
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
    // T062–T068 replace this one. It is wired now so the route is
    // exercised rather than declared and never taken.
    settings: (BuildContext context) => const _NotBuiltYet(what: 'Settings'),
    title: (
      BuildContext context,
      String sourceId,
      String titleId,
      String? from,
    ) =>
        DetailScreen(
          titleId: TitleId(SourceId(sourceId), titleId),
          // The cover flies only when the route says where it came from.
          heroTag: from == null
              ? null
              : coverHeroTag(from, sourceId, titleId),
        ),
  );

  @override
  Widget build(BuildContext context) {
    final DensityProfile density = _densityForPlatform();
    return MaterialApp.router(
      title: 'MangaReader',
      debugShowCheckedModeBanner: false,
      theme: widget.components.themeFor(Brightness.light, density: density),
      darkTheme: widget.components.themeFor(Brightness.dark, density: density),
      routerConfig: _router,
    );
  }

  /// Chosen from the platform, not from the window size: a phone held in
  /// landscape is still a phone, and a small desktop window is still driven
  /// by a pointer. The third profile is defined and not built (FR-007a).
  static DensityProfile _densityForPlatform() => switch (defaultTargetPlatform) {
        TargetPlatform.android || TargetPlatform.iOS => DensityProfile.touch,
        _ => DensityProfile.pointer,
      };
}

/// A placeholder that says so. Better than a route that silently does
/// nothing, and it disappears with the task that builds the real screen.
class _NotBuiltYet extends StatelessWidget {
  const _NotBuiltYet({required this.what});

  final String what;

  @override
  Widget build(BuildContext context) {
    final Tokens t = context.tokens;
    return Scaffold(
      backgroundColor: t.colour.ground,
      appBar: AppBar(
        backgroundColor: t.colour.ground,
        foregroundColor: t.colour.onGround,
        title: Text(what, style: t.type.titleSmall),
      ),
      body: Center(
        child: Text(
          '$what is not built yet.',
          style: t.type.body.copyWith(color: t.colour.onSurfaceMuted),
        ),
      ),
    );
  }
}
