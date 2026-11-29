import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:uuid/uuid.dart';

import '../../../l10n/app_localizations.dart';
import '../data/timer_player.dart';
import '../domain/timer_preset.dart';

class TimerIntervalDialog extends StatefulWidget {
  const TimerIntervalDialog({
    super.key,
    required this.player,
    this.interval,
    this.quick = false,
  });

  final TimerPlayer player;
  final TimerInterval? interval;
  final bool quick;

  @override
  State<TimerIntervalDialog> createState() => _TimerIntervalDialogState();
}

class _TimerIntervalDialogState extends State<TimerIntervalDialog> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.interval?.name);
  late final _minutes = TextEditingController(
    text: ((widget.interval?.seconds ?? 60) ~/ 60).toString(),
  );
  late final _seconds = TextEditingController(
    text: ((widget.interval?.seconds ?? 60) % 60).toString(),
  );
  late int _tone = widget.interval?.tone ?? -1;
  bool _previewFailed = false;

  int get _duration =>
      (int.tryParse(_minutes.text) ?? 0) * 60 +
      (int.tryParse(_seconds.text) ?? 0);

  bool get _validDuration =>
      (_minutes.text.isNotEmpty || _seconds.text.isNotEmpty) &&
      (int.tryParse(_seconds.text) ?? 0) <= 59 &&
      _duration >= 1 &&
      _duration <= timerMaxSeconds;

  Future<void> _preview() async {
    try {
      await widget.player.preview(_tone);
    } on Exception {
      if (mounted) setState(() => _previewFailed = true);
    }
  }

  void _submit(String quickName) {
    if (!_form.currentState!.validate()) return;
    final name = _name.text.trim();
    Navigator.pop(
      context,
      TimerInterval(
        id: widget.interval?.id ?? const Uuid().v4(),
        name: name.isEmpty ? quickName : name,
        seconds: _duration,
        tone: _tone < 0 ? null : _tone,
      ),
    );
  }

  @override
  void dispose() {
    _name.dispose();
    _minutes.dispose();
    _seconds.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    return AlertDialog(
      scrollable: true,
      title: Text(
        widget.quick
            ? l.timerQuick
            : widget.interval == null
            ? l.timerNewInterval
            : l.timerEditInterval,
      ),
      content: Form(
        key: _form,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextFormField(
              controller: _name,
              textCapitalization: TextCapitalization.sentences,
              maxLength: timerNameLimit,
              decoration: InputDecoration(
                labelText: l.timerName,
                hintText: widget.quick ? l.timerQuick : null,
                counterText: '',
              ),
              validator: (value) {
                final name = value!.trim();
                return (name.isEmpty && !widget.quick) ||
                        name.length > timerNameLimit
                    ? l.timerNameRequired
                    : null;
              },
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(child: _durationField(l.timerMinutes, _minutes, 4)),
                const SizedBox(width: 12),
                Expanded(child: _durationField(l.timerSeconds, _seconds, 2)),
              ],
            ),
            FormField<void>(
              validator: (_) => _validDuration ? null : l.timerDurationInvalid,
              builder: (field) => field.hasError
                  ? Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text(
                        field.errorText!,
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.error,
                        ),
                      ),
                    )
                  : const SizedBox.shrink(),
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<int>(
              initialValue: _tone,
              isExpanded: true,
              decoration: InputDecoration(labelText: l.timerEndTone),
              items: [
                DropdownMenuItem(value: -1, child: Text(l.timerToneAuto)),
                for (var i = 0; i < timerToneCount; i++)
                  DropdownMenuItem(
                    value: i,
                    child: Text(l.timerToneNumber(i + 1)),
                  ),
              ],
              onChanged: (value) => setState(() {
                _tone = value!;
                _previewFailed = false;
              }),
            ),
            if (_tone >= 0)
              TextButton.icon(
                onPressed: _preview,
                icon: const Icon(Icons.volume_up_outlined),
                label: Text(l.timerPreviewTone),
              ),
            if (_previewFailed) Text(l.timerToneFailed),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l.cancel),
        ),
        FilledButton(
          onPressed: () => _submit(l.timerQuick),
          child: Text(widget.quick ? l.timerStart : l.save),
        ),
      ],
    );
  }

  Widget _durationField(
    String label,
    TextEditingController controller,
    int digits,
  ) => TextFormField(
    controller: controller,
    keyboardType: TextInputType.number,
    inputFormatters: [
      FilteringTextInputFormatter.digitsOnly,
      LengthLimitingTextInputFormatter(digits),
    ],
    decoration: InputDecoration(labelText: label),
  );
}
