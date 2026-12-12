/// The Aurora UI direction on the highlight cells (feature 004, User Story
/// 4, FR-024, FR-027).
library;

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart' hide Title;
import 'package:flutter_test/flutter_test.dart';
import 'package:manga_reader/data/http/host_http_client.dart';
import 'package:manga_reader/data/http/rate_limiter.dart';
import 'package:manga_reader/design/theme/app_theme.dart';
import 'package:manga_reader/domain/model/identifiers.dart';
import 'package:manga_reader/ui/browse/highlight_cell.dart';

final Uint8List onePixelPng = Uint8List.fromList(<int>[
  0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0x00, 0x00, 0x00, 0x0D,
  0x49, 0x48, 0x44, 0x52, 0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01,
  0x08, 0x06, 0x00, 0x00, 0x00, 0x1F, 0x15, 0xC4, 0x89, 0x00, 0x00, 0x00,
  0x0A, 0x49, 0x44, 0x41, 0x54, 0x78, 0x9C, 0x63, 0x00, 0x01, 0x00, 0x00,
  0x05, 0x00, 0x01, 0x0D, 0x0A, 0x2D, 0xB4, 0x00, 0x00, 0x00, 0x00, 0x49,
  0x45, 0x4E, 0x44, 0xAE, 0x42, 0x60, 0x82,
]);

const SourceId source = SourceId('test.source');

Widget host(CellTone tone, {Brightness brightness = Brightness.light}) =>
    MaterialApp(
      theme: AppTheme.build(brightness: brightness),
      home: Scaffold(
        body: SizedBox(
          width: 360,
          child: HighlightCellView(
            client: HostHttpClient(dio: Dio(), limiter: RateLimiter()),
            source: source,
            reason: 'Reason ${tone.name}',
            name: 'A Title',
            shape: CellShape.compact,
            tone: tone,
            progress: tone == CellTone.gradient ? 0.5 : null,
            progressLabel: tone == CellTone.gradient ? 'Page 6 of 12' : null,
            imageOverride: MemoryImage(onePixelPng),
          ),
        ),
      ),
    );

BoxDecoration cellDecoration(WidgetTester tester) => tester
    .widgetList<DecoratedBox>(find.byType(DecoratedBox))
    .map((DecoratedBox b) => b.decoration)
    .whereType<BoxDecoration>()
    .firstWhere((BoxDecoration d) =>
        d.gradient != null || d.border != null);

void main() {
  for (final Brightness brightness in Brightness.values) {
    testWidgets('Continue reading sits on the brand gradient '
        '(${brightness.name})', (WidgetTester tester) async {
      await tester.pumpWidget(host(CellTone.gradient, brightness: brightness));
      final BoxDecoration d = cellDecoration(tester);
      expect(d.gradient, isA<LinearGradient>());
      expect((d.gradient! as LinearGradient).colors,
          AppTheme.brandFor(brightness).gradient);

      final Color onGradient = AppTheme.brandFor(brightness).onGradient;
      for (final String text in <String>['A Title', 'Page 6 of 12']) {
        // The cover's placeholder also names the title; the cell's own
        // text is the one outside the cover.
        final Iterable<Text> own = tester
            .widgetList<Text>(find.text(text))
            .where((Text w) => w.style?.color != null);
        expect(own.map((Text w) => w.style!.color), contains(onGradient),
            reason: '$text is drawn in the colour verified on the gradient');
        expect(own.map((Text w) => w.style!.color),
            isNot(contains(AppTheme.neutralColours(brightness).onSurface)));
      }
    });
  }

  final Map<CellTone, String> tagOf = <CellTone, String>{
    CellTone.fresh: 'fresh',
    CellTone.updated: 'updated',
    CellTone.ranked: 'ranked',
  };

  for (final MapEntry<CellTone, String> e in tagOf.entries) {
    testWidgets('a ${e.value} cell says its reason in words, on its tag',
        (WidgetTester tester) async {
      await tester.pumpWidget(host(e.key));
      final Text reason = tester.widget<Text>(find.text('Reason ${e.key.name}'));
      final brand = AppTheme.brandFor(Brightness.light);
      final expected = switch (e.key) {
        CellTone.fresh => brand.fresh,
        CellTone.updated => brand.updated,
        _ => brand.ranked,
      };
      expect(reason.style?.color, expected.ink);
      final DecoratedBox tag = tester.widget<DecoratedBox>(find
          .ancestor(
              of: find.text('Reason ${e.key.name}'),
              matching: find.byType(DecoratedBox))
          .first);
      expect((tag.decoration as BoxDecoration).color, expected.background);
      expect(cellDecoration(tester).gradient, isNull,
          reason: 'only Continue reading takes the gradient');
    });
  }
}
