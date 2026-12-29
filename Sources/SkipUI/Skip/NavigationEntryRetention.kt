// Copyright 2026 Skip
// SPDX-License-Identifier: MPL-2.0
package skip.ui

import android.content.ComponentCallbacks2
import android.content.res.Configuration
import androidx.compose.animation.core.AnimationConstants.UnspecifiedTime
import androidx.compose.animation.core.AnimationState
import androidx.compose.animation.core.CubicBezierEasing
import androidx.compose.animation.core.animateTo
import androidx.compose.animation.core.tween
import androidx.compose.foundation.focusGroup
import androidx.compose.foundation.interaction.MutableInteractionSource
import androidx.compose.foundation.interaction.collectIsPressedAsState
import androidx.compose.foundation.layout.Box
import androidx.compose.material3.ExperimentalMaterial3Api
import androidx.compose.material3.FilledIconButton
import androidx.compose.material3.IconButton
import androidx.compose.material3.IconButtonColors
import androidx.compose.material3.IconButtonDefaults
import androidx.compose.material3.LocalRippleConfiguration
import androidx.compose.runtime.Composable
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.runtime.DisposableEffect
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.SideEffect
import androidx.compose.runtime.State
import androidx.compose.runtime.compositionLocalOf
import androidx.compose.runtime.derivedStateOf
import androidx.compose.runtime.getValue
import androidx.compose.runtime.key
import androidx.compose.runtime.mutableFloatStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberUpdatedState
import androidx.compose.runtime.setValue
import androidx.compose.runtime.snapshotFlow
import androidx.compose.runtime.withFrameNanos
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clipToBounds
import androidx.compose.ui.focus.focusProperties
import androidx.compose.ui.focus.onFocusChanged
import androidx.compose.ui.graphics.graphicsLayer
import androidx.compose.ui.input.pointer.PointerEventPass
import androidx.compose.ui.input.pointer.pointerInput
import androidx.compose.ui.layout.onPlaced
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.platform.LocalFocusManager
import androidx.compose.ui.semantics.clearAndSetSemantics
import androidx.compose.ui.zIndex
import androidx.lifecycle.Lifecycle
import androidx.lifecycle.compose.LocalLifecycleOwner
import androidx.lifecycle.compose.rememberLifecycleOwner
import androidx.navigation3.runtime.NavEntry
import androidx.navigation3.runtime.NavEntryDecorator
import androidx.navigation3.runtime.NavKey
import androidx.navigation3.runtime.rememberDecoratedNavEntries
import androidx.navigationevent.NavigationEventInfo
import androidx.navigationevent.NavigationEventTransitionState.InProgress
import androidx.navigationevent.compose.LocalNavigationEventDispatcherOwner
import androidx.navigationevent.compose.NavigationBackHandler
import androidx.navigationevent.compose.rememberNavigationEventDispatcherOwner
import androidx.navigationevent.compose.rememberNavigationEventState
import kotlin.math.abs
import kotlinx.coroutines.CompletableDeferred
import kotlinx.coroutines.flow.collectLatest
import kotlinx.coroutines.flow.first

// Keep visibility reads in small restartable effects, outside the view's composition scope.
internal val LocalNavigationEntryHidden = compositionLocalOf<State<Boolean>?> { null }

internal fun <T> PreferenceCollector<T>.inEntry(entry: State<Boolean>?): PreferenceCollector<T> =
    if (entry == null) this else PreferenceCollector(key, state, isErasable, entry)

internal fun PreferenceCollector<*>.isHiddenFromEntry(source: State<Boolean>?) =
    isErasable && source != null && entry !== source && source.value

@Composable
internal fun OnAppearEffect(action: (() -> Unit)?) {
    if (LocalNavigationEntryHidden.current?.value != true) {
        val first = remember { booleanArrayOf(true) }
        if (first[0]) SideEffect {
            first[0] = false
            action?.invoke()
        }
    }
}

@Composable
internal fun OnDisappearEffect(action: (() -> Unit)?) {
    val currentAction by rememberUpdatedState(action)
    if (LocalNavigationEntryHidden.current?.value != true) {
        DisposableEffect(Unit) {
            onDispose { currentAction?.invoke() }
        }
    }
}

@Composable
internal fun VisibleTaskEffect(key: Any?, start: () -> () -> Unit) {
    if (LocalNavigationEntryHidden.current?.value != true) {
        DisposableEffect(key) {
            val cancel = start()
            onDispose { cancel() }
        }
    }
}

@Suppress("DEPRECATION")
@Composable
private fun TrimCoveredPages(onTrim: () -> Unit) {
    val app = LocalContext.current.applicationContext
    val trim by rememberUpdatedState(onTrim)
    DisposableEffect(app) {
        val callback = object : ComponentCallbacks2 {
            override fun onConfigurationChanged(newConfig: Configuration) {}
            override fun onLowMemory() = trim()
            override fun onTrimMemory(level: Int) {
                if (level >= ComponentCallbacks2.TRIM_MEMORY_RUNNING_LOW) trim()
            }
        }
        app.registerComponentCallbacks(callback)
        onDispose { app.unregisterComponentCallbacks(callback) }
    }
}

private data class EntryInfo(val id: Any) : NavigationEventInfo()

private class Page(val entry: NavEntry<NavKey>, val depth: Int) {
    val id get() = entry.contentKey
}

private enum class BackPhase { Tracking, Cancel, Commit, Complete }

private val slide = CubicBezierEasing(.32f, .32f, .36f, .85f)

// The two moving entries keep their placement. Delay path mutation on Back
// until the last frame so reactivating the parent cannot stall the slide.
@OptIn(ExperimentalMaterial3Api::class)
@Composable
internal fun RetainedNavDisplay(
    retainedPredecessors: Int,
    backStack: kotlin.collections.List<NavKey>,
    modifier: Modifier,
    onBack: () -> Unit,
    entryDecorators: kotlin.collections.List<NavEntryDecorator<NavKey>>,
    entryProvider: (NavKey) -> NavEntry<NavKey>,
) {
    val entries = rememberDecoratedNavEntries(backStack, entryDecorators, entryProvider)
    val top = Page(entries.last(), entries.lastIndex)
    val previous = entries.getOrNull(top.depth - 1)?.let { Page(it, top.depth - 1) }
    val mounted = remember { mutableSetOf<Any>() }
    val parent = LocalNavigationEntryHidden.current
    val events = rememberNavigationEventState(EntryInfo(top.id), entries.dropLast(1).map { EntryInfo(it.contentKey) })
    var origin by remember { mutableStateOf(top) }
    var preview by remember { mutableStateOf<Page?>(null) }
    var gesture by remember { mutableStateOf(BackPhase.Cancel) }
    val currentTop by rememberUpdatedState(top)

    val back by rememberUpdatedState(onBack)
    var toolbar by remember { mutableStateOf(false) }
    fun pop() {
        if (gesture == BackPhase.Commit) return
        if (previous == null || origin.id != top.id) {
            back()
            return
        }
        toolbar = preview == null
        preview = previous
        gesture = BackPhase.Commit
    }
    val click = rememberUpdatedState { pop() }
    NavigationBackHandler(state = events, isBackEnabled = previous != null && parent?.value != true,
        onBackCancelled = { gesture = BackPhase.Cancel }, onBackCompleted = { pop() })

    // Observe the start separately so that subsequent samples never invalidate composition.
    LaunchedEffect(events, top.id, previous?.id, origin.id) {
        if (previous == null || origin.id != top.id) return@LaunchedEffect
        snapshotFlow { events.transitionState is InProgress }.collect { active ->
            if (active && gesture != BackPhase.Commit) {
                toolbar = false
                preview = previous
                gesture = BackPhase.Tracking
            }
        }
    }

    val changing = origin.id != top.id
    val target = if (changing) top else preview
    val previewing = preview != null && preview?.id == target?.id
    val predictive = previewing && !toolbar
    val progress = remember(origin.id, target?.id) { mutableFloatStateOf(0f) }
    val warm = remember(progress) { target?.id in mounted }
    val placed = remember(progress) { CompletableDeferred<Unit>() }
    LaunchedEffect(progress) {
        if (target == null) return@LaunchedEffect
        if (!warm) placed.await()
        var dragFrame = UnspecifiedTime
        suspend fun slideTo(goal: Float) {
            val start = progress.floatValue
            val startFrame = dragFrame
            dragFrame = UnspecifiedTime
            if (goal != start) {
                val spec = tween<Float>((280 * abs(goal - start)).toInt(), easing = slide)
                // Continue from a moving drag without replaying its last position for a frame.
                val motion = AnimationState(initialValue = start, lastFrameTimeNanos = startFrame)
                motion.animateTo(goal, spec, sequentialAnimation = startFrame != UnspecifiedTime) {
                    progress.floatValue = value
                }
            }
        }
        suspend fun settle(goal: Float) {
            slideTo(goal)
            origin = currentTop
            gesture = BackPhase.Cancel
            preview = null
        }
        if (!previewing) {
            // Give the newly placed page a frame to apply its title and inset preferences.
            if (!warm) withFrameNanos { }
            settle(1f)
            return@LaunchedEffect
        }
        // Release interrupts tracking directly, without waiting for a recomposition or
        // comparing wall time to a particular display's refresh period.
        snapshotFlow { if (currentTop.id == origin.id) gesture else BackPhase.Complete }.collectLatest { phase ->
            when (phase) {
                BackPhase.Cancel -> settle(0f)
                BackPhase.Complete -> settle(1f)
                BackPhase.Commit -> {
                    slideTo(1f)
                    withFrameNanos { }
                    if (currentTop.id == origin.id) {
                        back()
                        // A changed path selects Complete above and cancels rollback.
                        // A binding that rejects the pop leaves the old page current.
                        gesture = BackPhase.Cancel
                    }
                }
                BackPhase.Tracking -> {
                    if (warm) {
                        snapshotFlow { (events.transitionState as? InProgress)?.latestEvent?.progress }
                            .collectLatest { sample ->
                                // Idle arrives with release. Leave its timestamp for slideTo.
                                if (sample != null && sample != progress.floatValue) {
                                    progress.floatValue = sample
                                    // Only continue from a sample that reached a frame. A
                                    // stationary frame (a hold) starts a fresh clock on release.
                                    dragFrame = UnspecifiedTime
                                    withFrameNanos { dragFrame = it }
                                    withFrameNanos { dragFrame = UnspecifiedTime }
                                }
                            }
                        return@collectLatest
                    }
                    // Catch up in either direction after a costly first layout. Sleep at a held position.
                    while (true) {
                        snapshotFlow { (events.transitionState as? InProgress)?.latestEvent?.progress }
                            .first { it != null && it != progress.floatValue }
                        withFrameNanos {
                            val sample = (events.transitionState as? InProgress)?.latestEvent ?: return@withFrameNanos
                            val delta = sample.progress - progress.floatValue
                            progress.floatValue += delta.coerceIn(-.06f, .06f)
                        }
                    }
                }
            }
        }
    }

    val guard = if (target == null) Modifier else Modifier.pointerInput(Unit) {
        awaitPointerEventScope {
            while (true) awaitPointerEvent(PointerEventPass.Initial).changes.forEach { it.consume() }
        }
    }
    // Never precompose deep links or refill an evicted slot just because a pop
    // moved it into the window. Keep both participants until motion finishes.
    var trimmed by remember { mutableStateOf(false) }
    LaunchedEffect(top.id) { if (top.depth > origin.depth) trimmed = false }
    TrimCoveredPages { trimmed = true }
    val pages = buildList {
        add(origin)
        if (target != null) add(target)
        if (!trimmed) {
            for (index in (top.depth - retainedPredecessors).coerceAtLeast(0) until top.depth) {
                val entry = entries[index]
                if (entry.contentKey in mounted && entry.contentKey != origin.id && entry.contentKey != target?.id) {
                    add(Page(entry, index))
                }
            }
        }
    }
    Box(modifier.clipToBounds().then(guard), propagateMinConstraints = true) {
        for (page in pages) key(page.id) {
            DisposableEffect(Unit) {
                mounted.add(page.id)
                onDispose { mounted.remove(page.id) }
            }
            val outgoing = page === origin
            val incoming = page === target
            val current = rememberUpdatedState(page.id == top.id)
            val hidden = remember(parent) { derivedStateOf { !current.value || parent?.value == true } }
            val lifecycle = when {
                hidden.value -> Lifecycle.State.CREATED
                target != null -> Lifecycle.State.STARTED
                else -> Lifecycle.State.RESUMED
            }
            val owner = rememberLifecycleOwner(maxLifecycle = lifecycle)
            // The lifecycle cap alone does not disable nested NavDisplay handlers.
            val dispatcher = rememberNavigationEventDispatcherOwner(enabled = !hidden.value)
            val focus = LocalFocusManager.current
            val focused = remember { mutableStateOf(false) }
            if (hidden.value && focused.value) SideEffect { focus.clearFocus(force = true) }
            val semantics = if (hidden.value) Modifier.clearAndSetSemantics {} else Modifier
            val layout = if (incoming && !warm) Modifier.onPlaced { placed.complete(Unit) } else Modifier
            val direction = if (target != null && target.depth < origin.depth) -1f else 1f
            val entry = remember { page.entry }
            val moving = predictive && (incoming || outgoing)
            Box(semantics.then(layout).zIndex(page.depth.toFloat())
                .onFocusChanged { focused.value = it.hasFocus }
                .focusProperties { onEnter = { if (hidden.value) cancelFocusChange() } }
                .focusGroup().graphicsLayer {
                    val x = when {
                        !incoming && !outgoing -> -1f
                        target == null -> 0f
                        incoming -> direction * (1f - progress.floatValue)
                        else -> -direction * progress.floatValue
                    }
                    translationX = x * size.width
                    alpha = if (moving) 1f else 1f - abs(x)
                }, propagateMinConstraints = true) {
                val ripple = if (target != null && outgoing) null else LocalRippleConfiguration.current
                CompositionLocalProvider(LocalLifecycleOwner provides owner, LocalNavigationEntryHidden provides hidden,
                    LocalNavigationEventDispatcherOwner provides dispatcher,
                    LocalPredictiveBack provides rememberUpdatedState(moving),
                    LocalStackBack provides click, LocalRippleConfiguration provides ripple) {
                    entry.Content()
                }
            }
        }
    }
}

internal val LocalStackBack = compositionLocalOf<State<() -> Unit>?> { null }

// RenderThread can keep drawing a released ripple for the duration of a
// pop. Give immediate press feedback without running a competing animation.
@OptIn(ExperimentalMaterial3Api::class)
@Composable
internal fun RetainedBackButton(
    filled: Boolean, colors: IconButtonColors?, onClick: () -> Unit, content: @Composable () -> Unit
) {
    val interaction = remember { MutableInteractionSource() }
    val pressed = interaction.collectIsPressedAsState()
    val modifier = Modifier.graphicsLayer { alpha = if (pressed.value) 0.65f else 1f }
    CompositionLocalProvider(LocalRippleConfiguration provides null) {
        if (filled) {
            FilledIconButton(onClick, modifier, colors = colors ?: IconButtonDefaults.filledIconButtonColors(),
                interactionSource = interaction, content = content)
        } else {
            IconButton(onClick, modifier, colors = colors ?: IconButtonDefaults.iconButtonColors(),
                interactionSource = interaction, content = content)
        }
    }
}
