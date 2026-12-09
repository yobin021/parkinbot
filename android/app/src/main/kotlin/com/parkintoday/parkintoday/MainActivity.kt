package com.parkintoday.parkintoday

import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

/// Adds one platform channel to the stock Flutter activity: a way to ask
/// Android which UPI-capable apps are actually installed on this device,
/// so the "Open with" payment sheet can offer only real, present apps
/// instead of a fixed hard-coded list.
class MainActivity : FlutterActivity() {

    private val upiChannel = "com.parkintoday.app/upi"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, upiChannel)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "getInstalledUpiApps" -> result.success(installedUpiApps())
                    else -> result.notImplemented()
                }
            }
    }

    /// Resolves every activity on the device that declares it can handle a
    /// `upi://pay` intent — this is the exact query the OS itself runs to
    /// build its native app-chooser sheet, so the result matches whatever
    /// UPI apps the person genuinely has installed. Requires the
    /// <queries> entry for the "upi" scheme declared in AndroidManifest.xml
    /// (Android 11+ package-visibility rules hide the result otherwise).
    private fun installedUpiApps(): List<Map<String, String>> {
        val pm = packageManager
        val probeIntent = Intent(Intent.ACTION_VIEW, Uri.parse("upi://pay"))

        val resolved = try {
            pm.queryIntentActivities(probeIntent, PackageManager.MATCH_DEFAULT_ONLY)
        } catch (e: Exception) {
            emptyList()
        }

        val seen = LinkedHashSet<String>()
        val apps = mutableListOf<Map<String, String>>()

        for (info in resolved) {
            val activityInfo = info.activityInfo ?: continue
            val packageName = activityInfo.packageName ?: continue
            if (!seen.add(packageName)) continue

            val label = try {
                info.loadLabel(pm)?.toString()?.takeIf { it.isNotBlank() } ?: packageName
            } catch (e: Exception) {
                packageName
            }

            apps.add(mapOf("packageName" to packageName, "appName" to label))
        }

        return apps
    }
}
