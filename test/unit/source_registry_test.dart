import 'package:flutter_test/flutter_test.dart';
import 'package:manga_reader/data/source/registry/source_registry.dart';
import 'package:manga_reader/domain/model/identifiers.dart';

import '../fixtures/fake_source.dart';

void main() {
  late SourceRegistry registry;
  final FakeSource builtIn = FakeSource(id: const SourceId('org.builtin'));

  setUp(() => registry = SourceRegistry(builtIn: builtIn));

  test('the built-in source is present and usable before anything else runs',
      () {
    // No await, no network, no database: the registry is usable the instant
    // it is constructed (Principle III, FR-028).
    expect(registry.defaultSource?.id, builtIn.id);
    expect(registry.usable(showAdult: false), hasLength(1));
  });

  test('a duplicate identifier is refused, not silently resolved', () {
    final bool accepted = registry.register(
      RegisteredSource(
        repository: FakeSource(id: builtIn.id),
        isBuiltIn: false,
        isEnabled: true,
        isAdult: false,
        packageId: 'io.example',
      ),
    );
    expect(accepted, isFalse);
    expect(registry.all, hasLength(1));
  });

  test('adult sources are absent until asked for', () {
    registry.register(
      RegisteredSource(
        repository: FakeSource(id: const SourceId('io.example.adult')),
        isBuiltIn: false,
        isEnabled: true,
        isAdult: true,
        packageId: 'io.example',
      ),
    );
    expect(registry.usable(showAdult: false), hasLength(1));
    expect(registry.usable(showAdult: true), hasLength(2));
  });

  test('sources from one package are enabled and disabled individually', () {
    for (final String name in <String>['a', 'b']) {
      registry.register(
        RegisteredSource(
          repository: FakeSource(id: SourceId('io.example.$name')),
          isBuiltIn: false,
          isEnabled: true,
          isAdult: false,
          packageId: 'io.example',
        ),
      );
    }
    expect(registry.setEnabled(const SourceId('io.example.a'), enabled: false),
        isTrue);
    final List<SourceId> usable = registry
        .usable(showAdult: false)
        .map((RegisteredSource s) => s.id)
        .toList();
    expect(usable, contains(const SourceId('io.example.b')));
    expect(usable, isNot(contains(const SourceId('io.example.a'))));
  });

  test('the built-in source cannot be disabled into an empty first launch',
      () {
    expect(registry.setEnabled(builtIn.id, enabled: false), isFalse);
    expect(registry.usable(showAdult: false), isNotEmpty);
  });
}
