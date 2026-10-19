package com.tududi.tududi.widget

import androidx.compose.runtime.Composable
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.glance.ColorFilter
import androidx.glance.GlanceModifier
import androidx.glance.Image
import androidx.glance.ImageProvider
import androidx.glance.LocalSize
import androidx.glance.action.Action
import androidx.glance.action.actionParametersOf
import androidx.glance.action.clickable
import androidx.glance.appwidget.action.actionRunCallback
import androidx.glance.appwidget.cornerRadius
import androidx.glance.appwidget.lazy.LazyColumn
import androidx.glance.appwidget.lazy.items
import androidx.glance.background
import androidx.glance.layout.Alignment
import androidx.glance.layout.Box
import androidx.glance.layout.Column
import androidx.glance.layout.Row
import androidx.glance.layout.Spacer
import androidx.glance.layout.fillMaxHeight
import androidx.glance.layout.fillMaxSize
import androidx.glance.layout.fillMaxWidth
import androidx.glance.layout.height
import androidx.glance.layout.padding
import androidx.glance.layout.size
import androidx.glance.layout.width
import androidx.glance.semantics.contentDescription
import androidx.glance.semantics.semantics
import androidx.glance.text.FontWeight
import androidx.glance.text.Text
import androidx.glance.text.TextAlign
import androidx.glance.text.TextDecoration
import androidx.glance.text.TextStyle
import androidx.glance.unit.ColorProvider
import com.tududi.core.data.BoardState
import com.tududi.core.data.ConnectionStatus
import com.tududi.core.data.TaskPage
import com.tududi.core.data.TodoTask
import com.tududi.core.data.dueLabel
import com.tududi.tududi.R
import java.time.LocalDate

/**
 * Stateless widget UI. Actions are passed in so the composable can be rendered in JVM unit tests
 * without an Android context.
 *
 * Layout: a one-line header (list name with a menu chevron that opens the list picker, the open
 * count, refresh), single-line task rows that fill the rest, and a thumb-reachable "+" FAB in the
 * bottom-right corner. Narrow widgets drop the list for a big count.
 */
@Composable
fun TaskWidgetContent(
    state: BoardState,
    page: TaskPage,
    strings: WidgetStrings,
    today: LocalDate,
    openApp: Action,
    addTask: Action,
    openLists: Action,
    completions: Map<String, Completion> = emptyMap(),
    undo: UndoOffer? = null,
) = WidgetTheme {
    val size = LocalSize.current
    val compact = size.width < WidgetSizes.medium.width
    val dense = size.height < 150.dp
    Box(
        modifier = GlanceModifier
            .fillMaxSize()
            .background(ImageProvider(R.drawable.widget_background), colorFilter = ColorFilter.tint(WidgetColors.surface)),
        contentAlignment = Alignment.BottomEnd,
    ) {
        Column(modifier = GlanceModifier.fillMaxSize().padding(start = 6.dp, end = 4.dp, top = 6.dp)) {
            Header(state, page, strings, openLists, compact)
            Box(modifier = GlanceModifier.fillMaxWidth().defaultWeight()) {
                if (compact) {
                    CompactBody(state, page, strings, openApp)
                } else {
                    Body(state, page, strings, today, openApp, completions, dense)
                }
            }
        }
        BottomBar(undo, strings, addTask, compact)
    }
}

@Composable
private fun Header(state: BoardState, page: TaskPage, strings: WidgetStrings, openLists: Action, compact: Boolean) {
    val count = state.board?.tasksFor(page)?.size
    val title = strings.title(page)
    Row(
        modifier = GlanceModifier.fillMaxWidth().height(WidgetDimens.header),
        verticalAlignment = Alignment.CenterVertically,
    ) {
        // The list name is the menu: tapping it opens the list picker.
        Row(
            modifier = GlanceModifier
                .height(WidgetDimens.header)
                .cornerRadius(14.dp)
                .clickable(openLists)
                .padding(start = 12.dp, end = 8.dp)
                .semantics { contentDescription = "${strings.switchList}: $title" + (count?.let { ", $it" } ?: "") },
            verticalAlignment = Alignment.CenterVertically,
        ) {
            Text(
                title,
                style = TextStyle(color = WidgetColors.onSurface, fontSize = 18.sp, fontWeight = FontWeight.Medium),
                maxLines = 1,
            )
            Spacer(GlanceModifier.width(2.dp))
            TintedIcon(R.drawable.ic_chevron_down, WidgetColors.onSurfaceVariant, 18.dp)
            if (count != null && count > 0 && !compact) {
                Spacer(GlanceModifier.width(6.dp))
                Text(
                    count.toString(),
                    style = TextStyle(color = WidgetColors.onSurfaceVariant, fontSize = 14.sp, fontWeight = FontWeight.Medium),
                    maxLines = 1,
                )
            }
        }
        Spacer(GlanceModifier.defaultWeight())
        StatusTag(state, strings)
        if (!compact) IconButton(R.drawable.ic_refresh, strings.refresh, actionRunCallback<RefreshAction>())
    }
}

/** Small "Offline" / "Error" tag in the header instead of an extra line. */
@Composable
private fun StatusTag(state: BoardState, strings: WidgetStrings) {
    val text = when {
        state.board == null -> null
        state.status == ConnectionStatus.OFFLINE -> strings.offline
        state.status == ConnectionStatus.ERROR -> strings.error
        else -> null
    } ?: return
    Text(
        text,
        style = TextStyle(color = WidgetColors.warning, fontSize = 11.sp, fontWeight = FontWeight.Medium),
        maxLines = 1,
        modifier = GlanceModifier.padding(horizontal = 4.dp),
    )
}

@Composable
private fun IconButton(icon: Int, label: String, action: Action) {
    Box(
        modifier = GlanceModifier
            .size(WidgetDimens.header)
            .cornerRadius(20.dp)
            .clickable(action)
            .semantics { contentDescription = label },
        contentAlignment = Alignment.Center,
    ) {
        TintedIcon(icon, WidgetColors.onSurfaceVariant, 20.dp)
    }
}

/** Undo snackbar (when offered) and the "+" FAB, pinned to the bottom edge. */
@Composable
private fun BottomBar(undo: UndoOffer?, strings: WidgetStrings, addTask: Action, compact: Boolean) {
    if (undo == null || compact) {
        Box(modifier = GlanceModifier.padding(WidgetDimens.fabMargin)) { Fab(strings, addTask) }
        return
    }
    Row(
        modifier = GlanceModifier.fillMaxWidth().padding(WidgetDimens.fabMargin),
        verticalAlignment = Alignment.CenterVertically,
    ) {
        UndoPill(undo, strings, GlanceModifier.defaultWeight())
        Spacer(GlanceModifier.width(8.dp))
        Fab(strings, addTask)
    }
}

/** Material 3 FAB: rounded square in primaryContainer. */
@Composable
private fun Fab(strings: WidgetStrings, addTask: Action) {
    Box(
        modifier = GlanceModifier
            .size(WidgetDimens.fab)
            .background(ImageProvider(R.drawable.widget_fab), colorFilter = ColorFilter.tint(WidgetColors.primaryContainer))
            .cornerRadius(16.dp)
            .clickable(addTask)
            .semantics { contentDescription = strings.addTask },
        contentAlignment = Alignment.Center,
    ) {
        TintedIcon(R.drawable.ic_add, WidgetColors.onPrimaryContainer, 24.dp)
    }
}

@Composable
private fun UndoPill(undo: UndoOffer, strings: WidgetStrings, modifier: GlanceModifier) {
    Row(
        modifier = modifier
            .height(WidgetDimens.fab - 8.dp)
            .background(ImageProvider(R.drawable.widget_pill), colorFilter = ColorFilter.tint(WidgetColors.inverseSurface))
            .padding(start = 16.dp),
        verticalAlignment = Alignment.CenterVertically,
    ) {
        Text(
            strings.completedTask(undo.name),
            style = TextStyle(color = WidgetColors.inverseOnSurface, fontSize = 13.sp),
            maxLines = 1,
            modifier = GlanceModifier.defaultWeight(),
        )
        Box(
            modifier = GlanceModifier
                .fillMaxHeight()
                .cornerRadius(20.dp)
                .clickable(actionRunCallback<UndoAction>(actionParametersOf(UndoAction.UID to undo.uid)))
                .padding(horizontal = 14.dp)
                .semantics { contentDescription = strings.undo + ": " + undo.name },
            contentAlignment = Alignment.Center,
        ) {
            Text(strings.undo, style = TextStyle(color = WidgetColors.inversePrimary, fontSize = 13.sp, fontWeight = FontWeight.Bold), maxLines = 1)
        }
    }
}

@Composable
private fun TintedIcon(res: Int, tint: ColorProvider, size: Dp) {
    Image(
        ImageProvider(res),
        contentDescription = null,
        modifier = GlanceModifier.size(size),
        colorFilter = ColorFilter.tint(tint),
    )
}

/** Narrow widgets: the open count, big, under the title. */
@Composable
private fun CompactBody(state: BoardState, page: TaskPage, strings: WidgetStrings, openApp: Action) {
    val board = state.board
    val (big, small) = when {
        state.isSignedOut -> null to (if (state.status == ConnectionStatus.LOGIN_FAILED) strings.loginFailed else strings.signedOut)
        board == null && state.status == ConnectionStatus.OFFLINE -> null to strings.offlineEmpty
        board == null && state.status == ConnectionStatus.ERROR -> null to strings.error
        board == null -> null to strings.loading
        else -> board.tasksFor(page).size.toString() to null
    }
    Column(modifier = GlanceModifier.fillMaxSize().padding(start = 12.dp, top = 2.dp).clickable(openApp)) {
        if (big != null) {
            Text(big, style = TextStyle(color = WidgetColors.onSurface, fontSize = 34.sp, fontWeight = FontWeight.Medium), maxLines = 1)
        }
        if (small != null) {
            Text(small, style = TextStyle(color = WidgetColors.onSurfaceVariant, fontSize = 12.sp), maxLines = 2)
        }
    }
}

@Composable
private fun Body(
    state: BoardState,
    page: TaskPage,
    strings: WidgetStrings,
    today: LocalDate,
    openApp: Action,
    completions: Map<String, Completion>,
    dense: Boolean,
) {
    val refresh = actionRunCallback<RefreshAction>()
    val board = state.board
    when {
        state.isSignedOut -> {
            val failed = state.status == ConnectionStatus.LOGIN_FAILED
            Message(
                icon = R.drawable.ic_state_signed_out,
                title = if (failed) strings.loginFailed else strings.signedOut,
                body = if (failed) strings.loginFailedHint else strings.signedOutHint,
                button = strings.openApp,
                onClick = openApp,
                dense = dense,
            )
        }
        board == null && state.status == ConnectionStatus.OFFLINE ->
            Message(R.drawable.ic_state_offline, strings.offlineEmpty, strings.offlineEmptyHint, strings.refresh, refresh, dense, WidgetColors.warning)
        board == null && state.status != ConnectionStatus.IDLE && !state.loading ->
            Message(R.drawable.ic_state_error, strings.error, strings.errorHint, strings.refresh, refresh, dense, WidgetColors.warning)
        board == null -> Message(null, strings.loading, null, null, openApp, dense)
        else -> TaskList(rowsFor(board.tasksFor(page), page, completions), page, strings, today, openApp, dense)
    }
}

/** Left-aligned state message. [dense] (short widgets) drops the icon and body. */
@Composable
private fun Message(
    icon: Int?,
    title: String,
    body: String?,
    button: String?,
    onClick: Action,
    dense: Boolean,
    iconTint: ColorProvider = WidgetColors.primary,
) {
    Column(
        // Right padding keeps the text clear of the FAB.
        modifier = GlanceModifier.fillMaxSize().clickable(onClick).padding(start = 12.dp, end = WidgetDimens.fab + 8.dp, bottom = 8.dp),
        verticalAlignment = Alignment.CenterVertically,
        horizontalAlignment = Alignment.Start,
    ) {
        if (icon != null && !dense) {
            TintedIcon(icon, iconTint, 24.dp)
            Spacer(GlanceModifier.height(6.dp))
        }
        Text(
            title,
            style = TextStyle(color = WidgetColors.onSurface, fontSize = 14.sp, fontWeight = FontWeight.Medium),
            maxLines = 2,
        )
        if (body != null && !dense) {
            Text(body, style = TextStyle(color = WidgetColors.onSurfaceVariant, fontSize = 12.sp), maxLines = 3)
        }
        if (button != null) {
            Spacer(GlanceModifier.height(6.dp))
            Box(
                modifier = GlanceModifier
                    .height(32.dp)
                    .background(ImageProvider(R.drawable.widget_pill), colorFilter = ColorFilter.tint(WidgetColors.secondaryContainer))
                    .padding(horizontal = 14.dp),
                contentAlignment = Alignment.Center,
            ) {
                Text(button, style = TextStyle(color = WidgetColors.onSecondaryContainer, fontSize = 13.sp, fontWeight = FontWeight.Medium), maxLines = 1)
            }
        }
    }
}

@Composable
private fun TaskList(rows: List<TaskRowModel>, page: TaskPage, strings: WidgetStrings, today: LocalDate, openApp: Action, dense: Boolean) {
    if (rows.isEmpty()) {
        Message(
            icon = R.drawable.ic_state_empty.takeIf { page != TaskPage.DONE },
            title = strings.empty(page),
            body = null,
            button = null,
            onClick = openApp,
            dense = dense,
        )
        return
    }
    val rowHeight = if (dense) WidgetDimens.rowDense else WidgetDimens.row
    LazyColumn(modifier = GlanceModifier.fillMaxSize()) {
        items(rows, itemId = { it.task.uid.hashCode().toLong() }) { row ->
            if (row.task.isInboxItem) InboxRow(row.task, openApp, rowHeight) else TaskRow(row, strings, today, openApp, rowHeight)
        }
        // Room to scroll the last row above the FAB.
        item(itemId = Long.MIN_VALUE) {
            Spacer(GlanceModifier.fillMaxWidth().height(WidgetDimens.fab + WidgetDimens.fabMargin))
        }
    }
}

@Composable
private fun TaskRow(row: TaskRowModel, strings: WidgetStrings, today: LocalDate, openApp: Action, height: Dp) {
    val task = row.task
    val checking = row.phase != null
    val toggleLabel = (if (task.isDone) strings.markOpen else strings.markDone) + ": " + task.name
    Row(modifier = GlanceModifier.fillMaxWidth().height(height), verticalAlignment = Alignment.CenterVertically) {
        Box(
            modifier = GlanceModifier
                .width(WidgetDimens.checkTarget)
                .fillMaxHeight()
                .clickable(
                    actionRunCallback<ToggleTaskAction>(
                        actionParametersOf(ToggleTaskAction.UID to task.uid, ToggleTaskAction.DONE to !task.isDone),
                    ),
                )
                .semantics { contentDescription = toggleLabel },
            contentAlignment = Alignment.Center,
        ) {
            Checkbox(filled = task.isDone)
        }
        Row(
            modifier = GlanceModifier.defaultWeight().fillMaxHeight().clickable(openApp).padding(end = 12.dp),
            verticalAlignment = Alignment.CenterVertically,
        ) {
            Text(
                task.name,
                style = TextStyle(
                    color = if (task.isDone) WidgetColors.onSurfaceVariant else WidgetColors.onSurface,
                    fontSize = 14.sp,
                    textDecoration = if (task.isDone) TextDecoration.LineThrough else TextDecoration.None,
                ),
                maxLines = 1,
                modifier = GlanceModifier.defaultWeight(),
            )
            // A row being checked off goes quiet: no date.
            if (!checking) DueLabel(task, strings, today)
        }
    }
}

@Composable
private fun InboxRow(item: TodoTask, openApp: Action, height: Dp) {
    Row(
        modifier = GlanceModifier.fillMaxWidth().height(height).clickable(openApp),
        verticalAlignment = Alignment.CenterVertically,
    ) {
        Box(modifier = GlanceModifier.width(WidgetDimens.checkTarget).fillMaxHeight(), contentAlignment = Alignment.Center) {
            TintedIcon(R.drawable.ic_inbox_dot, WidgetColors.primary, 10.dp)
        }
        Text(
            item.name,
            style = TextStyle(color = WidgetColors.onSurface, fontSize = 14.sp),
            maxLines = 1,
            modifier = GlanceModifier.defaultWeight().padding(end = 12.dp),
        )
    }
}

@Composable
private fun Checkbox(filled: Boolean) {
    Box(modifier = GlanceModifier.size(WidgetDimens.checkbox), contentAlignment = Alignment.Center) {
        if (filled) {
            TintedIcon(R.drawable.ic_checkbox_filled, WidgetColors.primary, WidgetDimens.checkbox)
            TintedIcon(R.drawable.ic_check_mark, WidgetColors.onPrimary, 14.dp)
        } else {
            TintedIcon(R.drawable.ic_checkbox_open, WidgetColors.outline, WidgetDimens.checkbox)
        }
    }
}

/** Right-aligned due date; red when overdue. */
@Composable
private fun DueLabel(task: TodoTask, strings: WidgetStrings, today: LocalDate) {
    val due = dueLabel(task.dueDate, today, strings.todayLabel) ?: return
    val overdue = task.isOverdue(today)
    Spacer(GlanceModifier.width(8.dp))
    Text(
        due,
        style = TextStyle(
            color = if (overdue) WidgetColors.error else WidgetColors.onSurfaceVariant,
            fontSize = 12.sp,
            textAlign = TextAlign.End,
        ),
        maxLines = 1,
    )
}
