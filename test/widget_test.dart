import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:utang_tracker/main.dart';
import 'package:utang_tracker/services/debt_storage_service.dart';

void main() {
  testWidgets('UtangMo creates, pays, edits, and deletes a debt record', (
    WidgetTester tester,
  ) async {
    final storageService = DebtStorageService.inMemory();

    tester.view.physicalSize = const Size(1000, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(UtangMoApp(storageService: storageService));
    await _pumpScreen(tester);

    expect(find.text('UtangMo!', findRichText: true), findsOneWidget);
    expect(find.text('No utang yet'), findsOneWidget);

    await tester.tap(find.text('Add Utang'));
    await _pumpScreen(tester);

    await tester.enterText(find.byType(TextFormField).at(0), 'Ana Santos');
    await tester.enterText(find.byType(TextFormField).at(1), '2000');
    await tester.enterText(find.byType(TextFormField).last, 'Canned goods');
    await tester.tap(find.text('Create Record'));
    await _pumpScreen(tester);

    expect(find.text('Ana Santos'), findsOneWidget);
    expect(find.text('Due today'), findsOneWidget);
    expect(find.text('Canned goods'), findsOneWidget);
    expect(find.text('PHP 2,000.00'), findsWidgets);

    await tester.tap(find.text('Add Payment'));
    await _pumpScreen(tester);
    await tester.enterText(find.byType(TextFormField).first, '500');
    await tester.enterText(find.byType(TextFormField).last, 'Cash payment');
    await tester.tap(find.text('Save Payment'));
    await _pumpScreen(tester);

    expect(find.text('PHP 1,500.00'), findsWidgets);
    expect(find.text('Paid PHP 500.00'), findsOneWidget);
    expect(find.text('1 payment(s)'), findsOneWidget);

    await tester.tap(find.byTooltip('Payment History'));
    await _pumpScreen(tester);
    expect(find.text('Ana Santos payments'), findsOneWidget);
    expect(find.textContaining('Cash payment'), findsOneWidget);
    await tester.tap(find.text('Close'));
    await _pumpScreen(tester);

    await tester.tap(find.byTooltip('Edit'));
    await _pumpScreen(tester);
    await tester.enterText(find.byType(TextFormField).at(1), '2500');
    await tester.tap(find.text('Save Changes'));
    await _pumpScreen(tester);

    expect(find.text('PHP 2,000.00'), findsWidgets);

    await tester.tap(find.byTooltip('Delete'));
    await _pumpScreen(tester);
    await tester.tap(find.text('Delete'));
    await _pumpScreen(tester);

    expect(find.text('Ana Santos'), findsNothing);
    expect(find.text('No utang yet'), findsOneWidget);
  });
}

Future<void> _pumpScreen(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(seconds: 1));
  await tester.pump();
}
