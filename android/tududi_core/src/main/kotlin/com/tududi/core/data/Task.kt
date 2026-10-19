package com.tududi.core.data

import java.time.LocalDate

/** Mirrors Tududi's numeric task status codes (see the web client's status enum). */
enum class TaskStatus(val code: Int, val apiName: String) {
    NOT_STARTED(0, "not_started"),
    IN_PROGRESS(1, "in_progress"),
    DONE(2, "done"),
    ARCHIVED(3, "archived"),
    WAITING(4, "waiting"),
    CANCELLED(5, "cancelled"),
    PLANNED(6, "planned");

    companion object {
        fun fromCode(code: Int): TaskStatus = entries.firstOrNull { it.code == code } ?: NOT_STARTED
        fun fromName(name: String): TaskStatus =
            entries.firstOrNull { it.apiName.equals(name, ignoreCase = true) } ?: NOT_STARTED
    }
}

data class TodoTask(
    val uid: String,
    val name: String,
    val status: TaskStatus,
    val dueDate: LocalDate?,
    val projectName: String?,
    val priority: Int,
    /** An inbox capture (`/api/inbox`), not a task: it has no checkbox. */
    val isInboxItem: Boolean = false,
) {
    val isDone: Boolean get() = status == TaskStatus.DONE
    val isClosed: Boolean get() = status == TaskStatus.ARCHIVED || status == TaskStatus.CANCELLED

    fun isOverdue(today: LocalDate): Boolean = !isDone && dueDate != null && dueDate.isBefore(today)
}

/**
 * The lists the widget can show. Ordinals are persisted per widget instance, so new entries are
 * only ever appended; [pickerOrder] is the order the list picker shows them in.
 */
enum class TaskPage {
    TODAY, OVERDUE, DONE, INBOX, UPCOMING, SOMEDAY;

    companion object {
        val pickerOrder = listOf(TODAY, INBOX, UPCOMING, OVERDUE, SOMEDAY, DONE)
    }
}

/** The Today view split into its pages, plus the other smart lists the widget can switch to. */
data class TodayBoard(
    val open: List<TodoTask>,
    val overdue: List<TodoTask>,
    val done: List<TodoTask>,
    val inbox: List<TodoTask> = emptyList(),
    val upcoming: List<TodoTask> = emptyList(),
    val someday: List<TodoTask> = emptyList(),
) {
    fun tasksFor(page: TaskPage): List<TodoTask> = when (page) {
        TaskPage.TODAY -> open
        TaskPage.OVERDUE -> overdue
        TaskPage.DONE -> done
        TaskPage.INBOX -> inbox
        TaskPage.UPCOMING -> upcoming
        TaskPage.SOMEDAY -> someday
    }

    /** Any task (not inbox item) on the board. */
    fun find(uid: String): TodoTask? =
        sequenceOf(open, done, upcoming, someday).flatten().firstOrNull { it.uid == uid }

    /**
     * The board after [uid] was completed or reopened locally: a completed task moves to [done],
     * a reopened one goes back to the list its due date puts it in.
     */
    fun withDone(uid: String, done: Boolean, today: LocalDate): TodayBoard {
        val task = find(uid) ?: return this
        val updated = task.copy(status = if (done) TaskStatus.DONE else TaskStatus.NOT_STARTED)
        fun List<TodoTask>.without() = filterNot { it.uid == uid }
        var open = open.without()
        var upcoming = upcoming.without()
        var someday = someday.without()
        var doneList = this.done.without()
        when {
            done -> doneList = doneList + updated
            updated.dueDate == null && task in this.someday -> someday = someday + updated
            updated.dueDate != null && updated.dueDate.isAfter(today) -> upcoming = upcoming + updated
            else -> open = open + updated
        }
        return copy(
            open = open,
            overdue = open.filter { it.isOverdue(today) },
            done = doneList,
            upcoming = upcoming,
            someday = someday,
        )
    }

    companion object {
        val EMPTY = TodayBoard(emptyList(), emptyList(), emptyList())
    }
}
