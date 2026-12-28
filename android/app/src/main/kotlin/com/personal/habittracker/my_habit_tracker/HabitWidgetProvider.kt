package com.personal.habittracker.my_habit_tracker

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.view.View
import android.widget.RemoteViews

class HabitWidgetProvider : AppWidgetProvider() {
    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray
    ) {
        updateAll(context, appWidgetManager, appWidgetIds)
    }

    override fun onReceive(context: Context, intent: Intent) {
        super.onReceive(context, intent)
        if (intent.action == ACTION_COMPLETE_TOP) {
            try {
                val prefs = context.getSharedPreferences("habit_widget_prefs", Context.MODE_PRIVATE)
                val habitId = prefs.getString("topHabitId", "") ?: ""
                if (habitId.isNotEmpty()) {
                    val existing = prefs.getString("completedQueue", "") ?: ""
                    val updatedQueue = if (existing.isEmpty()) habitId else "$existing,$habitId"
                    val done = prefs.getInt("doneCount", 0) + 1
                    val total = prefs.getInt("totalCount", 0)
                    val remainingLines = (prefs.getString("pending", "") ?: "")
                        .lines()
                        .drop(1)
                        .joinToString("\n")
                    prefs.edit()
                        .putString("completedQueue", updatedQueue)
                        .putInt("doneCount", done.coerceAtMost(total))
                        .putString("pending", remainingLines)
                        .putString("topHabitId", "")
                        .putString("topHabitTitle", "")
                        .apply()
                }
                val manager = AppWidgetManager.getInstance(context)
                val ids = manager.getAppWidgetIds(
                    ComponentName(context, HabitWidgetProvider::class.java)
                )
                updateAll(context, manager, ids)
            } catch (_: Exception) {}
        }
    }

    companion object {
        const val ACTION_COMPLETE_TOP = "com.personal.habittracker.ACTION_COMPLETE_TOP"

        fun updateAll(
            context: Context,
            appWidgetManager: AppWidgetManager,
            appWidgetIds: IntArray
        ) {
            val prefs = context.getSharedPreferences("habit_widget_prefs", Context.MODE_PRIVATE)
            val title = prefs.getString("title", "عاداتي اليوم") ?: "عاداتي اليوم"
            val subtitle = prefs.getString("subtitle", "افتح التطبيق للبدء") ?: ""
            val done = prefs.getInt("doneCount", 0)
            val total = prefs.getInt("totalCount", 0)
            val pending = prefs.getString("pending", "") ?: ""
            val topHabitId = prefs.getString("topHabitId", "") ?: ""
            val topHabitTitle = prefs.getString("topHabitTitle", "") ?: ""

            val launchIntent = Intent(context, MainActivity::class.java).apply {
                flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
            }
            val pendingIntent = PendingIntent.getActivity(
                context,
                0,
                launchIntent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )

            val completeIntent = Intent(context, HabitWidgetProvider::class.java).apply {
                action = ACTION_COMPLETE_TOP
            }
            val completePendingIntent = PendingIntent.getBroadcast(
                context,
                1,
                completeIntent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )

            for (id in appWidgetIds) {
                val views = RemoteViews(context.packageName, R.layout.habit_widget)
                views.setTextViewText(R.id.widget_title, title)
                views.setTextViewText(R.id.widget_subtitle, subtitle)
                views.setTextViewText(R.id.widget_ratio, "$done/$total")
                views.setTextViewText(
                    R.id.widget_pending,
                    if (pending.isNotEmpty()) pending else "✓"
                )
                views.setOnClickPendingIntent(R.id.widget_root, pendingIntent)

                if (topHabitId.isNotEmpty()) {
                    views.setViewVisibility(R.id.widget_complete_btn, View.VISIBLE)
                    views.setTextViewText(
                        R.id.widget_complete_btn,
                        if (topHabitTitle.isNotEmpty()) "تم ✓ $topHabitTitle" else "تم ✓"
                    )
                    views.setOnClickPendingIntent(R.id.widget_complete_btn, completePendingIntent)
                } else {
                    views.setViewVisibility(R.id.widget_complete_btn, View.GONE)
                }

                appWidgetManager.updateAppWidget(id, views)
            }
        }
    }
}
