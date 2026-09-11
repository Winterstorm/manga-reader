import 'package:meta/meta.dart';

/// An opaque position in a listing. Opaque on purpose: a source may paginate
/// by offset, by page number or by token, and the domain must not care.
@immutable
class PageCursor {
  const PageCursor(this.value);

  final String value;

  @override
  bool operator ==(Object other) => other is PageCursor && other.value == value;

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() => value;
}

/// A slice of a listing, plus whether more exists and how to ask for it
/// (FR-002).
@immutable
class PagedResult<T> {
  const PagedResult({
    required this.items,
    required this.hasMore,
    this.nextCursor,
  });

  const PagedResult.last(this.items)
      : hasMore = false,
        nextCursor = null;

  final List<T> items;
  final bool hasMore;
  final PageCursor? nextCursor;

  /// An empty successful listing is a success, never a failure. The
  /// distinction is the whole of the "no results" empty state.
  bool get isEmpty => items.isEmpty;
}
