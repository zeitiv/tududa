package com.tududi.tududi.widget

import com.tududi.core.data.TaskStatus
import com.tududi.core.data.TodayBoard
import com.tududi.core.data.TodoTask
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.flow.update
import java.time.LocalDate

/** A status change made in the Flutter app that the server does not know about yet. */
data class Overlay(val status: Int, val atMillis: Long)

/**
 * Locally made, not yet synced status changes (`tududa/widget` `overlay`), shown on the widget
 * only. An entry disappears once a server board agrees with it, or after [TTL_MILLIS].
 */
class WidgetOverlays(private val clock: () -> Long = { System.currentTimeMillis() }) {
    private val _state = MutableStateFlow<Map<String, Overlay>>(emptyMap())
    val state: StateFlow<Map<String, Overlay>> = _state.asStateFlow()

    fun set(uid: String, status: Int) {
        _state.update { it + (uid to Overlay(status, clock())) }
    }

    fun clear() {
        _state.value = emptyMap()
    }

    /** Drops entries the [board] already reflects, and expired ones. */
    fun prune(board: TodayBoard?) {
        val now = clock()
        val known = board?.let { b -> (b.open + b.done + b.upcoming + b.someday).associateBy { it.uid } }.orEmpty()
        _state.update { m ->
            m.filter { (uid, o) -> now - o.atMillis < TTL_MILLIS && known[uid]?.status?.code != o.status }
        }
    }

    companion object {
        const val TTL_MILLIS = 10 * 60 * 1000L

        /** [board] as the user expects it after the overlay changes. */
        fun apply(board: TodayBoard?, overlays: Map<String, Overlay>, today: LocalDate): TodayBoard? {
            if (board == null || overlays.isEmpty()) return board
            var b: TodayBoard = board
            for ((uid, overlay) in overlays) {
                val task = b.find(uid) ?: continue
                if (task.status.code == overlay.status) continue
                val status = TaskStatus.fromCode(overlay.status)
                b = when {
                    status == TaskStatus.DONE -> b.withDone(uid, true, today)
                    status == TaskStatus.ARCHIVED || status == TaskStatus.CANCELLED -> {
                        fun List<TodoTask>.without() = filterNot { it.uid == uid }
                        b.copy(
                            open = b.open.without(),
                            overdue = b.overdue.without(),
                            done = b.done.without(),
                            upcoming = b.upcoming.without(),
                            someday = b.someday.without(),
                        )
                    }
                    else -> b.withDone(uid, false, today)
                }
            }
            return b
        }
    }
}
