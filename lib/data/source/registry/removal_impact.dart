/// What removing a package would actually cost the user (FR-012b).
///
/// The point is to answer before the removal, not to report afterwards. A
/// user who is about to lose the settings of four sources deserves to know
/// which four while they can still change their mind.
///
/// "Referenced" means referenced by data this feature persists: stored
/// preferences and cached responses. When a library exists it will have
/// saved titles to add here, and this is the function it will add them to.
library;


import '../../../domain/model/identifiers.dart';
import '../../persistence/database.dart';
import '../../persistence/tables.dart';

class AffectedSource {
  const AffectedSource({
    required this.id,
    required this.name,
    required this.hasPreferences,
    required this.cachedEntries,
    required this.isInUse,
  });

  final SourceId id;
  final String name;
  final bool hasPreferences;
  final int cachedEntries;

  /// Currently enabled, so removing it changes what the user sees now.
  final bool isInUse;

  bool get wouldLoseSomething => hasPreferences || isInUse;
}

class RemovalImpact {
  const RemovalImpact({required this.packageId, required this.sources});

  final String packageId;
  final List<AffectedSource> sources;

  bool get isSignificant =>
      sources.any((AffectedSource s) => s.wouldLoseSomething);
}

class RemovalImpactReporter {
  const RemovalImpactReporter(this._db);

  final AppDatabase _db;

  Future<RemovalImpact> forPackage(String packageId) async {
    final List<SourceDescriptor> descriptors =
        await (_db.select(_db.sourceDescriptors)
              ..where((SourceDescriptors t) => t.packageId.equals(packageId)))
            .get();

    final List<AffectedSource> affected = <AffectedSource>[];
    for (final SourceDescriptor descriptor in descriptors) {
      final SourceId id = SourceId(descriptor.sourceId);
      final int prefs = (await (_db.select(_db.sourcePreferences)
                ..where((SourcePreferences t) =>
                    t.sourceId.equals(descriptor.sourceId)))
              .get())
          .length;
      final int cached = (await (_db.select(_db.cachedResponses)
                ..where((CachedResponses t) =>
                    t.sourceId.equals(descriptor.sourceId)))
              .get())
          .length;
      affected.add(
        AffectedSource(
          id: id,
          name: descriptor.name,
          hasPreferences: prefs > 0,
          cachedEntries: cached,
          isInUse: descriptor.isEnabled && descriptor.isAvailable,
        ),
      );
    }
    return RemovalImpact(packageId: packageId, sources: affected);
  }
}
