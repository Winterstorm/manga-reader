/// Providers for one title.
///
/// Scoped by identifier rather than by object, for the same reason routes
/// are: a cold start from a deep link has an identifier and nothing else.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:manga_reader/domain/model/chapter.dart';
import 'package:manga_reader/domain/model/identifiers.dart';
import 'package:manga_reader/domain/model/source_result.dart';
import 'package:manga_reader/domain/model/title.dart';
import 'package:manga_reader/ui/browse/providers.dart';

/// Null when there is no source to ask — a deep link that outlived the
/// source it pointed at, or a build with none installed.
final titleDetailProvider =
    FutureProvider.family<SourceResult<Title>?, TitleId>(
  (Ref ref, TitleId id) => ref.watch(activeSourceProvider)?.details(id),
);

final chaptersProvider =
    FutureProvider.family<SourceResult<List<Chapter>>?, TitleId>(
  (Ref ref, TitleId id) => ref.watch(activeSourceProvider)?.chapters(id),
);
