/// State for the settings surfaces.
///
/// Every one of these reads or writes a store feature 001 already built
/// and tested. Nothing here holds settings state of its own: a second
/// copy of a setting is a second answer to the same question, and they
/// disagree the first time something writes to one of them.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:manga_reader/data/cache/cache_admin.dart';
import 'package:manga_reader/data/persistence/database.dart';
import 'package:manga_reader/data/settings/appearance_store.dart';
import 'package:manga_reader/data/settings/aurora_store.dart';
import 'package:manga_reader/data/source/registry/content_visibility.dart';
import 'package:manga_reader/data/source/registry/source_registry.dart';
import 'package:manga_reader/data/source/registry/source_settings.dart';
import 'package:manga_reader/domain/model/identifiers.dart';
import 'package:manga_reader/engine/runtime/capability_log.dart';
import 'package:manga_reader/ui/browse/providers.dart';

final Provider<ContentVisibility> contentVisibilityProvider =
    Provider<ContentVisibility>((Ref ref) =>
        ContentVisibility(ref.watch(appComponentsProvider).database));

final FutureProvider<bool> showAdultSourcesProvider =
    FutureProvider<bool>((Ref ref) =>
        ref.watch(contentVisibilityProvider).showAdultSources());

final Provider<AppearanceStore> appearanceStoreProvider =
    Provider<AppearanceStore>((Ref ref) =>
        AppearanceStore(ref.watch(appComponentsProvider).database));

final Provider<AuroraStore> auroraStoreProvider = Provider<AuroraStore>(
    (Ref ref) => AuroraStore(ref.watch(appComponentsProvider).database));

/// The user's Aurora switch. Read as on while it loads, which is the
/// default, so the first frame does not flash a plain ground and then the
/// backdrop for a reader who never turned it off.
final FutureProvider<bool> auroraEnabledProvider = FutureProvider<bool>(
    (Ref ref) => ref.watch(auroraStoreProvider).enabled());

final FutureProvider<AppearanceChoice> appearanceProvider =
    FutureProvider<AppearanceChoice>(
        (Ref ref) => ref.watch(appearanceStoreProvider).choice());

/// Bumped when a source is enabled or disabled.
///
/// The registry is mutable and reports nothing of its own, so without
/// this the list below is computed once and never again: toggling a
/// source would change the registry and leave the screen showing the
/// old answer, which then feeds the *next* tap the wrong value and the
/// switch never comes back on.
class SourceRevision extends Notifier<int> {
  @override
  int build() => 0;

  void bump() => state = state + 1;
}

final NotifierProvider<SourceRevision, int> sourceRevisionProvider =
    NotifierProvider<SourceRevision, int>(SourceRevision.new);

/// Every source, enabled or not — this is the screen that turns them on
/// and off, so it must show the ones that are off.
final Provider<List<RegisteredSource>> allSourcesProvider =
    Provider<List<RegisteredSource>>((Ref ref) {
  ref.watch(sourceRevisionProvider);
  return ref.watch(appComponentsProvider).registry.all;
});

final Provider<CacheAdmin> cacheAdminProvider =
    Provider<CacheAdmin>((Ref ref) => ref.watch(appComponentsProvider).cacheAdmin);

final FutureProvider<CacheUsage> cacheUsageProvider =
    FutureProvider<CacheUsage>((Ref ref) => ref.watch(cacheAdminProvider).usage());

final Provider<CapabilityLog> capabilityLogProvider = Provider<CapabilityLog>(
    (Ref ref) => CapabilityLog(ref.watch(appComponentsProvider).database));

final FutureProvider<List<DeniedCapabilityEvent>> deniedEventsProvider =
    FutureProvider<List<DeniedCapabilityEvent>>(
        (Ref ref) => ref.watch(capabilityLogProvider).recent());

final Provider<SourceSettings> sourceSettingsProvider =
    Provider<SourceSettings>((Ref ref) =>
        SourceSettings(ref.watch(appComponentsProvider).preferences));

final sourceSettingValuesProvider =
    FutureProvider.family<Map<String, Object?>, SourceId>(
        (Ref ref, SourceId id) {
  final SourceRegistry registry = ref.watch(appComponentsProvider).registry;
  final RegisteredSource? source = registry.byId(id);
  return ref.watch(sourceSettingsProvider).current(
        id,
        source?.declaredSettings ?? const <SettingDeclaration>[],
      );
});
