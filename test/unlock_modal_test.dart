import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:parkintoday/models/app_state.dart';
import 'package:parkintoday/widgets/unlock_modal.dart';

void main() {
  testWidgets('UnlockModalSheet renders centered logo and unlock button', (WidgetTester tester) async {
    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) => AppState(),
        child: MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () => UnlockModalSheet.show(
                  context,
                  bookingId: 'bk_demo123',
                  slotNumber: 'A-12',
                ),
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();

    expect(find.text('Parkin'), findsOneWidget);
    expect(find.text('Today'), findsOneWidget);
    expect(find.text('UNLOCK TO PARK'), findsOneWidget);
  });
}
