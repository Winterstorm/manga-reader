/// Driver for the integration suite.
///
/// Needed only to run in profile mode, which `flutter test` cannot do:
///
///     flutter drive \
///       --driver=test_driver/integration_test.dart \
///       --target=integration_test/frame_budget_test.dart \
///       --profile -d <device>
///
/// Profile mode is not a detail for the performance tests. A debug
/// build carries assertions, an unoptimised widget tree and no AOT, and
/// on this project's Android emulator it made a cold start measure four
/// times its real cost. A budget checked against a debug number is a
/// budget that fails for the wrong reason and then gets relaxed.
library;

import 'package:integration_test/integration_test_driver.dart';

Future<void> main() => integrationDriver();
