import 'package:flutter/services.dart';

import '../domain/timer_preset.dart';

typedef TimerPlayback = ({
  String state,
  String name,
  String step,
  String? next,
  int index,
  int count,
  int seconds,
  int stepSeconds,
});

class TimerPlayer {
  const TimerPlayer();

  static const channel = MethodChannel('com.logria.logria/timers');

  Future<void> start(TimerBlock block, {required String language}) async {
    final steps = compileTimer(block);
    await channel.invokeMethod<void>('start', {
      'name': block.name,
      'language': language,
      'steps': [
        for (final step in steps)
          {'name': step.name, 'seconds': step.seconds, 'tone': step.tone},
      ],
    });
  }

  Future<TimerPlayback?> status() async {
    final status = await channel.invokeMapMethod<String, dynamic>('status');
    if (status == null) return null;
    return (
      state: status['state'] as String,
      name: status['name'] as String,
      step: status['step'] as String,
      next: status['next'] as String?,
      index: status['index'] as int,
      count: status['count'] as int,
      seconds: status['seconds'] as int,
      stepSeconds: status['stepSeconds'] as int,
    );
  }

  Future<void> pause() => channel.invokeMethod<void>('pause');
  Future<void> resume() => channel.invokeMethod<void>('resume');
  Future<void> stop() => channel.invokeMethod<void>('stop');
  Future<void> preview(int tone) =>
      channel.invokeMethod<void>('preview', {'tone': tone});
}
