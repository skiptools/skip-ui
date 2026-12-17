// Copyright 2026 Skip
package skip.ui

import androidx.compose.ui.geometry.Rect
import org.junit.Assert.*
import org.junit.Test

class NavigationSafeAreaTests {
    private val edges = Edge.Set.of(Edge.Set.top, Edge.Set.bottom)
    private val none = Edge.Set.of()

    @Test fun sheetOffsetsAndSystemInsetsAreCountedExactlyOnce() {
        for (origin in listOf(0f, 64f, 353.5f)) for (status in listOf(0f, 24f, 70f))
            for (gesture in listOf(0f, 21f, 48f)) for (expanded in listOf(none, edges)) {
                val bounds = Rect(0f, origin, 500f, origin + 800)
                val safe = Rect(8f, origin + status, 490f, bounds.bottom - gesture)
                val area = SafeArea(bounds, safe, edges)
                val top = if (expanded == edges) 90f + status else 90f
                val bottom = if (expanded == edges) 64f + gesture else 64f
                val result = area.insettingBars(expanded, top = top, bottom = bottom)
                assertEquals(Rect(8f, safe.top + 90, 490f, safe.bottom - 64), result.safeBoundsPx)
                assertEquals(result.safeBoundsPx, result.scrollableBoundsPx)
                assertEquals(none, result.absoluteSystemBarEdges)
                assertEquals(bounds, result.presentationBoundsPx)
                assertEquals(safe, area.safeBoundsPx)
                assertEquals(edges, area.absoluteSystemBarEdges)
            }
    }

    @Test fun nestedFloatingToolbarStopsAtParentTabBar() {
        val root = SafeArea(Rect(0f, 0f, 400f, 800f), Rect(0f, 24f, 400f, 780f), edges)
        val tab = root.insettingBars(edges, bottom = 84f)
        val child = tab.insettingBars(Edge.Set.top, top = 88f, bottom = 72f, floatingBottom = true)
        assertEquals(Rect(0f, 88f, 400f, 644f), child.safeBoundsPx)
        assertEquals(Rect(0f, 88f, 400f, 716f), child.scrollableBoundsPx)
        assertEquals(Edge.Set.top, tab.absoluteSystemBarEdges)
        assertEquals(none, child.absoluteSystemBarEdges)
    }

    @Test fun leadingRailUsesPhysicalEdgeAndPreservesVerticalInsets() {
        for (rtl in listOf(false, true)) for (width in listOf(0f, 80f, 220f, 280f)) {
            val bounds = Rect(0f, 100f, 1200f, 900f)
            val safe = Rect(25f, 124f, 1170f, 850f)
            val area = SafeArea(bounds, safe, edges).insettingBars(edges, leading = width, isRTL = rtl)
            val expected = if (rtl) safe.copy(right = safe.right - width) else safe.copy(left = safe.left + width)
            assertEquals(expected, area.safeBoundsPx)
            assertEquals(expected, area.scrollableBoundsPx)
            assertEquals(edges, area.absoluteSystemBarEdges)
        }
    }

    @Test fun floatingTopPreservesScrollBoundaryThroughoutMinimization() {
        val bounds = Rect(0f, 0f, 400f, 800f)
        val safe = bounds.copy(top = 24f)
        for (h in 0..64) {
            val area = SafeArea(bounds, safe, edges).insettingBars(edges, top = 24f + h, floatingTop = true)
            assertEquals(safe.copy(top = 24f + h), area.safeBoundsPx)
            assertEquals(safe, area.scrollableBoundsPx)
        }
    }

    @Test fun offsetBarsStopAtTheContainerInBothDirections() {
        val root = Rect(0f, 0f, 800f, 900f)
        val area = SafeArea(root, Rect(8f, 24f, 792f, 880f), Edge.Set.all)
        val frame = Rect(50f, 84f, 740f, 820f)
        for (rtl in listOf(true, false)) {
            val child = area.insettingBars(none, bounds = frame, top = 64f, bottom = 72f,
                leading = 80f, isRTL = rtl, floatingTop = true, floatingBottom = true)
            val rail = if (rtl) frame.copy(right = 660f) else frame.copy(left = 130f)
            val safe = rail.copy(top = 148f, bottom = 748f)
            assertEquals(safe.top, child.safeBoundsPx.top)
            assertEquals(safe.bottom, child.safeBoundsPx.bottom)
            assertEquals(frame.top, child.scrollableBoundsPx.top)
            assertEquals(frame.bottom, child.scrollableBoundsPx.bottom)
            assertEquals(if (rtl) 660f else 792f, child.safeBoundsPx.right)
            assertEquals(if (rtl) 8f else 130f, child.safeBoundsPx.left)
            assertEquals(if (rtl) Edge.Set.leading else Edge.Set.trailing, child.rootRelativeEdges)
        }
    }
}
