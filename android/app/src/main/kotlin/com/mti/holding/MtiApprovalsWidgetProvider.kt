package com.mti.holding

import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.SharedPreferences
import android.net.Uri
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetBackgroundIntent
import es.antonborri.home_widget.HomeWidgetLaunchIntent
import es.antonborri.home_widget.HomeWidgetProvider

class MtiApprovalsWidgetProvider : HomeWidgetProvider() {
    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences
    ) {
        appWidgetIds.forEach { widgetId ->
            val views = RemoteViews(context.packageName, R.layout.mti_approvals_widget).apply {
                val reports = widgetData.getInt("app_reports", 0)
                val docs = widgetData.getInt("app_docs", 0)
                val overtime = widgetData.getInt("app_overtime", 0)
                val expenses = widgetData.getInt("app_expenses", 0)
                val total = reports + docs + overtime + expenses

                setTextViewText(R.id.app_reports_count, reports.toString())
                setTextViewText(R.id.app_docs_count, docs.toString())
                setTextViewText(R.id.app_overtime_count, overtime.toString())
                setTextViewText(R.id.app_expenses_count, expenses.toString())
                setTextViewText(R.id.app_total_badge, "$total معلق")

                val openApprovals = HomeWidgetLaunchIntent.getActivity(
                    context, MainActivity::class.java, Uri.parse("mties://open?tab=2")
                )
                setOnClickPendingIntent(R.id.approvals_widget_root, openApprovals)

                val refreshIntent = HomeWidgetBackgroundIntent.getBroadcast(
                    context, Uri.parse("mties://refresh?source=approvals")
                )
                setOnClickPendingIntent(R.id.app_refresh_btn, refreshIntent)
            }
            appWidgetManager.updateAppWidget(widgetId, views)
        }
    }
}
