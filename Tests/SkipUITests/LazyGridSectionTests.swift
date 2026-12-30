// Copyright 2026 Skip
import SwiftUI
import XCTest

#if SKIP
import androidx.compose.ui.test.getUnclippedBoundsInRoot
import androidx.compose.ui.test.junit4.createComposeRule
import androidx.compose.ui.test.onNodeWithTag
#endif

/// The headers and footers of a lazy grid's sections follow the grid's alignment.
final class LazyGridSectionTests: SkipUITestCase {
    // SKIP INSERT: @get:org.junit.Rule val composeRule = createComposeRule()

    #if SKIP
    func testLazyVGridLeadingSections() throws {
        assertVerticalGrid(alignment: .leading, header: 0.0)
    }

    func testLazyVGridCenteredSections() throws {
        assertVerticalGrid(alignment: .center, header: 145.0)
    }

    func testLazyVGridTrailingSections() throws {
        assertVerticalGrid(alignment: .trailing, header: 290.0)
    }

    func testLazyHGridTopSections() throws {
        assertHorizontalGrid(alignment: .top, header: 0.0)
    }

    func testLazyHGridBottomSections() throws {
        assertHorizontalGrid(alignment: .bottom, header: 290.0)
    }

    private func assertVerticalGrid(alignment: HorizontalAlignment, header: Double) {
        composeRule.setContent {
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], alignment: alignment) { section() }
                .frame(width: 300.0, height: 300.0)
                .accessibilityIdentifier("grid")
                .Compose()
        }
        composeRule.waitForIdle()
        for name in ["header", "footer"] {
            XCTAssertEqual(bounds(name).left.value - bounds("grid").left.value, Float(header), accuracy: Float(1.0), name)
        }
    }

    private func assertHorizontalGrid(alignment: VerticalAlignment, header: Double) {
        composeRule.setContent {
            LazyHGrid(rows: [GridItem(.flexible()), GridItem(.flexible())], alignment: alignment) { section() }
                .frame(width: 300.0, height: 300.0)
                .accessibilityIdentifier("grid")
                .Compose()
        }
        composeRule.waitForIdle()
        for name in ["header", "footer"] {
            XCTAssertEqual(bounds(name).top.value - bounds("grid").top.value, Float(header), accuracy: Float(1.0), name)
        }
    }

    private func section() -> any View {
        return Section {
            box("first")
            box("second")
        } header: {
            box("header")
        } footer: {
            box("footer")
        }
    }

    private func box(_ name: String) -> any View {
        return Color.red.frame(width: 10.0, height: 10.0).accessibilityIdentifier(name)
    }

    private func bounds(_ name: String) -> androidx.compose.ui.unit.DpRect {
        return composeRule.onNodeWithTag(name).getUnclippedBoundsInRoot()
    }
    #endif
}
