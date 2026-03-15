package com.focuslock

import android.accessibilityservice.AccessibilityService
import android.content.Context
import android.content.SharedPreferences
import android.util.Log
import android.view.accessibility.AccessibilityEvent
import org.json.JSONArray
import org.json.JSONException

class AppLockAccessibilityService : AccessibilityService() {

    companion object {
        private const val TAG = "FocusLockService"
        private const val PREFS_NAME = "FlutterSharedPreferences"
        private const val KEY_SESSION_ACTIVE = "flutter.session_active"
        private const val KEY_WHITELIST = "flutter.whitelist_packages"
        private const val KEY_SESSION_END_TIME = "flutter.session_end_time"

        // Packages that are ALWAYS allowed regardless of lock state
        private val ALWAYS_ALLOWED_PACKAGES = setOf(
            "com.tencent.mm",                    // WeChat (needed for punishment transfer)
            "com.android.phone",                  // Phone app
            "com.android.dialer",                 // Dialer
            "com.google.android.dialer",          // Google Dialer
            "com.samsung.android.incallui",       // Samsung call UI
            "com.focuslock",                      // Self
            "com.android.systemui",               // System UI
            "com.android.launcher",               // Launcher
            "com.android.launcher2",
            "com.android.launcher3",
            "com.google.android.apps.nexuslauncher",
            "com.sec.android.app.launcher",       // Samsung launcher
            "com.miui.home",                      // MIUI Launcher
            "com.huawei.android.launcher",        // Huawei Launcher
            "com.oppo.launcher",                  // OPPO Launcher
            "com.vivo.launcher",                  // Vivo Launcher
            "com.oneplus.launcher",               // OnePlus Launcher
            "com.android.settings",              // Settings (for accessibility)
            "com.android.inputmethod.latin",      // Keyboard
            "com.sohu.inputmethod.sogou",         // Sogou keyboard
            "com.baidu.input",                    // Baidu keyboard
            "com.iflytek.inputmethod"             // iFlytek keyboard
        )

        // System package prefixes that are always allowed
        private val ALWAYS_ALLOWED_PREFIXES = listOf(
            "com.android.systemui",
            "com.android.settings",
            "com.android.packageinstaller"
        )
    }

    private lateinit var prefs: SharedPreferences
    private var lastBlockedPackage: String? = null
    private var lastBlockTime: Long = 0

    override fun onServiceConnected() {
        super.onServiceConnected()
        prefs = getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        Log.i(TAG, "FocusLock Accessibility Service connected")
    }

    override fun onAccessibilityEvent(event: AccessibilityEvent?) {
        if (event == null) return

        // Only handle window state changes
        if (event.eventType != AccessibilityEvent.TYPE_WINDOW_STATE_CHANGED) return

        val packageName = event.packageName?.toString() ?: return
        if (packageName.isBlank()) return

        // Check if session is active
        if (!isSessionActive()) return

        // Check if session has expired
        val endTime = prefs.getLong(KEY_SESSION_END_TIME, 0L)
        if (endTime > 0 && System.currentTimeMillis() > endTime) {
            // Session expired, auto-clear
            clearSession()
            Log.i(TAG, "Session auto-expired")
            return
        }

        // Check if this package should be blocked
        if (shouldBlockPackage(packageName)) {
            // Debounce: don't block same package within 500ms
            val now = System.currentTimeMillis()
            if (packageName == lastBlockedPackage && now - lastBlockTime < 500) return

            lastBlockedPackage = packageName
            lastBlockTime = now

            Log.i(TAG, "Blocking package: $packageName - going home")
            performGlobalAction(GLOBAL_ACTION_HOME)
        }
    }

    private fun isSessionActive(): Boolean {
        return prefs.getBoolean(KEY_SESSION_ACTIVE, false)
    }

    private fun clearSession() {
        prefs.edit()
            .putBoolean(KEY_SESSION_ACTIVE, false)
            .apply()
    }

    private fun shouldBlockPackage(packageName: String): Boolean {
        // Always allow certain packages
        if (ALWAYS_ALLOWED_PACKAGES.contains(packageName)) return false

        // Allow system packages by prefix
        for (prefix in ALWAYS_ALLOWED_PREFIXES) {
            if (packageName.startsWith(prefix)) return false
        }

        // Allow self
        if (packageName == this.packageName) return false

        // Get whitelist from SharedPreferences
        val whitelistJson = prefs.getString(KEY_WHITELIST, "[]") ?: "[]"
        val whitelist = parseJsonArray(whitelistJson)

        // If package is in whitelist, allow it
        if (whitelist.contains(packageName)) return false

        // Block everything else
        return true
    }

    private fun parseJsonArray(json: String): Set<String> {
        return try {
            val jsonArray = JSONArray(json)
            val set = mutableSetOf<String>()
            for (i in 0 until jsonArray.length()) {
                set.add(jsonArray.getString(i))
            }
            set
        } catch (e: JSONException) {
            Log.e(TAG, "Failed to parse whitelist JSON: $json", e)
            emptySet()
        }
    }

    override fun onInterrupt() {
        Log.i(TAG, "FocusLock Accessibility Service interrupted")
    }

    override fun onDestroy() {
        super.onDestroy()
        Log.i(TAG, "FocusLock Accessibility Service destroyed")
    }
}
