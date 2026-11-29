import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/database/app_database.dart';
import '../../../l10n/app_localizations.dart';
import '../data/timer_player.dart';
import '../data/timer_repository.dart';
import '../domain/timer_preset.dart';
import 'timer_format.dart';
import 'timer_interval_dialog.dart';
import 'timer_routine_editor.dart';

class TrainingTimersPage extends StatefulWidget {
  const TrainingTimersPage({super.key, required this.database});

  final AppDatabase database;

  @override
  State<TrainingTimersPage> createState() => _TrainingTimersPageState();
}

enum _PresetAction { edit, delete }

class _TrainingTimersPageState extends State<TrainingTimersPage>
    with WidgetsBindingObserver {
  final _player = const TimerPlayer();
  late final _repository = TimerRepository(widget.database);
  late var _presets = _repository.watchPresets();
  TimerPlayback? _playback;
  Timer? _ticker;
  bool _busy = false;
  Future<void>? _statusRead;
  bool _visible = true;

  bool get _canStart =>
      !_busy && (_playback == null || _playback!.state == 'finished');

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _readStatus();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _ticker?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _visible = state == AppLifecycleState.resumed;
    if (_visible) {
      _readStatus();
    } else {
      _stopPolling();
    }
  }

  void _stopPolling() {
    _ticker?.cancel();
    _ticker = null;
  }

  Future<void> _readStatus() =>
      _statusRead ??= _refreshStatus().whenComplete(() => _statusRead = null);

  Future<void> _refreshStatus() async {
    try {
      final playback = await _player.status();
      if (!mounted) return;
      if (_playback != playback) setState(() => _playback = playback);
      if (_visible &&
          (playback?.state == 'starting' || playback?.state == 'running')) {
        _ticker ??= Timer.periodic(
          const Duration(milliseconds: 250),
          (_) => _readStatus(),
        );
      } else {
        _stopPolling();
      }
    } on Exception {
      _stopPolling();
      if (!mounted) return;
      setState(() => _playback = null);
      _showError(AppLocalizations.of(context)!.timerPlaybackFailed);
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _command(Future<void> Function() run) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await run();
      await _statusRead;
      if (mounted) await _readStatus();
    } on Exception {
      if (mounted) {
        _showError(AppLocalizations.of(context)!.timerPlaybackFailed);
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _start(TimerBlock block) {
    if (!_canStart) return Future.value();
    final language = Localizations.localeOf(context).languageCode;
    return _command(() => _player.start(block, language: language));
  }

  Future<void> _interval({TimerInterval? existing, bool quick = false}) async {
    final interval = await showDialog<TimerInterval>(
      context: context,
      builder: (_) => TimerIntervalDialog(
        player: _player,
        interval: existing,
        quick: quick,
      ),
    );
    if (!mounted || interval == null) return;
    if (quick) {
      await _start(interval);
    } else {
      await _write(() => _repository.save(TimerPreset(interval.id, interval)));
    }
  }

  Future<void> _routine(
    List<TimerPreset> presets, {
    TimerPreset? existing,
  }) async {
    final result = await Navigator.of(context).push<TimerPreset>(
      MaterialPageRoute(
        builder: (_) => TimerRoutineEditor(
          library: [
            for (final preset in presets)
              if (preset.id != existing?.id) preset,
          ],
          preset: existing,
        ),
      ),
    );
    if (mounted && result != null) await _write(() => _repository.save(result));
  }

  Future<void> _write(Future<void> Function() write) async {
    try {
      await write();
    } on Exception catch (error) {
      if (mounted) _showError(AppLocalizations.of(context)!.saveFailed(error));
    }
  }

  Future<void> _delete(TimerPreset preset) async {
    final l = AppLocalizations.of(context)!;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l.timerDeletePreset(preset.block.name)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(l.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(l.delete),
          ),
        ],
      ),
    );
    if (mounted && confirmed == true) {
      await _write(() => _repository.delete(preset.id));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    return Scaffold(
      appBar: AppBar(title: Text(l.timerTitle)),
      body: SafeArea(
        child: StreamBuilder<List<TimerPreset>>(
          stream: _presets,
          builder: (context, snapshot) {
            final presets = snapshot.data ?? [];
            return ListView(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
              children: [
                if (_playback case final playback?) ...[
                  _playerCard(playback, l),
                  const SizedBox(height: 16),
                ],
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: FilledButton.icon(
                    onPressed: _canStart ? () => _interval(quick: true) : null,
                    icon: const Icon(Icons.timer_outlined),
                    label: Text(l.timerQuick),
                  ),
                ),
                const SizedBox(height: 24),
                if (snapshot.hasError)
                  OutlinedButton(
                    onPressed: () => setState(() {
                      _presets = _repository.watchPresets();
                    }),
                    child: Text(l.retry),
                  )
                else if (!snapshot.hasData)
                  const Center(child: CircularProgressIndicator())
                else ...[
                  _section(
                    title: l.timerIntervals,
                    addLabel: l.timerNewInterval,
                    empty: l.timerNoIntervals,
                    add: () => _interval(),
                    rows: [
                      for (final preset in presets)
                        if (preset.block is TimerInterval)
                          _presetRow(
                            preset,
                            () => _interval(
                              existing: preset.block as TimerInterval,
                            ),
                          ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  _section(
                    title: l.timerRoutines,
                    addLabel: l.timerNewRoutine,
                    empty: l.timerNoRoutines,
                    add: () => _routine(presets),
                    rows: [
                      for (final preset in presets)
                        if (preset.block is TimerGroup)
                          _presetRow(
                            preset,
                            () => _routine(presets, existing: preset),
                          ),
                    ],
                  ),
                ],
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _section({
    required String title,
    required String addLabel,
    required String empty,
    required VoidCallback add,
    required List<Widget> rows,
  }) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 8,
        children: [
          Text(title, style: Theme.of(context).textTheme.titleLarge),
          TextButton.icon(
            onPressed: add,
            icon: const Icon(Icons.add),
            label: Text(addLabel),
          ),
        ],
      ),
      Card(
        child: rows.isEmpty
            ? Padding(padding: const EdgeInsets.all(16), child: Text(empty))
            : Column(children: rows),
      ),
    ],
  );

  Widget _presetRow(TimerPreset preset, VoidCallback edit) {
    final l = AppLocalizations.of(context)!;
    final block = preset.block;
    final length = measureTimer(block);
    final subtitle = switch (block) {
      TimerInterval(:final tone) =>
        '${timerClock(length.seconds)} · ${tone == null ? l.timerToneAuto : l.timerToneNumber(tone + 1)}',
      TimerGroup() => l.timerRoutineLength(
        timerClock(length.seconds),
        length.steps,
      ),
    };
    return ListTile(
      title: Text(block.name),
      subtitle: Text(subtitle),
      onTap: edit,
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            tooltip: l.timerStart,
            onPressed: _canStart ? () => _start(block) : null,
            icon: const Icon(Icons.play_arrow_rounded),
          ),
          PopupMenuButton<_PresetAction>(
            onSelected: (action) => switch (action) {
              _PresetAction.edit => edit(),
              _PresetAction.delete => unawaited(_delete(preset)),
            },
            itemBuilder: (_) => [
              PopupMenuItem(value: _PresetAction.edit, child: Text(l.edit)),
              PopupMenuItem(value: _PresetAction.delete, child: Text(l.delete)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _playerCard(TimerPlayback playback, AppLocalizations l) {
    final theme = Theme.of(context);
    final state = playback.state;
    final finished = state == 'finished';
    final starting = state == 'starting';
    final paused = state == 'paused';
    return Card(
      color: theme.colorScheme.primaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(playback.name, style: theme.textTheme.titleLarge),
            if (finished || starting || paused)
              Text(
                finished
                    ? l.timerFinished
                    : starting
                    ? l.timerStarting
                    : l.timerPaused,
              ),
            if (!finished &&
                (playback.count > 1 || playback.step != playback.name))
              Text(
                '${l.timerStep(playback.index, playback.count)} · ${playback.step}',
              ),
            const SizedBox(height: 8),
            Semantics(
              label: l.timerClockLabel(playback.seconds),
              excludeSemantics: true,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: AlignmentDirectional.centerStart,
                child: Text(
                  timerClock(playback.seconds),
                  maxLines: 1,
                  style: theme.textTheme.displayMedium?.copyWith(
                    fontFeatures: [const FontFeature.tabularFigures()],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
            LinearProgressIndicator(
              value: 1 - playback.seconds / playback.stepSeconds,
            ),
            if (playback.next case final next? when !finished)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Text(l.timerNext(next)),
              ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                if (!finished && !starting)
                  FilledButton.icon(
                    onPressed: _busy
                        ? null
                        : () =>
                              _command(paused ? _player.resume : _player.pause),
                    icon: Icon(paused ? Icons.play_arrow : Icons.pause),
                    label: Text(paused ? l.timerResume : l.timerPause),
                  ),
                if (!starting)
                  OutlinedButton(
                    onPressed: _busy ? null : () => _command(_player.stop),
                    child: Text(
                      finished
                          ? MaterialLocalizations.of(context).closeButtonLabel
                          : l.timerStop,
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
