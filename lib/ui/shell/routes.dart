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
  static const String reader =
      '/title/:sourceId/:titleId/chapter/:chapterId';

  static String readerPath({
    required String sourceId,
    required String titleId,
    required String chapterId,
  }) =>
      '/title/$sourceId/$titleId/chapter/$chapterId';
  static const String settingsContent = '/settings/content';
  static const String settingsAppearance = '/settings/appearance';
  static const String settingsSources = '/settings/sources';
  static const String settingsStorage = '/settings/storage';
  static const String settingsBlocked = '/settings/blocked';
  static const String settingsSource = '/settings/sources/:sourceId';

  static String sourceSettingsPath(String sourceId) =>
      '/settings/sources/$sourceId';

  static String titlePath({
    required String sourceId,
    required String titleId,
    String? from,
  }) =>
      from == null
          ? '/title/$sourceId/$titleId'
          : '/title/$sourceId/$titleId?from=${Uri.encodeComponent(from)}';
}

/// Where a cover is being shown, for the shared-element transition.
///
/// A hero tag must be unique within a route, and the same title
/// legitimately appears in the browse hero and on a shelf at the same
/// time. So the tag is scoped by placement, and the placement travels to
/// the detail screen in the route — which is also why a deep link, which
/// has no placement, simply gets no shared element instead of flying the
/// wrong cover.
String coverHeroTag(String placement, String sourceId, String titleId) =>
    'cover:$placement:$sourceId/$titleId';

/// Builds the router. Screens are injected rather than imported here, so
/// that this file stays the only place that knows the routing package
/// exists and the screens stay testable without it.
GoRouter buildRouter({
  required Widget Function(BuildContext) browse,
  required Widget Function(BuildContext) search,
  required Widget Function(
    BuildContext context,
    String sourceId,
    String titleId,
    String? from,
  ) title,
  required Widget Function(
    BuildContext context,
    String sourceId,
    String titleId,
    String chapterId,
  ) reader,
  required Widget Function(BuildContext) settings,
  required Map<String, WidgetBuilder> settingsPages,
  required Widget Function(BuildContext, String sourceId) sourceSettings,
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
            state.uri.queryParameters['from'],
          ),
        ),
        GoRoute(
          path: Routes.reader,
          builder: (BuildContext context, GoRouterState state) => reader(
            context,
            state.pathParameters['sourceId']!,
            state.pathParameters['titleId']!,
            state.pathParameters['chapterId']!,
          ),
        ),
        GoRoute(
          path: Routes.settings,
          builder: (BuildContext context, GoRouterState state) =>
              settings(context),
        ),
        for (final MapEntry<String, WidgetBuilder> page
            in settingsPages.entries)
          GoRoute(
            path: page.key,
            builder: (BuildContext context, GoRouterState state) =>
                page.value(context),
          ),
        GoRoute(
          path: Routes.settingsSource,
          builder: (BuildContext context, GoRouterState state) =>
              sourceSettings(context, state.pathParameters['sourceId']!),
        ),
      ],
    );
