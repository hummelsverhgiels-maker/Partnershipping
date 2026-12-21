import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:partnershipping/data/store.dart';
import 'package:partnershipping/main.dart';
import 'package:partnershipping/ui/shift_sheet.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  AppStore.saveDelay = Duration.zero;

  testWidgets('Тренировка на нескольких датах не заменяет смену или выходной', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    await initializeDateFormatting('ru');
    final store = AppStore();
    await store.init();
    await store.startLocal('Саша', 0xFFFBC9A0);
    final member = store.session!.memberId;
    final now = DateTime.now();
    final shift = DateTime(now.year, now.month, 15);
    final off = DateTime(now.year, now.month, 16);
    store.setShift(member, [shift], '09:00', '21:00');
    store.setDayOff(member, [off]);

    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) {
            return Scaffold(
              body: TextButton(
                onPressed: () => showShiftSheet(context, store, [shift, off]),
                child: const Text('Выбрать дни'),
              ),
            );
          },
        ),
      ),
    );
    await tester.tap(find.text('Выбрать дни'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Тренировка'));
    await tester.tap(find.text('Тренировка'));
    await tester.pumpAndSettle();
    expect(store.hasWorkout(member, shift), isTrue);
    expect(store.hasWorkout(member, off), isTrue);
    store.setWorkout(member, [shift, shift], true);
    expect(store.kindList('workout'), hasLength(2));
    expect(store.schedule.shiftOf(member, shift)?.start, '09:00');
    expect(store.schedule.explicitOff(member, off), isTrue);

    await tester.pumpWidget(PartnershippingApp(store: store));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('tab-Календарь')));
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.fitness_center), findsNWidgets(2));
    expect(find.text('9–21'), findsOneWidget);
    store.setWorkout(member, [shift], false);
    await tester.pump();
    expect(find.byIcon(Icons.fitness_center), findsOneWidget);
    expect(store.schedule.shiftOf(member, shift)?.start, '09:00');
    expect(store.schedule.explicitOff(member, off), isTrue);
  });
}
