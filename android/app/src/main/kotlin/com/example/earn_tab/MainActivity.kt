package com.example.earn_tab

import android.content.Intent
import android.os.Build
import android.os.Bundle
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val CHANNEL = "com.example.earn_tab/notifications"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "rescheduleNotifications" -> {
                    // Flutter tarafındaki notification servislerini tetikle
                    result.success(true)
                }
                "startShiftService" -> {
                    val intent = Intent(this, ShiftForegroundService::class.java).apply {
                        action = ShiftForegroundService.START_SERVICE
                        putExtra("startTimeMillis", call.argument<Long>("startTimeMillis"))
                        putExtra("hourlyRate", call.argument<Double>("hourlyRate"))
                        putExtra("isTr", call.argument<Boolean>("isTr"))
                        putExtra("currencySymbol", call.argument<String>("currencySymbol"))
                    }
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                        startForegroundService(intent)
                    } else {
                        startService(intent)
                    }
                    result.success(true)
                }
                "stopShiftService" -> {
                    val intent = Intent(this, ShiftForegroundService::class.java).apply {
                        action = ShiftForegroundService.STOP_SERVICE
                    }
                    startService(intent)
                    result.success(true)
                }
                "checkExactAlarmPermission" -> {
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                        val alarmManager = getSystemService(android.app.AlarmManager::class.java)
                        result.success(alarmManager.canScheduleExactAlarms())
                    } else {
                        result.success(true)
                    }
                }
                else -> {
                    result.notImplemented()
                }
            }
        }
    }
}
