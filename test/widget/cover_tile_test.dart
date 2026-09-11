/// A tile holds its size and stays readable, whatever the data does to it.
///
/// The cases here are the ones a real catalogue produces: covers of wildly
/// different shapes, names of one word and of three hundred characters,
/// and titles with no cover at all. A grid that only looks right with
/// well-behaved data is a grid that never looks right.
library;

import 'package:dio/dio.dart';
// Flutter's Title widget sets the OS window title and is not what this
// app means by a title. Hiding it here is the convention across lib/ui.
import 'package:flutter/material.dart' hide Title;
import 'package:flutter_test/flutter_test.dart';
import 'package:manga_reader/data/http/host_http_client.dart';
import 'package:manga_reader/data/http/rate_limiter.dart';
import 'package:manga_reader/design/theme/app_theme.dart';
import 'package:manga_reader/domain/model/identifiers.dart';
import 'package:manga_reader/domain/model/title.dart';
import 'package:manga_reader/ui/browse/cover_tile.dart';

const SourceId source = SourceId('io.example');

HostHttpClient offlineClient() {
  RateLimiter.resetAll();
  return HostHttpClient(dio: Dio(), limiter: RateLimiter());
}

Title titleWith({String name = 'Silent Harbor', String? cover}) => Title(
      id: TitleId(source, 't1'),
      name: name,
      coverRef: cover,
    );

Widget host(Widget child) => MaterialApp(
      theme: AppTheme.build(brightness: Brightness.dark),
      home: Scaffold(body: Center(child: child)),
    );

void main() {
  testWidgets('a tile with no cover keeps its size and shows its name',
      (WidgetTester tester) async {
    await tester.pumpWidget(host(CoverTile(
      client: offlineClient(),
      title: titleWith(),
    )));
    final Size size = tester.getSize(find.byType(CoverTile));
    expect(size.width, greaterThan(0));
    expect(find.text('Silent Harbor'), findsWidgets);
  });

  testWidgets('a one-word name and a very long one both fit the same tile',
      (WidgetTester tester) async {
    final List<Size> sizes = <Size>[];
    for (final String name in <String>[
      'Ash',
      'A ' * 150,
    ]) {
      await tester.pumpWidget(host(CoverTile(
        client: offlineClient(),
        title: titleWith(name: name.trim()),
      )));
      sizes.add(tester.getSize(find.byType(CoverTile)));
      expect(tester.takeException(), isNull);
    }
    expect(sizes.first, sizes.last,
        reason: 'a long name changed the tile size, so a shelf would jump');
  });

  testWidgets('the tile reserves its space before anything loads',
      (WidgetTester tester) async {
    // FR-013: nothing moves when the image arrives, because the space was
    // already the right shape.
    await tester.pumpWidget(host(CoverTile(
      client: offlineClient(),
      title: titleWith(cover: 'https://covers.test/a.png'),
    )));
    final Size before = tester.getSize(find.byType(CoverTile));
    await tester.pump(const Duration(milliseconds: 50));
    expect(tester.getSize(find.byType(CoverTile)), before);
  });

  testWidgets('a tile is a target big enough to hit', (WidgetTester tester) async {
    // FR-021 at the touch profile.
    await tester.pumpWidget(host(CoverTile(
      client: offlineClient(),
      title: titleWith(),
      onOpen: () {},
    )));
    final Size size = tester.getSize(find.byType(CoverTile));
    expect(size.width, greaterThanOrEqualTo(44));
    expect(size.height, greaterThanOrEqualTo(44));
  });

  testWidgets('a tile announces itself to a screen reader',
      (WidgetTester tester) async {
    await tester.pumpWidget(host(CoverTile(
      client: offlineClient(),
      title: titleWith(name: 'Crimson Lantern'),
      onOpen: () {},
    )));
    expect(
      find.bySemanticsLabel(RegExp('Crimson Lantern')),
      findsAtLeastNWidgets(1),
    );
  });

  testWidgets('opening a tile reports which title was opened',
      (WidgetTester tester) async {
    Title? opened;
    final Title t = titleWith();
    await tester.pumpWidget(host(CoverTile(
      client: offlineClient(),
      title: t,
      onOpen: () => opened = t,
    )));
    await tester.tap(find.byType(CoverTile));
    expect(opened, same(t));
  });
}
