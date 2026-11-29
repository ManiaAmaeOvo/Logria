import 'dart:convert';

const timerMaxSeconds = 24 * 60 * 60;
const timerMaxSteps = 1000;
const timerMaxRepeats = 99;
const timerMaxDepth = 8;
const timerToneCount = 12;
const timerNameLimit = 80;

sealed class TimerBlock {
  const TimerBlock(this.name, this.repeats);
  final String name;
  final int repeats;

  Map<String, Object?> toJson();
}

final class TimerInterval extends TimerBlock {
  const TimerInterval({
    required this.id,
    required String name,
    required this.seconds,
    this.tone,
    int repeats = 1,
  }) : super(name, repeats);

  final String id;
  final int seconds;
  final int? tone;

  @override
  Map<String, Object?> toJson() => {
    'kind': 'interval',
    'id': id,
    'name': name,
    'repeats': repeats,
    'seconds': seconds,
    'tone': tone,
  };
}

final class TimerGroup extends TimerBlock {
  TimerGroup({
    required String name,
    required Iterable<TimerBlock> children,
    int repeats = 1,
  }) : children = List.unmodifiable(children),
       super(name, repeats);

  final List<TimerBlock> children;

  @override
  Map<String, Object?> toJson() => {
    'kind': 'group',
    'name': name,
    'repeats': repeats,
    'children': children.map((child) => child.toJson()).toList(),
  };
}

class TimerPreset {
  const TimerPreset(this.id, this.block);
  final String id;
  final TimerBlock block;

  String encode() => jsonEncode(block.toJson());

  factory TimerPreset.decode(String id, String value) {
    final block = _decodeBlock(jsonDecode(value), 0);
    if (id.isEmpty ||
        (block is TimerInterval && (block.id != id || block.repeats != 1))) {
      throw const FormatException('Invalid timer preset ID');
    }
    measureTimer(block);
    return TimerPreset(id, block);
  }
}

TimerBlock _decodeBlock(Object? value, int depth) {
  if (depth > timerMaxDepth) {
    throw const FormatException('Timer groups are nested too deeply');
  }
  switch (value) {
    case {
      'kind': 'interval',
      'id': String id,
      'name': String name,
      'repeats': int repeats,
      'seconds': int seconds,
      'tone': int? tone,
    }:
      return TimerInterval(
        id: id,
        name: name,
        seconds: seconds,
        tone: tone,
        repeats: repeats,
      );
    case {
          'kind': 'group',
          'name': String name,
          'repeats': int repeats,
          'children': List<Object?> children,
        }
        when children.isNotEmpty && children.length <= timerMaxSteps:
      return TimerGroup(
        name: name,
        repeats: repeats,
        children: children.map((child) => _decodeBlock(child, depth + 1)),
      );
    default:
      throw const FormatException('Invalid timer block');
  }
}

typedef TimerLength = ({int seconds, int steps});

TimerLength measureTimer(TimerBlock block, [int depth = 0]) {
  if (depth > timerMaxDepth ||
      block.name.trim().isEmpty ||
      block.name.length > timerNameLimit ||
      block.repeats < 1 ||
      block.repeats > timerMaxRepeats) {
    throw const FormatException('Invalid timer block');
  }
  var seconds = 0;
  var steps = 0;
  switch (block) {
    case TimerInterval(:final id, seconds: final duration, :final tone):
      if (id.isEmpty ||
          duration < 1 ||
          duration > timerMaxSeconds ||
          (tone != null && (tone < 0 || tone >= timerToneCount))) {
        throw const FormatException('Invalid timer interval');
      }
      seconds = duration;
      steps = 1;
    case TimerGroup(:final children):
      for (final child in children) {
        final length = measureTimer(child, depth + 1);
        seconds += length.seconds;
        steps += length.steps;
        if (seconds > timerMaxSeconds || steps > timerMaxSteps) break;
      }
  }
  seconds *= block.repeats;
  steps *= block.repeats;
  if (steps == 0 || steps > timerMaxSteps || seconds > timerMaxSeconds) {
    throw const FormatException('Invalid timer length');
  }
  return (seconds: seconds, steps: steps);
}

typedef TimerStep = ({String name, int seconds, int tone});

List<TimerStep> compileTimer(TimerBlock block) {
  measureTimer(block);
  final intervals = <TimerInterval>[];

  void expand(TimerBlock block) {
    for (var i = 0; i < block.repeats; i++) {
      switch (block) {
        case TimerInterval():
          intervals.add(block);
        case TimerGroup(:final children):
          children.forEach(expand);
      }
    }
  }

  expand(block);
  final manualTones = {
    for (final interval in intervals)
      if (interval.tone != null) interval.tone!,
  };
  final available = [
    for (var i = 0; i < timerToneCount; i++)
      if (!manualTones.contains(i)) i,
  ];
  final automatic = <String, int>{};
  return [
    for (final interval in intervals)
      (
        name: interval.name,
        seconds: interval.seconds,
        tone:
            interval.tone ??
            automatic.putIfAbsent(
              interval.id,
              () => available.isEmpty
                  ? automatic.length % timerToneCount
                  : available[automatic.length % available.length],
            ),
      ),
  ];
}
