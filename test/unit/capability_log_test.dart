import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:manga_reader/data/persistence/database.dart';
import 'package:manga_reader/engine/runtime/capability_log.dart';

void main() {
  late AppDatabase db;
  late CapabilityLog log;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    log = CapabilityLog(db);
  });
  tearDown(() => db.close());

  test('a denied attempt is recorded in words a person can read', () async {
    await log.record('io.example', DeniedKind.forbiddenCapability);
    final DeniedCapabilityEvent event = (await log.recent()).single;
    expect(event.packageId, 'io.example');
    expect(event.attempt, contains('not allowed'));
    expect(event.attempt, isNot(contains('FR-')));
    expect(event.attempt, isNot(contains('Exception')));
  });

  test('every kind produces a phrase, and none is jargon', () async {
    for (final DeniedKind kind in DeniedKind.values) {
      await log.record('io.example', kind);
    }
    final List<DeniedCapabilityEvent> events = await log.recent();
    expect(events, hasLength(DeniedKind.values.length));
    final RegExp jargon = RegExp(
      r'\b(null|undefined|Exception|Error|stack|heap|FFI|QuickJS)\b',
      caseSensitive: false,
    );
    for (final DeniedCapabilityEvent e in events) {
      expect(jargon.hasMatch(e.attempt), isFalse, reason: e.attempt);
    }
  });

  test('counts are per package, so one bad source is identifiable', () async {
    await log.record('io.bad', DeniedKind.deadlineExceeded);
    await log.record('io.bad', DeniedKind.memoryCeilingExceeded);
    await log.record('io.fine', DeniedKind.rateLimitClamped);
    expect(await log.countFor('io.bad'), 2);
    expect(await log.countFor('io.fine'), 1);
  });
}
