package com.tududi.core.data

import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test
import java.time.LocalDate

class BoardExtrasTest {
    private val today = LocalDate.of(2026, 10, 19)
    private val todayBody = """{"tasks":[{"uid":"t1","name":"Today task","status":0,"due_date":"2026-10-19"}]}"""

    // Shapes as served by Tududi: type=upcoming/someday -> {tasks:[...]}, /api/inbox -> bare array.
    private val upcomingBody = """{"tasks":[
        {"uid":"u2","name":"Later","status":0,"due_date":"2026-10-24"},
        {"uid":"u1","name":"Soon","status":"not_started","due_date":"2026-10-21T00:00:00.000Z"},
        {"uid":"r1","name":"Recurring template","status":0,"due_date":null,"recurrence_type":"daily"},
        {"uid":"u3","name":"Done already","status":2,"due_date":"2026-10-22"}
    ],"groupedTasks":{}}"""
    private val somedayBody = """{"tasks":[{"uid":"s1","name":"Learn piano","status":0,"due_date":null,"priority":"high"},{"uid":"s2","name":"Bake","status":0}]}"""
    private val inboxBody = """[{"uid":"i1","content":"Call mum\nabout Sunday","status":"added"},{"uid":"i2","content":"","title":"Title only"},{"uid":"i3","content":"gone","status":"processed"}]"""

    private fun merged(previous: String? = null, inbox: String? = inboxBody) = TaskMapper.mergeExtras(
        todayBody,
        mapOf(TaskMapper.KEY_INBOX to inbox, TaskMapper.KEY_UPCOMING to upcomingBody, TaskMapper.KEY_SOMEDAY to somedayBody),
        previous,
    )

    @Test
    fun `extra lists are merged into the cached body and parsed`() {
        val board = TaskMapper.parseBoard(merged(), today)
        assertEquals(listOf("t1"), board.open.map { it.uid })
        assertEquals(listOf("u1", "u2"), board.upcoming.map { it.uid })
        assertEquals(listOf("s1", "s2"), board.someday.map { it.uid })
        assertEquals(listOf("Call mum", "Title only"), board.inbox.map { it.name })
        assertTrue(board.inbox.all { it.isInboxItem })
    }

    @Test
    fun `a failed extra keeps its previous content`() {
        val first = merged()
        val second = merged(previous = first, inbox = null)
        assertEquals(2, TaskMapper.parseBoard(second, today).inbox.size)
    }

    @Test
    fun `withDone moves tasks between lists`() {
        val board = TaskMapper.parseBoard(merged(), today)
        val doneUpcoming = board.withDone("u1", true, today)
        assertEquals(listOf("u2"), doneUpcoming.upcoming.map { it.uid })
        assertEquals(listOf("u1"), doneUpcoming.done.map { it.uid })

        val reopened = doneUpcoming.withDone("u1", false, today)
        assertTrue(reopened.upcoming.any { it.uid == "u1" })
        assertTrue(reopened.done.isEmpty())
        assertTrue(reopened.open.none { it.uid == "u1" })

        val reopenedSomeday = board.withDone("s1", true, today).withDone("s1", false, today)
        // Not in someday after being done (it was removed); an undated reopened task falls back to Today.
        assertTrue(reopenedSomeday.open.any { it.uid == "s1" } || reopenedSomeday.someday.any { it.uid == "s1" })
    }
}
