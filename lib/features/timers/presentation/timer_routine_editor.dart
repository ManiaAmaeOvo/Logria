import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:uuid/uuid.dart';

import '../../../l10n/app_localizations.dart';
import '../domain/timer_preset.dart';
import 'timer_format.dart';

class TimerRoutineEditor extends StatefulWidget {
  const TimerRoutineEditor({super.key, required this.library, this.preset});

  final List<TimerPreset> library;
  final TimerPreset? preset;

  @override
  State<TimerRoutineEditor> createState() => _TimerRoutineEditorState();
}

class _EditableBlock {
  _EditableBlock.group(this.name) : interval = null, repeats = 1;

  _EditableBlock.fromBlock(TimerBlock block)
    : name = block.name,
      repeats = block.repeats,
      interval = block is TimerInterval ? block : null {
    if (block case TimerGroup(:final children)) {
      this.children.addAll(children.map(_EditableBlock.fromBlock));
    }
  }

  String name;
  int repeats;
  final TimerInterval? interval;
  final children = <_EditableBlock>[];

  int get height => interval != null
      ? 0
      : 1 + children.fold(0, (height, child) => math.max(height, child.height));

  bool contains(_EditableBlock block) =>
      identical(this, block) || children.any((child) => child.contains(block));

  TimerBlock toBlock({String? rootName}) {
    final leaf = interval;
    return leaf == null
        ? TimerGroup(
            name: rootName ?? name,
            repeats: repeats,
            children: children.map((child) => child.toBlock()),
          )
        : TimerInterval(
            id: leaf.id,
            name: leaf.name,
            seconds: leaf.seconds,
            tone: leaf.tone,
            repeats: repeats,
          );
  }
}

typedef _Drag = ({_EditableBlock block, _EditableBlock? parent});

enum _BlockAction { rename, up, down, remove }

class _TimerRoutineEditorState extends State<TimerRoutineEditor> {
  final _form = GlobalKey<FormState>();
  final _viewport = GlobalKey();
  final _scroll = ScrollController();
  late final _name = TextEditingController(text: widget.preset?.block.name);
  late final _root = switch (widget.preset) {
    final preset? => _EditableBlock.fromBlock(preset.block),
    null => _EditableBlock.group(''),
  };
  Timer? _autoScroll;
  int _scrollDirection = 0;
  bool _dragging = false;
  bool _showValidation = false;

  @override
  void dispose() {
    _autoScroll?.cancel();
    _scroll.dispose();
    _name.dispose();
    super.dispose();
  }

  TimerLength? get _length {
    try {
      return measureTimer(_root.toBlock(rootName: '•'));
    } on FormatException {
      return null;
    }
  }

  void _save() {
    final validName = _form.currentState!.validate();
    if (!validName || _length == null) {
      setState(() => _showValidation = true);
      return;
    }
    Navigator.pop(
      context,
      TimerPreset(
        widget.preset?.id ?? const Uuid().v4(),
        _root.toBlock(rootName: _name.text.trim()),
      ),
    );
  }

  void _append(_EditableBlock parent, int depth, _EditableBlock block) {
    if (depth + block.height > timerMaxDepth) {
      final l = AppLocalizations.of(context)!;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(l.timerCannotInsert)));
      return;
    }
    setState(() => parent.children.add(block));
  }

  bool _canDrop(_Drag drag, _EditableBlock parent, int depth, int index) {
    if (drag.block.contains(parent) ||
        depth + drag.block.height > timerMaxDepth) {
      return false;
    }
    if (drag.parent != parent) return true;
    final from = parent.children.indexOf(drag.block);
    return index != from && index != from + 1;
  }

  void _drop(_Drag drag, _EditableBlock parent, int index) {
    final source = drag.parent;
    if (source == parent && parent.children.indexOf(drag.block) < index) {
      index--;
    }
    setState(() {
      source?.children.remove(drag.block);
      parent.children.insert(index, drag.block);
    });
  }

  void _dragStarted() => setState(() => _dragging = true);

  void _dragEnded() {
    _autoScroll?.cancel();
    _autoScroll = null;
    if (mounted) setState(() => _dragging = false);
  }

  void _updateDrag(DragUpdateDetails details) {
    final viewport = _viewport.currentContext?.findRenderObject() as RenderBox?;
    if (viewport == null || !_scroll.hasClients) return;
    final y = viewport.globalToLocal(details.globalPosition).dy;
    const edge = 42.0;
    _scrollDirection = switch (y) {
      < 0 => 0,
      < edge => -1,
      _ when y <= viewport.size.height && y > viewport.size.height - edge => 1,
      _ => 0,
    };
    if (_scrollDirection == 0) {
      _autoScroll?.cancel();
      _autoScroll = null;
    } else {
      _autoScroll ??= Timer.periodic(const Duration(milliseconds: 24), (_) {
        final position = _scroll.position;
        final offset = (position.pixels + 10 * _scrollDirection).clamp(
          position.minScrollExtent,
          position.maxScrollExtent,
        );
        if (offset != position.pixels) _scroll.jumpTo(offset);
      });
    }
  }

  Future<void> _pick(_EditableBlock parent, int depth) async {
    final l = AppLocalizations.of(context)!;
    final block = await showModalBottomSheet<_EditableBlock>(
      context: context,
      builder: (context) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            ListTile(title: Text(l.timerPickBlock)),
            ListTile(
              leading: const Icon(Icons.loop),
              title: Text(l.timerAddGroup),
              onTap: () =>
                  Navigator.pop(context, _EditableBlock.group(l.timerGroup)),
            ),
            for (final preset in widget.library)
              ListTile(
                leading: _blockIcon(preset.block is TimerInterval),
                title: Text(preset.block.name),
                subtitle: Text(timerClock(measureTimer(preset.block).seconds)),
                onTap: () => Navigator.pop(
                  context,
                  _EditableBlock.fromBlock(preset.block),
                ),
              ),
          ],
        ),
      ),
    );
    if (mounted && block != null) _append(parent, depth, block);
  }

  Future<void> _editBlock(_EditableBlock block, {required bool repeats}) async {
    final value = await showDialog<String>(
      context: context,
      builder: (_) => _BlockValueDialog(
        name: block.name,
        repeats: repeats ? block.repeats : null,
      ),
    );
    if (!mounted || value == null) return;
    setState(() {
      if (repeats) {
        block.repeats = int.parse(value);
      } else {
        block.name = value;
      }
    });
  }

  void _blockAction(
    _BlockAction action,
    _EditableBlock parent,
    _EditableBlock block,
  ) {
    final index = parent.children.indexOf(block);
    switch (action) {
      case _BlockAction.rename:
        _editBlock(block, repeats: false);
      case _BlockAction.up:
        setState(
          () => parent.children.insert(
            index - 1,
            parent.children.removeAt(index),
          ),
        );
      case _BlockAction.down:
        setState(
          () => parent.children.insert(
            index + 1,
            parent.children.removeAt(index),
          ),
        );
      case _BlockAction.remove:
        setState(() => parent.children.removeAt(index));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final length = _length;
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.preset == null ? l.timerNewRoutine : l.timerEditRoutine,
        ),
      ),
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (widget.library.isNotEmpty) _palette(l),
            Expanded(
              key: _viewport,
              child: ListView(
                controller: _scroll,
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                children: [
                  Form(
                    key: _form,
                    child: TextFormField(
                      controller: _name,
                      onTapOutside: (_) =>
                          FocusManager.instance.primaryFocus?.unfocus(),
                      maxLength: timerNameLimit,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: InputDecoration(
                        labelText: l.timerName,
                        counterText: '',
                      ),
                      validator: (value) =>
                          _validName(value!) ? null : l.timerNameRequired,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Align(
                    alignment: AlignmentDirectional.centerEnd,
                    child: _repeatButton(_root, l, entireRoutine: true),
                  ),
                  if (_root.children.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Text(
                        widget.library.isEmpty
                            ? l.timerNoPalette
                            : l.timerEmptySequence,
                      ),
                    ),
                  ..._sequence(_root, 1, l),
                ],
              ),
            ),
            SafeArea(
              top: false,
              minimum: const EdgeInsets.fromLTRB(16, 8, 16, 12),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (length != null)
                    Text(
                      l.timerRoutineLength(
                        timerClock(length.seconds),
                        length.steps,
                      ),
                      style: theme.textTheme.bodyMedium,
                    )
                  else if (_showValidation)
                    Text(
                      l.timerInvalidRoutine,
                      style: TextStyle(color: theme.colorScheme.error),
                    ),
                  FilledButton(onPressed: _save, child: Text(l.save)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _palette(AppLocalizations l) {
    final colors = Theme.of(context).colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(color: colors.surfaceContainerLow),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              l.timerPaletteHint,
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 4),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (final preset in widget.library)
                    Padding(
                      padding: const EdgeInsetsDirectional.only(end: 8),
                      child: LongPressDraggable<_Drag>(
                        maxSimultaneousDrags: 1,
                        data: (
                          block: _EditableBlock.fromBlock(preset.block),
                          parent: null,
                        ),
                        onDragStarted: _dragStarted,
                        onDragEnd: (_) => _dragEnded(),
                        onDragUpdate: _updateDrag,
                        feedback: _feedback(preset.block.name),
                        child: ActionChip(
                          avatar: _blockIcon(preset.block is TimerInterval),
                          label: SizedBox(
                            width: 116,
                            child: Text(
                              preset.block.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          onPressed: () => _append(
                            _root,
                            1,
                            _EditableBlock.fromBlock(preset.block),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Editor drag entries are snapshots. Removing or moving one always acts on
  // the editor entry, never on the saved preset displayed in the palette.
  Iterable<Widget> _sequence(
    _EditableBlock parent,
    int depth,
    AppLocalizations l,
  ) sync* {
    final indent = math.min(depth - 1, 4) * 12.0;
    for (var i = 0; i < parent.children.length; i++) {
      final block = parent.children[i];
      yield _gap(parent, depth, i, indent);
      yield Padding(
        key: ObjectKey(block),
        padding: EdgeInsetsDirectional.only(start: indent),
        child: block.interval != null
            ? _row(block, parent, l)
            : _target(
                block,
                depth + 1,
                block.children.length,
                (highlight) => _row(block, parent, l, highlight: highlight),
              ),
      );
      if (block.interval == null) yield* _sequence(block, depth + 1, l);
    }
    yield _gap(parent, depth, parent.children.length, indent);
    yield Padding(
      padding: EdgeInsetsDirectional.only(start: indent),
      child: _target(
        parent,
        depth,
        parent.children.length,
        (highlight) => Align(
          alignment: AlignmentDirectional.centerStart,
          child: TextButton.icon(
            style: highlight
                ? TextButton.styleFrom(
                    backgroundColor: Theme.of(context)
                        .colorScheme
                        .primaryContainer,
                  )
                : null,
            onPressed: depth > timerMaxDepth
                ? null
                : () => _pick(parent, depth),
            icon: const Icon(Icons.add),
            label: Text(l.timerAddBlock),
          ),
        ),
      ),
    );
  }

  Widget _gap(_EditableBlock parent, int depth, int index, double indent) {
    final colors = Theme.of(context).colorScheme;
    return Padding(
      padding: EdgeInsetsDirectional.only(start: indent, end: 4),
      child: _target(
        parent,
        depth,
        index,
        (highlight) => SizedBox(
          height: 16,
          child: Center(
            child: Container(
              height: highlight ? 3 : 1,
              color: highlight
                  ? colors.primary
                  : _dragging
                  ? colors.outlineVariant
                  : Colors.transparent,
            ),
          ),
        ),
      ),
    );
  }

  Widget _target(
    _EditableBlock parent,
    int depth,
    int index,
    Widget Function(bool highlight) builder,
  ) => DragTarget<_Drag>(
    onWillAcceptWithDetails: (details) =>
        _canDrop(details.data, parent, depth, index),
    onAcceptWithDetails: (details) => _drop(details.data, parent, index),
    builder: (_, accepted, _) => builder(accepted.isNotEmpty),
  );

  Widget _row(
    _EditableBlock block,
    _EditableBlock parent,
    AppLocalizations l, {
    bool highlight = false,
  }) {
    final interval = block.interval;
    final theme = Theme.of(context);
    final index = parent.children.indexOf(block);
    return Card(
      color: highlight
          ? theme.colorScheme.primaryContainer
          : interval == null
          ? theme.colorScheme.surfaceContainerHighest
          : null,
      child: Padding(
        padding: const EdgeInsetsDirectional.only(start: 4, end: 4),
        child: Row(
          children: [
            Draggable<_Drag>(
              data: (block: block, parent: parent),
              maxSimultaneousDrags: 1,
              onDragStarted: _dragStarted,
              onDragEnd: (_) => _dragEnded(),
              onDragUpdate: _updateDrag,
              feedback: _feedback(block.name),
              child: Tooltip(
                message: l.timerDragBlock(block.name),
                child: const SizedBox(
                  height: 48,
                  width: 40,
                  child: Icon(Icons.drag_handle, size: 20),
                ),
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(block.name, style: theme.textTheme.titleMedium),
                    if (interval != null) Text(timerClock(interval.seconds)),
                  ],
                ),
              ),
            ),
            _repeatButton(block, l),
            PopupMenuButton<_BlockAction>(
              padding: EdgeInsets.zero,
              onSelected: (action) => _blockAction(action, parent, block),
              itemBuilder: (_) => [
                if (interval == null)
                  PopupMenuItem(
                    value: _BlockAction.rename,
                    child: Text(l.timerRenameGroup),
                  ),
                PopupMenuItem(
                  enabled: index > 0,
                  value: _BlockAction.up,
                  child: Text(l.timerMoveUp),
                ),
                PopupMenuItem(
                  enabled: index < parent.children.length - 1,
                  value: _BlockAction.down,
                  child: Text(l.timerMoveDown),
                ),
                PopupMenuItem(
                  value: _BlockAction.remove,
                  child: Text(l.timerRemoveBlock),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _repeatButton(
    _EditableBlock block,
    AppLocalizations l, {
    bool entireRoutine = false,
  }) => Tooltip(
    message: entireRoutine ? l.timerRepeats : l.timerRepeatBlock(block.name),
    child: TextButton(
      style: TextButton.styleFrom(
        minimumSize: const Size(44, 44),
        padding: const EdgeInsets.symmetric(horizontal: 6),
      ),
      onPressed: () => _editBlock(block, repeats: true),
      child: Text(
        entireRoutine
            ? '${l.timerRepeats} · ×${block.repeats}'
            : '×${block.repeats}',
      ),
    ),
  );

  Widget _feedback(String name) => Material(
    color: Theme.of(context).colorScheme.primaryContainer,
    borderRadius: BorderRadius.circular(12),
    elevation: 3,
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 220),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        child: Text(name, maxLines: 2, overflow: TextOverflow.ellipsis),
      ),
    ),
  );

  Icon _blockIcon(bool interval) =>
      Icon(interval ? Icons.timer_outlined : Icons.loop, size: 18);
}

bool _validName(String value) {
  final name = value.trim();
  return name.isNotEmpty && name.length <= timerNameLimit;
}

class _BlockValueDialog extends StatefulWidget {
  const _BlockValueDialog({required this.name, this.repeats});

  final String name;
  final int? repeats;

  @override
  State<_BlockValueDialog> createState() => _BlockValueDialogState();
}

class _BlockValueDialogState extends State<_BlockValueDialog> {
  final _form = GlobalKey<FormState>();
  late final _value = TextEditingController(
    text: widget.repeats?.toString() ?? widget.name,
  );

  @override
  void dispose() {
    _value.dispose();
    super.dispose();
  }

  void _submit() {
    if (_form.currentState!.validate()) {
      Navigator.pop(context, _value.text.trim());
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final repeats = widget.repeats != null;
    return AlertDialog(
      scrollable: true,
      title: Text(repeats ? l.timerRepeats : l.timerRenameGroup),
      content: Form(
        key: _form,
        child: TextFormField(
          autofocus: true,
          controller: _value,
          keyboardType: repeats ? TextInputType.number : TextInputType.text,
          inputFormatters: repeats
              ? [FilteringTextInputFormatter.digitsOnly]
              : [],
          maxLength: repeats ? 2 : timerNameLimit,
          decoration: InputDecoration(
            labelText: repeats ? l.timerRepeats : l.timerGroupName,
            counterText: '',
          ),
          validator: (value) {
            if (!repeats) {
              return _validName(value!) ? null : l.timerNameRequired;
            }
            final count = int.tryParse(value!);
            return count == null || count < 1 || count > timerMaxRepeats
                ? l.timerRepeatsInvalid
                : null;
          },
          onFieldSubmitted: (_) => _submit(),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l.cancel),
        ),
        FilledButton(onPressed: _submit, child: Text(l.save)),
      ],
    );
  }
}
