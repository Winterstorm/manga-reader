/// The one suite every source implementor must pass, unmodified.
///
/// SC-002 is the reason this file is parameterised rather than duplicated:
/// the built-in MangaDex source and a third-party extension must be
/// indistinguishable, and the only way to keep that true is to run identical
/// assertions against both. If a case here needs an `if (subject is ...)`,
/// the contract has a hole in it.
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:manga_reader/domain/model/cancellation.dart';
import 'package:manga_reader/domain/model/chapter.dart';
import 'package:manga_reader/domain/model/identifiers.dart';
import 'package:manga_reader/domain/model/page_reference.dart';
import 'package:manga_reader/domain/model/paged_result.dart';
import 'package:manga_reader/domain/model/source_failure.dart';
import 'package:manga_reader/domain/model/source_result.dart';
import 'package:manga_reader/domain/model/title.dart';
import 'package:manga_reader/domain/repository/source_repository.dart';

/// A fault the harness can push the subject into. A subject that cannot
/// simulate one says so, and the suite reports the case as unverified rather
/// than quietly passing.
enum SimulatedFault { offline, unreachable, throttled, garbage }

/// What a suite run needs to know about the implementor under test. Every
/// implementor supplies one of these; none supplies its own assertions.
abstract class SourceContractSubject {
  String get name;

  Future<SourceRepository> create();

  /// A title this subject can serve details and chapters for.
  TitleId get knownTitleId;

  /// A chapter this subject can serve pages for.
  ChapterId get knownChapterId;

  String get queryWithResults;
  String get queryWithoutResults;

  /// Arranges for the next call to fail in this way. Returns false when the
  /// subject cannot arrange it.
  Future<bool> simulate(SimulatedFault fault);

  Future<void> dispose() async {}
}

void runSourceRepositoryContract(SourceContractSubject Function() makeSubject) {
  late SourceContractSubject subject;
  late SourceRepository source;

  setUp(() async {
    subject = makeSubject();
    source = await subject.create();
  });

  tearDown(() => subject.dispose());

  group('listings', () {
    test('popular returns a coherent page', () async {
      final SourceResult<PagedResult<Title>> result = await source.popular();
      final PagedResult<Title> page = _expectOk(result);
      _assertCoherentPage(page);
    });

    test('latest returns a coherent page', () async {
      final SourceResult<PagedResult<Title>> result = await source.latest();
      _assertCoherentPage(_expectOk(result));
    });

    test('a second page is reachable and is not the first page again',
        () async {
      final PagedResult<Title> first = _expectOk(await source.popular());
      if (!first.hasMore) {
        return; // A source with a single page of content is legitimate.
      }
      final PagedResult<Title> second =
          _expectOk(await source.popular(cursor: first.nextCursor));
      _assertCoherentPage(second);
      expect(
        second.items.map((Title t) => t.id).toSet(),
        isNot(equals(first.items.map((Title t) => t.id).toSet())),
        reason: 'paging returned the same items, so the cursor is ignored',
      );
    });
  });

  group('search', () {
    test('a query with matches returns them', () async {
      final PagedResult<Title> page =
          _expectOk(await source.search(query: subject.queryWithResults));
      expect(page.items, isNotEmpty);
      _assertCoherentPage(page);
    });

    test('a query with no matches succeeds and is empty, never a failure',
        () async {
      // This is the invariant behind the "no results" empty state. A source
      // that reports emptiness as an error turns "nothing found" into
      // "something is broken", which is exactly the dead end Principle III
      // forbids.
      final PagedResult<Title> page =
          _expectOk(await source.search(query: subject.queryWithoutResults));
      expect(page.isEmpty, isTrue);
      expect(page.hasMore, isFalse);
    });
  });

  group('details and chapters', () {
    test('details returns the title that was asked for', () async {
      final Title title = _expectOk(await source.details(subject.knownTitleId));
      expect(title.id, subject.knownTitleId);
      expect(title.name, isNotEmpty);
    });

    test('chapters belong to the title that was asked for', () async {
      final List<Chapter> chapters =
          _expectOk(await source.chapters(subject.knownTitleId));
      for (final Chapter chapter in chapters) {
        expect(chapter.id.title, subject.knownTitleId);
      }
    });
  });

  group('pages', () {
    test('page references are ordered, contiguous and fetchable', () async {
      final List<PageReference> pages =
          _expectOk(await source.pages(subject.knownChapterId));
      for (int i = 0; i < pages.length; i++) {
        expect(pages[i].index, i,
            reason: 'page indices must be zero-based and contiguous');
        expect(pages[i].imageUrl, isNotEmpty);
      }
    });
  });

  group('identity', () {
    test('every returned identifier carries this source', () async {
      final PagedResult<Title> page = _expectOk(await source.popular());
      for (final Title title in page.items) {
        expect(title.id.source, source.id);
      }
    });
  });

  group('cancellation', () {
    test('a cancelled call reports cancellation', () async {
      final CancellationToken token = CancellationToken();
      final Future<SourceResult<PagedResult<Title>>> pending =
          source.popular(cancel: token);
      token.cancel();
      final SourceResult<PagedResult<Title>> result = await pending;
      expect(
        result,
        isA<Failed<PagedResult<Title>>>().having(
          (Failed<PagedResult<Title>> f) => f.failure,
          'failure',
          isA<Cancelled>(),
        ),
        reason: 'cancelling must stop the work, not discard its result',
      );
    });

    test('a token cancelled before the call is honoured immediately',
        () async {
      final CancellationToken token = CancellationToken()..cancel();
      final SourceResult<PagedResult<Title>> result =
          await source.popular(cancel: token);
      expect(result, isA<Failed<PagedResult<Title>>>());
    });
  });

  group('failures are typed, not textual', () {
    test('no connectivity', () async {
      await _expectFault(subject, source, SimulatedFault.offline,
          isA<NoConnectivity>());
    });

    test('source unreachable', () async {
      await _expectFault(subject, source, SimulatedFault.unreachable,
          isA<SourceUnreachable>());
    });

    test('throttling carries how long to wait', () async {
      if (!await subject.simulate(SimulatedFault.throttled)) {
        markTestSkipped('${subject.name} cannot simulate throttling');
        return;
      }
      final SourceResult<PagedResult<Title>> result = await source.popular();
      final Failed<PagedResult<Title>> failed =
          result as Failed<PagedResult<Title>>;
      expect(failed.failure, isA<Throttled>());
      expect((failed.failure as Throttled).retryAfter, greaterThan(Duration.zero));
    });

    test('an unusable response never becomes domain data', () async {
      await _expectFault(subject, source, SimulatedFault.garbage,
          isA<UnusableResponse>());
    });
  });
}

Future<void> _expectFault(
  SourceContractSubject subject,
  SourceRepository source,
  SimulatedFault fault,
  Matcher expected,
) async {
  if (!await subject.simulate(fault)) {
    markTestSkipped('${subject.name} cannot simulate $fault');
    return;
  }
  final SourceResult<PagedResult<Title>> result = await source.popular();
  expect(result, isA<Failed<PagedResult<Title>>>());
  expect((result as Failed<PagedResult<Title>>).failure, expected);
}

T _expectOk<T>(SourceResult<T> result) {
  switch (result) {
    case Ok<T>(:final T value):
      return value;
    case Failed<T>(:final SourceFailure failure):
      fail('expected a value, got ${failure.runtimeType}');
  }
}

void _assertCoherentPage<T>(PagedResult<T> page) {
  if (page.hasMore) {
    expect(page.nextCursor, isNotNull,
        reason: 'a page that has more must say how to ask for it');
  } else {
    expect(page.nextCursor, isNull,
        reason: 'a final page must not offer a cursor');
  }
}
