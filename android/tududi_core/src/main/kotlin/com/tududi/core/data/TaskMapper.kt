package com.tududi.core.data

import kotlinx.serialization.json.Json
import kotlinx.serialization.json.JsonArray
import kotlinx.serialization.json.JsonElement
import kotlinx.serialization.json.JsonNull
import kotlinx.serialization.json.JsonObject
import kotlinx.serialization.json.JsonPrimitive
import kotlinx.serialization.json.intOrNull
import java.time.LocalDate

/**
 * Maps the response of `GET /api/tasks?type=today&include_lists=true` into a [TodayBoard].
 *
 * Tududi returns `tasks` plus optional helper lists (`tasks_overdue`, `tasks_due_today`,
 * `tasks_today_plan`, `tasks_in_progress`, `tasks_completed_today`). Status may be a number
 * or a string depending on server version, and `due_date` may be a date or an ISO timestamp.
 * `original_name` (the title as typed, before the server strips parsed tokens) wins over `name`.
 *
 * The repository adds the widget's other lists to that object before parsing and caching it:
 * [KEY_INBOX] (the `GET /api/inbox` array), [KEY_UPCOMING] and [KEY_SOMEDAY] (the `tasks` arrays
 * of `type=upcoming` / `type=someday`).
 */
object TaskMapper {
    private val json = Json { ignoreUnknownKeys = true }

    const val KEY_INBOX = "_widget_inbox"
    const val KEY_UPCOMING = "_widget_upcoming"
    const val KEY_SOMEDAY = "_widget_someday"
    val EXTRA_KEYS = listOf(KEY_INBOX, KEY_UPCOMING, KEY_SOMEDAY)

    /**
     * [todayBody] with each [fetched] response's list stored under its key. A missing or
     * unparsable response falls back to the same key of [previousBody] (the last cached object).
     */
    fun mergeExtras(todayBody: String, fetched: Map<String, String?>, previousBody: String?): String {
        val root = json.parseToJsonElement(todayBody) as? JsonObject ?: return todayBody
        val previous = previousBody?.let { runCatching { json.parseToJsonElement(it) as? JsonObject }.getOrNull() }
        val merged = root.toMutableMap()
        for (key in EXTRA_KEYS) {
            val fresh = fetched[key]?.let { body -> runCatching { json.parseToJsonElement(body) }.getOrNull() }
            val list: JsonArray? = when (fresh) {
                is JsonArray -> fresh
                is JsonObject -> (fresh["tasks"] ?: fresh["items"]) as? JsonArray
                else -> null
            } ?: previous?.get(key) as? JsonArray
            if (list != null) merged[key] = list else merged.remove(key)
        }
        return JsonObject(merged).toString()
    }

    private val OPEN_LISTS = listOf("tasks", "tasks_today_plan", "tasks_due_today", "tasks_in_progress", "tasks_overdue")

    fun parseBoard(body: String, today: LocalDate): TodayBoard {
        val root = json.parseToJsonElement(body) as? JsonObject
            ?: throw IllegalArgumentException("Expected a JSON object")
        if (root["tasks"] !is JsonArray) throw IllegalArgumentException("Response has no tasks array")

        val seen = LinkedHashMap<String, TodoTask>()
        for (key in OPEN_LISTS + "tasks_completed_today") {
            (root[key] as? JsonArray)?.forEach { el ->
                parseTask(el)?.let { t -> seen.putIfAbsent(t.uid, t) }
            }
        }
        val all = seen.values.filterNot { it.isClosed }
        val open = all.filterNot { it.isDone }.sortedWith(openOrder(today))
        fun tasksAt(key: String) = (root[key] as? JsonArray).orEmpty()
            .mapNotNull(::parseTask)
            .filterNot { it.isDone || it.isClosed }
            .distinctBy { it.uid }
        return TodayBoard(
            open = open,
            overdue = open.filter { it.isOverdue(today) },
            done = all.filter { it.isDone }.sortedBy { it.name.lowercase() },
            inbox = (root[KEY_INBOX] as? JsonArray).orEmpty().mapNotNull(::parseInboxItem),
            // The upcoming view also returns every recurring template; only dated future tasks belong here.
            upcoming = tasksAt(KEY_UPCOMING)
                .filter { it.dueDate != null && it.dueDate.isAfter(today) }
                .sortedWith(compareBy<TodoTask>({ it.dueDate }, { -it.priority }, { it.name.lowercase() })),
            someday = tasksAt(KEY_SOMEDAY)
                .filter { it.dueDate == null }
                .sortedWith(compareBy<TodoTask>({ -it.priority }, { it.name.lowercase() })),
        )
    }

    /** An `/api/inbox` item as a checkbox-less row; `content` wins over `title`. */
    fun parseInboxItem(el: JsonElement): TodoTask? {
        val o = el as? JsonObject ?: return null
        val uid = o.string("uid") ?: o.string("id") ?: return null
        val text = o.string("content")?.trim()?.takeIf { it.isNotEmpty() }
            ?: o.string("title")?.trim()?.takeIf { it.isNotEmpty() }
            ?: return null
        val status = o.string("status")?.lowercase()
        if (status == "processed" || status == "deleted") return null
        return TodoTask(
            uid = uid,
            name = text.lineSequence().first(),
            status = TaskStatus.NOT_STARTED,
            dueDate = null,
            projectName = null,
            priority = 0,
            isInboxItem = true,
        )
    }

    private fun openOrder(today: LocalDate) = compareBy<TodoTask>(
        { if (it.isOverdue(today)) 0 else 1 },
        { it.dueDate ?: LocalDate.MAX },
        { -it.priority },
        { it.name.lowercase() },
    )

    fun parseTask(el: JsonElement): TodoTask? {
        val o = el as? JsonObject ?: return null
        val uid = o.string("uid") ?: o.string("id") ?: return null
        val name = o.string("original_name")?.takeIf { it.isNotBlank() }
            ?: o.string("name")?.takeIf { it.isNotBlank() }
            ?: return null
        return TodoTask(
            uid = uid,
            name = name,
            status = parseStatus(o["status"]),
            dueDate = parseDate(o.string("due_date")),
            projectName = (o["Project"] as? JsonObject)?.string("name")
                ?: (o["project"] as? JsonObject)?.string("name"),
            priority = parsePriority(o["priority"]),
        )
    }

    fun parseStatus(el: JsonElement?): TaskStatus {
        val p = el as? JsonPrimitive ?: return TaskStatus.NOT_STARTED
        return p.intOrNull?.let(TaskStatus::fromCode) ?: TaskStatus.fromName(p.content)
    }

    fun parseDate(raw: String?): LocalDate? {
        if (raw.isNullOrBlank() || raw.length < 10) return null
        return runCatching { LocalDate.parse(raw.substring(0, 10)) }.getOrNull()
    }

    private fun parsePriority(el: JsonElement?): Int {
        val p = el as? JsonPrimitive ?: return 0
        return p.intOrNull ?: when (p.content.lowercase()) {
            "high" -> 2
            "medium" -> 1
            else -> 0
        }
    }

    private fun JsonObject.string(key: String): String? {
        val v = this[key]
        if (v == null || v is JsonNull) return null
        return (v as? JsonPrimitive)?.content
    }
}
