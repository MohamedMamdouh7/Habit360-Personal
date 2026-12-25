package com.personal.habittracker.my_habit_tracker

import android.appwidget.AppWidgetManager
import android.content.ComponentName
import android.content.Context
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterFragmentActivity() {
    private val widgetChannel = "com.personal.habittracker/widget"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, widgetChannel)
            .setMethodCallHandler { call, result ->
                if (call.method == "updateWidget") {
                    val prefs = getSharedPreferences("habit_widget_prefs", Context.MODE_PRIVATE)
                    prefs.edit()
                        .putString("title", call.argument<String>("title") ?: "عاداتي اليوم")
                        .putString("subtitle", call.argument<String>("subtitle") ?: "0 / 0")
                        .putInt("doneCount", call.argument<Int>("doneCount") ?: 0)
                        .putInt("totalCount", call.argument<Int>("totalCount") ?: 0)
                        .putString("pending", call.argument<String>("pending") ?: "")
                        .apply()

                    val manager = AppWidgetManager.getInstance(this)
                    val ids = manager.getAppWidgetIds(
                        ComponentName(this, HabitWidgetProvider::class.java)
                    )
                    HabitWidgetProvider.updateAll(this, manager, ids)
                    result.success(null)
                } else {
                    result.notImplemented()
                }
            }
    }
}
