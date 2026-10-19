package com.tududi.tududi.widget

import androidx.compose.ui.unit.DpSize
import androidx.compose.ui.unit.dp
import androidx.glance.appwidget.action.actionRunCallback
import androidx.glance.appwidget.testing.unit.GlanceAppWidgetUnitTest
import androidx.glance.appwidget.testing.unit.runGlanceAppWidgetUnitTest
import androidx.glance.testing.unit.hasContentDescription
import androidx.glance.testing.unit.hasText
import com.tududi.core.data.BoardState
import com.tududi.core.data.ConnectionStatus
import com.tududi.core.data.TaskPage
import com.tududi.core.data.TaskStatus
import com.tududi.core.data.TodayBoard
import com.tududi.core.data.TodoTask
import org.junit.Test
import java.time.LocalDate

class TaskWidgetContentTest {
    private val today = LocalDate.of(2026, 10, 18)
    private val strings = testStrings
    private val overdue = TodoTask("b2", "Pay invoice", TaskStatus.NOT_STARTED, LocalDate.of(2026, 10, 14), "Home", 0)
    private val dueToday = TodoTask("a1", "Write report", TaskStatus.NOT_STARTED, today, null, 0)
    private val later = TodoTask("u1", "Dentist", TaskStatus.NOT_STARTED, today.plusDays(3), null, 0)
    private val undated = TodoTask("s1", "Learn piano", TaskStatus.NOT_STARTED, null, null, 0)
    private val capture = TodoTask("i1", "Idea: bike trip", TaskStatus.NOT_STARTED, null, null, 0, isInboxItem = true)
    private val board = TodayBoard(
        open = listOf(overdue, dueToday),
        overdue = listOf(overdue),
        done = emptyList(),
        inbox = listOf(capture),
        upcoming = listOf(later),
        someday = listOf(undated),
    )
    private val dummy = actionRunCallback<RefreshAction>()

    /** The board right after the optimistic update for completing [dueToday]. */
    private val afterCompleting = board.withDone("a1", true, today)

    private fun completion() = mapOf(
        dueToday.uid to Completion(dueToday.copy(status = TaskStatus.DONE), mapOf(TaskPage.TODAY to 1), CompletionPhase.CHECK, token = 1),
    )

    // 4x3 cells unless a test asks for another size.
    private fun render(
        state: BoardState,
        page: TaskPage = TaskPage.TODAY,
        completions: Map<String, Completion> = emptyMap(),
        undo: UndoOffer? = null,
        size: DpSize = DpSize(300.dp, 220.dp),
        check: GlanceAppWidgetUnitTest.() -> Unit,
    ) = runGlanceAppWidgetUnitTest {
        setAppWidgetSize(size)
        provideComposable {
            TaskWidgetContent(state, page, strings, today, dummy, dummy, dummy, completions, undo)
        }
        check()
    }

    @Test
    fun `renders today tasks with checkboxes, dates, list menu, refresh and FAB`() = render(BoardState(board, ConnectionStatus.OK)) {
        onNode(hasText("Today")).assertExists()
        onNode(hasText("2")).assertExists()
        onNode(hasText("Write report")).assertExists()
        onNode(hasText("Pay invoice")).assertExists()
        onNode(hasText("Due today")).assertExists()
        onNode(hasContentDescription("Mark done: Pay invoice")).assertExists()
        onNode(hasContentDescription("Switch list: Today, 2")).assertExists()
        onNode(hasContentDescription("New task")).assertExists()
        onNode(hasContentDescription("Refresh")).assertExists()
    }

    @Test
    fun `overdue page shows only overdue tasks`() = render(BoardState(board, ConnectionStatus.OK), TaskPage.OVERDUE) {
        onNode(hasText("Overdue")).assertExists()
        onNode(hasText("Pay invoice")).assertExists()
        onNode(hasText("Write report")).assertDoesNotExist()
    }

    @Test
    fun `upcoming and someday pages show their tasks`() {
        render(BoardState(board, ConnectionStatus.OK), TaskPage.UPCOMING) {
            onNode(hasText("Upcoming")).assertExists()
            onNode(hasText("Dentist")).assertExists()
            onNode(hasContentDescription("Mark done: Dentist")).assertExists()
            onNode(hasText("Write report")).assertDoesNotExist()
        }
        render(BoardState(board, ConnectionStatus.OK), TaskPage.SOMEDAY) {
            onNode(hasText("Learn piano")).assertExists()
        }
    }

    @Test
    fun `inbox items have no checkbox`() = render(BoardState(board, ConnectionStatus.OK), TaskPage.INBOX) {
        onNode(hasText("Inbox")).assertExists()
        onNode(hasText("Idea: bike trip")).assertExists()
        onNode(hasContentDescription("Mark done: Idea: bike trip")).assertDoesNotExist()
    }

    @Test
    fun `empty page shows empty message`() = render(BoardState(board, ConnectionStatus.OK), TaskPage.DONE) {
        onNode(hasText("None done")).assertExists()
        onNode(hasContentDescription("New task")).assertExists()
    }

    @Test
    fun `signed out state prompts to open the app`() = render(BoardState(status = ConnectionStatus.LOGGED_OUT)) {
        onNode(hasText("Not signed in")).assertExists()
        onNode(hasText("Sign in to see tasks")).assertExists()
        onNode(hasText("Open Tududa")).assertExists()
    }

    @Test
    fun `login failed state explains and offers open app`() = render(BoardState(status = ConnectionStatus.LOGIN_FAILED)) {
        onNode(hasText("Sign-in failed")).assertExists()
        onNode(hasText("Login was rejected")).assertExists()
        onNode(hasText("Open Tududa")).assertExists()
    }

    @Test
    fun `short widget keeps the open app button in the signed out state`() =
        render(BoardState(status = ConnectionStatus.LOGGED_OUT), size = DpSize(300.dp, 120.dp)) {
            onNode(hasText("Not signed in")).assertExists()
            onNode(hasText("Open Tududa")).assertExists()
        }

    @Test
    fun `offline keeps cached tasks with a header tag`() = render(BoardState(board, ConnectionStatus.OFFLINE)) {
        onNode(hasText("Offline")).assertExists()
        onNode(hasText("Write report")).assertExists()
    }

    @Test
    fun `offline without cache offers refresh`() = render(BoardState(status = ConnectionStatus.OFFLINE)) {
        onNode(hasText("Can't reach server")).assertExists()
        onNode(hasText("Check Wi-Fi")).assertExists()
        onNode(hasText("Refresh")).assertExists()
    }

    @Test
    fun `checked task stays in place, struck through, without its date`() =
        render(BoardState(afterCompleting, ConnectionStatus.OK), completions = completion()) {
            onNode(hasText("Write report")).assertExists()
            onNode(hasText("Due today")).assertDoesNotExist()
            // Tapping again during the frame undoes the completion.
            onNode(hasContentDescription("Mark not done: Write report")).assertExists()
        }

    @Test
    fun `completed task leaves the open list once feedback ends`() =
        render(BoardState(afterCompleting, ConnectionStatus.OK)) {
            onNode(hasText("Write report")).assertDoesNotExist()
            onNode(hasText("Pay invoice")).assertExists()
        }

    @Test
    fun `last completion keeps the list visible instead of the empty message`() {
        val emptied = TodayBoard(open = emptyList(), overdue = emptyList(), done = listOf(dueToday.copy(status = TaskStatus.DONE)))
        render(BoardState(emptied, ConnectionStatus.OK), completions = completion()) {
            onNode(hasText("Write report")).assertExists()
            onNode(hasText("Nothing left")).assertDoesNotExist()
        }
        render(BoardState(emptied, ConnectionStatus.OK)) {
            onNode(hasText("Nothing left")).assertExists()
        }
    }

    @Test
    fun `done page lists completed tasks as reopenable`() =
        render(BoardState(afterCompleting, ConnectionStatus.OK), TaskPage.DONE) {
            onNode(hasText("Write report")).assertExists()
            onNode(hasContentDescription("Mark not done: Write report")).assertExists()
        }

    @Test
    fun `compact layout shows title, count and FAB only`() =
        render(BoardState(board, ConnectionStatus.OK), size = DpSize(110.dp, 110.dp)) {
            onNode(hasText("Today")).assertExists()
            onNode(hasText("2")).assertExists()
            onNode(hasContentDescription("New task")).assertExists()
            onNode(hasContentDescription("Switch list: Today, 2")).assertExists()
            onNode(hasText("Write report")).assertDoesNotExist()
        }

    @Test
    fun `undo snackbar is offered next to the FAB right after a completion`() =
        render(BoardState(afterCompleting, ConnectionStatus.OK), undo = UndoOffer("a1", "Write report", 1)) {
            onNode(hasText("Completed Write report")).assertExists()
            onNode(hasText("Undo")).assertExists()
            onNode(hasContentDescription("New task")).assertExists()
            onNode(hasText("Pay invoice")).assertExists()
        }
}
