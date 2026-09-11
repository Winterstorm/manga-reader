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

import '../design/theme/app_theme.dart';
import '../ui/shell/density.dart';
import '../ui/shell/focus.dart';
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
  Widget build(BuildContext context) => MaterialApp.router(
        title: 'MangaReader',
        debugShowCheckedModeBanner: false,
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
