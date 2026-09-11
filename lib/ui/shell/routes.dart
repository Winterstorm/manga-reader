/// Routing.
///
/// Routes carry identifiers and never objects. That is not tidiness: it is
/// what keeps a future go_router migration confined to this file, and what
/// makes a deep link into a title work when the app was not already
/// holding that title in memory.
library;

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

abstract final class Routes {
  static const String browse = '/';
  static const String search = '/search';
  static const String title = '/title/:sourceId/:titleId';
  static const String settings = '/settings';

  static String titlePath({required String sourceId, required String titleId}) =>
      '/title/$sourceId/$titleId';
}

/// Builds the router. Screens are injected rather than imported here, so
/// that this file stays the only place that knows the routing package
/// exists and the screens stay testable without it.
GoRouter buildRouter({
  required Widget Function(BuildContext) browse,
  required Widget Function(BuildContext) search,
  required Widget Function(BuildContext, String sourceId, String titleId) title,
  required Widget Function(BuildContext) settings,
}) =>
    GoRouter(
      initialLocation: Routes.browse,
      routes: <RouteBase>[
        GoRoute(
          path: Routes.browse,
          builder: (BuildContext context, GoRouterState state) =>
              browse(context),
        ),
        GoRoute(
          path: Routes.search,
          builder: (BuildContext context, GoRouterState state) =>
              search(context),
        ),
        GoRoute(
          path: Routes.title,
          builder: (BuildContext context, GoRouterState state) => title(
            context,
            state.pathParameters['sourceId']!,
            state.pathParameters['titleId']!,
          ),
        ),
        GoRoute(
          path: Routes.settings,
          builder: (BuildContext context, GoRouterState state) =>
              settings(context),
        ),
      ],
    );
