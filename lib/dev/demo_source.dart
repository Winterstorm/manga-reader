/// A source that answers from memory, for looking at the app.
///
/// It exists because the visual work of feature 002 cannot be reviewed
/// against a host that does not answer, and because a screenshot of the
/// offline message is not a review of the design system. It is a
/// [SourceRepository] like any other, so the screens above it cannot tell
/// the difference — which is the same claim the contract suite makes about
/// the reference extension.
///
/// Deliberately included: chapters with no number, chapters with no name,
/// chapters with neither, a title with no cover and a title with no
/// description. Those are the cases the UI has to survive, and a demo that
/// only shows complete data hides exactly the bugs worth finding.
library;

import 'package:manga_reader/domain/model/cancellation.dart';
import 'package:manga_reader/domain/model/chapter.dart';
import 'package:manga_reader/domain/model/identifiers.dart';
import 'package:manga_reader/domain/model/page_reference.dart';
import 'package:manga_reader/domain/model/paged_result.dart';
import 'package:manga_reader/domain/model/search_filter.dart';
import 'package:manga_reader/domain/model/source_failure.dart';
import 'package:manga_reader/domain/model/source_result.dart';
import 'package:manga_reader/domain/model/title.dart';
import 'package:manga_reader/domain/repository/source_repository.dart';

/// The host the demo covers are addressed to. `.invalid` is reserved by
/// RFC 2606 precisely so that it can never resolve: if the demo transport
/// is ever missing, the request fails instead of reaching a stranger.
const String demoCoverHost = 'covers.demo.invalid';

class DemoSource implements SourceRepository {
  DemoSource({this.latency = const Duration(milliseconds: 450)});

  /// Enough to see a skeleton become content, rather than a frame of
  /// flicker nobody can judge.
  final Duration latency;

  @override
  SourceId get id => const SourceId('demo');

  @override
  List<FilterDefinition> get supportedFilters => const <FilterDefinition>[
        FilterDefinition(
          key: 'status',
          kind: FilterKind.select,
          label: 'Status',
          options: <String>['Ongoing', 'Completed', 'On hiatus'],
        ),
        FilterDefinition(
          key: 'translated',
          kind: FilterKind.toggle,
          label: 'Translated only',
        ),
      ];

  @override
  Future<SourceResult<PagedResult<Title>>> popular({
    PageCursor? cursor,
    CancellationToken? cancel,
  }) =>
      _listing(_catalogue);

  @override
  Future<SourceResult<PagedResult<Title>>> latest({
    PageCursor? cursor,
    CancellationToken? cancel,
  }) =>
      _listing(_catalogue.reversed.toList(growable: false),
          extra: const Duration(milliseconds: 350));

  @override
  Future<SourceResult<PagedResult<Title>>> search({
    required String query,
    List<FilterValue> filters = const <FilterValue>[],
    PageCursor? cursor,
    CancellationToken? cancel,
  }) {
    final String needle = query.trim().toLowerCase();
    return _listing(
      needle.isEmpty
          ? _catalogue
          : _catalogue
              .where((Title t) => t.name.toLowerCase().contains(needle))
              .toList(growable: false),
    );
  }

  @override
  Future<SourceResult<Title>> details(
    TitleId id, {
    CancellationToken? cancel,
  }) async {
    await Future<void>.delayed(latency);
    if (cancel?.isCancelled ?? false) {
      return const Failed<Title>(Cancelled());
    }
    for (final Title title in _catalogue) {
      if (title.id == id) {
        return Ok<Title>(title);
      }
    }
    return const Failed<Title>(UnusableResponse(detail: 'no such title'));
  }

  @override
  Future<SourceResult<List<Chapter>>> chapters(
    TitleId id, {
    CancellationToken? cancel,
  }) async {
    await Future<void>.delayed(latency + const Duration(milliseconds: 250));
    if (cancel?.isCancelled ?? false) {
      return const Failed<List<Chapter>>(Cancelled());
    }
    return Ok<List<Chapter>>(_chaptersFor(id));
  }

  @override
  Future<SourceResult<List<PageReference>>> pages(
    ChapterId id, {
    CancellationToken? cancel,
  }) async {
    await Future<void>.delayed(latency);
    return Ok<List<PageReference>>(<PageReference>[
      for (int i = 0; i < 18; i++)
        PageReference(
          index: i,
          imageUrl: 'https://$demoCoverHost/page/${id.value}-$i.png',
        ),
    ]);
  }

  Future<SourceResult<PagedResult<Title>>> _listing(
    List<Title> items, {
    Duration extra = Duration.zero,
  }) async {
    await Future<void>.delayed(latency + extra);
    return Ok<PagedResult<Title>>(PagedResult<Title>.last(items));
  }

  static final List<Title> _catalogue = <Title>[
    _title('tideglass', 'Tideglass Harbour', 'Rina Okabe',
        status: PublicationStatus.ongoing,
        description: "A lighthouse keeper's daughter starts receiving "
            'letters from a harbour that sank forty years before she was '
            'born.'),
    _title('paper-lanterns', 'Paper Lanterns, Iron Rain', 'H. Vasquez',
        status: PublicationStatus.completed,
        description: 'Two conscripts on opposite sides of a siege discover '
            'they have been writing to the same person.'),
    _title('quiet-orbit', 'Quiet Orbit', 'Sena Aritomo',
        status: PublicationStatus.ongoing,
        description: 'Maintenance work on a station nobody has visited in a '
            'decade, and the log entries somebody keeps adding.'),
    _title('blade-of-thursday', 'The Blade of Thursday', 'Kofi Mensah',
        status: PublicationStatus.hiatus),
    _title('salt-and-cinder', 'Salt and Cinder', 'Marguerite Dune',
        status: PublicationStatus.ongoing,
        description: 'A travelling cook who can taste the history of a room.'),
    _title('nine-tenths', 'Nine Tenths of the Law', 'Iris Kowalczyk',
        status: PublicationStatus.completed),
    _title('ghost-in-the-ledger', 'Ghost in the Ledger', 'T. Abelard',
        status: PublicationStatus.ongoing,
        description: 'Forensic accounting, but the fraud keeps predicting '
            "the auditor's next question."),
    _title('midnight-garden', 'The Midnight Gardener', 'Yuki Sorano',
        status: PublicationStatus.ongoing),
    _title('copper-wolves', 'Copper Wolves', 'A. Ferreira',
        status: PublicationStatus.cancelled,
        description: 'Cancelled after twelve volumes. The ending exists only '
            'as an interview the author gave in 1998.'),
    _title('low-tide-signals', 'Low Tide Signals', 'Noor Haddad',
        status: PublicationStatus.ongoing),
    _title('the-long-commute', 'The Long Commute', 'Petra Nyquist',
        status: PublicationStatus.completed,
        description: 'Forty minutes each way, every day, for three hundred '
            'and eleven chapters. Nothing much happens. It is wonderful.'),
    // No cover at all: the tile must stay its exact size and stay readable.
    _title('unnamed-archive', 'The Unnamed Archive', 'unknown',
        status: PublicationStatus.unknown, cover: false),
  ];

  static Title _title(
    String slug,
    String name,
    String author, {
    required PublicationStatus status,
    String? description,
    bool cover = true,
  }) =>
      Title(
        id: TitleId(const SourceId('demo'), slug),
        name: name,
        coverRef: cover ? 'https://$demoCoverHost/$slug.png' : null,
        description: description,
        authors: <String>[author],
        tags: const <String>['Drama', 'Slice of life'],
        status: status,
      );

  static List<Chapter> _chaptersFor(TitleId id) {
    final List<Chapter> out = <Chapter>[];
    // A long tail, so the list has to prove it builds lazily on a device
    // and not only in a test.
    for (int i = 120; i >= 1; i--) {
      out.add(Chapter(
        id: ChapterId(id, 'c$i'),
        // Every fourth chapter arrives without a number, every seventh
        // without a name, and one with neither. The rendering falls back
        // rather than inventing (FR-023).
        number: i % 4 == 0 ? null : i.toDouble(),
        name: i % 7 == 0 ? null : _chapterName(i),
        publishedAt: i % 11 == 0
            ? null
            : DateTime.now().subtract(Duration(days: (120 - i) * 6)),
        scanlator: i.isEven ? 'Nightshift Scans' : null,
        language: 'en',
      ));
    }
    return out;
  }

  static String _chapterName(int i) =>
      _chapterNames[i % _chapterNames.length];

  static const List<String> _chapterNames = <String>[
    'The Letter',
    'What the Tide Left',
    'A Room With One Chair',
    'Forty Minutes',
    'Nobody Answers on Sundays',
    'The Second Kitchen',
    'Everything Above the Waterline',
    'Interlude: Rain',
  ];
}
