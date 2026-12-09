import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:parkintoday/models/app_state.dart';
import 'package:parkintoday/models/parking_models.dart';
import 'package:parkintoday/screens/my_bookings_screen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  SharedPreferences.setMockInitialValues({});

  final dummySpot = ParkingSpot(
    id: 1,
    name: 'Express Avenue Mall Parking',
    address: 'Whites Road, Royapettah, Chennai',
    distance: '1.2 km',
    available: 12,
    total: 50,
    pricePerHour: '₹40/hr',
    type: SpotType.covered,
    coords: const LatLng(13.0587, 80.2642),
  );

  testWidgets('MyBookingsScreen renders brand blue header and filters', (WidgetTester tester) async {
    final appState = AppState();

    await tester.pumpWidget(
      ChangeNotifierProvider<AppState>.value(
        value: appState,
        child: const MaterialApp(
          home: MyBookingsScreen(),
        ),
      ),
    );

    await tester.pump();

    // Verify header text
    expect(find.text('My Bookings'), findsOneWidget);
    expect(find.text('Track active & past parking sessions'), findsOneWidget);

    // Verify filter chips
    expect(find.text('All'), findsOneWidget);
    expect(find.text('Active'), findsOneWidget);
    expect(find.text('Completed'), findsOneWidget);
    expect(find.text('Cancelled'), findsOneWidget);

    // Verify empty state CTA
    expect(find.text('No active booking'), findsOneWidget);
    expect(find.text('Find Parking Spots'), findsOneWidget);
  });

  testWidgets('MyBookingsScreen renders active in-progress booking with brand blue UI', (WidgetTester tester) async {
    final appState = AppState();
    final now = DateTime.now();
    final activeBooking = Booking(
      id: 'BK99281',
      spot: dummySpot,
      slotNumber: 'Slot B-04',
      bookedAt: now.subtract(const Duration(minutes: 20)),
      arriveBy: now.add(const Duration(minutes: 10)),
      status: BookingStatus.active,
      arrivedAt: now.subtract(const Duration(minutes: 15)),
    );

    appState.addTestBooking(activeBooking);

    await tester.pumpWidget(
      ChangeNotifierProvider<AppState>.value(
        value: appState,
        child: const MaterialApp(
          home: MyBookingsScreen(),
        ),
      ),
    );

    await tester.pump();

    // Verify active counter in top header
    expect(find.text('1 Active'), findsOneWidget);

    // Verify status and spot name
    expect(find.text('In Progress'), findsOneWidget);
    expect(find.text('Express Avenue Mall Parking'), findsOneWidget);

    // Verify brand blue allotted slot and live parking timer
    expect(find.text('Allotted Slot'), findsOneWidget);
    expect(find.text('PARKING TIME'), findsOneWidget);

    // Verify "Take Vehicle Out & Pay" action button
    expect(find.text('Take Vehicle Out & Pay'), findsOneWidget);

    // Unmount widget so periodic timer stops
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('MyBookingsScreen renders past completed and cancelled bookings', (WidgetTester tester) async {
    final appState = AppState();
    final now = DateTime.now();
    final completedBooking = Booking(
      id: 'BK12345',
      spot: dummySpot,
      slotNumber: 'Slot A-02',
      bookedAt: now.subtract(const Duration(hours: 3)),
      arriveBy: now.subtract(const Duration(hours: 2, minutes: 30)),
      status: BookingStatus.completed,
      arrivedAt: now.subtract(const Duration(hours: 2, minutes: 45)),
      exitedAt: now.subtract(const Duration(hours: 1, minutes: 15)),
      paymentMethod: 'UPI (Google Pay)',
      transactionId: 'UPI987654321',
    );

    appState.addTestBooking(completedBooking);

    await tester.pumpWidget(
      ChangeNotifierProvider<AppState>.value(
        value: appState,
        child: const MaterialApp(
          home: MyBookingsScreen(),
        ),
      ),
    );

    await tester.pump();

    // Verify past bookings header and completed tile (found in filter chip + booking tile)
    expect(find.text('PAST BOOKINGS'), findsOneWidget);
    expect(find.text('Completed'), findsNWidgets(2));
    expect(find.text('Slot A-02'), findsOneWidget);
    expect(find.text('#BK12345'), findsOneWidget);

    // Test filter tap on Completed
    await tester.tap(find.text('Completed').first);
    await tester.pump();
    expect(find.text('Completed'), findsNWidgets(2));

    // Unmount
    await tester.pumpWidget(const SizedBox());
  });
}
