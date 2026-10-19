package com.tududi.tududi.widget

import com.tududi.core.data.TaskPage
import com.tududi.core.data.TaskStatus
import com.tududi.core.data.TodayBoard
import com.tududi.core.data.TodoTask
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.SupervisorJob
import kotlinx.coroutines.delay
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.flow.update
import kotlinx.coroutines.launch
import java.util.concurrent.atomic.AtomicLong

/**
 * What a checked-off row shows before it leaves the list. Glance cannot animate, so the sequence
 * is kept to one calm frame (filled check, struck-through muted title, no date) followed by the
 * row's removal and an undo snackbar; extra flashy frames read as flicker on a home screen.
 */
enum class CompletionPhase {
    /** Checkbox filled, title struck through and muted. */
    CHECK,
}

/** A task just completed from the widget, kept at its previous list positions until it is gone. */
data class Completion(
    val task: TodoTask,
    val positions: Map<TaskPage, Int>,
    val phase: CompletionPhase,
    val token: Long,
)

/** Inline "Completed X - Undo" snackbar shown for a few seconds after a completion. */
data class UndoOffer(val uid: String, val name: String, val token: Long)

data class TaskRowModel(val task: TodoTask, val phase: CompletionPhase? = null)

class CompletionFeedback(
    private val checkMillis: Long = 700,
    private val undoMillis: Long = 4_000,
    // Outlives the action callback that started the sequence, so the undo window can run its course.
    private val scope: CoroutineScope = CoroutineScope(SupervisorJob() + Dispatchers.Default),
) {
    private val _state = MutableStateFlow<Map<String, Completion>>(emptyMap())
    val state: StateFlow<Map<String, Completion>> = _state.asStateFlow()

    private val _undo = MutableStateFlow<UndoOffer?>(null)
    val undo: StateFlow<UndoOffer?> = _undo.asStateFlow()

    private val tokens = AtomicLong()

    /**
     * Shows the checked frame for [uid] at its positions in [board]; returns once the row is gone
     * and then offers undo. Cancelling plays no undo.
     */
    suspend fun play(uid: String, board: TodayBoard?) {
        if (board == null) return
        val task = board.find(uid) ?: return
        val positions = TaskPage.entries
            .associateWith { page -> board.tasksFor(page).indexOfFirst { it.uid == uid } }
            .filterValues { it >= 0 }
        val token = tokens.incrementAndGet()
        val completion = Completion(task.copy(status = TaskStatus.DONE), positions, CompletionPhase.CHECK, token)
        _state.update { it + (uid to completion) }
        try {
            delay(checkMillis)
        } finally {
            // A newer play or a cancel may own this entry by now; only remove our own.
            _state.update { m -> if (m[uid]?.token == token) m - uid else m }
        }
        offerUndo(UndoOffer(uid, task.name, token))
    }

    private fun offerUndo(offer: UndoOffer) {
        _undo.value = offer
        scope.launch {
            delay(undoMillis)
            _undo.update { if (it?.token == offer.token) null else it }
        }
    }

    fun dismissUndo() {
        _undo.value = null
    }

    fun cancel(uid: String) {
        _state.update { it - uid }
        _undo.update { if (it?.uid == uid) null else it }
    }
}

/** Merges in-flight completions into [tasks] so a checked-off row stays put while it shows. */
fun rowsFor(tasks: List<TodoTask>, page: TaskPage, completions: Map<String, Completion>): List<TaskRowModel> {
    val rows = tasks.mapTo(mutableListOf()) { task ->
        TaskRowModel(task, completions[task.uid]?.phase?.takeIf { task.isDone })
    }
    completions.values
        .filter { c -> c.positions[page] != null && rows.none { it.task.uid == c.task.uid } }
        .sortedBy { it.positions.getValue(page) }
        .forEach { c -> rows.add(c.positions.getValue(page).coerceAtMost(rows.size), TaskRowModel(c.task, c.phase)) }
    return rows
}
