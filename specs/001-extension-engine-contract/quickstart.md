# Quickstart: Extension Engine and Source API Contract

**Feature**: `001-extension-engine-contract`

## Before anything

The Flutter project does not exist yet, and the product name is undecided. The
first implementation task generates it:

```bash
flutter create --org <reverse-dns-you-control> --project-name <dart_package_name> .
```

Both are changeable before distribution. The application identifier only becomes
expensive to change once a binary has reached a real device (research R7).

**Done**: generated as `io.github.panchofb` / `manga_reader`.

## Environment requirement: the JDK

Android Studio bundles JDK 25, and Gradle 8.14's embedded Kotlin compiler
cannot parse that version string — the build dies during configuration with
the bare message `25.0.2`. Point Flutter at a JDK between 17 and 24:

```bash
flutter config --jdk-dir="/path/to/jdk-21"
```

Reversible with `flutter config --jdk-dir=`. The durable fix is upgrading the
Gradle wrapper and the Android Gradle Plugin, which is not yet a task.

## Building the engine, once

The sandbox tests load a real QuickJS build. Flutter builds plugin native
code for devices, not for the Dart VM that runs unit tests, so build it for
this host first:

```bash
./tool/build_native.sh
```

Without it, every test that starts a runtime fails immediately with a
message telling you to run this. CI does the same step before testing, for
the same reason.

## Running the tests

```bash
flutter test                       # everything: 200 tests
flutter test test/contract         # the suite every source implementor must pass
flutter test test/performance      # budget benchmarks over recorded responses
flutter test integration_test -d <device>   # on real hardware
```

`integration_test/` lives at the repository root because Flutter requires it
there; it is not under `test/`.

No test touches the network. Every HTTP response comes from
`test/fixtures/recorded/`. A test that reaches a real source is a bug, not a
slow test.

## The three suites that matter

| Suite | What it proves | Gate |
|---|---|---|
| `test/contract/` | The built-in source and the reference extension are indistinguishable | SC-002 |
| `test/fixtures/extensions/hostile/` | No extension failure crashes the app or loses data | SC-003, Principle I |
| Drift migration tests | Every schema upgrade survives real prior-version data | Principle IX |

## Writing a source

An extension is a package containing a manifest and a code bundle. The manifest
is validated against `contracts/extension-manifest.schema.json` before a single
line of its code runs.

```javascript
// One export per source the manifest declares.
export function create(host) {
  return {
    async popular(cursor) {
      const res = await host.http.get(`https://example.test/popular?p=${cursor ?? 1}`,
                                      { kind: 'metadata' });
      const cards = host.parse.html(res.body, '.card');
      return {
        items: cards.map(c => ({ titleId: c.attributes.href, name: c.text })),
        hasMore: cards.length > 0,
        nextCursor: (cursor ?? 1) + 1,
      };
    },
    // latest, search, details, chapters, pages
  };
}
```

What you get is in `contracts/host-api.md`. What you do not get is everything
else: no file system, no library, no credentials, no timers outliving the call.
Your code runs under a deadline and a memory ceiling, and exceeding either kills
that call and nothing else.

## Verifying the sandbox holds

The hostile suite is not optional and not a formality. Each file in
`test/fixtures/extensions/hostile/` implements exactly one attack — infinite
loop, allocation bomb, malformed return, file system probe, credential probe,
cross-extension preference probe. The suite asserts the app survives, user data
is untouched, and other sources keep answering at their normal success rate.

## The dependency rule

```bash
flutter test test/unit/architecture_test.dart
```

Nothing outside `lib/engine/` may name JavaScript, QuickJS or FFI, and
`lib/domain/` may import nothing from `lib/data/` or `lib/engine/`. This is a
test, not a convention, because Principle II is otherwise the first thing to
erode under deadline pressure.

## Measuring the budgets

```bash
flutter test test/performance      # engine overhead, over recorded responses
```

Engine overhead runs against fixtures so the numbers exclude network variance
and stay reproducible in CI. Measured so far, on this machine and an
emulator:

| Budget | Target | Measured |
|---|---|---|
| Runtime cold start | 200 ms | 12 ms |
| Engine round-trip, 77 KB listing | 50 ms p95 | 1.27 ms |
| Source layer decode and map | 150 ms p95 | 0.76 ms |
| Data layer cold start, on device | 2000 ms | 553 ms |

Read those as ratios, not as facts about a phone. Every one was taken on
Apple silicon or an emulator on it. A real low-end Android device is slower
again, and T069 is where the honest numbers come from — until it runs, the
constitution's budgets remain reasoned targets rather than measured ones.
