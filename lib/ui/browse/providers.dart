/// Providers for the browse surface.
///
/// They return feature 001's `SourceResult` rather than unwrapping it into
/// an exception. Riverpod's `AsyncValue` supplies "still loading"; the
/// typed failure inside supplies "offline" versus "throttled" versus "this
/// source sent nonsense", which is the distinction the whole message
/// catalogue rests on. Collapsing that into an error string here would
/// undo feature 001's most load-bearing decision one layer above it.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:manga_reader/app/di.dart';
import 'package:manga_reader/domain/model/paged_result.dart';
import 'package:manga_reader/domain/model/source_result.dart';
import 'package:manga_reader/domain/model/title.dart';
import 'package:manga_reader/domain/repository/source_repository.dart';

/// Overridden at the root with the real graph. Unoverridden it throws,
/// which is better than a silent default that works in tests and nowhere
/// else.
final Provider<AppComponents> appComponentsProvider =
    Provider<AppComponents>((Ref ref) {
  throw StateError('AppComponents must be provided at the root');
});

/// The source the browse surface is showing. One at a time, deliberately:
/// searching or browsing every enabled source at once needs result
/// grouping and per-source failure, which is a different feature.
///
/// Null when there is no source at all. That used to be impossible —
/// one shipped in the binary — and stopped being impossible when the
/// embedded source was removed for not answering. The screens render
/// it rather than the providers pretending otherwise.
final Provider<SourceRepository?> activeSourceProvider =
    Provider<SourceRepository?>((Ref ref) =>
        ref.watch(appComponentsProvider).registry.defaultSource?.repository);

/// Null means there was nothing to ask, which is a different answer
/// from an empty listing and from a failure.
final FutureProvider<SourceResult<PagedResult<Title>>?> popularProvider =
    FutureProvider<SourceResult<PagedResult<Title>>?>(
  (Ref ref) => ref.watch(activeSourceProvider)?.popular(),
);

final FutureProvider<SourceResult<PagedResult<Title>>?> latestProvider =
    FutureProvider<SourceResult<PagedResult<Title>>?>(
  (Ref ref) => ref.watch(activeSourceProvider)?.latest(),
);
