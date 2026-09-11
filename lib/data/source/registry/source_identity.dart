/// Source identifiers, and the rules that keep saved data attached to the
/// right thing (FR-011, FR-011a, FR-011c).
///
/// An identifier is the only durable link between what a user saved and
/// where it came from. Everything here exists because that link is easy to
/// break silently: a package renames a source, the app dutifully registers
/// a new one, and the user's saved titles quietly point at nothing.
library;

import 'package:drift/drift.dart';

import '../../../domain/model/identifiers.dart';
import '../../persistence/database.dart';
import '../../persistence/tables.dart';

sealed class IdentityOutcome {
  const IdentityOutcome();
}

final class IdentityAccepted extends IdentityOutcome {
  const IdentityAccepted();
}

/// Two packages, or two versions of one, claiming the same identifier.
final class IdentityConflict extends IdentityOutcome {
  const IdentityConflict(this.sourceId, this.heldBy);
  final String sourceId;
  final String? heldBy;
}

class SourceIdentityRegistry {
  const SourceIdentityRegistry(this._db);

  final AppDatabase _db;

  /// Registers a source, or refuses if the identifier belongs to someone
  /// else. Re-registering the same identifier from the same package is an
  /// update, not a conflict — that is the ordinary case of a package being
  /// upgraded.
  Future<IdentityOutcome> register({
    required SourceId id,
    required String name,
    required String language,
    String? packageId,
    bool isAdult = false,
  }) async {
    final SourceDescriptor? existing = await _find(id);
    if (existing != null && existing.packageId != packageId) {
      return IdentityConflict(id.value, existing.packageId);
    }

    await _db.into(_db.sourceDescriptors).insertOnConflictUpdate(
          SourceDescriptorsCompanion.insert(
            sourceId: id.value,
            name: name,
            language: language,
            packageId: Value<String?>(packageId),
            isAdult: Value<bool>(isAdult),
            isAvailable: const Value<bool>(true),
            // Deliberately not reset: a source coming back should return
            // enabled or disabled as the user last left it.
            isEnabled: existing == null
                ? const Value<bool>(true)
                : Value<bool>(existing.isEnabled),
          ),
        );
    return const IdentityAccepted();
  }

  /// A source whose package is gone. The row stays, because saved data
  /// still points at it and deleting the row would turn "unavailable" into
  /// "never existed" (FR-011c).
  Future<void> markUnavailable(SourceId id) async {
    await (_db.update(_db.sourceDescriptors)
          ..where((SourceDescriptors t) => t.sourceId.equals(id.value)))
        .write(const SourceDescriptorsCompanion(
            isAvailable: Value<bool>(false)));
  }

  Future<bool> isKnown(SourceId id) async => await _find(id) != null;

  Future<bool> isAvailable(SourceId id) async =>
      (await _find(id))?.isAvailable ?? false;

  Future<SourceDescriptor?> _find(SourceId id) =>
      (_db.select(_db.sourceDescriptors)
            ..where((SourceDescriptors t) => t.sourceId.equals(id.value)))
          .getSingleOrNull();
}
