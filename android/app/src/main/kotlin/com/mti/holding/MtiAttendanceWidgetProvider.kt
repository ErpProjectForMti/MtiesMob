package com.mti.holding

import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.SharedPreferences
import android.net.Uri
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetLaunchIntent
import es.antonborri.home_widget.HomeWidgetProvider

class MtiAttendanceWidgetProvider : HomeWidgetProvider() {
    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences
    ) {
        appWidgetIds.forEach { widgetId ->
            val views = RemoteViews(context.packageName, R.layout.mti_attendance_widget).apply {
                val isCheckedIn = widgetData.getBoolean("att_checked_in", false)
                val statusLine = widgetData.getString("att_status_line", "لم يتم تسجيل الحضور اليوم")
                    ?: "لم يتم تسجيل الحضور اليوم"
                val badge = widgetData.getString("att_badge", if (isCheckedIn) "حاضر" else "غير مسجل")
                    ?: "غير مسجل"

                setTextViewText(R.id.att_status_line, statusLine)
                setTextViewText(R.id.att_badge, badge)

                if (isCheckedIn) {
                    setTextViewText(R.id.att_action_btn, "تسجيل الانصراف الآن")
                    setInt(R.id.att_action_btn, "setBackgroundResource", R.drawable.widget_btn_accent)
                } else {
                    setTextViewText(R.id.att_action_btn, "تسجيل الحضور الآن")
                    setInt(R.id.att_action_btn, "setBackgroundResource", R.drawable.widget_btn_emerald)
                }

                // Deep-link clicks straight to exact MTI screens
                val openAttendance = HomeWidgetLaunchIntent.getActivity(
                    context, MainActivity::class.java, Uri.parse("mties://open?tab=17")
                )
                setOnClickPendingIntent(R.id.widget_root, openAttendance)
                setOnClickPendingIntent(R.id.att_action_btn, openAttendance)

                setOnClickPendingIntent(
                    R.id.btn_quick_report,
                    HomeWidgetLaunchIntent.getActivity(
                        context, MainActivity::class.java, Uri.parse("mties://open?action=create_report")
                    )
                )
                setOnClickPendingIntent(
                    R.id.btn_quick_expense,
                    HomeWidgetLaunchIntent.getActivity(
                        context, MainActivity::class.java, Uri.parse("mties://open?action=add_expense")
                    )
                )
                setOnClickPendingIntent(
                    R.id.btn_quick_tasks,
                    HomeWidgetLaunchIntent.getActivity(
                        context, MainActivity::class.java, Uri.parse("mties://open?tab=6")
                    )
                )
            }
            appWidgetManager.updateAppWidget(widgetId, views)
        }
    }
}
