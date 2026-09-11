/// FR-023: nothing an extension returns becomes domain data until it has
/// been validated, and a failed validation is a typed failure rather than an
/// exception escaping upward.
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:manga_reader/data/source/extension/response_validator.dart';
import 'package:manga_reader/domain/model/chapter.dart';
import 'package:manga_reader/domain/model/identifiers.dart';
import 'package:manga_reader/domain/model/page_reference.dart';
import 'package:manga_reader/domain/model/paged_result.dart';
import 'package:manga_reader/domain/model/source_failure.dart';
import 'package:manga_reader/domain/model/source_result.dart';
import 'package:manga_reader/domain/model/title.dart';

const SourceId source = SourceId('io.example.hostile');
const ResponseValidator validator = ResponseValidator(source);
final TitleId title = TitleId(source, 't1');

void main() {
  group('listings', () {
    test('a well-formed listing is accepted', () {
      final SourceResult<PagedResult<Title>> result =
          validator.titles(<String, Object?>{
        'items': <Object?>[
          <String, Object?>{'titleId': 'a', 'name': 'A', 'tags': <String>['x']},
        ],
        'hasMore': true,
        'nextCursor': '2',
      });
      expect(result, isA<Ok<PagedResult<Title>>>());
      final PagedResult<Title> page =
          (result as Ok<PagedResult<Title>>).value;
      expect(page.items.single.id, TitleId(source, 'a'));
      expect(page.items.single.tags, <String>['x']);
    });

    test('a malformed entry rejects the whole response, not just itself', () {
      // Partial acceptance is how a bad parser poisons a library: nine good
      // titles and a tenth with a null where an identifier belongs.
      final SourceResult<PagedResult<Title>> result =
          validator.titles(<String, Object?>{
        'items': <Object?>[
          <String, Object?>{'titleId': 'a', 'name': 'A'},
          <String, Object?>{'titleId': '', 'name': 'B'},
        ],
        'hasMore': false,
      });
      expect(result, isA<Failed<PagedResult<Title>>>());
      expect((result as Failed<PagedResult<Title>>).failure,
          isA<UnusableResponse>());
    });

    for (final (String label, Object? payload) in <(String, Object?)>[
      ('a bare string', 'nonsense'),
      ('a list at the root', <Object?>[]),
      ('items as a string', <String, Object?>{'items': 'no', 'hasMore': false}),
      ('hasMore as a string',
          <String, Object?>{'items': <Object?>[], 'hasMore': 'perhaps'}),
      ('hasMore true with no cursor',
          <String, Object?>{'items': <Object?>[], 'hasMore': true}),
      ('a final page that still offers a cursor', <String, Object?>{
        'items': <Object?>[],
        'hasMore': false,
        'nextCursor': '2',
      }),
    ]) {
      test('rejected: $label', () {
        expect(validator.titles(payload), isA<Failed<PagedResult<Title>>>());
      });
    }
  });

  group('chapters', () {
    test('absent numbers, names and dates are accepted as absent', () {
      final SourceResult<List<Chapter>> result = validator.chapters(
        <Object?>[
          <String, Object?>{'chapterId': 'c1'},
          <String, Object?>{'chapterId': 'c2', 'publishedAt': 'not a date'},
        ],
        title,
      );
      final List<Chapter> chapters = (result as Ok<List<Chapter>>).value;
      expect(chapters, hasLength(2));
      expect(chapters.every((Chapter c) => c.number == null), isTrue);
      expect(chapters.last.publishedAt, isNull,
          reason: 'an unreadable date must be absent, never invented');
    });

    test('a missing chapter identifier is fatal', () {
      expect(
        validator.chapters(<Object?>[<String, Object?>{'name': 'x'}], title),
        isA<Failed<List<Chapter>>>(),
      );
    });
  });

  group('pages', () {
    test('indices are assigned by the host, not trusted from the extension',
        () {
      // A source claiming pages 5, 5, 1 would otherwise produce a chapter
      // that reads in the wrong order — worse than one that fails to open.
      final SourceResult<List<PageReference>> result =
          validator.pages(<Object?>[
        <String, Object?>{'imageUrl': 'https://a/3', 'index': 5},
        <String, Object?>{'imageUrl': 'https://a/1', 'index': 5},
        <String, Object?>{'imageUrl': 'https://a/2', 'index': 1},
      ]);
      final List<PageReference> pages =
          (result as Ok<List<PageReference>>).value;
      expect(pages.map((PageReference p) => p.index), <int>[0, 1, 2]);
    });

    test('non-string headers are dropped rather than coerced', () {
      final SourceResult<List<PageReference>> result =
          validator.pages(<Object?>[
        <String, Object?>{
          'imageUrl': 'https://a/1',
          'requestHeaders': <String, Object?>{'Referer': 'https://a', 'X': 7},
        },
      ]);
      final PageReference page = (result as Ok<List<PageReference>>).value.single;
      expect(page.requestHeaders, <String, String>{'Referer': 'https://a'});
    });
  });

  test('rejection detail never quotes what the extension sent', () {
    // A hostile package must not get to choose the text in our logs.
    final SourceResult<PagedResult<Title>> result =
        validator.titles(<String, Object?>{
      'items': <Object?>[
        <String, Object?>{'titleId': 'SECRET-MARKER-12345', 'name': 12345},
      ],
      'hasMore': false,
    });
    final UnusableResponse failure =
        (result as Failed<PagedResult<Title>>).failure as UnusableResponse;
    expect(failure.detail, isNot(contains('SECRET-MARKER')));
    expect(failure.detail, contains('a number'));
  });
}
