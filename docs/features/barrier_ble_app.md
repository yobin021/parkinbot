# Slot barrier BLE companion: developer notes

The driver and admin barrier screens live in `lib/barrier/`.

| Folder | What's in it |
|---|---|
| `ble/` | GATT UUIDs and commands, HMAC handshake (`barrier_auth.dart`), transport interface, flutter_blue_plus transport, mock transport |
| `models/` | STATUS / INFO / TELEMETRY / LOG parsing, 3S battery curve |
| `controllers/` | `BarrierController` (provider): scan, connect + auth, 1 Hz polling, commands, raise interlock, logs, config |
| `theme/` | Barrier palette and type (Plus Jakarta Sans, Space Grotesk tabular digits) |
| `widgets/` | Bay illustration, slide-to-lower, STOP, signal bars, battery, sparkline, distance bars, tilt dial, mock fault panel |
| `screens/` | Bot scan / fleet, driver, admin dashboard, event log, config editor, diagnostics wizard |

Entry points in the main app:
- Navigation screen, "Open BLE Barrier Unlock" opens the driver flow for the booked slot.
- Settings, "Admin / maintainer mode" opens the fleet scanner.

## Run it

```
flutter pub get
flutter test test/barrier
flutter run -t lib/barrier/barrier_demo_main.dart   # barrier screens only, mock mode
```

On web the demo accepts `?screen=driver|admin|fleet|wizard`.

## Mock mode

Toggle on the scan screen (web defaults to mock). Three simulated bots:

| Name | Slot | Notes |
|---|---|---|
| ParkinToday-Mock | A-12 | v2, healthy |
| ParkinToday-Mock-B04 | B-04 | v2, low battery (10.15 V) |
| ParkinToday-Mock-v1 | C-07 | v1 firmware: no INFO / TELEMETRY / LOG / CONFIG |

PINs: user `123456`, admin `482916`. The mock checks the real HMAC, locks out after 5 failures for 30 s, and drops unauthenticated links after 15 s. Moves take 1.5 to 2.0 s. The debug panel injects TIMEOUT (next move), TAMPER, and a parked car (OCC_BLOCK).

## iOS setup (Info.plist was not in the upload)

Add to `ios/Runner/Info.plist`:

```xml
<key>NSBluetoothAlwaysUsageDescription</key>
<string>ParkinToday uses Bluetooth to lower and raise the barrier at your parking slot.</string>
<key>NSBluetoothPeripheralUsageDescription</key>
<string>ParkinToday uses Bluetooth to lower and raise the barrier at your parking slot.</string>
```

Android permissions (BLUETOOTH_SCAN with neverForLocation, BLUETOOTH_CONNECT, legacy BLUETOOTH / BLUETOOTH_ADMIN up to API 30) are in `AndroidManifest.xml`.

## Telemetry JSON the app expects

The spec doesn't fix TELEMETRY keys, so the parser accepts these (and a few short aliases, see `Telemetry.fromJson`):

```json
{"mv":11850,"state":"UP","dir":0,"cycles":120,"timeouts":2,"last_ms":1650,
 "sw_up":1,"sw_down":0,"d1":212,"d2":208,"occ":0,"thr":120,
 "radar":0,"tilt":2.1,"temp":31.5,"tamper":0,"uptime":12345,"reset":"POWERON","fw":"2.0.0"}
```

CONFIG keys used by the editor: `slot`, `name`, `occ_cm`, `motor_timeout_ms`, `auto_raise_s`, and write-only `user_pin` / `admin_pin`. Unknown keys are shown and written back as-is.

## Safety behaviour

- STOP is always enabled and pinned outside the scroll area on the driver screen.
- The app never sends `R` while telemetry says `occ == 1` or the last STATUS was `OCC_BLOCK`. It re-reads telemetry right before raising.
- Admin "Emergency raise override" skips the app check after a confirmation; the firmware's own OCC_BLOCK still applies.

## Known mismatch with the backend (not changed)

`backend/app/api/v1/ble_keys.py` HMACs the nonce as hex text rather than the 16 raw bytes, returns 32 bytes instead of 16, has no role byte, and keys on a slot key instead of the PIN. Slots are seeded with service UUID `0x180D` instead of `7a5e0001-…`. The app follows the firmware spec; the backend needs aligning before it can issue or verify barrier keys.
