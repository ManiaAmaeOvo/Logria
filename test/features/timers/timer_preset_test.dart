import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:logria/core/database/app_database.dart';
import 'package:logria/features/backup/data/backup_repository.dart';
import 'package:logria/features/timers/data/timer_repository.dart';
import 'package:logria/features/timers/domain/timer_preset.dart';

const boxing = TimerInterval(id: 'boxing', name: '空击', seconds: 180);
const rest = TimerInterval(id: 'rest', name: '休息', seconds: 60);
final workout = TimerGroup(name: '空击三组', children: [boxing, rest], repeats: 3);

void main() {
  test(
    'compiles (A+B) × 3 and repeats the same sound for the same interval',
    () {
      final steps = compileTimer(workout);

      expect(measureTimer(workout), (seconds: 720, steps: 6));
      expect(steps.map((step) => step.name), [
        '空击',
        '休息',
        '空击',
        '休息',
        '空击',
        '休息',
      ]);
      expect(steps.map((step) => step.seconds), [180, 60, 180, 60, 180, 60]);
      expect(steps.map((step) => step.tone), [0, 1, 0, 1, 0, 1]);
    },
  );

  test('expands nested repeats and reserves explicit sounds for overrides', () {
    const repeated = TimerInterval(
      id: 'manual',
      name: 'Manual tone',
      seconds: 1,
      repeats: 2,
      tone: 0,
    );
    final nested = TimerGroup(
      name: 'Nested',
      children: [
        boxing,
        TimerGroup(name: 'Group', children: [repeated, rest], repeats: 2),
        boxing,
      ],
    );

    final steps = compileTimer(nested);
    expect(steps.map((step) => step.tone), [1, 0, 0, 2, 0, 0, 2, 1]);
    expect(measureTimer(nested), (seconds: 484, steps: 8));
  });

  test(
    'rejects empty groups, invalid bounds and excessive nested expansion',
    () {
      expect(
        () => measureTimer(TimerGroup(name: 'Empty', children: [])),
        throwsFormatException,
      );
      var group = TimerGroup(name: 'Group', children: [rest]);
      for (var i = 0; i < timerMaxDepth; i++) {
        group = TimerGroup(name: 'Parent', children: [group]);
      }
      expect(
        () => TimerPreset.decode('deep', TimerPreset('deep', group).encode()),
        throwsFormatException,
      );

      final fast = TimerGroup(
        name: 'Fast repetitions',
        children: [
          const TimerInterval(
            id: 'fast',
            name: 'Fast',
            seconds: 1,
            repeats: 99,
          ),
        ],
        repeats: 99,
      );
      expect(() => compileTimer(fast), throwsFormatException);
      expect(
        () => compileTimer(
          TimerGroup(
            name: 'Too long',
            children: [
              TimerGroup(name: 'Loop', children: [boxing], repeats: 99),
            ],
            repeats: 5,
          ),
        ),
        throwsFormatException,
      );
    },
  );

  test('presets survive backup and retain interval snapshots after a source edit or deletion', () async {
    final source = AppDatabase(NativeDatabase.memory());
    addTearDown(source.close);
    final sourceTimers = TimerRepository(source);

    await sourceTimers.save(const TimerPreset('boxing', boxing));
    await sourceTimers.save(const TimerPreset('rest', rest));
    await sourceTimers.save(TimerPreset('routine', workout));
    await sourceTimers.save(
      const TimerPreset(
        'boxing',
        TimerInterval(id: 'boxing', name: 'New', seconds: 1),
      ),
    );
    await sourceTimers.delete('rest');

    final backup = BackupRepository(source);
    final saved = await backup.create();
    await sourceTimers.delete('routine');
    await backup.restore(saved);
    final presets = await sourceTimers.watchPresets().first;
    expect(presets.map((preset) => preset.id), ['boxing', 'routine']);
    expect(compileTimer(presets.last.block), compileTimer(workout));
  });
}
