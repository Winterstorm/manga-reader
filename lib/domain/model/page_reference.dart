import 'package:meta/meta.dart';

/// A pointer to one image of a chapter, plus whatever the source needs to
/// serve it (FR-006). Never the image bytes: decoding and caching images is
/// the reader's problem, not the source contract's.
@immutable
class PageReference {
  const PageReference({
    required this.index,
    required this.imageUrl,
    this.requestHeaders = const <String, String>{},
  });

  /// Zero-based position in reading order.
  final int index;
  final String imageUrl;
  final Map<String, String> requestHeaders;
}
