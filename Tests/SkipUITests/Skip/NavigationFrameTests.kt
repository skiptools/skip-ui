// Copyright 2026 Skip
package skip.ui

import androidx.compose.foundation.layout.*
import androidx.compose.runtime.*
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.drawWithContent
import androidx.compose.ui.layout.*
import androidx.compose.ui.test.junit4.createComposeRule
import androidx.compose.ui.test.onNodeWithText
import androidx.compose.ui.test.assertIsDisplayed
import androidx.compose.ui.unit.dp
import androidx.test.ext.junit.runners.AndroidJUnit4
import org.junit.Assert.*
import org.junit.Rule
import org.junit.Test
import org.junit.runner.RunWith

@RunWith(AndroidJUnit4::class)
class NavigationFrameTests {
    @get:Rule val rule = createComposeRule()

    private class Trace {
        val placements = mutableListOf<Int>()
        val draws = mutableListOf<Int>()
        var mounts = 0
        var compositions = 0
        var container: LayoutCoordinates? = null
        val marker = ComposeView { context ->
            SideEffect { compositions++ }
            DisposableEffect(Unit) { mounts++; onDispose {} }
            Box(context.modifier.fillMaxSize().onGloballyPositioned {
                placements.add((container?.localPositionOf(it, androidx.compose.ui.geometry.Offset.Zero) ?: it.positionInRoot()).y.toInt())
            }.drawWithContent {
                draws.add(placements.last())
                drawContent()
            })
        }
        fun check() {
            println("placements=$placements draws=$draws mounts=$mounts compositions=$compositions")
            assertEquals(1, mounts)
            assertTrue(draws.isNotEmpty())
            assertEquals(listOf(placements.last()), draws.distinct())
            assertEquals(1, placements.distinct().size)
        }
    }

    @Test fun inline() = first("inline")
    @Test fun large() = first("large")
    @Test fun untitled() = first("untitled")
    @Test fun hidden() = first("hidden")
    @Test fun titlelessHint() = first("titlelessHint")
    @Test fun bridgedTitlelessHint() = first("bridgedTitlelessHint")
    @Test fun hinted() = first("hinted")
    @Test fun nested() = first("nested")
    @Test fun tab() = first("tab")
    @Test fun tabInsideStack() = first("tabInside")
    @Test fun inlineTabInsideStack() = first("inlineTabInside")

    private fun first(kind: String) {
        val trace = Trace()
        rule.mainClock.autoAdvance = false
        var owner: android.view.View? = null
        rule.setContent {
            owner = androidx.compose.ui.platform.LocalView.current
            PresentationRoot(context = ComposeContext()) { context ->
                val stack = NavigationStack {
                    ComposeBuilder { ctx ->
                        val titled = trace.marker.navigationTitle("Test")
                            .navigationBarTitleDisplayMode(if (kind == "large") NavigationBarItem.TitleDisplayMode.large else NavigationBarItem.TitleDisplayMode.inline_)
                        val view = when(kind) {
                            "untitled", "titlelessHint", "bridgedTitlelessHint" -> trace.marker
                            "hidden" -> titled.toolbarVisibility(Visibility.hidden, ToolbarPlacement.navigationBar)
                            "tabInside", "inlineTabInside" -> TabView {
                                val selected = if (kind == "tabInside") trace.marker.navigationTitle("Test") else titled
                                selected.tabItem { Text(verbatim = "Tab") }
                            }
                            "nested" -> ComposeView { titled.Compose(it) }
                            else -> titled
                        }
                        view.Compose(ctx)
                    }
                }
                when(kind) {
                    "titlelessHint" -> stack.navigationStackLayoutHints().layoutImplementationVersion(3).Compose(context)
                    "bridgedTitlelessHint" -> stack.navigationStackLayoutHints(Text(verbatim = ""), bridgedExpectedTitleDisplayMode = null).layoutImplementationVersion(3).Compose(context)
                    "hinted" -> stack.navigationStackLayoutHints(Text(verbatim = "Test"), ToolbarTitleDisplayMode.inline_).layoutImplementationVersion(3).Compose(context)
                    "tab" -> TabView { ComposeBuilder { stack.tabItem { Text(verbatim = "Tab") }.Compose(it) } }.layoutImplementationVersion(3).Compose(context)
                    else -> stack.layoutImplementationVersion(3).Compose(context)
                }
            }
        }
        // Force each frame to draw separately. Waiting for idle alone coalesces
        // the first few draws and hides an incorrect initial bar.
        repeat(8) {
            rule.mainClock.advanceTimeByFrame()
            rule.runOnIdle { owner!!.draw(android.graphics.Canvas()) }
        }
        rule.mainClock.autoAdvance = true
        rule.runOnIdle {
            trace.check()
            assertEquals(1, trace.compositions)
            if (kind.endsWith("Hint") || kind == "hidden" || kind == "untitled") {
                assertEquals(0, trace.placements.last())
            } else {
                assertTrue(trace.placements.last() > 0)
            }
        }
    }

    @Test fun revisitTab() {
        val selected = mutableIntStateOf(0)
        val trace = Trace()
        val mode = mutableStateOf(NavigationBarItem.TitleDisplayMode.inline_)
        rule.setContent {
            PresentationRoot(context = ComposeContext()) { context ->
                TabView(selection = Binding({ selected.intValue }, { selected.intValue = it })) {
                    ComposeBuilder { ctx ->
                        NavigationStack {
                            ComposeBuilder { inner ->
                                ComposeView {
                                    trace.marker.navigationTitle("Title").navigationBarTitleDisplayMode(mode.value).Compose(it)
                                }.Compose(inner)
                            }
                        }.tabItem { Text(verbatim = "One") }.tag(0).Compose(ctx)
                        Text(verbatim = "Other").tabItem { Text(verbatim = "Two") }.tag(1).Compose(ctx)
                    }
                }.layoutImplementationVersion(3).Compose(context)
            }
        }
        var original = 0
        rule.runOnIdle {
            original = trace.placements.last()
            assertEquals(listOf(original), trace.placements.distinct())
            selected.intValue = 1
        }
        rule.runOnIdle {
            println("restore = fresh ${trace.placements}")
            trace.placements.clear()
            selected.intValue = 0
        }
        rule.runOnIdle {
            println("restore = warm ${trace.placements}")
            assertEquals(listOf(original), trace.placements.distinct())
            selected.intValue = 1
        }
        rule.runOnIdle {
            trace.placements.clear()
            mode.value = NavigationBarItem.TitleDisplayMode.large
            selected.intValue = 0
        }
        rule.runOnIdle {
            println("restore = changed ${trace.placements}")
            assertEquals(1, trace.placements.distinct().size)
            assertTrue(trace.placements.first() > original)
        }
    }

    @Test fun pushAndPop() {
        val path = mutableStateOf(skip.lib.Array<Int>())
        val root = Trace()
        val destination = Trace()
        rule.setContent {
            PresentationRoot(context = ComposeContext()) { context ->
                NavigationStack(path = Binding({ path.value }, { path.value = it })) {
                    ComposeBuilder { ctx ->
                        root.marker.navigationTitle("Root")
                            .navigationBarTitleDisplayMode(NavigationBarItem.TitleDisplayMode.inline_)
                            .navigationDestination(for_ = Int::class) {
                                destination.marker.navigationTitle("Large")
                                    .navigationBarTitleDisplayMode(NavigationBarItem.TitleDisplayMode.large)
                            }.Compose(ctx)
                    }
                }.layoutImplementationVersion(3).Compose(context)
            }
        }
        rule.runOnIdle { path.value = skip.lib.arrayOf(1) }
        rule.runOnIdle {
            destination.check()
            assertTrue(destination.placements.last() > root.placements.first())
            path.value = skip.lib.Array()
        }
        rule.runOnIdle {
            assertEquals(1, root.placements.distinct().size)
            assertTrue(root.draws.isNotEmpty())
        }
    }

    @Test fun sheet() {
        val trace = Trace()
        val presented = mutableStateOf(true)
        rule.setContent {
            PresentationRoot(context = ComposeContext()) { context ->
                Text(verbatim = "Host").sheet(isPresented = Binding({ presented.value }, { presented.value = it })) {
                    // Measure in the sheet's coordinates so the presentation animation
                    // itself is not mistaken for a change in navigation bar height.
                    ComposeView { ctx ->
                        Box(Modifier.fillMaxSize().onPlaced { trace.container = it }) {
                            NavigationStack { trace.marker.navigationTitle("Sheet")
                                .navigationBarTitleDisplayMode(NavigationBarItem.TitleDisplayMode.inline_) }.Compose(ctx)
                        }
                    }
                }.layoutImplementationVersion(3).Compose(context)
            }
        }
        rule.runOnIdle { trace.check() }
    }

    @Test fun deferredTitleWithHint() {
        val trace = Trace()
        rule.setContent {
            PresentationRoot(context = ComposeContext()) { context ->
                NavigationStack {
                    ComposeBuilder { ctx ->
                        trace.marker.Compose(ctx)
                        GeometryReader {
                            Text(verbatim = "Child").navigationTitle("Later")
                                .navigationBarTitleDisplayMode(NavigationBarItem.TitleDisplayMode.inline_)
                        }.Compose(ctx)
                    }
                }.navigationStackLayoutHints(Text(verbatim = "Later"), ToolbarTitleDisplayMode.inline_).layoutImplementationVersion(3).Compose(context)
            }
        }
        rule.runOnIdle {
            trace.check()
            assertTrue(trace.placements.first() > 0)
        }
    }

    @Test fun floatingToolbarActionsRemainReachableAfterMaterialCollapse() {
        rule.setContent {
            PresentationRoot(context = ComposeContext()) { ctx ->
                NavigationStack {
                    Text(verbatim = "Body").toolbar {
                        ToolbarItemGroup(placement = ToolbarItemPlacement.bottomBar) {
                            ComposeBuilder { c ->
                                Text(verbatim = "Left").Compose(c)
                                Spacer().Compose(c)
                                Text(verbatim = "Right").Compose(c)
                                ComposeResult.ok
                            }
                        }
                    }
                }.layoutImplementationVersion(3).Compose(ctx)
            }
        }
        // Material adds a collapse action even when all the content is in
        // the always-visible center slot. Exercise collapse and expand.
        repeat(2) {
            val actions = androidx.compose.ui.semantics.SemanticsActions.CustomActions
            val toolbar = rule.onNode(androidx.compose.ui.test.SemanticsMatcher.keyIsDefined(actions))
            val action = toolbar.fetchSemanticsNode().config[actions].single()
            rule.runOnIdle { assertTrue(action.action()) }
            rule.waitForIdle()
            rule.onNodeWithText("Left", true).assertIsDisplayed()
            rule.onNodeWithText("Right", true).assertIsDisplayed()
        }
    }
}
