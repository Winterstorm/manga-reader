/// T046: the ambient palette travels with focus rather than snapping.
///
/// Two separate claims, and the second is the one that can quietly stop
/// being true. The first is that the room changes at all when the reader
/// points at something. The second is that it *travels* — and a snap
/// looks identical to a travel in any test that only samples the end
/// state, which is why this one samples the middle.
library;

import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart' hide Title;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:manga_reader/app/di.dart';
import 'package:manga_reader/data/http/rate_limiter.dart';
import 'package:manga_reader/design/ambient/ambient_palette.dart';
import 'package:manga_reader/design/theme/app_theme.dart';
import 'package:manga_reader/design/theme/treatments.dart';
import 'package:manga_reader/design/tokens/colour_tokens.dart';
import 'package:manga_reader/domain/model/identifiers.dart';
import 'package:manga_reader/domain/model/title.dart';
import 'package:manga_reader/ui/ambient/ambient_scope.dart';
import 'package:manga_reader/ui/ambient/providers.dart';
import 'package:manga_reader/ui/browse/providers.dart';

const SourceId source = SourceId('io.example');

class _SilentAdapter implements HttpClientAdapter {
  @override
  Future<ResponseBody> fetch(RequestOptions options,
          Stream<Uint8List>? requestStream, Future<void>? cancelFuture) async =>
      ResponseBody.fromBytes(<int>[], 404);

  @override
  void close({bool force = false}) {}
}

Title aTitle(String id) => Title(
      id: TitleId(source, id),
      name: 'Title $id',
      coverRef: 'https://covers.test/$id.png',
    );

/// A palette far enough from the neutral one that a midpoint is
/// unmistakably neither.
ColourTokens tinted(Brightness brightness) =>
    AppTheme.neutralColours(brightness).copyWith(
      ground: const Color(0xFF203040),
      surface: const Color(0xFF2A3A4A),
    );

void main() {
  late AppComponents app;

  Widget host({
    required AmbientDecision decision,
    bool reduced = false,
  }) =>
      ProviderScope(
        overrides: [
          appComponentsProvider.overrideWithValue(app),
          ambientPaletteProvider(Brightness.dark)
              .overrideWith((Ref ref) async => decision),
        ],
        child: MaterialApp(
          theme: AppTheme.build(brightness: Brightness.dark),
          home: Builder(
            builder: (BuildContext context) => MediaQuery(
              data: MediaQuery.of(context).copyWith(disableAnimations: reduced),
              child: AmbientScope(
                child: Builder(
                  builder: (BuildContext context) => ColoredBox(
                    color: Theme.of(context).extension<ColourTokens>()!.ground,
                    child: const SizedBox.expand(),
                  ),
                ),
              ),
            ),
          ),
        ),
      );

  setUp(() {
    RateLimiter.resetAll();
    // The tint treatment on: the chosen direction keeps it at neutral
    // since feature 004's User Story 4, and this tests the mechanism that
    // stays addressable underneath.
    app = AppComponents.build(
      executor: NativeDatabase.memory(),
      transport: Dio()..httpClientAdapter = _SilentAdapter(),
      treatments: Treatments.ambient.copyWith(ambientTint: 1),
    );
  });
  tearDown(() => app.dispose());

  Color groundOf(WidgetTester tester) =>
      tester.widget<ColoredBox>(find.byType(ColoredBox).last).color;

  testWidgets('an accepted palette is reached', (WidgetTester tester) async {
    final ColourTokens target = tinted(Brightness.dark);
    await tester.pumpWidget(host(
      decision: AmbientDecision(
        palette: target,
        accepted: true,
        failures: const <String>[],
      ),
    ));
    await tester.pumpAndSettle();

    expect(groundOf(tester), target.ground);
  });

  testWidgets('it travels: the midpoint is neither end',
      (WidgetTester tester) async {
    // The claim of T046. Without the interpolation this passes through
    // no intermediate value at all, so sampling mid-flight is the only
    // way to tell a travel from a snap.
    final ColourTokens neutral = AppTheme.neutralColours(Brightness.dark);
    final ColourTokens target = tinted(Brightness.dark);
    await tester.pumpWidget(host(
      decision: AmbientDecision(
        palette: target,
        accepted: true,
        failures: const <String>[],
      ),
    ));
    await tester.pump();
    await tester.pump();

    // Half of the continuity duration.
    await tester.pump(const Duration(milliseconds: 60));
    final Color middle = groundOf(tester);
    expect(middle, isNot(equals(neutral.ground)));
    expect(middle, isNot(equals(target.ground)));

    await tester.pumpAndSettle();
    expect(groundOf(tester), target.ground);
  });

  testWidgets('a refused palette leaves the room plain',
      (WidgetTester tester) async {
    // The direction yields to the principle. A cover that cannot produce
    // a legible tint gets the neutral interface, whole.
    final ColourTokens neutral = AppTheme.neutralColours(Brightness.dark);
    await tester.pumpWidget(host(
      decision: AmbientDecision(
        palette: neutral,
        accepted: false,
        failures: const <String>['onGround/ground 3.10:1 below 4.5'],
      ),
    ));
    await tester.pumpAndSettle();

    expect(groundOf(tester), neutral.ground);
  });

  testWidgets('with motion off the palette still arrives, at once',
      (WidgetTester tester) async {
    final ColourTokens target = tinted(Brightness.dark);
    await tester.pumpWidget(host(
      reduced: true,
      decision: AmbientDecision(
        palette: target,
        accepted: true,
        failures: const <String>[],
      ),
    ));
    await tester.pump();
    await tester.pump();

    expect(groundOf(tester), target.ground,
        reason: 'Reduced motion drops the travel, never the destination.');
  });

  group('what lights the room', () {
    test('a pointer leaving one tile for the next does not blank it', () {
      // The between-tiles flicker: a pointer exits tile A as it enters
      // tile B, and the exit must not clear the light B just set.
      final ProviderContainer container = ProviderContainer();
      addTearDown(container.dispose);
      final AmbientSource source = container.read(
        ambientSourceProvider.notifier,
      );

      source.highlight(aTitle('a'), highlighted: true);
      source.highlight(aTitle('b'), highlighted: true);
      source.highlight(aTitle('a'), highlighted: false);

      expect(container.read(ambientSourceProvider)?.id.value, 'b');
    });

    test('the featured title never overrides what the reader points at',
        () {
      final ProviderContainer container = ProviderContainer();
      addTearDown(container.dispose);
      final AmbientSource source = container.read(
        ambientSourceProvider.notifier,
      );

      source.highlight(aTitle('pointed'), highlighted: true);
      source.feature(aTitle('featured'));

      expect(container.read(ambientSourceProvider)?.id.value, 'pointed');
    });
  });
}
