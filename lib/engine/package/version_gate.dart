/// Whether this build can run a given extension, and what to say when it
/// cannot (FR-025 to FR-027).
///
/// Version negotiation is centralised here rather than spread through the
/// loader because the cost of getting it wrong is delayed: a mistake is
/// invisible until the first breaking change, and then every silent partial
/// failure gets blamed on the sources rather than on the host.
///
/// The rule is deliberately asymmetric. A package built against an older
/// MINOR runs, because a MINOR addition cannot have removed anything it
/// relies on. A package built against a newer MAJOR — or a newer MINOR of
/// the current MAJOR, which asks for something this build has not got — is
/// refused outright rather than allowed to fail later at an unpredictable
/// point.
library;

import 'manifest.dart';

enum Compatibility {
  /// This build implements what the package asks for.
  supported,

  /// The package needs a newer app.
  needsNewerApp,

  /// The package was built for a host generation this build has dropped.
  tooOld,
}

class VersionVerdict {
  const VersionVerdict(this.compatibility, this.message);

  final Compatibility compatibility;

  /// Plain language, and actionable. No version arithmetic: "needs 2.0.0,
  /// have 1.4.0" tells a user nothing they can do.
  final String message;

  bool get isSupported => compatibility == Compatibility.supported;
}

abstract final class VersionGate {
  /// The oldest host API generation this build still serves. Raising this
  /// is a deliberate act that strands extensions, so it lives here as one
  /// visible number rather than as a condition somewhere.
  static const int oldestSupportedMajor = 1;

  static VersionVerdict check(
    Version required, {
    Version implemented = kHostApiVersion,
  }) {
    if (required.major < oldestSupportedMajor) {
      return const VersionVerdict(
        Compatibility.tooOld,
        'This extension was made for an older version of the app and will '
        'not work any more. Its author needs to update it.',
      );
    }
    if (required.major > implemented.major || required > implemented) {
      return const VersionVerdict(
        Compatibility.needsNewerApp,
        'This extension needs a newer version of the app. Update the app, '
        'then try again.',
      );
    }
    return const VersionVerdict(Compatibility.supported, '');
  }

  /// Every host API version this build accepts, for the contract suite to
  /// run across (FR-027, SC-007).
  static List<Version> get supportedVersions => <Version>[
        for (int major = oldestSupportedMajor;
            major <= kHostApiVersion.major;
            major++)
          if (major == kHostApiVersion.major)
            kHostApiVersion
          else
            Version(major, 0, 0),
      ];
}
