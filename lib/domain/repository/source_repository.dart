/// The contract every content source speaks.
///
/// This file is the load-bearing one for Principle II. Nothing here may ever
/// name JavaScript, QuickJS, FFI, HTTP, a database or a widget. A caller must
/// be unable to tell whether it is holding the built-in source, an extension
/// running in a sandbox, or a fake built for a test — and `architecture_test`
/// fails the build if that stops being true.
///
/// See `specs/001-extension-engine-contract/contracts/source-repository.md`.
library;

import '../model/cancellation.dart';
import '../model/chapter.dart';
import '../model/identifiers.dart';
import '../model/page_reference.dart';
import '../model/paged_result.dart';
import '../model/search_filter.dart';
import '../model/source_result.dart';
import '../model/title.dart';

abstract interface class SourceRepository {
  /// Stable for the lifetime of the source, and immutable once published
  /// (FR-011a).
  SourceId get id;

  /// The filters this source supports, so the app offers only those (FR-003).
  List<FilterDefinition> get supportedFilters;

  Future<SourceResult<PagedResult<Title>>> popular({
    PageCursor? cursor,
    CancellationToken? cancel,
  });

  Future<SourceResult<PagedResult<Title>>> latest({
    PageCursor? cursor,
    CancellationToken? cancel,
  });

  Future<SourceResult<PagedResult<Title>>> search({
    required String query,
    List<FilterValue> filters,
    PageCursor? cursor,
    CancellationToken? cancel,
  });

  Future<SourceResult<Title>> details(
    TitleId id, {
    CancellationToken? cancel,
  });

  Future<SourceResult<List<Chapter>>> chapters(
    TitleId id, {
    CancellationToken? cancel,
  });

  /// Returns references in reading order, never image bytes (FR-006).
  Future<SourceResult<List<PageReference>>> pages(
    ChapterId id, {
    CancellationToken? cancel,
  });
}
