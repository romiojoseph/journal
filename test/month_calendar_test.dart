import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/services.dart';
import 'package:journal/models/journal.dart';
import 'package:journal/models/letter.dart';
import 'package:journal/widgets/calendar/month_calendar.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('shows daily diary and letter counts and returns selected date', (
    tester,
  ) async {
    DateTime? selectedDate;
    final date = DateTime(2024, 6, 15);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: MonthCalendar(
            month: DateTime(2024, 6),
            journals: [
              Journal(
                id: 'diary-1',
                content: 'First entry',
                createdAt: date,
                updatedAt: date,
              ),
              Journal(
                id: 'diary-2',
                content: 'Second entry',
                createdAt: date,
                updatedAt: date,
              ),
              Journal(
                id: 'check-in',
                content: '',
                createdAt: date,
                updatedAt: date,
              ),
            ],
            letters: [
              Letter(
                id: 'letter-1',
                title: 'A letter',
                body: '',
                createdAt: date,
                updatedAt: date,
              ),
            ],
            onMonthChanged: (_) {},
            onDateRangeSelected: (range) => selectedDate = range.start,
          ),
        ),
      ),
    );

    expect(find.text('Diary (2)'), findsOneWidget);
    expect(find.text('Letter (1)'), findsOneWidget);

    await tester.tap(find.text('15'));
    expect(selectedDate, date);
  });

  testWidgets('Ctrl-click then click selects an inclusive date range', (
    tester,
  ) async {
    CalendarDateRange? selectedRange;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: MonthCalendar(
            month: DateTime(2024, 6),
            journals: const [],
            letters: const [],
            onMonthChanged: (_) {},
            onDateRangeSelected: (range) => selectedRange = range,
          ),
        ),
      ),
    );

    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await tester.tap(find.text('20'));
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    expect(selectedRange, isNull);

    await tester.tap(find.text('15'));

    expect(selectedRange?.start, DateTime(2024, 6, 15));
    expect(selectedRange?.end, DateTime(2024, 6, 20));
  });
}
