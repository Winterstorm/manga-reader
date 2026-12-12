/// Schema version 1, from `data-model.md`.
///
/// Only persisted entities live here. Transient ones — Title, Chapter,
/// PageReference — are deliberately absent: they are what a source returns,
/// not what the app stores, and giving them tables would quietly turn the
/// cache into a second library.
///
/// Secrets are absent too, and not by oversight. Sessions and credentials
/// live in the platform secure store (FR-019, FR-035); a column for them here
/// would put them in the backup the moment somebody exported the database.
library;

import 'package:drift/drift.dart';

@DataClassName('InstalledPackage')
class InstalledPackages extends Table {
  TextColumn get packageId => text()();
  TextColumn get name => text()();
  TextColumn get version => text()();
  TextColumn get requiredHostApi => text()();
  TextColumn get originRepository => text().nullable()();
  DateTimeColumn get installedAt =>
      dateTime().withDefault(currentDateAndTime)();

  /// `loaded`, `unloaded` or `refused`.
  TextColumn get state => text().withDefault(const Constant('loaded'))();

  /// Populated only for `refused`, so a refusal can be explained later
  /// without re-deriving why (FR-026).
  TextColumn get refusalReason => text().nullable()();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{packageId};
}

@DataClassName('SourceDescriptor')
class SourceDescriptors extends Table {
  /// Immutable once published (FR-011a), and unique across every loaded
  /// package (FR-011) — enforced here so no code path can get it wrong.
  TextColumn get sourceId => text()();

  /// Null for the built-in source, which belongs to no package.
  TextColumn get packageId => text().nullable()();
  TextColumn get name => text()();

  /// Exactly one language per source.
  TextColumn get language => text()();
  TextColumn get iconRef => text().nullable()();
  BoolColumn get isAdult => boolean().withDefault(const Constant(false))();
  BoolColumn get isEnabled => boolean().withDefault(const Constant(true))();

  /// Declared search filters, as JSON (FR-003).
  TextColumn get supportedFilters =>
      text().withDefault(const Constant('[]'))();

  /// False when the package is gone but saved data still points here.
  /// Such a row is never deleted (FR-011c).
  BoolColumn get isAvailable => boolean().withDefault(const Constant(true))();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{sourceId};
}

@DataClassName('RetiredSourceMapping')
class RetiredSourceMappings extends Table {
  TextColumn get retiredSourceId => text()();
  TextColumn get replacementSourceId => text()();
  TextColumn get packageId => text()();

  /// Null until applied. Non-null is what makes "exactly once" (FR-011b)
  /// checkable rather than aspirational.
  DateTimeColumn get appliedAt => dateTime().nullable()();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{retiredSourceId};
}

@DataClassName('SourcePreference')
class SourcePreferences extends Table {
  TextColumn get sourceId => text()();
  TextColumn get key => text()();

  /// JSON-encoded, because the set of preference types is the source's to
  /// declare (FR-016).
  TextColumn get value => text()();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{sourceId, key};
}

@DataClassName('RateLimitPolicy')
class RateLimitPolicies extends Table {
  TextColumn get sourceId => text()();

  /// `metadata` or `pageImage` (FR-013a).
  TextColumn get requestKind => text()();
  IntColumn get maxInFlight => integer()();
  RealColumn get maxPerSecond => real()();

  /// `default`, `declared` or `clamped`. A clamp is recorded, never silent
  /// (FR-013b).
  TextColumn get origin => text().withDefault(const Constant('default'))();

  @override
  Set<Column<Object>> get primaryKey =>
      <Column<Object>>{sourceId, requestKind};
}

@DataClassName('CachedResponse')
class CachedResponses extends Table {
  TextColumn get sourceId => text()();
  TextColumn get requestKey => text()();

  /// `listing`, `search`, `details`, `chapters` or `cover`. Drives expiry
  /// (FR-038).
  TextColumn get kind => text()();
  TextColumn get payload => text()();

  /// Shown to the user as staleness rather than hidden (FR-040).
  DateTimeColumn get retrievedAt => dateTime()();

  /// Null for covers, which do not expire.
  DateTimeColumn get expiresAt => dateTime().nullable()();

  /// Signing out discards exactly these (FR-043).
  BoolColumn get retrievedUnderSession =>
      boolean().withDefault(const Constant(false))();

  @override
  Set<Column<Object>> get primaryKey =>
      <Column<Object>>{sourceId, requestKey};
}

/// Settings that belong to the app rather than to any one source.
///
/// Separate from [SourcePreferences] on purpose: those are an extension's
/// own data and go into the backup as such (FR-034), while these are the
/// user's choices about the app. Mixing them would mean restoring a backup
/// could silently change an app-wide setting.
@DataClassName('AppSetting')
class AppSettings extends Table {
  TextColumn get key => text()();
  TextColumn get value => text()();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{key};
}

@DataClassName('DeniedCapabilityEvent')
class DeniedCapabilityEvents extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get packageId => text()();

  /// What was attempted, in terms the user can read (FR-024). Also records
  /// rate-limit clamps (FR-013b).
  TextColumn get attempt => text()();
  DateTimeColumn get at => dateTime().withDefault(currentDateAndTime)();
}

/// How far into a chapter someone got.
///
/// One row per chapter ever opened, and **no per-title row anywhere**.
/// Where a title resumes from is a query over these — the most recently
/// updated — rather than a second record that could disagree with them.
/// The project has already paid once for two copies of one truth.
@DataClassName('ReadingPositionRow')
class ReadingPositions extends Table {
  TextColumn get sourceId => text()();
  TextColumn get titleId => text()();
  TextColumn get chapterId => text()();

  /// Zero-based index into the page list as the source returned it. Never
  /// a chapter number and never a page label.
  IntColumn get page => integer().withDefault(const Constant(0))();

  /// How many pages the chapter had when last read. Null for a chapter
  /// marked read by finishing a later one, which nobody has opened.
  IntColumn get pageCount => integer().nullable()();

  BoolColumn get finished => boolean().withDefault(const Constant(false))();

  /// The chapter as the chapter list names it, so Continue reading can say
  /// which chapter without asking the source (v4). Null for rows written
  /// before v4 and for chapters marked read by finishing a later one.
  TextColumn get chapterLabel => text().nullable()();

  DateTimeColumn get updatedAt =>
      dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column<Object>> get primaryKey =>
      <Column<Object>>{sourceId, titleId, chapterId};
}

/// What a title looked like when it was last opened, so the Continue
/// reading cell can be drawn with no network (v4, feature 004).
///
/// Display data only. *Where* the reader is stays a query over
/// [ReadingPositions] — one truth, as feature 003 decided. What this adds
/// is the name and cover to draw it with, and the chapter after the one
/// just finished, which the positions cannot know.
@DataClassName('TitleSnapshotRow')
class TitleSnapshots extends Table {
  TextColumn get sourceId => text()();
  TextColumn get titleId => text()();
  TextColumn get name => text()();
  TextColumn get coverRef => text().nullable()();

  /// Set when a chapter is finished and the sequence has a next one;
  /// cleared when that chapter is opened.
  TextColumn get nextChapterId => text().nullable()();
  TextColumn get nextChapterLabel => text().nullable()();

  DateTimeColumn get updatedAt =>
      dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{sourceId, titleId};
}

/// How one title is read.
///
/// The table holds departures from the default, so a fresh install has no
/// rows and still behaves correctly: absent means right to left, paged.
@DataClassName('ReadingPreferenceRow')
class ReadingPreferences extends Table {
  TextColumn get sourceId => text()();
  TextColumn get titleId => text()();

  /// `paged` or `continuous`. Stored as text rather than an index so a
  /// reordering of the enum cannot silently change what a reader chose.
  TextColumn get mode => text()();

  /// `rightToLeft` or `leftToRight`. Meaningless in continuous mode and
  /// stored anyway, so switching back restores what was chosen.
  TextColumn get direction => text()();

  DateTimeColumn get updatedAt =>
      dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{sourceId, titleId};
}
