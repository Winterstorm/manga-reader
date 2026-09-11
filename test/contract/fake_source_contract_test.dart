import 'package:manga_reader/domain/model/identifiers.dart';
import 'package:manga_reader/domain/repository/source_repository.dart';

import '../fixtures/fake_source.dart';
import 'source_repository_contract.dart';

/// The fake is the first implementor to face the contract. If the suite
/// cannot be satisfied by something this simple, the contract is wrong.
class _FakeSubject extends SourceContractSubject {
  late final FakeSource _source = FakeSource();

  @override
  String get name => 'FakeSource';

  @override
  Future<SourceRepository> create() async => _source;

  @override
  TitleId get knownTitleId => _source.firstTitleId;

  @override
  ChapterId get knownChapterId => _source.firstChapterId;

  @override
  String get queryWithResults => 'Fake';

  @override
  String get queryWithoutResults => 'no-such-title-anywhere';

  @override
  Future<bool> simulate(SimulatedFault fault) async {
    _source.pendingFault = switch (fault) {
      SimulatedFault.offline => FakeFault.offline,
      SimulatedFault.unreachable => FakeFault.unreachable,
      SimulatedFault.throttled => FakeFault.throttled,
      SimulatedFault.garbage => FakeFault.garbage,
    };
    return true;
  }

  @override
  Future<bool> arrangeDegenerate(DegenerateCase degenerate) async {
    _source.degenerate = switch (degenerate) {
      DegenerateCase.emptyChapter => FakeDegenerate.emptyChapter,
      DegenerateCase.duplicateChapterNumbers =>
        FakeDegenerate.duplicateChapterNumbers,
      DegenerateCase.nonSequentialChapterNumbers =>
        FakeDegenerate.nonSequentialChapterNumbers,
      DegenerateCase.absentChapterNumbers => FakeDegenerate.absentChapterNumbers,
      DegenerateCase.unparseableDate => FakeDegenerate.unparseableDate,
      DegenerateCase.hugeChapterList => FakeDegenerate.hugeChapterList,
    };
    return true;
  }
}

void main() {
  runSourceRepositoryContract(_FakeSubject.new);
}
