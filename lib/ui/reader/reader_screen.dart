/// Where a chapter is read.
///
/// The screen this project exists to reach. Everything before it — the
/// engine, the sandbox, the source contract, the design system — was
/// machinery for getting a person to a page.
///
/// **The three zones.** In paged mode the surface is divided across its
/// width: the outer bands turn the page, the central band summons the
/// chrome. It is the convention every comic reader uses, and it resolves
/// the conflict that a tap already means "turn the page" — so the
/// gesture for the interface has to live somewhere that does not
/// compete. The bands follow the title's reading direction, so on a
/// right-to-left title the right-hand band advances.
///
/// In continuous mode there is no turn gesture, so the whole surface
/// summons the chrome. A reader should not have to find a band that
/// exists only to avoid a conflict this mode does not have.
///
/// **One value drives direction.** The scroll, the zones and the keys
/// all read the same field. Reversing one and not the others is the
/// classic manga-reader bug and it is invisible to anyone testing with a
/// Western comic.
library;

import 'dart:async';

import 'package:flutter/material.dart' hide Title;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:manga_reader/data/http/host_http_client.dart';
import 'package:manga_reader/data/persistence/reading_progress_dao.dart';
import 'package:manga_reader/data/reader/chapter_sequence.dart';
import 'package:manga_reader/design/theme/app_theme.dart';
import 'package:manga_reader/domain/messages/source_messages.dart';
import 'package:manga_reader/domain/model/chapter.dart';
import 'package:manga_reader/domain/model/identifiers.dart';
import 'package:manga_reader/domain/model/page_reference.dart';
import 'package:manga_reader/domain/model/reading.dart';
import 'package:manga_reader/domain/model/source_failure.dart';
import 'package:manga_reader/domain/model/source_result.dart';
import 'package:manga_reader/domain/model/title.dart';
import 'package:manga_reader/ui/browse/providers.dart';
import 'package:manga_reader/ui/detail/chapter_label.dart';
import 'package:manga_reader/ui/detail/providers.dart';
import 'package:manga_reader/ui/reader/continuous_reader.dart';
import 'package:manga_reader/ui/reader/paged_reader.dart';
import 'package:manga_reader/ui/reader/preloader.dart';
import 'package:manga_reader/ui/reader/providers.dart';
import 'package:manga_reader/ui/reader/reader_chrome.dart';
import 'package:manga_reader/ui/states/failure_region.dart';
import 'package:manga_reader/ui/states/state_renderers.dart';

/// How the width is divided in paged mode.
///
/// 40% centre is wide enough to hit without aiming; 30% each side leaves
/// every turn zone wider than a thumb. Fractions rather than pixels, so
/// the division means the same thing on a phone and on a desktop window.
const double chromeBandFraction = 0.4;
const double turnBandFraction = (1 - chromeBandFraction) / 2;

class ReaderScreen extends ConsumerStatefulWidget {
  const ReaderScreen({
    required this.chapter,
    this.startPage,
    this.onClose,
    this.imageOverride,
    super.key,
  });

  final ChapterId chapter;

  /// Where to open. Null resumes from the stored position for this
  /// chapter, which is the normal case.
  final int? startPage;

  final VoidCallback? onClose;

  /// Test seam, as on every other surface that draws images.
  final ImageProvider<Object>? imageOverride;

  @override
  ConsumerState<ReaderScreen> createState() => _ReaderScreenState();
}

class _ReaderScreenState extends ConsumerState<ReaderScreen> {
  /// Held from `initState`, because it is needed in `dispose` and the
  /// element is gone by then.
  late final ProviderContainer _container =
      ProviderScope.containerOf(context, listen: false);

  final ScrollController _scroll = ScrollController();
  PageController? _pager;
  PagePreloader? _preloader;

  int _page = 0;
  bool _chromeVisible = false;
  bool _restored = false;

  @override
  void initState() {
    super.initState();
    // Touches the container while there is still an element to find it
    // from.
    _container;
    unawaited(_recordOpening());
  }

  /// What Browse's Continue reading cell needs, written as the chapter
  /// opens (feature 004): the title's name and cover, and the withdrawal
  /// of a "next chapter" offer once that chapter is the one being read.
  ///
  /// Nothing here may interrupt reading. The details come from the
  /// provider the title's page already filled, and when they cannot be
  /// had the snapshot simply waits for another opening.
  Future<void> _recordOpening() async {
    final ReadingProgressDao progress = ref.read(readingProgressProvider);
    try {
      await progress.openedChapter(widget.chapter);
      final SourceResult<Title>? details =
          await ref.read(titleDetailProvider(_title).future);
      if (details case Ok<Title>(:final Title value)) {
        await progress.recordTitle(
          _title,
          name: value.name,
          coverRef: value.coverRef,
        );
      }
    } on Object catch (error, stack) {
      FlutterError.reportError(FlutterErrorDetails(
        exception: error,
        stack: stack,
        library: 'reader',
        context: ErrorDescription('while recording the title for Browse'),
        silent: true,
      ));
    }
  }

  /// The loaded chapter sequence, or null while it is still on its way.
  ChapterSequence? get _sequence =>
      ref.read(chapterSequenceProvider(_title)).when(
            data: (ChapterSequence value) => value,
            loading: () => null,
            error: (Object e, StackTrace s) => null,
          );

  @override
  void dispose() {
    // Everything derived from reading progress is stale the moment this
    // screen goes away, and a family provider that resolved once keeps
    // answering with what it learned then — for the life of the scope,
    // which a route pop does not end. On a device that opened every
    // chapter on the same page and left the chapter list claiming
    // nothing had been read.
    //
    // Done here rather than after each write: while the reader is open
    // it is the only thing that can see these, and it already knows.
    // Refetching on every page turn would ask a three-thousand-chapter
    // title for its whole read set each time a page is turned.
    //
    // And after the frame, not inside it: invalidating during disposal
    // asks the scope to rebuild while the widget tree is locked.
    final ProviderContainer container = _container;
    final ChapterId chapter = widget.chapter;
    final TitleId title = _title;
    scheduleMicrotask(() {
      try {
        container
          ..invalidate(chapterPositionProvider(chapter))
          ..invalidate(resumeProvider(title))
          ..invalidate(finishedChaptersProvider(title))
          ..invalidate(mostRecentProvider);
      } on StateError {
        // The whole scope went away with the screen — the app is
        // closing, and there is nobody left to tell.
      }
    });

    _preloader?.cancel();
    _scroll.dispose();
    _pager?.dispose();
    super.dispose();
  }

  TitleId get _title => widget.chapter.title;

  @override
  Widget build(BuildContext context) {
    final Tokens t = context.tokens;
    final AsyncValue<SourceResult<List<PageReference>>?> pages =
        ref.watch(pagesProvider(widget.chapter));
    // Watched, not read once. Reading it on the first build that has
    // pages asks a provider that has not answered yet and gets null —
    // which opens every chapter at page one. It survived on a device
    // only because the network is slower than a local query, which is a
    // race, not a behaviour.
    final AsyncValue<ReadingPosition?> stored =
        ref.watch(chapterPositionProvider(widget.chapter));
    final ReadingPreference preference =
        ref.watch(readingPreferenceProvider(_title)).when(
              data: (ReadingPreference p) => p,
              // Until it is read, the default — which is also what a
              // title with no stored row gets, so the reader never waits
              // on a preference to draw a page.
              loading: () => ReadingPreference(title: _title),
              error: (Object e, StackTrace s) =>
                  ReadingPreference(title: _title),
            );

    return Scaffold(
      backgroundColor: t.colour.ground,
      body: pages.when(
        loading: () => const _Reserved(),
        error: (Object e, StackTrace s) => FailureRegion(
          failure: const UnusableResponse(detail: 'provider failure'),
          sourceName: widget.chapter.title.source.value,
        ),
        data: (SourceResult<List<PageReference>>? result) => switch (result) {
          // No source to ask: a deep link that outlived what it pointed at.
          null => EmptyRegion(
              situation: EmptySituation.noSourcesAvailable,
              sourceName: _title.source.value,
            ),
          Failed<List<PageReference>>(:final SourceFailure failure) =>
            FailureRegion(
              failure: failure,
              sourceName: _title.source.value,
              onAction: (RecoveryAction action) =>
                  ref.invalidate(pagesProvider(widget.chapter)),
            ),
          Ok<List<PageReference>>(:final List<PageReference> value) =>
            value.isEmpty
                // A chapter that exists and has nothing in it. Common,
                // not exotic: chapters are listed before their pages are
                // uploaded, and calling that a failure would tell a
                // reader a source is broken when it is merely early.
                ? EmptyRegion(
                    situation: EmptySituation.chapterHasNoPages,
                    sourceName: _title.source.value,
                    onAction: (RecoveryAction action) =>
                        ref.invalidate(pagesProvider(widget.chapter)),
                  )
                : _reader(context, value, preference, stored),
        },
      ),
    );
  }

  Widget _reader(
    BuildContext context,
    List<PageReference> pages,
    ReadingPreference preference,
    AsyncValue<ReadingPosition?> stored,
  ) {
    if (!_restoreOnce(pages.length, stored)) {
      // The chapter's own space, for the one frame it takes to learn
      // where reading stopped. Drawing the reader first and jumping
      // afterwards would show page one to someone who is on page two
      // hundred.
      return const _Reserved();
    }

    final HostHttpClient client =
        ref.watch(appComponentsProvider).httpClient;
    _preloader ??= PagePreloader(client: client, source: _title.source);

    final Chapter? chapter = _chapterFromSequence();
    final Widget surface = preference.mode == ReadingMode.paged
        ? PagedReader(
            client: client,
            source: _title.source,
            sourceName: _title.source.value,
            pages: pages,
            direction: preference.direction,
            controller: _pager ??= PageController(initialPage: _page),
            imageOverride: widget.imageOverride,
            onPageChanged: (int index) => _onPage(index, pages),
            onRetryPage: (int index) => setState(() {}),
          )
        : ContinuousReader(
            client: client,
            source: _title.source,
            sourceName: _title.source.value,
            pages: pages,
            controller: _scroll,
            imageOverride: widget.imageOverride,
            onPageChanged: (int index) => _onPage(index, pages),
            onRetryPage: (int index) => setState(() {}),
          );

    return Shortcuts(
      shortcuts: _keys(preference),
      child: Actions(
        actions: <Type, Action<Intent>>{
          _TurnIntent: CallbackAction<_TurnIntent>(
            onInvoke: (_TurnIntent intent) {
              _turn(intent.forward, pages);
              return null;
            },
          ),
          _ToggleChromeIntent: CallbackAction<_ToggleChromeIntent>(
            onInvoke: (_ToggleChromeIntent intent) {
              setState(() => _chromeVisible = !_chromeVisible);
              return null;
            },
          ),
        },
        child: Focus(
          autofocus: true,
          child: Stack(
            children: <Widget>[
              Positioned.fill(child: surface),
              Positioned.fill(
                child: preference.mode == ReadingMode.paged
                    ? _PagedZones(
                        direction: preference.direction,
                        onTurn: (bool forward) => _turn(forward, pages),
                        onChrome: () =>
                            setState(() => _chromeVisible = !_chromeVisible),
                      )
                    : GestureDetector(
                        behavior: HitTestBehavior.translucent,
                        onTap: () =>
                            setState(() => _chromeVisible = !_chromeVisible),
                      ),
              ),
              Positioned.fill(
                child: IgnorePointer(
                  ignoring: !_chromeVisible,
                  child: ReaderChrome(
                    visible: _chromeVisible,
                    // Named the way the chapter list names it. The
                    // first version fell back to the identifier and put
                    // a ULID in front of a reader.
                    chapterName: chapter == null
                        ? 'This chapter'
                        : chapterLabel(chapter),
                    page: _page,
                    pageCount: pages.length,
                    onBack: widget.onClose,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Chapter? _chapterFromSequence() =>
      ref.watch(chapterSequenceProvider(_title)).when(
            data: (ChapterSequence sequence) =>
                sequence.at(sequence.indexOf(widget.chapter)),
            loading: () => null,
            error: (Object e, StackTrace s) => null,
          );

  /// Opens where reading stopped, once.
  ///
  /// Once, because re-applying it on every rebuild would drag the reader
  /// back to the stored page every time anything else changed. Returns
  /// whether the answer is in: until it is, there is nothing to draw,
  /// because what would be drawn is the wrong page.
  bool _restoreOnce(int pageCount, AsyncValue<ReadingPosition?> stored) {
    if (_restored) {
      return true;
    }
    final int? explicit = widget.startPage;
    if (explicit != null) {
      _restored = true;
      _page = explicit.clamp(0, pageCount - 1);
      return true;
    }

    // `isLoading`, not `when`. A provider that is refreshing holds its
    // previous value and reports it through `when` as data — so asking
    // `when` whether the answer is in gets "yes" and the *old* answer.
    // That is how the reader opened every chapter on the page it had
    // been told about once, whatever had happened since.
    //
    // An error counts as answered: a position that cannot be read is
    // not a reason to refuse the chapter. It opens at the beginning,
    // which is where it would have opened if nobody had read it.
    final bool answered = !stored.isLoading;
    if (!answered) {
      return false;
    }
    _restored = true;

    final int? page = stored.when(
      data: (ReadingPosition? position) => position?.page,
      loading: () => null,
      error: (Object e, StackTrace s) => null,
    );
    if (page != null) {
      // Clamped, because a source can re-cut a chapter: a stored page
      // past the end must open the chapter at its last page rather than
      // fail to open it.
      _page = page.clamp(0, pageCount - 1);
    }
    return true;
  }

  void _turn(bool forward, List<PageReference> pages) {
    final int next = (_page + (forward ? 1 : -1)).clamp(0, pages.length - 1);
    if (next == _page) {
      return;
    }
    final PageController? pager = _pager;
    if (pager != null && pager.hasClients) {
      pager.jumpToPage(next);
    }
    _onPage(next, pages);
  }

  void _onPage(int index, List<PageReference> pages) {
    if (index == _page) {
      return;
    }
    setState(() => _page = index);

    // Written on every page change, not batched: the requirement is that
    // an abrupt kill loses no more than one page, and an abrupt kill runs
    // no lifecycle callback. Not awaited — the write goes to the isolate
    // the database already runs on.
    final ChapterSequence? sequence = _sequence;
    final int position = sequence?.indexOf(widget.chapter) ?? -1;
    unawaited(ref.read(readingProgressProvider).recordPage(
          widget.chapter,
          page: index,
          pageCount: pages.length,
          chapterLabel:
              position < 0 ? null : chapterLabel(sequence!.at(position)!),
        ));

    // The end of a chapter is the one moment a reader's intent is
    // unambiguous, so it is the only place read state is set implicitly
    // (FR-014). Not awaited, for the same reason the page write is not.
    if (index == pages.length - 1) {
      unawaited(_recordFinished());
    }

    unawaited(_preloader?.around(
          context: context,
          pages: pages,
          index: index,
          decodeWidth: (MediaQuery.sizeOf(context).width *
                  MediaQuery.devicePixelRatioOf(context))
              .round(),
        ) ??
        Future<void>.value());
  }

  /// Records this chapter as read, and every chapter behind it.
  ///
  /// The second half is a guess — someone who jumps to the newest
  /// chapter of a running series has not read the rest — and it is why
  /// the chapter list has to be able to undo it (FR-014a, FR-014b).
  ///
  /// The order comes from the sequence, oldest first, and never from
  /// chapter numbers: they repeat, they skip and they are absent.
  Future<void> _recordFinished() async {
    final ReadingProgressDao progress = ref.read(readingProgressProvider);
    await progress.markFinished(widget.chapter);

    final ChapterSequence? sequence = _sequence;
    if (sequence == null || !sequence.contains(widget.chapter)) {
      return;
    }
    await progress.markEverythingBefore(
      widget.chapter,
      sequence.readingOrder,
    );

    // So Browse can offer the next chapter rather than a finished one.
    final Chapter? next = sequence.nextToRead(widget.chapter);
    if (next != null) {
      await progress.recordNext(next.id, label: chapterLabel(next));
    }
  }

  /// Arrow keys in the title's reading direction, and the pad's
  /// directions produce the same intent — so a gamepad adapter is a key
  /// map rather than a second model.
  Map<ShortcutActivator, Intent> _keys(ReadingPreference preference) {
    final bool rtl = preference.direction == ReadingDirection.rightToLeft;
    return <ShortcutActivator, Intent>{
      const SingleActivator(LogicalKeyboardKey.arrowRight):
          _TurnIntent(forward: !rtl),
      const SingleActivator(LogicalKeyboardKey.arrowLeft):
          _TurnIntent(forward: rtl),
      const SingleActivator(LogicalKeyboardKey.arrowDown):
          const _TurnIntent(forward: true),
      const SingleActivator(LogicalKeyboardKey.arrowUp):
          const _TurnIntent(forward: false),
      const SingleActivator(LogicalKeyboardKey.space):
          const _TurnIntent(forward: true),
      const SingleActivator(LogicalKeyboardKey.enter):
          const _ToggleChromeIntent(),
    };
  }
}

class _TurnIntent extends Intent {
  const _TurnIntent({required this.forward});

  final bool forward;
}

class _ToggleChromeIntent extends Intent {
  const _ToggleChromeIntent();
}

/// The three bands. Leading and trailing follow the reading direction.
class _PagedZones extends StatelessWidget {
  const _PagedZones({
    required this.direction,
    required this.onTurn,
    required this.onChrome,
  });

  final ReadingDirection direction;
  final void Function(bool forward) onTurn;
  final VoidCallback onChrome;

  @override
  Widget build(BuildContext context) {
    final bool rtl = direction == ReadingDirection.rightToLeft;
    return Row(
      children: <Widget>[
        Expanded(
          flex: (turnBandFraction * 100).round(),
          child: _Zone(
            label: rtl ? 'Next page' : 'Previous page',
            onTap: () => onTurn(rtl),
          ),
        ),
        Expanded(
          flex: (chromeBandFraction * 100).round(),
          child: _Zone(label: 'Show reading controls', onTap: onChrome),
        ),
        Expanded(
          flex: (turnBandFraction * 100).round(),
          child: _Zone(
            label: rtl ? 'Previous page' : 'Next page',
            onTap: () => onTurn(!rtl),
          ),
        ),
      ],
    );
  }
}

class _Zone extends StatelessWidget {
  const _Zone({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
        label: label,
        button: true,
        child: GestureDetector(
          behavior: HitTestBehavior.translucent,
          onTap: onTap,
          child: const SizedBox.expand(),
        ),
      );
}

/// The chapter's space before its pages are known.
///
/// A page's shape rather than a spinner: the reader is about to be full
/// of pages, and a placeholder shaped like one says what is coming.
class _Reserved extends StatelessWidget {
  const _Reserved();

  @override
  Widget build(BuildContext context) {
    final Tokens t = context.tokens;
    final double width = MediaQuery.sizeOf(context).width * _widthFraction;
    return Center(
      child: ContentPlaceholder(
        width: width,
        height: width / t.density.tileAspect,
      ),
    );
  }

  static const double _widthFraction = 0.6;
}
