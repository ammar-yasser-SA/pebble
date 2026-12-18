package com.happits.happits

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.widget.RemoteViews

class HappitsWidgetProvider : AppWidgetProvider() {

    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray
    ) {
        for (appWidgetId in appWidgetIds) {
            updateAppWidget(context, appWidgetManager, appWidgetId)
        }
    }

    companion object {
        fun refreshAll(context: Context) {
            val manager = AppWidgetManager.getInstance(context)
            val component = ComponentName(context, HappitsWidgetProvider::class.java)
            val ids = manager.getAppWidgetIds(component)
            if (ids.isEmpty()) return
            for (id in ids) {
                updateAppWidget(context, manager, id)
            }
        }

        private fun updateAppWidget(
            context: Context,
            appWidgetManager: AppWidgetManager,
            appWidgetId: Int
        ) {
            val prefs = context.getSharedPreferences(
                MainActivity.WIDGET_PREFS,
                Context.MODE_PRIVATE
            )
            val hasData = prefs.getBoolean("hasData", false)
            val completed = prefs.getInt("completedCount", 0)
            val total = prefs.getInt("totalCount", 0)
            val percent = prefs.getInt("percent", 0)
            val rawNext = prefs.getString("nextHabits", "") ?: ""
            val nextList = rawNext.split("\n").filter { it.isNotBlank() }

            val views = RemoteViews(context.packageName, R.layout.happits_widget)

            if (!hasData) {
                views.setTextViewText(R.id.widget_summary, "Sign in to sync")
                views.setTextViewText(R.id.widget_percent, "")
                views.setProgressBar(R.id.widget_progress, 100, 0, false)
                views.setTextViewText(
                    R.id.widget_habits,
                    "Open Happits. to view today's habits"
                )
            } else {
                val summary = when {
                    total == 0 -> "No habits today"
                    completed == total -> "All $total done"
                    else -> "$completed of $total done"
                }
                views.setTextViewText(R.id.widget_summary, summary)
                views.setTextViewText(R.id.widget_percent, "$percent%")
                views.setProgressBar(R.id.widget_progress, 100, percent.coerceIn(0, 100), false)

                val body = when {
                    total == 0 -> "Tap + to add your first habit"
                    nextList.isEmpty() -> "Every scheduled habit is complete"
                    else -> nextList.joinToString("\n") { "• $it" }
                }
                views.setTextViewText(R.id.widget_habits, body)
            }

            // Tap card -> open Happits. Today
            val openIntent = Intent(context, MainActivity::class.java).apply {
                flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
            }
            val openPending = PendingIntent.getActivity(
                context,
                0,
                openIntent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )
            views.setOnClickPendingIntent(R.id.widget_root, openPending)

            // Tap + button -> open Happits. straight to New habit sheet
            val addIntent = Intent(context, MainActivity::class.java).apply {
                flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
                putExtra(MainActivity.EXTRA_WIDGET_ACTION, "new_habit")
            }
            val addPending = PendingIntent.getActivity(
                context,
                1,
                addIntent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )
            views.setOnClickPendingIntent(R.id.widget_add_btn, addPending)

            appWidgetManager.updateAppWidget(appWidgetId, views)
        }
    }
}
