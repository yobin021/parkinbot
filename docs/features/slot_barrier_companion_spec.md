# ParkinToday: Slot-Level Barrier BLE Companion System
**Module Version:** 2.0  
**Target Platform:** Flutter (Android, iOS, Web)  
**Hardware Target:** ESP32 Slot-Level Security Barrier Bot (v1 / v2 Firmware)  

---

### 1. Executive Summary
The ParkinToday Slot-Level Barrier Companion integrates low-latency, offline physical space reservation with modern mobile convenience. Each parking slot is secured by an autonomous, battery-powered barrier driven by an ESP32 microcontroller, worm-gear motor, dual limit switches, ultrasonic occupancy sensors, radar wake interrupts, and tamper accelerometers. 

Communication takes place exclusively via local **Bluetooth Low Energy (BLE)** using a challenge-response cryptographic handshake, guaranteeing access in underground or zero-connectivity parking garages.

---

### 2. User Roles & Capabilities

#### 2.1 Consumer (Driver)
- **Zero-Friction Access:** Approach slot, connect via BLE within 1–2 seconds, and lower the barrier with a single tap or slide gesture.
- **Visual Status Confirmation:** Live animated representation of the barrier position (`UP` vs `DOWN`) derived from physical limit switches.
- **Departure Reservation:** Raise the barrier upon leaving to lock and preserve the spot for the next booking.
- **Safety Overrides:** Persistent, unblockable emergency **STOP** button to freeze motor actuation instantaneously.

#### 2.2 Administrator (Property Owner & Technician)
- **Fleet Scanning:** Real-time visibility into all nearby slot barriers, displaying RSSI, battery levels, and fault flags.
- **Telemetry Dashboard:** 1 Hz live telemetry monitoring:
  - 3S Li-ion battery health & voltage discharge curve.
  - Dual ultrasonic distance meters (cm) and occupancy decisions.
  - Motor transit times (ms) to detect mechanical gearbox wear.
  - Micro-switch contact states and short-circuit fault detection.
  - MPU6050 3-axis tilt and physical tamper event counts.
- **Maintenance Actions:** Remote reboot, full-cycle motor self-tests, counter resets, and configuration modification.
- **Event Auditing:** Retrieval and export of onboard non-volatile event logs.
- **Hardware Diagnostics Wizard:** Guided decision tree for field diagnosis of power, motor, and driver faults.

---

### 3. Protocol & Cryptographic Architecture

```
[ Phone App ]                                              [ ESP32 Bot ]
     |                                                          |
     | ----- Connect to Service (UUID: 7a5e0001...) ----------> |
     | <---- Read NONCE (16 random bytes) --------------------- |
     |                                                          |
     | [ Compute: HMAC-SHA256(PIN, NONCE)[0..15] ]              |
     | ----- Write AUTH (Role Byte + 16-byte HMAC) -----------> |
     |                                                          |
     |                                                   [ Verify HMAC ]
     | <---- Notify STATUS ("READY,1,0" or "ADMIN,1,0") -------- |
     |                                                          |
     | ----- Write CMD ('L' for Lower, 'R' for Raise) --------> |
     | <---- Notify STATUS ("LOWERING,0,0" -> "DOWN,0,1") ------ |
```

#### 3.1 Security Principles
1. **Zero Secret Exposure:** Raw PINs are never transmitted over the air.
2. **Replay-Attack Immunity:** Nonces are randomly generated for each connection and invalidated upon use.
3. **Auto-Drop Timeout:** Unauthenticated connections are dropped after 15 seconds.
4. **Anti-Brute-Force Lockout:** Five consecutive authentication failures trigger a 30-second hardware freeze.
5. **Firmware Backward Compatibility:** Automatic v1/v2 detection ensures seamless operation across legacy and updated hardware.

---

### 4. Hardware Pinout & Actuation Guardrails

- **Motor Control**: L298N H-Bridge (IN1: GPIO 18, IN2: GPIO 19, Relay Cutoff: GPIO 23).
- **Physical Feedback**: KW11 Limit Switches (UP: GPIO 26, DOWN: GPIO 27). Both asserted simultaneously triggers an immediate `FAULT_STALL` wiring warning.
- **Occupancy Interlock**: Dual HC-SR04 sensors look upward. If measured distance is beneath threshold (< 120 cm), the barrier refuses raise commands (`OCC_BLOCK`) to protect vehicle chassis.
- **Hard Timeout**: Motor runs for a maximum of 6.0 seconds per command; failure to strike limit switches within this window triggers an automatic cutoff and enters `TIMEOUT` protection.
