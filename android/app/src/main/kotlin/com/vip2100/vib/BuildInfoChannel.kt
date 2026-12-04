package com.vip2100.vib

import android.content.Context
import android.os.Build
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel

object BuildInfoChannel {
    fun install(context: Context, messenger: BinaryMessenger) {
        MethodChannel(messenger, "app/build_info").setMethodCallHandler { call, result ->
            if (call.method != "read") { result.notImplemented(); return@setMethodCallHandler }
            try {
                @Suppress("DEPRECATION")
                val info = context.packageManager.getPackageInfo(context.packageName, 0)
                @Suppress("DEPRECATION")
                val code = if (Build.VERSION.SDK_INT >= 28) info.longVersionCode else info.versionCode.toLong()
                result.success(mapOf("version" to info.versionName, "build" to code.toString()))
            } catch (_: Exception) { result.error("BUILD_UNAVAILABLE", "Package metadata unavailable", null) }
        }
    }
}
