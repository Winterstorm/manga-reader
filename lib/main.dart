/// Production entry point.
///
/// The whole graph is built here, once, before the first frame — the
/// database included, because a screen that has to wait for storage before
/// it can draw has already lost Principle III's start-up budget.
library;

import 'dart:io';

import 'package:drift/drift.dart' show QueryExecutor;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'package:flutter/services.dart' show rootBundle;

import 'app/app.dart';
import 'app/di.dart';
import 'design/image/decoded_cache.dart';
import 'ui/browse/providers.dart';

/// The source that ships inside the app (settled decision 5).
const String bundledSourcePackage = 'com.weebcentral';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Before anything decodes an image, and for the whole app rather than
  // for one screen (FR-020a).
  configureDecodedImageCache();
  final Directory support = await getApplicationSupportDirectory();
  final AppComponents components = AppComponents.build(
    executor: await openDatabase(support),
    packageRoot: Directory(p.join(support.path, 'packages')),
  );
  // The source that ships in the binary, installed the way any other
  // would be. It is an extension, not a special case: the same loader,
  // the same sandbox, the same rate limiting — which means the
  // extension format is proved by the app's own default rather than by
  // a test fixture.
  await components.restorer.installBundled(
    packageId: bundledSourcePackage,
    files: const <String>['manifest.json', 'main.js'],
    readAsset: (String file) =>
        rootBundle.loadString('assets/extensions/weebcentral/$file'),
  );

  // Before the first frame: a source that appears a second after the
  // browse screen does is a screen that says "nothing here" and then
  // contradicts itself.
  await components.restorer.restoreAll();
  runApp(await bootstrap(components));
}

/// Shared by both entry points so the demo build differs in its source and
/// in nothing else.
Future<Widget> bootstrap(AppComponents components) async => ProviderScope(
      overrides: [appComponentsProvider.overrideWithValue(components)],
      child: MangaReaderApp(components: components),
    );

/// On a background isolate: opening and migrating a database on the UI
/// isolate is a jank source that only shows up on the devices least able
/// to absorb it.
Future<QueryExecutor> openDatabase(Directory support) async =>
    NativeDatabase.createInBackground(
      File(p.join(support.path, 'manga_reader.sqlite')),
    );
