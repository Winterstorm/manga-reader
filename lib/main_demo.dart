/// Demo entry point: the real app, with a source that answers.
///
///     flutter run -t lib/main_demo.dart
///
/// Everything above the source is production code. The only substitutions
/// are the two seams the composition root already declares — the source
/// and the transport — which is what makes this a look at the app rather
/// than a look at a mock of it.
library;

import 'package:dio/dio.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';

import 'app/di.dart';
import 'design/image/decoded_cache.dart';
import 'dev/demo_source.dart';
import 'dev/demo_transport.dart';
import 'main.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  configureDecodedImageCache();
  runApp(
    await bootstrap(
      AppComponents.build(
        // In memory: a demo should start from the same state every time.
        executor: NativeDatabase.memory(),
        builtIn: DemoSource(),
        transport: Dio()..httpClientAdapter = DemoTransport(),
      ),
    ),
  );
}
