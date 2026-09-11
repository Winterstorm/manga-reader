/// The host API contract across versions (FR-025 to FR-027, SC-007).
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:manga_reader/engine/package/manifest.dart';
import 'package:manga_reader/engine/package/version_gate.dart';

void main() {
  const Version implemented = Version(1, 4, 2);

  group('what runs and what does not', () {
    for (final (String label, Version required, Compatibility expected)
        in <(String, Version, Compatibility)>[
      ('the exact version', Version(1, 4, 2), Compatibility.supported),
      ('an older patch', Version(1, 4, 0), Compatibility.supported),
      ('an older minor', Version(1, 0, 0), Compatibility.supported),
      ('a newer patch', Version(1, 4, 3), Compatibility.needsNewerApp),
      ('a newer minor', Version(1, 5, 0), Compatibility.needsNewerApp),
      ('a newer major', Version(2, 0, 0), Compatibility.needsNewerApp),
      ('a dropped major', Version(0, 9, 0), Compatibility.tooOld),
    ]) {
      test('$label is ${expected.name}', () {
        expect(VersionGate.check(required, implemented: implemented)
            .compatibility, expected);
      });
    }
  });

  test('an older minor runs, because an addition removed nothing', () {
    // The asymmetry is the point: growing the API must not strand every
    // extension written before the growth.
    expect(
      VersionGate.check(const Version(1, 0, 0), implemented: implemented)
          .isSupported,
      isTrue,
    );
  });

  test('a refusal says what to do, not what the numbers are', () {
    final VersionVerdict verdict =
        VersionGate.check(const Version(9, 0, 0), implemented: implemented);
    expect(verdict.message, contains('Update the app'));
    expect(verdict.message, isNot(contains('9')));
    expect(verdict.message, isNot(contains('1.4.2')));
  });

  test('the supported set is enumerable, so the suite can run across it', () {
    // SC-007 needs this: a breaking change must be caught by running the
    // contract against every version still served, not by remembering to.
    expect(VersionGate.supportedVersions, isNotEmpty);
    expect(VersionGate.supportedVersions.last, kHostApiVersion);
    for (final Version version in VersionGate.supportedVersions) {
      expect(VersionGate.check(version).isSupported, isTrue,
          reason: '$version is advertised as supported but refused');
    }
  });

  test('a manifest declaring each supported version loads', () {
    for (final Version version in VersionGate.supportedVersions) {
      final ManifestResult result = ManifestParser.parse('''
        {
          "manifestVersion": 1,
          "packageId": "io.example.pack",
          "name": "Pack",
          "version": "1.0.0",
          "requiredHostApi": "$version",
          "sources": [{
            "sourceId": "io.example.pack.en", "name": "EN",
            "language": "en", "entry": "main.js"
          }]
        }
      ''');
      expect(result, isA<ManifestOk>(), reason: 'host API $version');
    }
  });
}
