# ParkinToday — Smart Parking App 🚗⚡

A modern, full-featured smart parking Flutter application built with a high-contrast design system, real-time map integration, and an intelligent **30-minute arrival window booking policy**. Built for Android, iOS, Web, and Windows Desktop.

---

## 🌟 Key Highlights

- **Dynamic Duration-Free Booking**: No need to guess or pre-pay for hours up front. Book a spot with a guaranteed **30-minute arrival window**, and only pay for the exact time you actually remain parked.
- **In-App Turn-by-Turn Routing**: Integrated native routing powered by OpenStreetMap and OSRM (Open Source Routing Machine). No external Google Maps app required.
- **Smart 60m Geofencing**: Background GPS polling automatically registers your arrival when you enter the parking lot radius (≤ 60 meters) and kicks off your active parking session.
- **Complete Checkout & Billing**: Itemized billing computed down to the minute, with payments supported via ParkinToday Wallet and UPI (Google Pay, PhonePe, Paytm).
- **Comprehensive Settings & Preferences**: System-wide Dark/Light theme toggle, multi-language support (English, Hindi, Tamil, Telugu, Kannada), distance unit switcher (km / mi), cache cleaner, and account security.
- **Cross-Platform Support**: Ready to launch on Android, iOS, Windows Desktop, and Chrome Web.

---

## 📱 Detailed Feature Walkthrough

### 1. 🎬 Cinematic Splash Screen
- **5-Phase Synchronized Animation (2.5s sequence)**:
  1. *Phase 1 (0.0s – 1.0s)*: Custom fingerprint logo draws itself stroke-by-stroke with animated vector curves.
  2. *Phase 2 (0.6s – 1.4s)*: Map pin drops with an elastic settle and ambient glow pulse.
  3. *Phase 3 (1.0s – 1.8s)*: Slide-up brand text reveal with expanding letter-spacing.
  4. *Phase 4 (1.4s – 2.2s)*: Soft tagline fade-in with bouncing pulsing dot indicators.
  5. *Phase 5 (2.0s – 2.5s)*: Seamless camera zoom & fade transition directly to the home experience.
- **Concurrent GPS Warmup**: Fetches the user's initial GPS fix in parallel with the splash sequence to ensure instantaneous map rendering.

### 2. 🔐 Authentication & Onboarding
- **Phone Number Login**: Clean numerical entry with instant format validation.
- **6-Digit OTP Verification**:
  - Individual digit input boxes with auto-advance and backspace handling.
  - 30-second countdown timer for SMS resend.
  - **Demo OTP code**: `123456`.
- **Smart Routing**:
  - Existing registered users (phone number starting with `9`, 10 digits) automatically transition directly to the Dashboard.
  - First-time users are guided through a personalized profile setup screen.
- **Local Persistence**: User profile, session tokens, and preferences are safely stored using `SharedPreferences`.

### 3. 🧭 Main Shell & Docked Navigation
- **Custom Curved Dock**: Bottom navigation bar styled with a custom `ClipPath` cradle cutout.
- **Central Action Button**: Elevated neon action button featuring animated radar pulse scan rings and tap bounce feedback.
- **Navigation Tabs**: Instant switching between **Home (Dashboard)**, **Find Parking (Map)**, and **Profile**.

### 4. 📊 Dashboard
- **Dynamic Header**: Real-time time-of-day greeting (*"Good Morning / Afternoon / Evening"*) personalized with the user's name and avatar.
- **Location Selector**: Current neighborhood indicator (*Nungambakkam, Chennai*).
- **Smart Search Bar**: 1-tap quick search bar directing straight into map discovery.
- **Promotional Carousel**: Auto-advancing 3-card banner carousel with discount codes (e.g., `PARK30`) and custom active pill indicators.
- **Quick Services Grid**: Glossy, elevated service shortcuts:
  - 🚗 **Parking** → Opens interactive map.
  - 💳 **Wallet** → Direct access to wallet balance and top-up.
  - 📜 **History** → Opens trip history and receipts.
- **Wallet Quick Card**: Real-time balance display (`₹480.00`) with quick "Recharge" action.
- **Recent Activity**: Activity cards displaying recent parking sessions, slots, durations, and costs.

### 5. 🗺️ Find Parking & Interactive Map
- **Live OpenStreetMap Integration**: Rendered via `flutter_map` (v8.3) and `latlong2`.
- **Real-Time GPS Tracking**: Continuous `geolocator` stream featuring a pulsating user beacon.
- **Custom Map Markers**: High-visibility parking spot pins displaying hourly rates and downward pointer tails.
- **Live Search & Filters**: Search parking spots by name or address; filter by **All**, **Available**, **Covered**, or **Open**.
- **Sliding Details Bottom Sheet**: Draggable modal sheet with spot metrics:
  - Spot availability badge (*Available*, *Limited*, *Full*).
  - Walk distance and covered/open garage tags.
  - Available vs. total spot count (e.g., `8/20 free`).
- **One-Tap Booking**: Direct launch of the reservation sheet.

### 6. ⏱️ 30-Minute Arrival Window Booking Policy
- **No Upfront Duration Guessing**: Users don't need to specify hours up front.
- **Reservation Hold**: Spots are reserved with a strict **30-minute arrival window**.
- **Automated Lifecycle Management**:
  - `awaitingArrival`: The spot is held while the user is en route.
  - `active`: The session starts as soon as arrival is confirmed.
  - `cancelled`: If the 30-minute buffer elapses without arrival, the reservation is auto-cancelled.
  - `completed`: Session ended, payment completed.

### 7. 🚘 In-App Turn-by-Turn Navigation
- **Native Turn-by-Turn Routing**: Keeps users inside the app with no third-party redirection.
- **Real Road Routes (OSRM)**: Automatically queries the Open Source Routing Machine API to plot road-following navigation polylines, with a straight-line fallback for offline scenarios.
- **High-Contrast Route Styling**: Dual-layer polyline with dark outer casing and neon cyan routing fill.
- **Live Arrival Countdown Widget**: Real-time ticking `MM:SS` timer badge showing the remaining buffer.
- **Automated Geofencing (≤ 60m)**: Polls location every 20 seconds; automatically switches status to "Arrived" when within 60 meters of the parking coordinates.
- **Manual Arrival & In-Progress Tracking**: Provides an "I've Arrived" override and tracks parking duration live once inside the lot.

### 8. 💳 Slot Arrival Timing & UPI-Only Payment Interface
- **Automatic Start & End Time Tracking**:
  - **Start Time (Entry)**: Recorded the moment the vehicle reaches the parking slot (detected automatically via 60m GPS geofencing or confirmed via the *"I've Reached Parking Slot"* action).
  - **Live Elapsed Stopwatch**: Displays live ticking parking duration (`HH:MM:SS`) and dynamic fee estimates.
  - **End Time (Exit)**: Calculated precisely when the user takes the vehicle out of the parking slot (*"Take Vehicle Out & Pay"*).
  - Total duration = $\text{End Time} - \text{Start Time}$.
  - Parking cost pro-rated by hourly rate, with a baseline minimum fee of `₹5.00` (matching the user reference image: `Pay ₹ 5`).
- **Make Payment Interface (Reference Image 1)**:
  - **Electric Blue Header**: Branded `#0066FF` top bar with circular back button and *"Make Payment"* title.
  - **Car Parked Time Card**: High-contrast white card showcasing route-style timing:
    $$\text{Start Time} \longrightarrow \text{End Time} \quad (\text{e.g. } 05:15\text{ PM} \rightarrow 05:45\text{ PM})$$
    with total duration badge (`30 mins parked`), parking spot name, and allotted slot (`Slot A-12`).
  - **Dynamic Amount & Review Dropdown**: Displays `Pay ₹ 5` / `Pay ₹ X` with an expandable `Review ∨` breakdown itemizing spot rate, entry/exit timestamps, base parking fees, taxes, and net payable.
  - **Exclusive Payment Method (UPI Only)**: As per requirements, all non-UPI methods are omitted. Displays an authentic UPI card with the official tricolor emblem and subtitle (*Google Pay, PhonePe, Paytm, BHIM, WhatsApp*).
- **"Open with" UPI Intent Sheet (Reference Image 2)**:
  - Authentic dark bottom sheet (`#1E1F24`) featuring **"Open with"** title, info button, and **Personal / Work** tabs.
  - Interactive grid of UPI applications: **Samsung Wallet**, **super.money**, **GPay**, **WhatsApp**, **PhonePe**, and **Paytm**.
  - Action footer featuring **"Just once"** and **"Always"** buttons.
- **UPI PIN Verification & Receipt Flow**:
  - Simulated 4-digit UPI PIN keypad with masked entry and NPCI certified security badge.
  - Live authorization sequence generating an instant official receipt with UPI transaction reference, entry/exit logs, and 1-tap download.

### 9. 📑 My Bookings Management
- **Active Booking Tile**: Highlights current reservation or in-progress parking session with live countdown and one-tap resumption of navigation or checkout.
- **Booking History**: Chronological listing of past sessions with timestamps and spot details.
- **Empty States**: Custom illustrations and guidance when no bookings are active.

### 10. 📈 Parking History & Analytics
- **Summary Metrics**: Overview cards displaying **Total Trips** (`28`), **Total Spent** (`₹1,240`), and **Hours Parked** (`84h`).
- **Date Range Filters**: Filter by *All*, *This Week*, *This Month*, and *Last Month*.
- **Expandable Session Cards**: Detailed view of booking IDs, timestamps, slot names, durations, and receipt download option.

### 11. 💰 Digital Wallet & Transactions
- **Balance Card**: Cyan gradient card with dynamic balance updates.
- **Quick Top-Up**: Preset top-up chips (`+₹100`, `+₹200`, `+₹500`) or custom amount input.
- **Transaction Ledger**: Historical ledger color-coded for debits, recharges, and booking refunds.

### 12. 🎁 Offers, Deals & Rewards
- **Coupons Tab**: Promo codes (`PARK30`, `WEEKEND25`) with one-tap copy to clipboard and confirmation toast.
- **Deals Tab**: Discounted monthly parking passes and bundles.
- **Rewards Program**: Tiered loyalty program showing points balance (`240 pts`) and progress through *Bronze*, *Silver*, *Gold*, and *Platinum* tiers.

### 13. 🔔 Notifications Center
- Real-time notifications for booking confirmations, slot assignments, payment receipts, and session updates.
- Unread status indicators with single-tap **"Mark all as read"**.
- Swipe-to-dismiss gesture for deleting individual notifications.

### 14. 👤 Profile & System Settings
- **User Profile**: Header showing user name, initials avatar, and registered phone number.
- **App Preferences**:
  - **Push Notifications**: Instant toggle for alerts and reminders.
  - **Dark Mode**: System-wide dark/light theme toggle, persisted across app restarts.
  - **Distance Units**: Select between **Kilometers (km)** and **Miles (mi)**.
  - **Language Selector**: Choose between **English**, **Hindi**, **Tamil**, **Telugu**, and **Kannada**.
- **Data & Storage**: One-tap **Clear Cache** tool that purges temporary image caches and local data buffers.
- **Support & Legal**:
  - Interactive **Help Center** modal with searchable FAQs and customer support contact.
  - In-app **Privacy Policy** viewer.
  - In-app **Terms of Service** viewer.
  - Interactive 5-star **Rate the App** dialog.
  - **About Dialog**: Dynamic build and version information via `package_info_plus`.
- **Account Actions**:
  - Safe **Log Out** with dialog confirmation.
  - Two-factor **Delete Account** with safety verification (requires typing `"DELETE"`).

---

## 🏗️ Project Architecture & File Structure

```
lib/
├── main.dart                      # App entry point, ThemeMode binding, System UI setup
├── models/
│   ├── app_state.dart             # Core ChangeNotifier (Auth, Booking engine, Geofence, Preferences)
│   └── parking_models.dart        # ParkingSpot, Booking models, lifecycle enums, mock data
├── screens/
│   ├── auth_screen.dart           # Phone number auth & 6-digit OTP verification
│   ├── dashboard_screen.dart      # Home dashboard, search bar, carousel, quick services
│   ├── find_parking_screen.dart   # Interactive OpenStreetMap, search, filters, booking sheet
│   ├── main_shell.dart            # Custom curved dock navigation shell with center radar button
│   ├── my_bookings_screen.dart    # Active & past bookings manager
│   ├── navigation_screen.dart     # Turn-by-turn routing (OSRM), arrival countdown, geofence
│   ├── notifications_screen.dart  # Notification center with dismissible cards
│   ├── offers_screen.dart         # Promo coupons, pass deals, and loyalty rewards
│   ├── parking_history_screen.dart# Historical trip stats, expandable receipts, date filters
│   ├── payment_screen.dart        # Actual duration billing, itemized invoice, Wallet/UPI payment
│   ├── profile_screen.dart        # User profile, categorized menu, logout
│   ├── profile_setup_screen.dart  # First-time onboarding screen
│   ├── settings_screen.dart       # Preferences (Dark mode, Language, Units, Cache, Legal, Account)
│   ├── splash_screen.dart         # 5-phase cinematic logo draw animation & location pre-fetch
│   └── wallet_screen.dart         # Wallet balance, top-up modal, transaction ledger
├── theme/
│   └── app_theme.dart             # Complete Light & Dark themes, color tokens, AppType typography system
└── widgets/
    └── arrival_countdown.dart     # Live 30-minute ticking arrival window countdown widget
```

---

## 🎨 Design System & Styling Tokens

| Token | Light Mode Value | Dark Mode Value | Usage |
|:---|:---|:---|:---|
| **Accent Primary** | `#25D9E6` (Cyan) | `#25D9E6` | Primary action buttons, active indicators |
| **Accent Dark** | `#18BFD1` | `#18BFD1` | Header icons, strong contrast text |
| **Accent Light** | `#63F3FF` | `#63F3FF` | Glows, avatar rings, polyline highlights |
| **Background** | `#F6FAFB` | `#0F1720` (Navy Slate) | Main scaffold background |
| **Card Surface** | `#FFFFFF` | `#17212C` | Content containers, sheets, dialogs |
| **Borders** | `#E2EDF2` | `#243040` | Subtle component outlines |
| **Primary Text** | `#16232E` | `#F1F5F9` | Titles, bold headlines |
| **Secondary Text**| `#64748B` | `#94A3B8` | Subtitles, labels, descriptions |
| **Success / Green**| `#16C47F` | `#16C47F` | Available spots, completed bookings |
| **Warning / Amber**| `#FFB020` | `#FFB020` | Limited spot warnings, ratings |
| **Danger / Red** | `#E53935` | `#E53935` | Full spots, auto-cancel timer, delete |
| **Typography** | Plus Jakarta Sans | Plus Jakarta Sans | One family; tabular figures for prices and countdowns |

---

## 🔑 Demo Testing Credentials

| Phone Number | User State | Login Behavior | Verification Code |
|:---|:---|:---|:---|
| `9876543210` | Existing user | Direct Login (Dashboard) | Instant |
| `9123456789` | Existing user | Direct Login (Dashboard) | Instant |
| `6379474664` | Existing user | Direct Login (Dashboard) | Instant |
| *Any other 10-digit number* | New user | Onboarding Profile Setup | OTP: `123456` |

---

## 📦 Core Dependencies

```yaml
dependencies:
  flutter:
    sdk: flutter
  google_fonts: ^6.1.0        # Plus Jakarta Sans typography
  provider: ^6.1.1            # Reactive state management
  pinput: ^5.0.0              # Formatted OTP pin inputs
  uuid: ^4.2.2                # Unique identifier generation
  animations: ^2.0.11         # Material motion & transitions
  intl: ^0.19.0               # Currency, date, and time formatting
  image_picker: ^1.1.2        # Profile photo selection
  shared_preferences: ^2.5.5  # Local user & preference persistence
  flutter_map: ^8.3.1         # OpenStreetMap engine
  latlong2: ^0.10.1           # Geodetic coordinate types
  geolocator: ^14.0.3         # Live GPS positioning & geofence radius calculation
  permission_handler: ^12.0.3 # Runtime permission handling
  package_info_plus: ^10.2.0  # Dynamic app versioning in About dialog
```

---

## 🚀 Getting Started

### Prerequisites
- [Flutter SDK](https://docs.flutter.dev/get-started/install) (≥ 3.1.0, < 4.0.0)
- [Dart SDK](https://dart.dev/get-dart) (≥ 3.1.0)
- Android Studio, Xcode (macOS), or VS Code with Flutter extensions installed.

### Quick Setup & Launch

1. **Clone the repository**:
   ```bash
   git clone https://github.com/mariajenova-2005/ParkinToday.git
   cd ParkinToday
   ```

2. **Install dependencies**:
   ```bash
   flutter pub get
   ```

3. **Run on your target platform**:

   - **Automated Windows Script**:
     ```bat
     setup_and_run.bat
     ```

   - **Android Emulator / Device**:
     ```bash
     flutter run -d android
     ```

   - **iOS Simulator / Device**:
     ```bash
     flutter run -d ios
     ```

   - **Windows Desktop**:
     ```bash
     flutter run -d windows
     ```

   - **Web Browser (Chrome)**:
     ```bash
     flutter run -d chrome
     ```
