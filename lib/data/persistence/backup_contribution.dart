/// What this layer puts into a backup, and what it refuses to
/// (FR-034 to FR-037).
///
/// The export is what a person needs to arrive on a new device and find
/// their sources as they left them: which packages they had, which sources
/// they had switched on, and every setting they chose. It is not a copy of
/// the app's state — a cache belongs to the device that built it, and a
/// secret belongs to the keychain that holds it.
///
/// Two exclusions are load-bearing rather than tidy-minded. Sessions and
/// credentials never appear, because a backup is a file that travels: it
/// gets emailed to oneself, left in a downloads folder, synced to a drive.
/// A format that carries secrets turns every one of those into a leak
/// (FR-035). And the cache never appears, because restoring stale answers
/// on a new device would make the app wrong in a way the user cannot see
/// (FR-042).
library;

import 'package:clock/clock.dart';
import 'package:drift/drift.dart';

import '../../domain/model/identifiers.dart';
import 'database.dart';
import 'source_preference_dao.dart';
import 'tables.dart';

/// Bumped when the shape changes. A later version must be able to read what
/// an earlier one wrote (FR-037), which is why the number travels with the
/// data rather than being inferred.
const int kSourceBackupVersion = 3;

class RestoredSource {
  const RestoredSource({
    required this.sourceId,
    required this.packageId,
    required this.available,
  });

  final String sourceId;
  final String? packageId;

  /// False when the package it came from is not installed here. Its
  /// settings are restored anyway, so reinstalling brings it back whole.
  final bool available;
}

class RestoreReport {
  const RestoreReport({
    required this.restoredSources,
    required this.missingPackages,
    required this.preferencesRestored,
  });

  final List<RestoredSource> restoredSources;

  /// Packages the backup referenced that are not installed here. Reported
  /// so the user can be told which sources are waiting on a reinstall,
  /// rather than wondering where they went.
  final List<String> missingPackages;

  final int preferencesRestored;

  bool get isComplete => missingPackages.isEmpty;
}

class SourceLayerBackup {
  SourceLayerBackup(this._db) : _prefs = SourcePreferenceStore(_db);

  final AppDatabase _db;
  final SourcePreferenceStore _prefs;

  Future<Map<String, Object?>> export() async {
    final List<InstalledPackage> packages =
        await _db.select(_db.installedPackages).get();
    final List<SourceDescriptor> sources =
        await _db.select(_db.sourceDescriptors).get();

    final Map<String, Object?> preferences = <String, Object?>{};
    for (final SourceDescriptor source in sources) {
      final Map<String, Object?> values =
          await _prefs.all(SourceId(source.sourceId));
      if (values.isNotEmpty) {
        preferences[source.sourceId] = values;
      }
    }

    return <String, Object?>{
      'version': kSourceBackupVersion,
      'packages': <Map<String, Object?>>[
        for (final InstalledPackage p in packages)
          <String, Object?>{
            'packageId': p.packageId,
            'name': p.name,
            'version': p.version,
            'originRepository': p.originRepository,
          },
      ],
      'sources': <Map<String, Object?>>[
        for (final SourceDescriptor s in sources)
          <String, Object?>{
            'sourceId': s.sourceId,
            'packageId': s.packageId,
            'enabled': s.isEnabled,
          },
      ],
      'preferences': preferences,
      // Reading is the thing in this app a person would be most upset to
      // lose — months of it — and the most obviously theirs, which is the
      // argument for the export existing at all. Added at backup version
      // 2; a reader of an older file finds these absent and restores what
      // it does have, rather than refusing the file.
      'readingPositions': <Map<String, Object?>>[
        for (final ReadingPositionRow r
            in await _db.select(_db.readingPositions).get())
          <String, Object?>{
            'sourceId': r.sourceId,
            'titleId': r.titleId,
            'chapterId': r.chapterId,
            'page': r.page,
            'pageCount': r.pageCount,
            'finished': r.finished,
            'chapterLabel': r.chapterLabel,
            'updatedAt': r.updatedAt.toUtc().toIso8601String(),
          },
      ],
      // What Continue reading is drawn with. Added at version 3; an older
      // file has none and restores without the cell until a title opens.
      'titleSnapshots': <Map<String, Object?>>[
        for (final TitleSnapshotRow r
            in await _db.select(_db.titleSnapshots).get())
          <String, Object?>{
            'sourceId': r.sourceId,
            'titleId': r.titleId,
            'name': r.name,
            'coverRef': r.coverRef,
            'nextChapterId': r.nextChapterId,
            'nextChapterLabel': r.nextChapterLabel,
          },
      ],
      'readingPreferences': <Map<String, Object?>>[
        for (final ReadingPreferenceRow r
            in await _db.select(_db.readingPreferences).get())
          <String, Object?>{
            'sourceId': r.sourceId,
            'titleId': r.titleId,
            'mode': r.mode,
            'direction': r.direction,
          },
      ],
    };
  }

  /// Puts reading back, tolerating a backup written before it existed.
  ///
  /// Absent sections are not an error: version 1 files have none of this
  /// and restoring one must still work.
  Future<void> restoreReading(Map<String, Object?> backup) async {
    final Object? positions = backup['readingPositions'];
    if (positions is List<Object?>) {
      for (final Object? entry in positions) {
        if (entry is! Map<String, Object?>) {
          continue;
        }
        final String? sourceId = entry['sourceId'] as String?;
        final String? titleId = entry['titleId'] as String?;
        final String? chapterId = entry['chapterId'] as String?;
        if (sourceId == null || titleId == null || chapterId == null) {
          continue;
        }
        await _db.into(_db.readingPositions).insertOnConflictUpdate(
              ReadingPositionsCompanion.insert(
                sourceId: sourceId,
                titleId: titleId,
                chapterId: chapterId,
                page: Value<int>(entry['page'] is int ? entry['page']! as int : 0),
                pageCount: Value<int?>(entry['pageCount'] as int?),
                finished: Value<bool>(entry['finished'] == true),
                chapterLabel: Value<String?>(entry['chapterLabel'] as String?),
                updatedAt: Value<DateTime>(
                  DateTime.tryParse('${entry['updatedAt']}') ?? clock.now(),
                ),
              ),
            );
      }
    }

    final Object? snapshots = backup['titleSnapshots'];
    if (snapshots is List<Object?>) {
      for (final Object? entry in snapshots) {
        if (entry is! Map<String, Object?>) {
          continue;
        }
        final String? sourceId = entry['sourceId'] as String?;
        final String? titleId = entry['titleId'] as String?;
        final String? name = entry['name'] as String?;
        if (sourceId == null || titleId == null || name == null) {
          continue;
        }
        await _db.into(_db.titleSnapshots).insertOnConflictUpdate(
              TitleSnapshotsCompanion.insert(
                sourceId: sourceId,
                titleId: titleId,
                name: name,
                coverRef: Value<String?>(entry['coverRef'] as String?),
                nextChapterId:
                    Value<String?>(entry['nextChapterId'] as String?),
                nextChapterLabel:
                    Value<String?>(entry['nextChapterLabel'] as String?),
              ),
            );
      }
    }

    final Object? preferences = backup['readingPreferences'];
    if (preferences is List<Object?>) {
      for (final Object? entry in preferences) {
        if (entry is! Map<String, Object?>) {
          continue;
        }
        final String? sourceId = entry['sourceId'] as String?;
        final String? titleId = entry['titleId'] as String?;
        final String? mode = entry['mode'] as String?;
        final String? direction = entry['direction'] as String?;
        if (sourceId == null || titleId == null ||
            mode == null || direction == null) {
          continue;
        }
        await _db.into(_db.readingPreferences).insertOnConflictUpdate(
              ReadingPreferencesCompanion.insert(
                sourceId: sourceId,
                titleId: titleId,
                mode: mode,
                direction: direction,
              ),
            );
      }
    }
  }

  /// Restores as much as it can and reports the rest.
  ///
  /// A restore that fails because one package is no longer downloadable
  /// would punish the user for something outside their control, so a
  /// missing package leaves its sources marked unavailable and its settings
  /// waiting for it (FR-036).
  Future<RestoreReport> import(Map<String, Object?> data) async {
    final Object? version = data['version'];
    if (version is! int || version > kSourceBackupVersion) {
      throw const FormatException(
          'This backup was made by a newer version of the app.');
    }

    final Set<String> installedPackages = <String>{
      for (final InstalledPackage p in await _db.select(_db.installedPackages).get())
        p.packageId,
    };

    final List<String> missing = <String>[];
    for (final Map<String, Object?> package
        in _objects(data['packages'])) {
      final Object? id = package['packageId'];
      if (id is String && !installedPackages.contains(id)) {
        missing.add(id);
      }
    }

    final List<RestoredSource> restored = <RestoredSource>[];
    for (final Map<String, Object?> source in _objects(data['sources'])) {
      final Object? sourceId = source['sourceId'];
      if (sourceId is! String) {
        continue;
      }
      final Object? packageId = source['packageId'];
      final bool available =
          packageId == null || installedPackages.contains(packageId);

      await (_db.update(_db.sourceDescriptors)
            ..where((SourceDescriptors t) => t.sourceId.equals(sourceId)))
          .write(SourceDescriptorsCompanion(
        isEnabled: Value<bool>(source['enabled'] == true),
        isAvailable: Value<bool>(available),
      ));

      restored.add(RestoredSource(
        sourceId: sourceId,
        packageId: packageId is String ? packageId : null,
        available: available,
      ));
    }

    int preferenceCount = 0;
    final Object? preferences = data['preferences'];
    if (preferences is Map<Object?, Object?>) {
      for (final MapEntry<Object?, Object?> entry in preferences.entries) {
        final Object? values = entry.value;
        if (values is! Map<Object?, Object?>) {
          continue;
        }
        for (final MapEntry<Object?, Object?> pref in values.entries) {
          // Settings are restored even for a source that is not installed
          // here: reinstalling it should bring back the language the reader
          // chose, not a default.
          await _prefs.set(
              SourceId('${entry.key}'), '${pref.key}', pref.value);
          preferenceCount++;
        }
      }
    }

    return RestoreReport(
      restoredSources: restored,
      missingPackages: missing,
      preferencesRestored: preferenceCount,
    );
  }

  static List<Map<String, Object?>> _objects(Object? raw) {
    if (raw is! List<Object?>) {
      return const <Map<String, Object?>>[];
    }
    return <Map<String, Object?>>[
      for (final Object? item in raw)
        if (item is Map<Object?, Object?>)
          item.map((Object? k, Object? v) =>
              MapEntry<String, Object?>('$k', v)),
    ];
  }
}
