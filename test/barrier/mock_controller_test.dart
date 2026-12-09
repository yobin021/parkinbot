import 'package:flutter_test/flutter_test.dart';
import 'package:parkintoday/barrier/ble/barrier_auth.dart';
import 'package:parkintoday/barrier/ble/mock_ble_service.dart';
import 'package:parkintoday/barrier/controllers/barrier_controller.dart';
import 'package:parkintoday/barrier/models/barrier_models.dart';

/// End-to-end against the simulated bot. timeScale speeds the motor up 50x.
void main() {
  late MockBleService mock;
  late BarrierController c;

  setUp(() {
    mock = MockBleService(timeScale: 0.02);
    c = BarrierController(service: mock, useMock: true, persist: false);
  });

  tearDown(() => c.dispose());

  Future<void> waitFor(bool Function() cond, {int ms = 3000}) async {
    final end = DateTime.now().add(Duration(milliseconds: ms));
    while (!cond()) {
      if (DateTime.now().isAfter(end)) fail('timed out waiting; status=${c.status.raw}');
      await Future.delayed(const Duration(milliseconds: 10));
    }
  }

  test('driver PIN authenticates and lowers the barrier', () async {
    final role = await c.connectAndAuth('MOCK-01', pin: '123456');
    expect(role, BarrierRole.user);
    expect(c.protocolVersion, 2);
    expect(c.info?.slot, 'A-12');
    expect(c.status.position, BarrierPosition.up);

    await c.lower();
    await waitFor(() => c.status.state == BarrierState.down);
    expect(c.status.downSwitch, isTrue);
  });

  test('admin PIN gets ADMIN role', () async {
    final role = await c.connectAndAuth('MOCK-01', pin: '482916', role: BarrierRole.admin);
    expect(role, BarrierRole.admin);
    final t = await c.refreshTelemetry();
    expect(t?.batteryMv, isNotNull);
    expect((await c.fetchLogs()), isNotEmpty);
  });

  test('wrong PIN fails with AUTHFAIL', () async {
    final role = await c.connectAndAuth('MOCK-01', pin: '000000');
    expect(role, isNull);
    expect(c.error, 'Wrong PIN.');
  });

  test('v1 bot authenticates with a bare 16-byte answer', () async {
    final role = await c.connectAndAuth('MOCK-03', pin: '123456');
    expect(role, BarrierRole.user);
    expect(c.protocolVersion, 1);
  });

  test('raise is never sent while a car is detected', () async {
    await c.connectAndAuth('MOCK-01', pin: '123456');
    await c.lower();
    await waitFor(() => c.status.state == BarrierState.down);

    mock.bot('MOCK-01')!.inject(MockFault.occBlock); // park a car
    final sent = await c.raise();
    expect(sent, isFalse);
    expect(c.status.state, BarrierState.down);
  });

  test('injected TIMEOUT surfaces as a fault', () async {
    await c.connectAndAuth('MOCK-01', pin: '123456');
    mock.bot('MOCK-01')!.inject(MockFault.timeout);
    await c.lower();
    await waitFor(() => c.status.state == BarrierState.timeout);
    expect(c.status.state.isFault, isTrue);
  });
}
