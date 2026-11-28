package com.doomsblocker.app

import android.app.admin.DeviceAdminReceiver
import android.content.Context
import android.content.Intent

/**
 * Device Admin receiver used exclusively for Kids Mode Uninstall Protection.
 * While active, Android prevents uninstalling DoomsBlocker without Parent PIN deactivation.
 */
class DoomsDeviceAdminReceiver : DeviceAdminReceiver() {
    override fun onDisableRequested(context: Context, intent: Intent): CharSequence {
        return "Kids Mode Uninstall Protection is active. Please disable it inside DoomsBlocker using your 4-digit Parent PIN."
    }
}
