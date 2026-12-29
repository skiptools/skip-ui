// Copyright 2026 Skip
// SPDX-License-Identifier: MPL-2.0
package skip.ui

import androidx.compose.runtime.Composable
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.runtime.State
import androidx.compose.runtime.compositionLocalOf
import androidx.compose.runtime.derivedStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberUpdatedState
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.CompositingStrategy
import androidx.compose.ui.graphics.graphicsLayer
import androidx.navigation3.runtime.NavEntry
import androidx.navigation3.runtime.NavEntryDecorator
import androidx.navigation3.runtime.NavKey
import androidx.navigation3.runtime.rememberDecoratedNavEntries
import androidx.navigation3.scene.SceneInfo
import androidx.navigation3.scene.SinglePaneSceneStrategy
import androidx.navigation3.scene.rememberSceneState
import androidx.navigation3.ui.LocalNavAnimatedContentScope
import androidx.navigation3.ui.NavDisplay
import androidx.navigation3.ui.defaultPopTransitionSpec
import androidx.navigation3.ui.defaultPredictivePopTransitionSpec
import androidx.navigation3.ui.defaultTransitionSpec
import androidx.navigationevent.NavigationEventTransitionState.InProgress
import androidx.navigationevent.compose.NavigationBackHandler
import androidx.navigationevent.compose.rememberNavigationEventState

internal val LocalPredictiveBack = compositionLocalOf<State<Boolean>?> { null }
private val LocalStackGesture = compositionLocalOf<State<Boolean>?> { null }

@Composable
internal fun Modifier.predictiveBackLayer(): Modifier {
    val moving = LocalPredictiveBack.current ?: return this
    return graphicsLayer {
        compositingStrategy = if (moving.value) CompositingStrategy.Offscreen else CompositingStrategy.Auto
    }
}

// Read the entry's own motion here, before a nested container such as TabView
// can provide another AnimatedContentScope. Only sample the gesture when a
// transition starts. It goes idle on UP, before the transition settles.
private val predictiveBackDecorator = NavEntryDecorator<NavKey> { entry ->
    val motion = LocalNavAnimatedContentScope.current.transition
    val gesture = LocalStackGesture.current
    val moving = remember(motion, motion.currentState, motion.targetState) {
        motion.currentState != motion.targetState && gesture?.value == true
    }
    CompositionLocalProvider(LocalPredictiveBack provides rememberUpdatedState(moving)) {
        entry.Content()
    }
}

// Use NavDisplay's scene overload to observe the same gesture as AndroidX.
// Keep its single-pane strategy, back handling and transition specifications.
@Composable
internal fun StackNavDisplay(
    backStack: kotlin.collections.List<NavKey>,
    modifier: Modifier,
    onBack: () -> Unit,
    transitions: NavDisplayTransitionOptions,
    entryDecorators: kotlin.collections.List<NavEntryDecorator<NavKey>>,
    entryProvider: (NavKey) -> NavEntry<NavKey>,
) {
    val entries = rememberDecoratedNavEntries(backStack, entryDecorators + predictiveBackDecorator, entryProvider)
    val scenes = rememberSceneState(entries, SinglePaneSceneStrategy(), onBack)
    val scene = scenes.currentScene
    val events = rememberNavigationEventState(SceneInfo(scene), scenes.previousScenes.map { SceneInfo(it) })
    NavigationBackHandler(state = events, isBackEnabled = scene.previousEntries.isNotEmpty(),
        onBackCompleted = { repeat(entries.size - scene.previousEntries.size) { onBack() } })
    val gesture = remember(events) { derivedStateOf { events.transitionState is InProgress } }
    CompositionLocalProvider(LocalStackGesture provides gesture) {
        NavDisplay(scenes, events, modifier,
            transitionSpec = { transitions.transitionSpec ?: defaultTransitionSpec<NavKey>()() },
            popTransitionSpec = { transitions.popTransitionSpec ?: defaultPopTransitionSpec<NavKey>()() },
            predictivePopTransitionSpec = { edge ->
                transitions.predictivePopTransitionSpec ?: defaultPredictivePopTransitionSpec<NavKey>()(edge)
            })
    }
}
