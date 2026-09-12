/// The ceiling on decoded images, declared once (FR-020, FR-020a).
///
/// It lives in the design system rather than in the reader for a reason
/// that took a gate review to notice: a ceiling that applies only while
/// one screen is open is not a ceiling. Covers on a shelf and pages in a
/// chapter share one cache, and the budget is on the app.
///
/// **Megabytes, not pages.** A double-width spread decodes to several
/// times an ordinary page and counts as one, so a page count bounds
/// nothing. What a phone runs out of is bytes.
///
/// 96 MB is a reasoned number rather than a measured one: it sits under
/// the platform's own limit on a low-end device while holding ten to
/// twelve pages at presentation resolution, which is margin over the
/// three-forward-one-back preload. Like the constitution's other initial
/// budgets, the first real low-end device may move it — with a recorded
/// amendment, not a quiet edit.
library;

import 'package:flutter/painting.dart';

/// The declared ceiling. Not Flutter's default, which is 100 MB: a
/// default inherited and called a ceiling is the thing Principle IV
/// exists to prevent.
const int decodedImageCeilingBytes = 96 * 1024 * 1024;

/// Call once, at start-up, before anything decodes an image.
void configureDecodedImageCache() {
  PaintingBinding.instance.imageCache.maximumSizeBytes =
      decodedImageCeilingBytes;
}
