package com.focuslock

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.os.Build
import android.util.Log

class BootReceiver : BroadcastReceiver() {

    companion object {
        private const val TAG = "FocusLockBoot"
        private const val PREFS_NAME = "FlutterSharedPreferences"
        private const val KEY_SESSION_ACTIVE = "flutter.session_active"
        private const val KEY_SESSION_END_TIME = "flutter.session_end_time"
    }

    override fun onReceive(context: Context, intent: Intent) {
        val action = intent.action
        if (action != Intent.ACTION_BOOT_COMPLETED &&
            action != Intent.ACTION_MY_PACKAGE_REPLACED) return

        Log.i(TAG, "Boot completed / package replaced, checking session state")

        val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        val sessionActive = prefs.getBoolean(KEY_SESSION_ACTIVE, false)
        val endTime = prefs.getLong(KEY_SESSION_END_TIME, 0L)

        if (sessionActive && endTime > System.currentTimeMillis()) {
            // Session still active after reboot, restart foreground service
            Log.i(TAG, "Restoring active session after boot")
            val serviceIntent = Intent(context, SessionForegroundService::class.java).apply {
                putExtra("endTime", endTime)
            }
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                context.startForegroundService(serviceIntent)
            } else {
                context.startService(serviceIntent)
            }
        } else if (sessionActive) {
            // Session expired during reboot, clear it
            prefs.edit().putBoolean(KEY_SESSION_ACTIVE, false).apply()
            Log.i(TAG, "Session expired during reboot, cleared")
        }
    }
}
