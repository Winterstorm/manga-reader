/// Scanning source files for rules, with comments and strings removed.
///
/// This exists because the same mistake has now been made three times in
/// this project. Feature 001's architecture check caught its own
/// documentation — the word "QuickJS" inside a comment explaining that
/// QuickJS must not appear there. Feature 002's token check was written
/// with a test proving it does not fire on prose. And then the cover-image
/// check was written from scratch and caught the comments explaining why
/// `Image.network` is forbidden.
///
/// Patching each checker taught nothing. Sharing the one function they all
/// need is the fix, because the next checker gets it by using this file
/// rather than by its author remembering.
///
/// A check that fires on prose teaches people to write vaguer prose, and
/// vaguer prose is a worse outcome than the rule going unenforced.
library;

import 'dart:io';

/// Removes block comments, line comments and string literals, leaving
/// something that only contains code.
///
/// Crude: it does not understand a `//` inside a string. The failure mode
/// is a false positive somebody has to look at, never a missed violation.
String stripCommentsAndStrings(String source) {
  final String withoutBlock =
      source.replaceAll(RegExp(r'/\*.*?\*/', dotAll: true), '');
  final StringBuffer out = StringBuffer();
  for (final String line in withoutBlock.split('\n')) {
    final int comment = line.indexOf('//');
    final String code = comment == -1 ? line : line.substring(0, comment);
    out.writeln(code
        .replaceAll(RegExp(r"'[^']*'"), "''")
        .replaceAll(RegExp(r'"[^"]*"'), '""'));
  }
  return out.toString();
}

/// Every Dart file under [dir], excluding generated ones.
Iterable<File> dartFilesIn(Directory dir) {
  if (!dir.existsSync()) {
    return const <File>[];
  }
  return dir
      .listSync(recursive: true)
      .whereType<File>()
      .where((File f) => f.path.endsWith('.dart'))
      .where((File f) => !f.path.endsWith('.g.dart'));
}

/// Matches [pattern] against the code of every file under [dir], reporting
/// `path: match` for each hit.
/// [skip] names files the rule deliberately does not apply to, by path.
/// An exemption is a claim that has to be argued at the call site, which
/// is why it is a parameter and not a marker comment a file can grant
/// itself.
List<String> scanCode(
  Directory dir,
  RegExp pattern, {
  Set<String> skip = const <String>{},
}) {
  final List<String> hits = <String>[];
  for (final File file in dartFilesIn(dir)) {
    if (skip.contains(file.path)) {
      continue;
    }
    final String code = stripCommentsAndStrings(file.readAsStringSync());
    for (final RegExpMatch match in pattern.allMatches(code)) {
      hits.add('${file.path}: ${match.group(0)!.trim()}');
    }
  }
  return hits;
}
