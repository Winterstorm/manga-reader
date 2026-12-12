import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import '../support/source_scan.dart';

/// Principle II is a structural claim, and structural claims decay unless
/// something fails when they stop being true. These tests are that something.
///
/// The rule has two halves:
///   1. Only `lib/engine/` may know that JavaScript, QuickJS or FFI exist.
///   2. `lib/domain/` may not import from `lib/data/` or `lib/engine/`.
void main() {
  final Directory libDir = Directory('lib');

  group('layer structure', () {
    test('the four layers exist', () {
      for (final String layer in <String>[
        'lib/domain',
        'lib/data',
        'lib/engine',
        'lib/app',
      ]) {
        expect(
          Directory(layer).existsSync(),
          isTrue,
          reason: '$layer is part of the structure decided in plan.md',
        );
      }
    });
  });

  group('engine containment', () {
    test('nothing outside lib/engine names JavaScript, QuickJS or FFI', () {
      final RegExp forbidden = RegExp(
        r'\b(quickjs|QuickJS|JSValue|JSRuntime|JSContext)\b'
        r'|package:ffi/|dart:ffi',
      );
      final List<String> offenders = <String>[];

      for (final File file in dartFilesIn(libDir)) {
        if (file.path.startsWith('lib/engine/')) {
          continue;
        }
        // Comments are stripped first. The rule is about what the code
        // depends on, not about which words appear in prose — and a check
        // that fires on documentation teaches people to write vaguer
        // documentation, which is the opposite of what it is for.
        final String content = stripCommentsAndStrings(file.readAsStringSync());
        for (final RegExpMatch match in forbidden.allMatches(content)) {
          offenders.add('${file.path}: ${match.group(0)}');
        }
      }

      expect(
        offenders,
        isEmpty,
        reason:
            'The execution engine must be replaceable without touching any '
            'other layer. Move this code into lib/engine/ and expose it '
            'behind the source contract instead.',
      );
    });
  });

  group('domain independence', () {
    test('lib/domain imports nothing from lib/data or lib/engine', () {
      final RegExp crossLayer = RegExp(
        r"""import\s+['"](?:package:manga_reader/)?(?:\.\./)*(data|engine)/""",
      );
      final List<String> offenders = <String>[];

      for (final File file in dartFilesIn(Directory('lib/domain'))) {
        for (final String line in file.readAsLinesSync()) {
          if (crossLayer.hasMatch(line)) {
            offenders.add('${file.path}: ${line.trim()}');
          }
        }
      }

      expect(
        offenders,
        isEmpty,
        reason:
            'The domain must be testable with fakes, with no engine and no '
            'network. An import from data/ or engine/ ends that.',
      );
    });

    test('lib/domain imports no Flutter widget library', () {
      final List<String> offenders = <String>[];
      for (final File file in dartFilesIn(Directory('lib/domain'))) {
        for (final String line in file.readAsLinesSync()) {
          if (line.contains('package:flutter/material.dart') ||
              line.contains('package:flutter/cupertino.dart')) {
            offenders.add('${file.path}: ${line.trim()}');
          }
        }
      }
      expect(
        offenders,
        isEmpty,
        reason: 'Domain types must not depend on how anything is drawn.',
      );
    });
  });

  group('the reading types stay plain', () {
    test('lib/domain/model/reading.dart knows about nothing else', () {
      // They are passed between the reader, the chapter list and the
      // storage layer, so the moment they learn about any of those the
      // other two inherit the dependency.
      final String code = stripCommentsAndStrings(
        File('lib/domain/model/reading.dart').readAsStringSync(),
      );
      for (final RegExp forbidden in <RegExp>[
        RegExp(r'package:flutter/'),
        RegExp(r'package:manga_reader/(data|engine|ui|design)/'),
        RegExp(r'package:drift/'),
      ]) {
        expect(forbidden.hasMatch(code), isFalse,
            reason: 'reading.dart must stay testable with no framework, no '
                'database and no screen present');
      }
    });
  });

  group('the highlight rules stay plain', () {
    // Feature 004. Which titles go in the block and where each cell sits
    // are tested without a screen; that stays true only while these files
    // know nothing about widgets, providers, storage or the engine.
    for (final String path in <String>[
      'lib/ui/browse/highlights.dart',
      'lib/ui/browse/highlight_arrangement.dart',
    ]) {
      test('$path imports no framework and no other layer', () {
        final String code = File(path).readAsStringSync();
        final Iterable<String> imports = RegExp(r"^import\s+'([^']+)'",
                multiLine: true)
            .allMatches(code)
            .map((RegExpMatch m) => m.group(1)!);
        for (final String uri in imports) {
          expect(
            RegExp(r'^package:(flutter|flutter_riverpod|riverpod|drift)/')
                    .hasMatch(uri) ||
                RegExp(r'(^|/)(data|engine|design)/').hasMatch(uri),
            isFalse,
            reason: '$path imports $uri',
          );
        }
      });
    }
  });

  group('framework containment', () {
    test('the domain and the data layer stay free of Riverpod and widgets',
        () {
      // A framework-free domain is worth exactly as much as the check that
      // keeps it that way. It is lost the first time a provider appears in
      // it, and by then every call site depends on the provider's lifecycle.
      final RegExp forbidden = RegExp(
        r'package:flutter_riverpod/|package:riverpod/|package:go_router/'
        r'|package:flutter/material\.dart|package:flutter/cupertino\.dart',
      );
      final List<String> offenders = <String>[];
      for (final String layer in <String>['lib/domain', 'lib/data']) {
        for (final File file in dartFilesIn(Directory(layer))) {
          final String content = stripCommentsAndStrings(file.readAsStringSync());
          for (final RegExpMatch m in forbidden.allMatches(content)) {
            offenders.add('${file.path}: ${m.group(0)}');
          }
        }
      }
      expect(
        offenders,
        isEmpty,
        reason: 'Routing and state management belong to lib/ui and lib/app. '
            'The domain must stay testable with no framework present.',
      );
    });

    test('the design system depends on nothing else in the project', () {
      // This is what makes the reversibility test possible at all: the token
      // system can be instantiated with any treatment configuration and
      // rendered without a screen, a source or a database.
      final RegExp inward = RegExp(
        r'package:manga_reader/(domain|data|engine|ui)/',
      );
      final List<String> offenders = <String>[];
      for (final File file in dartFilesIn(Directory('lib/design'))) {
        final String content = stripCommentsAndStrings(file.readAsStringSync());
        for (final RegExpMatch m in inward.allMatches(content)) {
          offenders.add('${file.path}: ${m.group(0)}');
        }
      }
      expect(
        offenders,
        isEmpty,
        reason: 'lib/design may know about Flutter and nothing else. A token '
            'that knows what a Title is has stopped being a token.',
      );
    });
  });
}


