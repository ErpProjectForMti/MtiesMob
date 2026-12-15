package com.mti.holding

import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.Intent
import android.content.SharedPreferences
import android.net.Uri
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetBackgroundIntent
import es.antonborri.home_widget.HomeWidgetLaunchIntent
import es.antonborri.home_widget.HomeWidgetProvider

class MtiTasksWidgetProvider : HomeWidgetProvider() {
    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences
    ) {
        appWidgetIds.forEach { widgetId ->
            val views = RemoteViews(context.packageName, R.layout.mti_tasks_widget).apply {
                val activeCount = widgetData.getInt("tasks_active_count", 0)
                val urgentCount = widgetData.getInt("tasks_urgent_count", 0)
                val badgeText = if (urgentCount > 0) "$activeCount نشطة • $urgentCount عاجل" else "$activeCount نشطة"

                setTextViewText(R.id.tasks_count_badge, badgeText)

                // Bind scrollable RemoteViewsService ListView for ALL tasks
                val serviceIntent = Intent(context, MtiTasksWidgetService::class.java).apply {
                    putExtra(AppWidgetManager.EXTRA_APPWIDGET_ID, widgetId)
                    data = Uri.parse(toUri(Intent.URI_INTENT_SCHEME))
                }
                setRemoteAdapter(R.id.tasks_list_view, serviceIntent)
                setEmptyView(R.id.tasks_list_view, R.id.tasks_empty_view)

                val openTasks = HomeWidgetLaunchIntent.getActivity(
                    context, MainActivity::class.java, Uri.parse("mties://open?tab=6")
                )
                setOnClickPendingIntent(R.id.tasks_widget_header, openTasks)
                setOnClickPendingIntent(R.id.tasks_empty_view, openTasks)
                setPendingIntentTemplate(R.id.tasks_list_view, openTasks)

                val refreshIntent = HomeWidgetBackgroundIntent.getBroadcast(
                    context, Uri.parse("mties://refresh?source=tasks")
                )
                setOnClickPendingIntent(R.id.tasks_refresh_btn, refreshIntent)
            }
            appWidgetManager.updateAppWidget(widgetId, views)
            appWidgetManager.notifyAppWidgetViewDataChanged(widgetId, R.id.tasks_list_view)
        }
    }
}
