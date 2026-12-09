import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// One UPI app actually present on this device, as reported by the OS.
class UpiAppInfo {
  final String packageName;
  final String appName;

  /// Which hand-drawn mark to render for this app. Apps ParkinToday knows
  /// by sight (GPay, PhonePe, Paytm…) get their authentic mark; anything
  /// else — BHIM, Amazon Pay, a bank's own app, a regional PSP — falls back
  /// to a generated monogram tile so it never looks broken or unofficial.
  final String iconType;

  const UpiAppInfo({
    required this.packageName,
    required this.appName,
    required this.iconType,
  });
}

/// Finds the UPI-capable apps that are genuinely installed on this phone,
/// instead of showing a fixed, hard-coded roster.
///
/// On Android this asks the OS directly: `MainActivity.kt` resolves every
/// activity that can handle a `upi://pay` intent — the exact same query the
/// system uses to build its own "Open with" sheet — so a person who only
/// has GPay on their phone is only ever offered GPay. There is no bundled
/// master list to fall out of date, and nothing pretends an app is present
/// when it isn't: on desktop, web, or iOS (where this OS-level query does
/// not exist), [getInstalledApps] simply returns an empty list, and the
/// sheet explains that in place of guessing.
class UpiAppsService {
  UpiAppsService._();

  static const MethodChannel _channel = MethodChannel('com.parkintoday.app/upi');

  /// Package name -> the hand-drawn mark this app already has in the UI.
  static const Map<String, String> _knownIcons = {
    'com.google.android.apps.nbu.paisa.user': 'gpay',
    'com.phonepe.app': 'phonepe',
    'net.one97.paytm': 'paytm',
    'com.whatsapp': 'whatsapp',
    'com.samsung.android.spay': 'wallet',
    'com.samsung.android.spayfw': 'wallet',
    'money.super.app': 'super',
    'com.flipkart.rome': 'super',
  };

  /// Package name -> the friendly display name ParkinToday prefers, used
  /// whenever it's more legible than whatever label the OS reports (some
  /// manufacturers ship apps under their internal/legal name).
  static const Map<String, String> _friendlyNames = {
    'com.google.android.apps.nbu.paisa.user': 'GPay',
    'com.phonepe.app': 'PhonePe',
    'net.one97.paytm': 'Paytm',
    'com.whatsapp': 'WhatsApp',
    'com.samsung.android.spay': 'Samsung Wallet',
    'com.samsung.android.spayfw': 'Samsung Wallet',
    'money.super.app': 'super.money',
    'com.flipkart.rome': 'super.money',
    'in.org.npci.upiapp': 'BHIM',
    'in.amazon.mShop.android.shopping': 'Amazon Pay',
    'com.dreamplug.androidapp': 'CRED',
    'com.axis.mobile': 'Axis Pay',
    'com.icicibank.pockets': 'iMobile Pay',
  };

  /// Returns every UPI-capable app currently installed, in the order the
  /// OS resolved them (which mirrors Android's own resolver ranking).
  /// Never throws — any platform-channel failure just yields an empty list
  /// so the sheet can fall back to its "none detected" state.
  static Future<List<UpiAppInfo>> getInstalledApps() async {
    if (kIsWeb || !(defaultTargetPlatform == TargetPlatform.android)) {
      return const [];
    }
    try {
      final raw = await _channel.invokeMethod<List<dynamic>>('getInstalledUpiApps');
      if (raw == null) return const [];
      final seen = <String>{};
      final apps = <UpiAppInfo>[];
      for (final entry in raw) {
        final map = Map<Object?, Object?>.from(entry as Map);
        final pkg = (map['packageName'] as String?) ?? '';
        if (pkg.isEmpty || !seen.add(pkg)) continue;
        final osLabel = (map['appName'] as String?) ?? pkg;
        apps.add(UpiAppInfo(
          packageName: pkg,
          appName: _friendlyNames[pkg] ?? osLabel,
          iconType: _knownIcons[pkg] ?? 'generic',
        ));
      }
      return apps;
    } on PlatformException {
      return const [];
    } on MissingPluginException {
      return const [];
    }
  }
}
