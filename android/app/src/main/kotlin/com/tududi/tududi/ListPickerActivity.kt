package com.tududi.tududi

import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.os.Bundle
import androidx.activity.ComponentActivity
import androidx.activity.compose.BackHandler
import androidx.activity.compose.setContent
import androidx.compose.animation.AnimatedVisibility
import androidx.compose.animation.core.CubicBezierEasing
import androidx.compose.animation.core.animateFloatAsState
import androidx.compose.animation.core.tween
import androidx.compose.animation.fadeIn
import androidx.compose.animation.fadeOut
import androidx.compose.animation.slideInVertically
import androidx.compose.animation.slideOutVertically
import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.interaction.MutableInteractionSource
import androidx.compose.foundation.isSystemInDarkTheme
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.navigationBarsPadding
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.ColorScheme
import androidx.compose.material3.Icon
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Surface
import androidx.compose.material3.Text
import androidx.compose.material3.darkColorScheme
import androidx.compose.material3.dynamicDarkColorScheme
import androidx.compose.material3.dynamicLightColorScheme
import androidx.compose.material3.lightColorScheme
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.collectAsState
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.res.painterResource
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.selected
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.core.view.WindowCompat
import androidx.glance.appwidget.GlanceAppWidgetManager
import com.tududi.core.data.BoardState
import com.tududi.core.data.TaskPage
import com.tududi.tududi.widget.TaskWidget
import com.tududi.tududi.widget.WidgetStrings
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.NonCancellable
import kotlinx.coroutines.delay
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.launch
import kotlinx.coroutines.withContext

/**
 * The widget's list picker: a bottom sheet over a dimmed home screen, opened by tapping the
 * widget's list name. Purely tap-driven (no text field, so no keyboard). Picking a list switches
 * that widget instance to it.
 */
class ListPickerActivity : ComponentActivity() {

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        @Suppress("DEPRECATION")
        overridePendingTransition(0, 0)
        WindowCompat.setDecorFitsSystemWindows(window, false)
        val appWidgetId = intent.getIntExtra(AppWidgetManager.EXTRA_APPWIDGET_ID, AppWidgetManager.INVALID_APPWIDGET_ID)
        if (appWidgetId == AppWidgetManager.INVALID_APPWIDGET_ID) {
            finish()
            return
        }
        val strings = WidgetStrings.from(this)
        val board = MutableStateFlow(BoardState())
        setContent {
            val scope = rememberCoroutineScope()
            var current by remember { mutableStateOf<TaskPage?>(null) }
            LaunchedEffect(Unit) {
                val glanceId = runCatching { GlanceAppWidgetManager(this@ListPickerActivity).getGlanceIdBy(appWidgetId) }.getOrNull()
                current = glanceId?.let { TaskWidget.currentPage(this@ListPickerActivity, it) } ?: TaskPage.TODAY
                // The core opens the Keystore-backed vault; keep that off the main thread.
                val repo = withContext(Dispatchers.IO) { tududa.core.repository.also { it.restoreCache() } }
                launch { repo.state.collect { board.value = it } }
                launch(Dispatchers.IO) { runCatching { repo.refreshIfStale() } }
            }
            PickerTheme {
                ListPickerSheet(
                    strings = strings,
                    board = board,
                    current = current,
                    onPick = { page ->
                        scope.launch {
                            withContext(NonCancellable) {
                                runCatching {
                                    val glanceId = GlanceAppWidgetManager(this@ListPickerActivity).getGlanceIdBy(appWidgetId)
                                    TaskWidget.showPage(applicationContext, glanceId, page)
                                }
                            }
                        }
                    },
                    onClosed = ::close,
                )
            }
        }
    }

    private fun close() {
        if (isFinishing) return
        finish()
        @Suppress("DEPRECATION")
        overridePendingTransition(0, 0)
    }

    companion object {
        fun intent(context: Context, appWidgetId: Int): Intent =
            Intent(context, ListPickerActivity::class.java)
                .putExtra(AppWidgetManager.EXTRA_APPWIDGET_ID, appWidgetId)
                // One PendingIntent per widget instance.
                .setData(Uri.parse("tududa-widget://lists/$appWidgetId"))
                .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TASK or Intent.FLAG_ACTIVITY_NO_ANIMATION)
    }
}

// Material 3 motion tokens.
private val EmphasizedDecelerate = CubicBezierEasing(0.05f, 0.7f, 0.1f, 1f)
private val EmphasizedAccelerate = CubicBezierEasing(0.3f, 0f, 0.8f, 0.15f)
private const val ENTER_MS = 320
private const val EXIT_MS = 200

@Composable
private fun ListPickerSheet(
    strings: WidgetStrings,
    board: StateFlow<BoardState>,
    current: TaskPage?,
    onPick: (TaskPage) -> Unit,
    onClosed: () -> Unit,
) {
    var visible by remember { mutableStateOf(false) }
    var closing by remember { mutableStateOf(false) }
    LaunchedEffect(Unit) { visible = true }
    // Finish only once the exit animation has played.
    LaunchedEffect(closing) {
        if (closing) {
            visible = false
            delay(EXIT_MS.toLong())
            onClosed()
        }
    }
    fun dismiss() {
        closing = true
    }
    BackHandler { dismiss() }

    val scrim by animateFloatAsState(
        targetValue = if (visible) 0.45f else 0f,
        animationSpec = tween(if (visible) ENTER_MS else EXIT_MS),
        label = "scrim",
    )
    Box(
        modifier = Modifier
            .fillMaxSize()
            .background(Color.Black.copy(alpha = scrim))
            .clickable(interactionSource = remember { MutableInteractionSource() }, indication = null) { dismiss() },
        contentAlignment = Alignment.BottomCenter,
    ) {
        AnimatedVisibility(
            visible = visible,
            enter = slideInVertically(tween(ENTER_MS, easing = EmphasizedDecelerate)) { it / 2 } + fadeIn(tween(ENTER_MS / 2)),
            exit = slideOutVertically(tween(EXIT_MS, easing = EmphasizedAccelerate)) { it / 2 } + fadeOut(tween(EXIT_MS)),
        ) {
            Surface(
                modifier = Modifier
                    .fillMaxWidth()
                    // Swallow taps on the sheet itself.
                    .clickable(interactionSource = remember { MutableInteractionSource() }, indication = null) {},
                shape = RoundedCornerShape(topStart = 28.dp, topEnd = 28.dp),
                color = MaterialTheme.colorScheme.surfaceContainerLow,
            ) {
                val state by board.collectAsState()
                Column(
                    modifier = Modifier.navigationBarsPadding().padding(start = 12.dp, end = 12.dp, bottom = 16.dp),
                ) {
                    Box(Modifier.fillMaxWidth().padding(top = 12.dp, bottom = 8.dp), contentAlignment = Alignment.Center) {
                        Box(
                            Modifier
                                .size(width = 32.dp, height = 4.dp)
                                .clip(RoundedCornerShape(2.dp))
                                .background(MaterialTheme.colorScheme.onSurfaceVariant.copy(alpha = 0.4f)),
                        )
                    }
                    Text(
                        stringResource(R.string.lists_title),
                        style = MaterialTheme.typography.titleMedium,
                        color = MaterialTheme.colorScheme.onSurface,
                        modifier = Modifier.padding(start = 16.dp, top = 4.dp, bottom = 8.dp),
                    )
                    TaskPage.pickerOrder.forEach { page ->
                        ListRow(
                            page = page,
                            label = strings.title(page),
                            count = state.board?.tasksFor(page)?.size,
                            selected = page == current,
                            onClick = {
                                onPick(page)
                                dismiss()
                            },
                        )
                    }
                }
            }
        }
    }
}

@Composable
private fun ListRow(page: TaskPage, label: String, count: Int?, selected: Boolean, onClick: () -> Unit) {
    val colors = MaterialTheme.colorScheme
    val container = if (selected) colors.secondaryContainer else Color.Transparent
    val content = if (selected) colors.onSecondaryContainer else colors.onSurface
    val iconTint = when {
        selected -> colors.onSecondaryContainer
        page == TaskPage.OVERDUE && (count ?: 0) > 0 -> colors.error
        else -> colors.onSurfaceVariant
    }
    Row(
        modifier = Modifier
            .fillMaxWidth()
            .height(56.dp)
            .clip(RoundedCornerShape(28.dp))
            .background(container)
            .semantics { this.selected = selected }
            .clickable(role = Role.Button, onClick = onClick)
            .padding(horizontal = 16.dp),
        verticalAlignment = Alignment.CenterVertically,
        horizontalArrangement = Arrangement.Start,
    ) {
        Icon(painterResource(iconFor(page)), contentDescription = null, tint = iconTint, modifier = Modifier.size(24.dp))
        Spacer(Modifier.width(16.dp))
        Text(
            label,
            style = MaterialTheme.typography.bodyLarge,
            fontWeight = if (selected) FontWeight.SemiBold else FontWeight.Normal,
            color = content,
            modifier = Modifier.weight(1f),
        )
        if (count != null && count > 0) {
            Text(
                count.toString(),
                style = MaterialTheme.typography.labelLarge,
                color = if (selected) colors.onSecondaryContainer else colors.onSurfaceVariant,
            )
        }
    }
}

private fun iconFor(page: TaskPage): Int = when (page) {
    TaskPage.TODAY -> R.drawable.ic_list_today
    TaskPage.INBOX -> R.drawable.ic_list_inbox
    TaskPage.UPCOMING -> R.drawable.ic_list_upcoming
    TaskPage.OVERDUE -> R.drawable.ic_list_overdue
    TaskPage.SOMEDAY -> R.drawable.ic_list_someday
    TaskPage.DONE -> R.drawable.ic_list_done
}

/** Material You colors on Android 12+, the app's teal palette before; follows dark mode. */
@Composable
private fun PickerTheme(content: @Composable () -> Unit) {
    val dark = isSystemInDarkTheme()
    val context = LocalContext.current
    val scheme: ColorScheme = when {
        Build.VERSION.SDK_INT >= Build.VERSION_CODES.S -> if (dark) dynamicDarkColorScheme(context) else dynamicLightColorScheme(context)
        dark -> darkColorScheme(primary = Color(0xFF82D5CB), secondaryContainer = Color(0xFF334B47), onSecondaryContainer = Color(0xFFCCE8E3))
        else -> lightColorScheme(primary = Color(0xFF006A62), secondaryContainer = Color(0xFFCCE8E3), onSecondaryContainer = Color(0xFF051F1C))
    }
    MaterialTheme(colorScheme = scheme, content = content)
}
