import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:logria/app/logria_app.dart';
import 'package:logria/core/database/app_database.dart';
import 'package:logria/features/timers/data/timer_player.dart';

void main() {
  testWidgets(
    'creates intervals, drags them into a group, and plays the saved routine',
    (tester) async {
      tester.view.physicalSize = const Size(600, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final database = AppDatabase(NativeDatabase.memory());
      addTearDown(database.close);
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      Map<String, Object?>? status;
      List<Map<Object?, Object?>>? steps;
      messenger.setMockMethodCallHandler(TimerPlayer.channel, (call) async {
        switch (call.method) {
          case 'start':
            steps = (call.arguments['steps'] as List)
                .cast<Map<Object?, Object?>>();
            status = {
              'state': 'running',
              'name': call.arguments['name'],
              'step': steps!.first['name'],
              'next': steps![1]['name'],
              'index': 1,
              'count': steps!.length,
              'seconds': steps!.first['seconds'],
              'stepSeconds': steps!.first['seconds'],
            };
          case 'pause':
            status!['state'] = 'paused';
          case 'resume':
            status!['state'] = 'running';
          case 'stop':
            status = null;
        }
        return call.method == 'status' ? status : null;
      });
      addTearDown(
        () => messenger.setMockMethodCallHandler(TimerPlayer.channel, null),
      );

      Future<void> settle() async {
        await tester.runAsync(() async {
          await Future<void>.delayed(const Duration(milliseconds: 30));
        });
        await tester.pumpAndSettle();
      }

      Future<void> tapText(String label) async {
        await tester.tap(find.text(label));
        await tester.pumpAndSettle();
      }

      Future<void> saveInterval(String name, String minutes) async {
        await tapText('New interval');
        await tester.enterText(find.byType(TextFormField).at(0), name);
        await tester.enterText(find.byType(TextFormField).at(1), minutes);
        await tapText('Save');
        await settle();
      }

      await tester.pumpWidget(LogriaApp(database: database));
      await settle();
      await tester.tap(find.byTooltip('Training timer'));
      await settle();

      await saveInterval('Boxing', '3');
      await saveInterval('Rest', '1');
      await tapText('New routine');
      await tester.enterText(find.byType(TextFormField), 'Three rounds');
      await tapText('Add to sequence');
      await tapText('Add loop group');

      final boxingChip = find.widgetWithText(ActionChip, 'Boxing');
      final group = find.text('Loop group');
      final gesture = await tester.startGesture(tester.getCenter(boxingChip));
      await tester.pump(const Duration(milliseconds: 600));
      await gesture.moveTo(tester.getCenter(group));
      await tester.pump();
      await gesture.up();
      await tester.pumpAndSettle();
      expect(find.text('03:00'), findsOneWidget);

      // Tap the library chip to add at the root, then drag the existing row into
      // the group. The group already has one child so the drop appends after it.
      await tapText('Rest');
      final handle = find.byTooltip('Drag to move Rest');
      final move = await tester.startGesture(tester.getCenter(handle));
      await move.moveBy(const Offset(0, -20));
      await tester.pump();
      await move.moveTo(tester.getCenter(group));
      await tester.pump();
      await move.up();
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Repeat Loop group'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField).last, '3');
      await tester.tap(find.widgetWithText(FilledButton, 'Save').last);
      await tester.pumpAndSettle();
      expect(find.text('12:00 · 6 steps'), findsOneWidget);
      tester.view.viewInsets = const FakeViewPadding(bottom: 300);
      addTearDown(tester.view.resetViewInsets);
      await tester.pumpAndSettle();
      final save = find.widgetWithText(FilledButton, 'Save');
      expect(tester.getBottomRight(save).dy, lessThanOrEqualTo(600));
      await tapText('Save');
      tester.view.resetViewInsets();
      await settle();

      final routine = find.ancestor(
        of: find.text('Three rounds'),
        matching: find.byType(ListTile),
      );
      await tester.tap(
        find.descendant(of: routine, matching: find.byTooltip('Start')),
      );
      await tester.pumpAndSettle();
      expect(steps!.map((step) => step['name']), [
        'Boxing',
        'Rest',
        'Boxing',
        'Rest',
        'Boxing',
        'Rest',
      ]);
      expect(find.text('Next · Rest'), findsOneWidget);
      await tapText('Pause');
      expect(find.text('Paused'), findsOneWidget);
      await tapText('Resume');
      await tapText('Stop');
      expect(find.text('Next · Rest'), findsNothing);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(milliseconds: 1));
    },
  );

  testWidgets('quick countdown validates duration without saving a preset', (
    tester,
  ) async {
    final database = AppDatabase(NativeDatabase.memory());
    addTearDown(database.close);
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    MethodCall? start;
    messenger.setMockMethodCallHandler(TimerPlayer.channel, (call) async {
      if (call.method == 'start') start = call;
      return null;
    });
    addTearDown(
      () => messenger.setMockMethodCallHandler(TimerPlayer.channel, null),
    );
    await tester.pumpWidget(LogriaApp(database: database));
    await tester.runAsync(() async {
      await Future<void>.delayed(const Duration(milliseconds: 30));
    });
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Training timer'));
    await tester.pump();
    await tester.runAsync(() async {
      await Future<void>.delayed(const Duration(milliseconds: 30));
    });
    await tester.pumpAndSettle();
    await tester.tap(find.text('Quick countdown'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextFormField).at(1), '0');
    await tester.tap(find.text('Start'));
    await tester.pumpAndSettle();
    expect(
      find.text('Enter 1 second to 24 hours. Seconds must be 0–59.'),
      findsOneWidget,
    );
    expect(start, isNull);

    await tester.enterText(find.byType(TextFormField).at(2), '5');
    await tester.tap(find.text('Start'));
    await tester.pumpAndSettle();
    expect(start!.arguments['steps'].single['seconds'], 5);
    expect(
      find.text('Save a countdown to reuse it in a routine.'),
      findsOneWidget,
    );
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 1));
  });
}
