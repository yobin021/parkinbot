# Design Spec: Smart Slot Barrier Pop-Up Unlock UI

**Date:** 2026-10-09  
**Feature:** Centered Pop-Up Unlock Modal Interface (`UnlockModalSheet`)  
**Platform:** Flutter Mobile App (Android/iOS) + Web Simulator Integration  

---

## 1. Overview & Objective

The **Pop-Up Unlock UI** provides drivers with an intuitive, single-tap interface to physically lower the **Smart Slot-Level Parking Security Barrier** upon arrival ("Unlock to Park") and departure ("Unlock to Exit"). 

The UI communicates directly with the offline ESP32 bot over Bluetooth Low Energy (BLE) using the permanent key obtained from the FastAPI backend.

---

## 2. Layout & Visual Specifications

All elements are **centered vertically and horizontally** within a high-contrast dark glassmorphism modal sheet:

```
+---------------------------------------------------+
|                       ( X )                       |  <-- Close Button
|                                                   |
|                [ 🚗 ParkinToday ]                 |  <-- Centered Brand Logo
|                                                   |
|             +-----------------------+             |
|             |      SLOT A-12        |             |  <-- Slot Badge
|             |                       |             |
|             |   [ 🚧 Barrier Arm ]  |             |  <-- Animated Barrier
|             |                       |             |      (Flat / Upright)
|             |   ● BLE Connected     |             |  <-- Connection Status
|             +-----------------------+             |
|                                                   |
|                  ((  🔓  ))                       |  <-- Centered Pulsing
|             [ UNLOCK TO PARK / EXIT ]             |      Circular Button
|                                                   |
+---------------------------------------------------+
```

### Color Tokens & Styling:
- **Scaffold Backdrop**: Dark Navy Slate (`#0F1720`) with 70% dark overlay blur.
- **Card Surface**: Deep Slate (`#17212C`) with 1px border (`#243040`) and 20px rounded corners.
- **Primary Accent (Entry)**: Electric Cyan (`#25D9E6`) with matching glow pulse.
- **Secondary Accent (Exit)**: Golden Amber (`#FFB020`).
- **Typography**: Plus Jakarta Sans / System font with tabular numbers.

---

## 3. Component Hierarchy (`lib/widgets/unlock_modal.dart`)

```
UnlockModalSheet (StatefulWidget)
 ├── ModalHeader
 │    ├── BrandLogoCentered ("ParkinToday")
 │    └── CloseButton (Top-Right)
 ├── ModalBody (Centered Column)
 │    ├── SlotBadge ("Slot A-12")
 │    ├── BarrierVisualWidget (AnimatedRotation: Upright vs Flat)
 │    └── BLEStatusIndicator ("BLE Connected", RSSI fixed/pulse)
 └── ModalFooter (Centered Column)
      ├── CircularPulseButton (80x80 Circle with Radar Scan Rings)
      └── ActionLabel ("UNLOCK TO PARK" / "UNLOCK TO EXIT")
```

---

## 4. State Machine & User Flow

1. **Modal Opened**:
   - App checks active booking status (`awaiting_arrival` vs `parked_active`).
   - App initializes BLE scanning for slot's Service UUID / MAC address.
   - Status badge shows: `● Scanning for Barrier...` $\rightarrow$ `● BLE Connected`.

2. **Entry Unlock Tap ("Unlock to Park")**:
   - User taps the centered cyan circular button.
   - Button starts spinning radar animation while sending BLE Nonce challenge request.
   - App computes `HMAC-SHA256(permanent_key, nonce)` and sends signature to ESP32.
   - ESP32 verifies signature $\rightarrow$ Barrier arm rotates 90° flat $\rightarrow$ Status updates to `PARKED_ACTIVE`.
   - Button transforms into gold "Unlock to Exit" mode.

3. **Exit Unlock Tap ("Unlock to Exit")**:
   - User taps the centered gold circular button.
   - BLE handshake executes $\rightarrow$ Barrier arm rotates 90° flat $\rightarrow$ Vehicle exits.
   - Backend records session status as `COMPLETED`.

---

## 5. Security & Edge Cases
- **BLE Disconnected**: Button displays disabled warning: *"Barrier out of Bluetooth range"*.
- **Expired Arrival Window**: Shows alert dialog: *"Booking expired (30-min arrival limit exceeded)"*.
- **Duplicate Taps**: Button is debounced and disabled during active handshake execution.
