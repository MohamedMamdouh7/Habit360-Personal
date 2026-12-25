package com.personal.habittracker.my_habit_tracker

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.Context
import android.content.Intent
import android.widget.RemoteViews

class HabitWidgetProvider : AppWidgetProvider() {
    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray
    ) {
        updateAll(context, appWidgetManager, appWidgetIds)
    }

    companion object {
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

            val launchIntent = Intent(context, MainActivity::class.java).apply {
                flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
            }
            val pendingIntent = PendingIntent.getActivity(
                context,
                0,
                launchIntent,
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
                appWidgetManager.updateAppWidget(id, views)
            }
        }
    }
}
