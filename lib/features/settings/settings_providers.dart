import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/providers.dart';
import '../../data/repositories/settings_repository.dart';

final settingsRepositoryProvider = Provider<SettingsRepository>(
  (ref) => SettingsRepository(ref.watch(databaseProvider)),
);

final storeProfileProvider = StreamProvider<StoreProfile>(
  (ref) => ref.watch(settingsRepositoryProvider).watchProfile(),
);