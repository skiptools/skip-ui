// Copyright 2026 Skip
// SPDX-License-Identifier: MPL-2.0
package skip.ui

import androidx.activity.ComponentActivity
import androidx.compose.foundation.layout.*
import androidx.compose.runtime.*
import androidx.compose.ui.Modifier
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.layout.*
import androidx.compose.ui.platform.*
import androidx.compose.ui.semantics.SemanticsProperties
import androidx.compose.ui.test.*
import androidx.compose.ui.test.junit4.createAndroidComposeRule
import androidx.compose.ui.unit.*
import androidx.test.ext.junit.runners.AndroidJUnit4
import org.junit.Assert.*
import org.junit.Rule
import org.junit.Test
import org.junit.runner.RunWith

@RunWith(AndroidJUnit4::class)
class NavigationRegressionTests {
    @get:Rule val rule = createAndroidComposeRule<ComponentActivity>()

    private fun show(view: () -> View) {
        rule.setContent {
            CompositionLocalProvider(LocalDensity provides Density(1f)) {
                PresentationRoot(context = remember { ComposeContext() }) { ctx ->
                    view().layoutImplementationVersion(3).Compose(ctx)
                }
            }
        }
    }

    @Test fun subcomposedTabLabelAndIcon() {
        show {
            TabView {
                Text(verbatim = "Page").tabItem {
                    Label(title = {
                        Text(verbatim = "Explore").background {
                            EllipticalGradient(colors = skip.lib.arrayOf(Color.red, Color.blue))
                        }
                    }, icon = { Image(systemName = "house") })
                }
            }.material3NavigationBar { options ->
                options.copy(itemIcon = {
                    BoxWithConstraints {
                        Box(Modifier.size(minOf(20.dp, maxWidth)).testTag("custom"))
                    }
                })
            }
        }
        rule.onNodeWithText("Explore").assertIsDisplayed()
        rule.onNodeWithTag("custom", useUnmergedTree = true).assertIsDisplayed()
    }

    @Test fun labeledTabDoesNotExposeSymbolName() {
        show { TabView { Text(verbatim = "Page").tabItem { Label(title = "Explore", systemImage = "house") } } }
        val tab = rule.onNode(hasText("Explore").and(hasClickAction())).fetchSemanticsNode()
        assertFalse("house" in tab.config.getOrElse(SemanticsProperties.ContentDescription) { emptyList() })
    }

    @Test fun initiallyHiddenTabBar() = hiddenTab(false)
    @Test fun initiallyHiddenTabBarFromStack() = hiddenTab(true)

    private fun hiddenTab(nested: Boolean) {
        val heights = mutableListOf<Int>()
        rule.mainClock.autoAdvance = false
        show {
            TabView {
                val page = ComposeView { c ->
                    Box(c.modifier.fillMaxSize().onGloballyPositioned { heights.add(it.size.height) })
                }.toolbarVisibility(Visibility.hidden, ToolbarPlacement.tabBar)
                val entry = if (nested) NavigationStack { page } else page
                entry.tabItem { Text(verbatim = "Main") }
            }
        }
        repeat(8) { rule.mainClock.advanceTimeByFrame(); rule.waitForIdle() }
        rule.mainClock.autoAdvance = true
        rule.onNodeWithTag("skip_ui_automation_tab_bar", useUnmergedTree = true).assertDoesNotExist()
        assertEquals(listOf(heights.last()), heights.distinct())
    }

    @Test fun conditionalBottomItemReleasesSpace() {
        val visible = mutableStateOf(false)
        var height = 0
        show {
            NavigationStack {
                ComposeView { c ->
                    Box(c.modifier.fillMaxSize().onGloballyPositioned { height = it.size.height })
                }.toolbar {
                    ToolbarItem(ToolbarItemPlacement.bottomBar) {
                        ComposeBuilder { c ->
                            if (visible.value) Text(verbatim = "Delete").Compose(c)
                            ComposeResult.ok
                        }
                    }
                }
            }
        }
        val full = rule.onAllNodes(isRoot()).onFirst().fetchSemanticsNode().size.height
        assertEquals(full, height)
        rule.runOnIdle { visible.value = true }
        rule.onNodeWithText("Delete").assertIsDisplayed()
        assertTrue(height < full)
        rule.runOnIdle { visible.value = false }
        rule.waitForIdle()
        assertEquals(full, height)
    }

    // iOS 18.6 and 27.3 report zero throughout the row's passage under both bars.
    @Test fun scrollingRowKeepsZeroInsets() {
        val reader = mutableSetOf<Pair<Double, Double>>()
        val changes = mutableSetOf<Double>()
        var y = 0f
        show {
            NavigationStack {
                ScrollView { VStack(spacing = 0.0) { ComposeBuilder { d ->
                    Text(verbatim = "Header").frame(height = 300.0).Compose(d)
                    GeometryReader { proxy ->
                        val insets = proxy.safeAreaInsets
                        ComposeView { c ->
                            SideEffect { reader.add(insets.top to insets.bottom) }
                            Box(c.modifier.fillMaxSize().onGloballyPositioned { y = it.positionInRoot().y })
                        }
                    }.frame(height = 80.0).onGeometryChange(for_ = Double::class,
                        of = { it.safeAreaInsets.top + it.safeAreaInsets.bottom },
                        action = { changes.add(it) }).Compose(d)
                    for (i in 0..39) Text(verbatim = "Row $i").frame(height = 40.0).Compose(d)
                    ComposeResult.ok
                } } }.navigationTitle("Title").navigationBarTitleDisplayMode(NavigationBarItem.TitleDisplayMode.inline_)
            }
        }
        rule.runOnIdle {
            val mask = androidx.core.view.WindowInsetsCompat.Type.systemBars()
            androidx.core.view.ViewCompat.dispatchApplyWindowInsets(rule.activity.window.decorView,
                androidx.core.view.WindowInsetsCompat.Builder().setInsets(mask, androidx.core.graphics.Insets.of(0, 24, 0, 48)).setVisible(mask, true).build())
        }
        val root = rule.onAllNodes(isRoot()).onFirst()
        rule.waitForIdle()
        val start = y
        root.performTouchInput { down(center) }
        repeat(19) { root.performTouchInput { moveBy(Offset(0f, -20f)) }; rule.waitForIdle() }
        root.performTouchInput { up() }
        assertTrue(y < start - 300)
        assertEquals(setOf(0.0 to 0.0), reader)
        assertEquals(setOf(0.0), changes)
    }

    @Test fun bottomFieldKeepsFocusWhenClearAppears() {
        val text = mutableStateOf("hi")
        show {
            NavigationStack {
                Text(verbatim = "Body").toolbar {
                    ComposeBuilder { ctx ->
                        ToolbarItem(ToolbarItemPlacement.bottomBar) {
                            ComposeBuilder { c ->
                                if (text.value.length > 2) Text(verbatim = "Clear").Compose(c)
                                ComposeResult.ok
                            }
                        }.Compose(ctx)
                        ToolbarItem(ToolbarItemPlacement.bottomBar) {
                            TextField("Message", text = Binding({ text.value }, { text.value = it }))
                        }.Compose(ctx)
                        ComposeResult.ok
                    }
                }
            }
        }
        val field = rule.onNode(hasSetTextAction())
        field.performClick().assertIsFocused()
        field.performTextInput("x")
        rule.onNodeWithText("Clear").assertExists()
        field.assertIsFocused()
    }

    @Test fun bottomItemSeesToolbarScheme() {
        var scheme: ColorScheme? = null
        show {
            NavigationStack {
                Text(verbatim = "Body").toolbar {
                    ToolbarItem(ToolbarItemPlacement.bottomBar) {
                        ComposeBuilder { c ->
                            scheme = EnvironmentValues.shared.colorScheme
                            Text(verbatim = "Edit").Compose(c)
                            ComposeResult.ok
                        }
                    }
                }.toolbarBackground(Visibility.visible, ToolbarPlacement.bottomBar)
                    .toolbarColorScheme(ColorScheme.dark, ToolbarPlacement.bottomBar)
            }
        }
        rule.waitForIdle()
        assertEquals(ColorScheme.dark, scheme)
    }

    @Test fun tabInsideScrollViewReportsItsOwnBar() {
        var bottom = 0.0
        show {
            ScrollView {
                TabView {
                    GeometryReader { proxy ->
                        bottom = proxy.safeAreaInsets.bottom
                        Color.red
                    }.tabItem { Text(verbatim = "Main") }
                }.frame(height = 300.0)
            }
        }
        val bar = rule.onNodeWithTag("skip_ui_automation_tab_bar", useUnmergedTree = true).fetchSemanticsNode()
        assertTrue(bottom > 0)
        assertEquals(bar.size.height.toDouble(), bottom, 0.5)
    }

    @Test fun lateTabPreparesItsOwnHiddenBar() {
        val reveal = mutableStateOf(false)
        val heights = mutableSetOf<Int>()
        show {
            NavigationStack {
                ComposeBuilder { ctx ->
                    if (reveal.value) TabView {
                        ComposeView { c ->
                            Box(c.modifier.fillMaxSize().onGloballyPositioned { heights.add(it.size.height) })
                        }.toolbarVisibility(Visibility.hidden, ToolbarPlacement.tabBar)
                            .tabItem { Text(verbatim = "One") }
                    }.Compose(ctx)
                    ComposeResult.ok
                }
            }
        }
        rule.runOnIdle { reveal.value = true }
        rule.waitForIdle()
        assertEquals(1, heights.size)
    }
}
