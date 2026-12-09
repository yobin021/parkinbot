import 'package:flutter_test/flutter_test.dart';
import 'package:parkintoday/barrier/ble/barrier_auth.dart';
import 'package:parkintoday/barrier/models/barrier_models.dart';

void main() {
  group('HMAC handshake', () {
    final nonce = List<int>.generate(16, (i) => i); // 0x00..0x0F

    test('spec test vector: PIN 482916, nonce 00..0F', () {
      final answer = BarrierAuth.computeAnswer('482916', nonce);
      expect(answer.length, 16);
      expect(BarrierAuth.toHex(answer), '69ad33aa7f6c110ac66fa240760ef7a5');
    });

    test('v1 payload is the bare 16-byte answer', () {
      final p = BarrierAuth.buildAuthPayload(pin: '482916', nonce: nonce, protocolVersion: 1);
      expect(BarrierAuth.toHex(p), '69ad33aa7f6c110ac66fa240760ef7a5');
    });

    test('v2 payload is role byte + 16-byte answer', () {
      final user = BarrierAuth.buildAuthPayload(pin: '482916', nonce: nonce, protocolVersion: 2);
      final admin = BarrierAuth.buildAuthPayload(
          pin: '482916', nonce: nonce, protocolVersion: 2, role: BarrierRole.admin);
      expect(user.length, 17);
      expect(user.first, 0x01);
      expect(admin.first, 0x02);
      expect(BarrierAuth.toHex(admin.sublist(1)), '69ad33aa7f6c110ac66fa240760ef7a5');
    });

    test('rejects a nonce of the wrong length', () {
      expect(() => BarrierAuth.computeAnswer('1234', [1, 2, 3]), throwsArgumentError);
    });
  });

  group('STATUS parsing', () {
    test('parses state and switch bits', () {
      final s = BarrierStatus.parse('DOWN,0,1');
      expect(s.state, BarrierState.down);
      expect(s.position, BarrierPosition.down);
      expect(BarrierStatus.parse('LOWERING,0,0').isMoving, isTrue);
      expect(BarrierStatus.parse('READY,1,0').state, BarrierState.ready);
      expect(BarrierStatus.parse('OCC_BLOCK,0,1').state, BarrierState.occBlock);
    });

    test('both switches pressed is a wiring fault', () {
      expect(BarrierStatus.parse('UP,1,1').position, BarrierPosition.wiringFault);
    });
  });

  group('3S battery curve', () {
    test('anchor points', () {
      expect(Battery.percent(12600), 100);
      expect(Battery.percent(11100), closeTo(40, 0.01));
      expect(Battery.percent(9900), closeTo(5, 0.01));
      expect(Battery.percent(9000), 0);
      expect(Battery.percent(13000), 100);
    });

    test('levels: warn below 10.5 V, replace below 9.9 V', () {
      expect(Battery.level(11000), BatteryLevel.good);
      expect(Battery.level(10400), BatteryLevel.low);
      expect(Battery.level(9800), BatteryLevel.replace);
    });
  });

  test('log CSV round trip skips header and sorts newest first', () {
    final rows = LogEntry.parseCsv('seq,epoch,event,uid\n1,1700000000,ENTRY,U1\n2,1700000100,timeout,-\n');
    expect(rows.map((r) => r.seq), [2, 1]);
    expect(rows.first.event, 'TIMEOUT');
    expect(LogEntry.toCsv(rows), startsWith('seq,epoch,event,uid\n2,1700000100,TIMEOUT,-'));
  });
}
