import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../domain/timer_preset.dart';

class TimerRepository {
  const TimerRepository(this.database);

  static const keyPrefix = 'timers.preset.v1.';
  final AppDatabase database;

  Stream<List<TimerPreset>> watchPresets() {
    final query = database.select(database.appSettings)
      ..where((row) => row.keyName.like('$keyPrefix%'));
    return query.watch().map((rows) {
      final presets = [
        for (final row in rows)
          TimerPreset.decode(
            row.keyName.substring(keyPrefix.length),
            row.value,
          ),
      ];
      return presets..sort((a, b) {
        final order = a.block.name.toLowerCase().compareTo(
          b.block.name.toLowerCase(),
        );
        return order == 0 ? a.id.compareTo(b.id) : order;
      });
    });
  }

  Future<void> save(TimerPreset preset) async {
    final encoded = preset.encode();
    TimerPreset.decode(preset.id, encoded);
    await database
        .into(database.appSettings)
        .insertOnConflictUpdate(
          AppSettingsCompanion.insert(
            keyName: '$keyPrefix${preset.id}',
            value: encoded,
            updatedAt: DateTime.now(),
          ),
        );
  }

  Future<void> delete(String id) async {
    await (database.delete(
      database.appSettings,
    )..where((row) => row.keyName.equals('$keyPrefix$id'))).go();
  }
}
