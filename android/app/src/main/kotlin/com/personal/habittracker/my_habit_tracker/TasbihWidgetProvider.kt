package com.personal.habittracker.my_habit_tracker

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.widget.RemoteViews
import org.json.JSONObject

class TasbihWidgetProvider : AppWidgetProvider() {
    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray
    ) {
        updateAll(context, appWidgetManager, appWidgetIds)
    }

    override fun onReceive(context: Context, intent: Intent) {
        super.onReceive(context, intent)
        if (intent.action == ACTION_TASBIH_TAP) {
            try {
                val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
                val habitId = prefs.getString("habitId", "") ?: ""
                if (habitId.isNotEmpty()) {
                    val remaining = prefs.getInt("remaining", 0)
                    val target = prefs.getInt("target", 0)
                    val queueRaw = prefs.getString("tapQueue", "{}") ?: "{}"
                    val queue = try {
                        JSONObject(queueRaw)
                    } catch (_: Exception) {
                        JSONObject()
                    }
                    queue.put(habitId, queue.optInt(habitId, 0) + 1)
                    val nextRemaining = if (remaining > 0) remaining - 1 else 0
                    prefs.edit()
                        .putString("tapQueue", queue.toString())
                        .putInt("remaining", nextRemaining.coerceAtLeast(0))
                        .putInt("target", target)
                        .apply()
                }
                val manager = AppWidgetManager.getInstance(context)
                val ids = manager.getAppWidgetIds(
                    ComponentName(context, TasbihWidgetProvider::class.java)
                )
                updateAll(context, manager, ids)
            } catch (_: Exception) {}
        }
    }

    companion object {
        const val PREFS_NAME = "tasbih_widget_prefs"
        const val ACTION_TASBIH_TAP = "com.personal.habittracker.ACTION_TASBIH_TAP"

        fun updateAll(
            context: Context,
            appWidgetManager: AppWidgetManager,
            appWidgetIds: IntArray
        ) {
            val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            val habitId = prefs.getString("habitId", "") ?: ""
            val title = prefs.getString("title", "تسبيح سريع") ?: "تسبيح سريع"
            val dhikr = prefs.getString("dhikr", "سبحان الله وبحمده") ?: "سبحان الله وبحمده"
            val remaining = prefs.getInt("remaining", 0)
            val target = prefs.getInt("target", 0)

            val launchIntent = Intent(context, MainActivity::class.java).apply {
                flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
            }
            val launchPendingIntent = PendingIntent.getActivity(
                context,
                10,
                launchIntent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )

            val tapIntent = Intent(context, TasbihWidgetProvider::class.java).apply {
                action = ACTION_TASBIH_TAP
            }
            val tapPendingIntent = PendingIntent.getBroadcast(
                context,
                11,
                tapIntent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )

            for (id in appWidgetIds) {
                val views = RemoteViews(context.packageName, R.layout.tasbih_widget)
                views.setTextViewText(R.id.tasbih_title, title)
                views.setTextViewText(
                    R.id.tasbih_dhikr,
                    if (dhikr.isNotBlank()) dhikr else title
                )
                views.setTextViewText(
                    R.id.tasbih_count,
                    if (target > 0) "$remaining" else "0"
                )
                views.setTextViewText(
                    R.id.tasbih_btn,
                    if (habitId.isEmpty()) "افتح التطبيق"
                    else if (remaining == 0 && target > 0) "تم ✓ (+1)"
                    else "سبّح  +1"
                )
                views.setOnClickPendingIntent(R.id.tasbih_root, launchPendingIntent)
                views.setOnClickPendingIntent(
                    R.id.tasbih_btn,
                    if (habitId.isNotEmpty()) tapPendingIntent else launchPendingIntent
                )
                appWidgetManager.updateAppWidget(id, views)
            }
        }
    }
}
