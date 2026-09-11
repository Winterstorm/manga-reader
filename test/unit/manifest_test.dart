/// A package is judged entirely on its manifest before any of its code is
/// allowed to run (FR-008, FR-026).
library;

import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:manga_reader/engine/package/manifest.dart';

Map<String, Object?> validManifest() => <String, Object?>{
      'manifestVersion': 1,
      'packageId': 'io.example.pack',
      'name': 'Example Pack',
      'version': '1.2.3',
      'requiredHostApi': '1.0.0',
      'sources': <Object?>[
        <String, Object?>{
          'sourceId': 'io.example.pack.en',
          'name': 'Example (EN)',
          'language': 'en',
          'entry': 'main.js',
        },
      ],
    };

ManifestResult parse(Map<String, Object?> m) =>
    ManifestParser.parse(jsonEncode(m));

void main() {
  test('a well-formed manifest is accepted whole', () {
    final ManifestResult result = parse(validManifest());
    final ExtensionManifest m = (result as ManifestOk).manifest;
    expect(m.packageId, 'io.example.pack');
    expect(m.version, const Version(1, 2, 3));
    expect(m.sources.single.language, 'en');
  });

  test('one package may declare several sources in several languages', () {
    // FR-012: the whole reason a package is not one source.
    final Map<String, Object?> m = validManifest();
    m['sources'] = <Object?>[
      <String, Object?>{
        'sourceId': 'io.example.pack.en',
        'name': 'Example (EN)',
        'language': 'en',
        'entry': 'main.js',
      },
      <String, Object?>{
        'sourceId': 'io.example.pack.ptbr',
        'name': 'Example (PT-BR)',
        'language': 'pt-BR',
        'entry': 'main.js',
        'isAdult': true,
      },
    ];
    final ExtensionManifest parsed = (parse(m) as ManifestOk).manifest;
    expect(parsed.sources, hasLength(2));
    expect(parsed.sources.last.isAdult, isTrue);
  });

  group('refusals', () {
    test('a package requiring a newer host API is refused outright', () {
      final Map<String, Object?> m = validManifest()
        ..['requiredHostApi'] = '2.0.0';
      final ManifestRejected rejected = parse(m) as ManifestRejected;
      expect(rejected.error, isA<HostApiTooNew>());
      // Refused entirely: nothing is registered, so there is no half-working
      // state to debug later (FR-026).
      expect(rejected.error.message, contains('newer version of the app'));
    });

    test('an older but compatible host API is accepted', () {
      final Map<String, Object?> m = validManifest()
        ..['requiredHostApi'] = '1.0.0';
      expect(parse(m), isA<ManifestOk>());
    });

    for (final (String label, void Function(Map<String, Object?>) mutate)
        in <(String, void Function(Map<String, Object?>))>[
      ('no packageId', (Map<String, Object?> m) => m.remove('packageId')),
      ('a packageId that is not reverse-DNS',
          (Map<String, Object?> m) => m['packageId'] = 'notadomain'),
      ('no name', (Map<String, Object?> m) => m.remove('name')),
      ('a non-semver version',
          (Map<String, Object?> m) => m['version'] = '1.2'),
      ('no sources', (Map<String, Object?> m) => m['sources'] = <Object?>[]),
      ('a source with no entry point', (Map<String, Object?> m) =>
          (m['sources']! as List<Object?>).first =
              <String, Object?>{
                'sourceId': 'io.example.pack.en',
                'name': 'x',
                'language': 'en',
              }),
      ('an unparseable language', (Map<String, Object?> m) =>
          ((m['sources']! as List<Object?>).first
              as Map<String, Object?>)['language'] = 'English'),
      ('the wrong manifest version',
          (Map<String, Object?> m) => m['manifestVersion'] = 2),
    ]) {
      test('refused: $label', () {
        final Map<String, Object?> m = validManifest();
        mutate(m);
        expect(parse(m), isA<ManifestRejected>(), reason: label);
      });
    }

    test('two sources in one package claiming the same identifier', () {
      final Map<String, Object?> m = validManifest();
      final Map<String, Object?> first =
          (m['sources']! as List<Object?>).first as Map<String, Object?>;
      m['sources'] = <Object?>[first, Map<String, Object?>.of(first)];
      expect(parse(m), isA<ManifestRejected>());
    });

    test('a manifest that is not JSON at all', () {
      expect(ManifestParser.parse('{ not json'), isA<ManifestRejected>());
    });

    test('every refusal explains itself without jargon', () {
      final List<ManifestError> errors = <ManifestError>[
        const MalformedManifest('x'),
        const MissingField('packageId'),
        const BadFieldFormat('version', 'semver'),
        const HostApiTooNew(Version(2, 0, 0), Version(1, 0, 0)),
      ];
      final RegExp jargon =
          RegExp(r'\b(JSON|schema|field|null|parse|API)\b', caseSensitive: false);
      for (final ManifestError e in errors) {
        expect(jargon.hasMatch(e.message), isFalse, reason: e.message);
      }
    });
  });

  group('tolerance where refusing would be disproportionate', () {
    test('a malformed preference is dropped, not fatal', () {
      // A source can serve content without one of its settings. Refusing the
      // whole package over a cosmetic field would punish the reader for the
      // author's typo.
      final Map<String, Object?> m = validManifest();
      ((m['sources']! as List<Object?>).first
          as Map<String, Object?>)['preferences'] = <Object?>[
        <String, Object?>{'key': 'lang', 'type': 'select', 'label': 'Language'},
        <String, Object?>{'key': 'broken', 'type': 'nonsense'},
      ];
      final ExtensionManifest parsed = (parse(m) as ManifestOk).manifest;
      expect(parsed.sources.single.preferences, hasLength(1));
    });
  });
}
