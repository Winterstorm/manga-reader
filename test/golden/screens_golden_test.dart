/// Pictures of every screen, in both themes, at two text sizes, under
/// both visual configurations (T069, T070, SC-011, SC-003a).
///
/// The reversibility half is the one that matters most and is easiest to
/// let rot. "We can change the visual direction later" is a promise
/// until something renders every screen with every treatment turned off
/// and requires the result to be coherent. Ambient theming is the most
/// structurally invasive of the three directions that were drafted, and
/// it was chosen on the condition that it stay reversible. These images
/// are what that condition costs.
///
/// **On the platform.** Text rasterises differently across operating
/// systems, so a golden is only meaningful against the platform that
/// produced it. The plan names Linux as the single source of truth,
/// because CI will be Linux — and this repository has no remote and
/// therefore no CI. These images are generated on the developer's own
/// machine. They catch a regression between two commits here, which is
/// real value today; they do not yet carry the cross-platform guarantee
/// SC-011 asks for, and the first CI run will regenerate them once.
/// That is recorded in `test/golden/README.md` rather than left for
/// someone to discover.
library;

import 'dart:ui' as ui;

import 'package:clock/clock.dart';

import 'package:dio/dio.dart';
import 'package:drift/native.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart' hide Title;
import 'package:flutter_riverpod/flutter_riverpod.dart';
// `Override` is not in the main export; it lives here.
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:manga_reader/app/di.dart';
import 'package:manga_reader/data/http/rate_limiter.dart';
import 'package:manga_reader/design/theme/app_theme.dart';
import 'package:manga_reader/ui/ambient/providers.dart';
import 'package:manga_reader/design/ambient/ambient_palette.dart';
import 'package:manga_reader/design/theme/treatments.dart';
import 'package:manga_reader/domain/model/chapter.dart';
import 'package:manga_reader/domain/model/identifiers.dart';
import 'package:manga_reader/domain/model/paged_result.dart';
import 'package:manga_reader/domain/model/search_filter.dart';
import 'package:manga_reader/domain/model/source_failure.dart';
import 'package:manga_reader/domain/model/source_result.dart';
import 'package:manga_reader/domain/model/title.dart';
import 'package:manga_reader/ui/browse/browse_screen.dart';
import 'package:manga_reader/ui/browse/providers.dart';
import 'package:manga_reader/ui/detail/detail_screen.dart';
import 'package:manga_reader/ui/detail/providers.dart';
import 'package:manga_reader/domain/model/reading.dart';
import 'package:manga_reader/ui/reader/providers.dart';
import 'package:manga_reader/ui/search/providers.dart';
import 'package:manga_reader/ui/search/search_screen.dart';
import 'package:manga_reader/ui/settings/settings_screen.dart';

import 'load_fonts.dart';

const SourceId source = SourceId('io.example');
final TitleId titleId = TitleId(source, 't0');

/// A flat, opaque grey cover.
///
/// Opaque matters: the one-pixel PNG used elsewhere in the suite is
/// fully transparent, and a golden taken with it shows empty holes where
/// the covers are — recording the absence of an image rather than the
/// shape of a tile. This records the layout and the palette without
/// recording the contents of somebody's artwork.
final Uint8List greyPng = Uint8List.fromList(<int>[
  0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0x00, 0x00, 0x00, 0x0D,
  0x49, 0x48, 0x44, 0x52, 0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01,
  0x08, 0x02, 0x00, 0x00, 0x00, 0x90, 0x77, 0x53, 0xDE, 0x00, 0x00, 0x00,
  0x0C, 0x49, 0x44, 0x41, 0x54, 0x78, 0x9C, 0x63, 0xC8, 0x4A, 0xAB, 0x00,
  0x00, 0x02, 0x86, 0x01, 0x49, 0x26, 0x63, 0x52, 0xC8, 0x00, 0x00, 0x00,
  0x00, 0x49, 0x45, 0x4E, 0x44, 0xAE, 0x42, 0x60, 0x82,
]);

/// An [ImageProvider] whose frame is already decoded.
///
/// A `MemoryImage` decodes asynchronously, and the test binding does not
/// run that work during `pumpAndSettle` — so a golden taken with one
/// records the tile's *fallback* rather than its cover, which is a
/// picture of the wrong thing that looks plausible enough to commit.
/// The decode happens once, in `setUpAll`, under `runAsync`.
@immutable
class SyncImage extends ImageProvider<SyncImage> {
  const SyncImage(this.image);

  final ui.Image image;

  @override
  Future<SyncImage> obtainKey(ImageConfiguration configuration) =>
      SynchronousFuture<SyncImage>(this);

  @override
  ImageStreamCompleter loadImage(SyncImage key, ImageDecoderCallback decode) =>
      OneFrameImageStreamCompleter(
        SynchronousFuture<ImageInfo>(ImageInfo(image: image.clone())),
      );

  @override
  bool operator ==(Object other) => other is SyncImage && other.image == image;

  @override
  int get hashCode => image.hashCode;
}

late final SyncImage greyCover;

class _SilentAdapter implements HttpClientAdapter {
  @override
  Future<ResponseBody> fetch(RequestOptions options,
          Stream<Uint8List>? requestStream, Future<void>? cancelFuture) async =>
      ResponseBody.fromBytes(<int>[], 404);

  @override
  void close({bool force = false}) {}
}

Title titled(String id, String name, {String? description}) => Title(
      id: TitleId(source, id),
      name: name,
      coverRef: 'https://covers.test/$id.png',
      description: description,
      authors: const <String>['An Author'],
      tags: const <String>['Drama', 'Slice of life'],
      status: PublicationStatus.ongoing,
    );

PagedResult<Title> shelf() => PagedResult<Title>.last(<Title>[
      titled('t0', 'Tideglass Harbour',
          description: 'A lighthouse keeper receives letters from a '
              'harbour that sank forty years ago.'),
      titled('t1', 'Paper Lanterns, Iron Rain'),
      titled('t2', 'Quiet Orbit'),
      titled('t3', 'Salt and Cinder'),
      titled('t4', 'The Long Commute'),
      titled('t5', 'Low Tide Signals'),
    ]);

List<Chapter> chapters() => <Chapter>[
      Chapter(
        id: ChapterId(titleId, 'c3'),
        number: 3,
        name: 'What the Tide Left',
        publishedAt: DateTime.utc(2026, 9, 1),
        scanlator: 'Nightshift Scans',
      ),
      // No number: the fallback chain has to be in the picture too.
      Chapter(id: ChapterId(titleId, 'c2'), name: 'A Room With One Chair'),
      Chapter(id: ChapterId(titleId, 'c1'), number: 1),
      Chapter(id: ChapterId(titleId, 'c0')),
    ];

/// One picture: a named screen, in one theme, at one text scale, under
/// one visual configuration.
@immutable
class Shot {
  const Shot({
    required this.name,
    required this.brightness,
    required this.textScale,
    required this.treatments,
  });

  final String name;
  final Brightness brightness;
  final double textScale;
  final Treatments treatments;

  /// `browse.dark.x1.ambient.png`. Flat, sortable, and it says what it
  /// is without opening it.
  String get file {
    final String theme = brightness == Brightness.dark ? 'dark' : 'light';
    final String scale = 'x${textScale.toStringAsFixed(0)}';
    final String direction = treatments.isNeutral ? 'neutral' : 'ambient';
    return '$name.$theme.$scale.$direction.png';
  }

  /// Reversibility images live apart, so "every screen under the
  /// all-neutral configuration" is something a person can look at as a
  /// set rather than hunt for among the others.
  String get path =>
      treatments.isNeutral ? 'neutral/$file' : 'ambient/$file';
}

void main() {
  setUpAll(() async {
    await loadAppFonts();
    final ui.Codec codec = await ui.instantiateImageCodec(greyPng);
    greyCover = SyncImage((await codec.getNextFrame()).image);
  });

  late AppComponents app;

  AppComponents build(Treatments treatments) => AppComponents.build(
        executor: NativeDatabase.memory(),
        treatments: treatments,
        transport: Dio()..httpClientAdapter = _SilentAdapter(),
      );

  setUp(RateLimiter.resetAll);
  tearDown(() => app.dispose());

  Widget frame(Shot shot, Widget child, List<Override> overrides) =>
      ProviderScope(
        overrides: <Override>[
          appComponentsProvider.overrideWithValue(app),
          // The chapter line is its own test's subject
          // (highlight_enrichment_test); here it would reach the source.
          newestChapterProvider.overrideWith((Ref ref, TitleId id) async => null),
          ...overrides,
        ],
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: AppTheme.build(
            brightness: shot.brightness,
            treatments: shot.treatments,
          ),
          home: Builder(
            builder: (BuildContext context) => MediaQuery(
              data: MediaQuery.of(context).copyWith(
                textScaler: TextScaler.linear(shot.textScale),
                // Still: a golden of a screen mid-animation is a golden
                // that fails for a different reason every run.
                disableAnimations: true,
              ),
              child: child,
            ),
          ),
        ),
      );

  /// The moment these pictures are taken from.
  ///
  /// A screen that renders "10 days ago" from the system clock produces a
  /// golden that passes on the day it was generated and fails on every
  /// day after — which is a test failing for a reason that has nothing to
  /// do with the design, the same category of noise the platform caveat
  /// in README.md is about. It happened, on the first day after.
  final Clock fixed = Clock.fixed(DateTime.utc(2026, 9, 11, 12));

  Future<void> capture(
    WidgetTester tester,
    Shot shot,
    Widget child,
    List<Override> overrides,
  ) async {
    tester.view.physicalSize = const Size(420, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    app = build(shot.treatments);

    await withClock(fixed, () async {
      await tester.pumpWidget(frame(shot, child, overrides));
      await tester.pumpAndSettle();
    });
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile(shot.path),
    );
  }

  final List<Treatments> directions = <Treatments>[
    Treatments.ambient,
    Treatments.neutral,
  ];

  for (final Treatments treatments in directions) {
    for (final Brightness brightness in Brightness.values) {
      for (final double scale in <double>[1, 2]) {
        Shot shot(String name) => Shot(
              name: name,
              brightness: brightness,
              textScale: scale,
              treatments: treatments,
            );

        testWidgets(shot('browse').path, (WidgetTester tester) async {
          await capture(
            tester,
            shot('browse'),
            BrowseScreen(
              onOpenTitle: (Title t, String p) {},
              onOpenSearch: () {},
              imageOverride: greyCover,
            ),
            <Override>[
              popularProvider.overrideWith(
                  (Ref ref) async => Ok<PagedResult<Title>>(shelf())),
              latestProvider.overrideWith(
                  (Ref ref) async => Ok<PagedResult<Title>>(shelf())),
            ],
          );
        });

        testWidgets(shot('detail').path, (WidgetTester tester) async {
          await capture(
            tester,
            shot('detail'),
            DetailScreen(
              titleId: titleId,
              onOpenChapter: (Chapter c) {},
              imageOverride: greyCover,
            ),
            <Override>[
              titleDetailProvider(titleId).overrideWith((Ref ref) async =>
                  Ok<Title>(titled('t0', 'Tideglass Harbour',
                      description: 'A lighthouse keeper receives letters '
                          'from a harbour that sank forty years ago.'))),
              chaptersProvider(titleId).overrideWith(
                  (Ref ref) async => Ok<List<Chapter>>(chapters())),
              // Read state and the offer to continue are in the picture,
              // because they are the parts of this screen a reader looks
              // at first and the parts a golden is worth having for.
              finishedChaptersProvider(titleId).overrideWith((Ref ref) async =>
                  <ChapterId>{ChapterId(titleId, 'c1'), ChapterId(titleId, 'c0')}),
              resumeProvider(titleId).overrideWith((Ref ref) async =>
                  ReadingPosition(
                    chapter: ChapterId(titleId, 'c2'),
                    page: 4,
                    updatedAt: DateTime.utc(2026, 9, 10),
                  )),
            ],
          );
        });

        // Aurora on (feature 004, SC-004). The covers here are flat grey
        // and the transport answers nothing, so the light is given a
        // decision of its own: a blue cover, derived and gated exactly as
        // a real one would be. Beside it the plain renders above show the
        // same screens with no light at all.
        Override lit(Brightness b) =>
            ambientPaletteProvider.overrideWith((Ref ref, Brightness asked) async =>
                decideFromScheme(
                  ColorScheme.fromSeed(
                    seedColor: const Color(0xFF3A6EA5),
                    brightness: asked,
                  ),
                  AppTheme.neutralColours(asked),
                  aurora: AuroraGeometry(
                    peakOpacity: AppTheme.composition.auroraPeakOpacity,
                    translucency: Treatments.ambient.translucency,
                  ),
                ));

        if (!treatments.isNeutral) {
          testWidgets(shot('browse-aurora').path,
              (WidgetTester tester) async {
            await capture(
              tester,
              shot('browse-aurora'),
              BrowseScreen(
                onOpenTitle: (Title t, String p) {},
                onOpenSearch: () {},
                imageOverride: greyCover,
              ),
              <Override>[
                lit(brightness),
                popularProvider.overrideWith(
                    (Ref ref) async => Ok<PagedResult<Title>>(shelf())),
                latestProvider.overrideWith(
                    (Ref ref) async => Ok<PagedResult<Title>>(shelf())),
              ],
            );
          });

          testWidgets(shot('detail-aurora').path,
              (WidgetTester tester) async {
            await capture(
              tester,
              shot('detail-aurora'),
              DetailScreen(
                titleId: titleId,
                onOpenChapter: (Chapter c) {},
                imageOverride: greyCover,
              ),
              <Override>[
                lit(brightness),
                titleDetailProvider(titleId).overrideWith((Ref ref) async =>
                    Ok<Title>(titled('t0', 'Tideglass Harbour',
                        description: 'A lighthouse keeper receives letters '
                            'from a harbour that sank forty years ago.'))),
                chaptersProvider(titleId).overrideWith(
                    (Ref ref) async => Ok<List<Chapter>>(chapters())),
                finishedChaptersProvider(titleId).overrideWith(
                    (Ref ref) async => <ChapterId>{}),
                resumeProvider(titleId)
                    .overrideWith((Ref ref) async => null),
              ],
            );
          });
        }

        testWidgets(shot('search').path, (WidgetTester tester) async {
          await capture(
            tester,
            shot('search'),
            SearchScreen(imageOverride: greyCover),
            <Override>[
              declaredFiltersProvider
                  .overrideWithValue(const <FilterDefinition>[
                FilterDefinition(
                  key: 'status',
                  kind: FilterKind.select,
                  label: 'Status',
                  options: <String>['Ongoing', 'Completed'],
                ),
              ]),
              searchResultsProvider.overrideWith((Ref ref) async =>
                  Ok<PagedResult<Title>>(shelf())),
            ],
          );
        });

        testWidgets(shot('settings').path, (WidgetTester tester) async {
          await capture(
            tester,
            shot('settings'),
            SettingsScreen(
              onOpenSources: () {},
              onOpenContent: () {},
              onOpenAppearance: () {},
              onOpenStorage: () {},
              onOpenBlocked: () {},
            ),
            const <Override>[],
          );
        });

        testWidgets(shot('failed').path, (WidgetTester tester) async {
          // A failure is a screen too, and the one most likely to be
          // drawn without anyone looking at it.
          await capture(
            tester,
            shot('failed'),
            BrowseScreen(imageOverride: greyCover),
            <Override>[
              popularProvider.overrideWith((Ref ref) async =>
                  const Failed<PagedResult<Title>>(NoConnectivity())),
              latestProvider.overrideWith(
                  (Ref ref) async => Ok<PagedResult<Title>>(shelf())),
            ],
          );
        });
      }
    }
  }
}
