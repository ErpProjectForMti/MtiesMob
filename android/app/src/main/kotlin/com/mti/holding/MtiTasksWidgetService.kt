package com.mti.holding

import android.content.Context
import android.content.Intent
import android.widget.RemoteViews
import android.widget.RemoteViewsService
import es.antonborri.home_widget.HomeWidgetPlugin
import org.json.JSONArray

class MtiTasksWidgetService : RemoteViewsService() {
    override fun onGetViewFactory(intent: Intent): RemoteViewsFactory {
        return MtiTasksRemoteViewsFactory(applicationContext)
    }
}

private data class WidgetTaskRow(
    val title: String,
    val subtitle: String,
    val prio: String,
    val prioKey: String
)

private class MtiTasksRemoteViewsFactory(
    private val context: Context
) : RemoteViewsService.RemoteViewsFactory {

    private var items: List<WidgetTaskRow> = emptyList()

    override fun onCreate() {
        loadItems()
    }

    override fun onDataSetChanged() {
        loadItems()
    }

    private fun loadItems() {
        try {
            val prefs = HomeWidgetPlugin.getData(context)
            val raw = prefs.getString("tasks_json", "[]") ?: "[]"
            val arr = JSONArray(raw)
            val list = mutableListOf<WidgetTaskRow>()
            for (i in 0 until arr.length()) {
                val obj = arr.optJSONObject(i) ?: continue
                val title = obj.optString("title", "مهمة ميدانية")
                val project = obj.optString("project", "")
                val status = obj.optString("status", "")
                val prio = obj.optString("prio", "متوسط")
                val prioKey = obj.optString("prioKey", "medium")
                val subtitle = listOf(project, status).filter { it.isNotBlank() }.joinToString(" • ")
                list.add(WidgetTaskRow(title, subtitle, prio, prioKey))
            }
            items = list
        } catch (_: Exception) {
            items = emptyList()
        }
    }

    override fun onDestroy() {
        items = emptyList()
    }

    override fun getCount(): Int = items.size

    override fun getViewAt(position: Int): RemoteViews {
        val views = RemoteViews(context.packageName, R.layout.mti_task_item)
        if (position < 0 || position >= items.size) return views
        val item = items[position]

        views.setTextViewText(R.id.task_item_title, item.title)
        views.setTextViewText(
            R.id.task_item_subtitle,
            if (item.subtitle.isNotEmpty()) item.subtitle else "مهمة ميدانية نشطة"
        )
        views.setTextViewText(R.id.task_item_prio, item.prio)

        val dotBg = when (item.prioKey) {
            "critical", "urgent", "4" -> R.drawable.widget_btn_accent
            "high", "3" -> R.drawable.widget_btn_primary
            "low", "1" -> R.drawable.widget_btn_emerald
            else -> R.drawable.widget_btn_primary
        }
        views.setInt(R.id.task_item_dot, "setBackgroundResource", dotBg)

        // Fill-in intent so tapping any task opens Tasks screen cleanly
        val fillIn = Intent()
        views.setOnClickFillInIntent(R.id.task_item_root, fillIn)
        return views
    }

    override fun getLoadingView(): RemoteViews? = null
    override fun getViewTypeCount(): Int = 1
    override fun getItemId(position: Int): Long = position.toLong()
    override fun hasStableIds(): Boolean = false
}
