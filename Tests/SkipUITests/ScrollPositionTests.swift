// Copyright 2026 Skip
import SwiftUI
import XCTest

#if SKIP
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.padding
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.saveable.Saver
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.ui.Modifier
import androidx.compose.ui.geometry.Rect
import androidx.compose.ui.layout.boundsInWindow
import androidx.compose.ui.layout.onGloballyPositioned
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.test.assertIsDisplayed
import androidx.compose.ui.test.assertIsNotDisplayed
import androidx.compose.ui.semantics.SemanticsProperties
import androidx.compose.ui.semantics.getOrNull
import androidx.compose.ui.test.getUnclippedBoundsInRoot
import androidx.compose.ui.test.junit4.createComposeRule
import androidx.compose.ui.test.onAllNodesWithTag
import androidx.compose.ui.test.onFirst
import androidx.compose.ui.test.onNodeWithTag
import androidx.compose.ui.test.onNodeWithText
import androidx.compose.ui.test.performClick
import androidx.compose.ui.test.performTouchInput
import androidx.compose.ui.test.swipeUp
import androidx.compose.ui.unit.dp

/// Verifies `scrollPosition(id:anchor:)`, `scrollPosition(_:anchor:)` and `ScrollViewReader` in each scroll container.
final class ScrollPositionTests: SkipUITestCase {
    // SKIP INSERT: @get:org.junit.Rule val composeRule = createComposeRule()

    func testScrollPositionIDScrollsScrollView() throws {
        assertPositionIDScrolls(.scrollView)
    }

    func testScrollPositionIDScrollsLazyVStack() throws {
        assertPositionIDScrolls(.lazyVStack)
    }

    func testScrollPositionIDScrollsList() throws {
        assertPositionIDScrolls(.list)
    }

    func testScrollPositionIDScrollsLazyVGrid() throws {
        assertPositionIDScrolls(.lazyVGrid)
    }

    func testUserScrollWritesScrollPositionIDInScrollView() throws {
        assertUserScrollWritesID(.scrollView)
    }

    func testUserScrollWritesScrollPositionIDInLazyVStack() throws {
        assertUserScrollWritesID(.lazyVStack)
    }

    func testUserScrollWritesScrollPositionIDInList() throws {
        assertUserScrollWritesID(.list)
    }

    func testScrollPositionScrollsScrollViewToEdge() throws {
        assertPositionScrollsToEdge(.scrollView)
    }

    func testScrollPositionScrollsLazyVStackToEdge() throws {
        assertPositionScrollsToEdge(.lazyVStack)
    }

    func testScrollPositionScrollsListToEdge() throws {
        assertPositionScrollsToEdge(.list)
    }

    // The end edge's infinite offset must not overflow the index of a grid line
    func testScrollPositionScrollsLazyVGridToEdge() throws {
        assertPositionScrollsToEdge(.lazyVGrid)
    }

    func testScrollViewReaderScrollsScrollView() throws {
        composeRule.setContent { ScrollPositionFixture(container: .scrollView).Compose() }
        composeRule.onNodeWithText("Reader 30").performClick()
        composeRule.waitForIdle()
        composeRule.onNodeWithTag("row-30").assertIsDisplayed()
        composeRule.onNodeWithTag("row-0").assertIsNotDisplayed()
    }

    func testScrollViewReaderUsesUpdatedForEachIDs() throws {
        let start = mutableStateOf(1000)
        composeRule.setContent {
            let first = start.value
            ScrollViewReader { proxy in
                VStack {
                    Button("Scroll") { proxy.scrollTo(2010, anchor: .top) }
                    ScrollView {
                        ForEach(first..<(first + 20), id: \.self) { index in
                            Text("Row \(index)").frame(height: 60.0)
                        }
                    }.frame(height: 300.0)
                }
            }.Compose()
        }
        composeRule.onNodeWithText("Row 1000").assertIsDisplayed()
        composeRule.runOnIdle { start.value = 2000 }
        composeRule.onNodeWithText("Row 2000").assertIsDisplayed()
        composeRule.onNodeWithText("Scroll").performClick()
        composeRule.waitForIdle()
        composeRule.onNodeWithText("Row 2010").assertIsDisplayed()
        composeRule.onNodeWithText("Row 2000").assertIsNotDisplayed()
    }

    // As on iOS, a reader scrolls whichever of its scroll views holds the ID
    func testScrollViewReaderScrollsTheScrollViewHoldingTheID() throws {
        composeRule.setContent { ScrollPositionFixture(container: .lazyVStack, hasMenu: true).Compose() }
        composeRule.onNodeWithText("Reader 30").performClick()
        composeRule.waitForIdle()
        composeRule.onNodeWithTag("row-30").assertIsDisplayed()
        composeRule.onNodeWithTag("menu-0").assertIsDisplayed()
    }
}

extension ScrollPositionTests {
    // As on iOS, the user's scrolling marks the position as theirs, so setting the same position again scrolls
    func testSettingTheSamePositionAgainScrollsAfterUserScroll() throws {
        composeRule.setContent { UserPositionFixture(hasIDs: false).Compose() }
        composeRule.onNodeWithText("By user: false").assertExists()

        composeRule.onNodeWithTag("scroller").performTouchInput { swipeUp() }
        composeRule.waitForIdle()
        composeRule.onNodeWithText("By user: true").assertExists()
        composeRule.onNodeWithTag("top-marker").assertIsNotDisplayed()

        composeRule.onNodeWithText("Top").performClick()
        composeRule.waitForIdle()
        composeRule.onNodeWithTag("top-marker").assertIsDisplayed()
        composeRule.onNodeWithText("By user: false").assertExists()
    }

    // The user's scrolling keeps the position's own anchor for the IDs it writes back
    func testUserScrollKeepsPositionAnchor() throws {
        composeRule.setContent { UserPositionFixture(hasIDs: true).Compose() }
        composeRule.onNodeWithTag("scroller").performTouchInput { swipeUp() }
        composeRule.waitForIdle()
        composeRule.onNodeWithText("By user: true").assertExists()
        // With the bottom anchor, the written ID is a row near the bottom, so rows above it are still on screen
        let id = composeRule.onNodeWithTag("status-id").fetchSemanticsNode().config.getOrNull(SemanticsProperties.Text)?.firstOrNull()?.text ?? ""
        let row = Int(id.replacingOccurrences(of: "ID: ", with: "")) ?? -1
        XCTAssertGreaterThan(row, 3)
        composeRule.onNodeWithTag("row-\(row - 3)").assertIsDisplayed()
    }

    // A ScrollView aligns a view below a top safeAreaInset, not beneath it
    func testScrollViewScrollsToIDBelowSafeAreaInset() throws {
        composeRule.setContent { ScrollPositionFixture(container: .scrollView, hasTopInset: true).Compose() }
        composeRule.onNodeWithText("Go 30").performClick()
        composeRule.waitForIdle()
        let insetBottom = composeRule.onNodeWithTag("top-inset").getUnclippedBoundsInRoot().bottom.value
        let rowTop = composeRule.onNodeWithTag("row-30").getUnclippedBoundsInRoot().top.value
        XCTAssertEqual(Double(rowTop), Double(insetBottom), accuracy: 1.0)
        composeRule.onNodeWithText("Top: 30").assertExists()
    }

    // As on iOS, a plain List scrolls a section's first row to the top below its sticky header, not beneath it
    func testScrollViewReaderScrollsFirstRowBelowStickyHeader() throws {
        composeRule.setContent { StickyHeaderFixture().Compose() }
        let rest = stickyHeaderLayout(section: 0)

        composeRule.onNodeWithText("Go 300").performClick()
        composeRule.waitForIdle()
        assertStickyHeaderLayout(section: 3, equals: rest)
    }

    func testScrollViewReaderScrollsFirstRowBelowItsPinnedHeader() throws {
        composeRule.setContent { StickyHeaderFixture().Compose() }
        let rest = stickyHeaderLayout(section: 0)

        composeRule.onNodeWithText("Go 305").performClick()
        composeRule.waitForIdle()
        composeRule.onNodeWithTag("row-300").assertIsNotDisplayed()

        composeRule.onNodeWithText("Go 300").performClick()
        composeRule.waitForIdle()
        assertStickyHeaderLayout(section: 3, equals: rest)
    }

    // A List reserves the space beneath a system bar with a header item, and reports it as its content insets
    func testScrollViewReaderScrollsStickyHeaderListBelowSystemBar() throws {
        composeRule.setContent {
            let presentation = remember { mutableStateOf<Rect?>(nil) }
            let barHeight = with(LocalDensity.current) { 60.dp.toPx() }
            Box(modifier: Modifier.fillMaxSize().onGloballyPositioned { presentation.value = $0.boundsInWindow() }) {
                if let bounds = presentation.value {
                    let safe = Rect(left: bounds.left, top: bounds.top + barHeight, right: bounds.right, bottom: bounds.bottom)
                    EnvironmentValues.shared.setValues {
                        $0.set_safeArea(SafeArea(presentation: bounds, safe: safe, absoluteSystemBars: Edge.Set.top))
                        return ComposeResult.ok
                    } in: {
                        Box(modifier: Modifier.fillMaxSize().padding(top: 60.dp)) {
                            StickyHeaderFixture().Compose()
                        }
                    }
                }
            }
        }
        assertScrollsStickyHeaderList(below: 60.0)
    }

    // A List pads its content by a safeAreaInset's space instead
    func testScrollViewReaderScrollsStickyHeaderListBelowSafeAreaInset() throws {
        composeRule.setContent { StickyHeaderFixture(hasTopInset: true).Compose() }
        assertScrollsStickyHeaderList(below: 60.0)
    }

    func testScrollViewReaderScrollsStickyHeaderListWithoutInset() throws {
        composeRule.setContent { StickyHeaderFixture().Compose() }
        assertScrollsStickyHeaderList(below: 0.0)
    }
}

private extension ScrollPositionTests {
    func assertUserScrollWritesID(_ container: ScrollPositionFixture.Container) {
        composeRule.setContent { ScrollPositionFixture(container: container).Compose() }
        composeRule.onNodeWithText("Top: none").assertExists()

        // A List tags both its container and its lazy column
        composeRule.onAllNodesWithTag("scroller").onFirst().performTouchInput { swipeUp() }
        composeRule.waitForIdle()
        // As on iOS, the user's scrolling writes the ID of the view at the top
        composeRule.onNodeWithText("Top: none").assertDoesNotExist()
        composeRule.onNodeWithText("Top: 0").assertDoesNotExist()
    }

    func assertPositionScrollsToEdge(_ container: ScrollPositionFixture.Container) {
        composeRule.setContent { ScrollPositionFixture(container: container, usesPosition: true).Compose() }
        composeRule.onNodeWithText("Bottom").performClick()
        composeRule.waitForIdle()
        composeRule.onNodeWithTag("row-49").assertIsDisplayed()

        composeRule.onNodeWithText("Top").performClick()
        composeRule.waitForIdle()
        composeRule.onNodeWithTag("row-0").assertIsDisplayed()
    }

    /// The section's header top below the list's top, and its first row's top below the header's bottom.
    func stickyHeaderLayout(section: Int) -> (header: Double, row: Double) {
        let listTop = composeRule.onAllNodesWithTag("scroller").onFirst().getUnclippedBoundsInRoot().top.value
        let header = composeRule.onNodeWithTag("header-\(section)").getUnclippedBoundsInRoot()
        let rowTop = composeRule.onNodeWithTag("row-\(section * 100)").getUnclippedBoundsInRoot().top.value
        return (header: Double(header.top.value - listTop), row: Double(rowTop - header.bottom.value))
    }

    func assertStickyHeaderLayout(section: Int, equals expected: (header: Double, row: Double)) {
        let layout = stickyHeaderLayout(section: section)
        XCTAssertEqual(layout.header, expected.header, accuracy: 1.0)
        XCTAssertEqual(layout.row, expected.row, accuracy: 1.0)
    }

    /// Scrolls a section's first row, then a row in the middle of the section, then the first row again, to the top of a
    /// list whose content starts at the given inset: the first row lands below its header, which lands at the inset, and
    /// the middle row lands at the inset itself.
    func assertScrollsStickyHeaderList(below inset: Double) {
        composeRule.waitForIdle()
        let restHeaderTop = topInRoot("header-0")
        let restRowTop = topInRoot("row-0")
        // The header's text is padded within its item, by less than the inset
        XCTAssertGreaterThanOrEqual(restHeaderTop, inset)
        XCTAssertLessThan(restHeaderTop, inset + 30.0)

        composeRule.onNodeWithText("Go 300").performClick()
        composeRule.waitForIdle()
        XCTAssertEqual(topInRoot("header-3"), restHeaderTop, accuracy: 1.0)
        XCTAssertEqual(topInRoot("row-300"), restRowTop, accuracy: 1.0)

        composeRule.onNodeWithText("Go 305").performClick()
        composeRule.waitForIdle()
        XCTAssertEqual(topInRoot("row-305"), inset, accuracy: 1.0)

        composeRule.onNodeWithText("Go 300").performClick()
        composeRule.waitForIdle()
        XCTAssertEqual(topInRoot("header-3"), restHeaderTop, accuracy: 1.0)
        XCTAssertEqual(topInRoot("row-300"), restRowTop, accuracy: 1.0)
    }

    func topInRoot(_ tag: String) -> Double {
        return Double(composeRule.onNodeWithTag(tag).getUnclippedBoundsInRoot().top.value)
    }

    func assertPositionIDScrolls(_ container: ScrollPositionFixture.Container) {
        composeRule.setContent { ScrollPositionFixture(container: container).Compose() }
        composeRule.onNodeWithTag("row-0").assertIsDisplayed()

        composeRule.onNodeWithText("Go 30").performClick()
        composeRule.waitForIdle()
        composeRule.onNodeWithTag("row-30").assertIsDisplayed()
        composeRule.onNodeWithTag("row-0").assertIsNotDisplayed()
        composeRule.onNodeWithText("Top: 30").assertExists()

        composeRule.onNodeWithText("Go 2").performClick()
        composeRule.waitForIdle()
        composeRule.onNodeWithTag("row-2").assertIsDisplayed()
    }
}

/// Fifty 60pt rows in a scroll container, with buttons that set the scrolled-to ID or edge, or scroll a reader.
struct ScrollPositionFixture: View {
    enum Container {
        case scrollView
        case lazyVStack
        case lazyVGrid
        case list
    }

    let container: Container
    var hasMenu = false
    /// Whether the buttons set a `ScrollPosition` binding rather than an ID binding.
    var usesPosition = false
    /// Whether a 60pt `safeAreaInset` covers the top of the scroll view.
    var hasTopInset = false
    @State var id: Int? = nil
    @State var position = ScrollPosition(idType: Int.self)

    var body: some View {
        ScrollViewReader { proxy in
            VStack(spacing: 0.0) {
                Text("Top: \(id == nil ? "none" : String(describing: id!))")
                HStack {
                    Button("Go 30") { id = 30 }
                    Button("Go 2") { id = 2 }
                    Button("Bottom") { position.scrollTo(edge: .bottom) }
                    Button("Top") { position.scrollTo(edge: .top) }
                    Button("Reader 30") { proxy.scrollTo(30, anchor: .top) }
                }
                if hasMenu {
                    ScrollView(.horizontal) {
                        HStack {
                            ForEach(100..<110, id: \.self) { index in
                                Text("Menu \(index - 100)").accessibilityIdentifier("menu-\(index - 100)")
                            }
                        }
                    }
                }
                if usesPosition {
                    scroller
                        .accessibilityIdentifier("scroller")
                        .scrollPosition($position)
                        .frame(height: 300.0)
                } else if hasTopInset {
                    scroller
                        .safeAreaInset(edge: .top) {
                            Text("Inset").frame(maxWidth: .infinity, minHeight: 60.0).background(Color.gray).accessibilityIdentifier("top-inset")
                        }
                        .accessibilityIdentifier("scroller")
                        .scrollPosition(id: $id, anchor: .top)
                        .frame(height: 300.0)
                } else {
                    scroller
                        .accessibilityIdentifier("scroller")
                        .scrollPosition(id: $id, anchor: .top)
                        .frame(height: 300.0)
                }
            }
        }
    }

    @ViewBuilder private var scroller: some View {
        switch container {
        case .scrollView:
            ScrollView {
                VStack(spacing: 0.0) {
                    rows
                }
            }
        case .lazyVStack:
            ScrollView {
                LazyVStack(spacing: 0.0) {
                    rows
                }
            }
        case .lazyVGrid:
            ScrollView {
                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 0.0) {
                    rows
                }
            }
        case .list:
            List {
                rows
            }
            .listStyle(.plain)
        }
    }

    private var rows: some View {
        ForEach(0..<50, id: \.self) { index in
            Text("Row \(index)")
                .frame(height: 60.0)
                .accessibilityIdentifier("row-\(index)")
        }
    }
}

/// A plain `List` of five sections, each a header and ten 60pt rows with IDs `section * 100 + row`, above buttons that
/// scroll a reader to a row at the top.
struct StickyHeaderFixture: View {
    /// Whether a 60pt `safeAreaInset` covers the top of the list.
    var hasTopInset = false

    var body: some View {
        ScrollViewReader { proxy in
            VStack(spacing: 0.0) {
                if hasTopInset {
                    list
                        .safeAreaInset(edge: .top, spacing: 0.0) {
                            Color.gray.frame(height: 60.0)
                        }
                        .frame(height: 300.0)
                } else {
                    list.frame(height: 300.0)
                }
                HStack {
                    Button("Go 300") { proxy.scrollTo(300, anchor: .top) }
                    Button("Go 305") { proxy.scrollTo(305, anchor: .top) }
                }
            }
        }
    }

    private var list: some View {
        List {
            ForEach(0..<5, id: \.self) { section in
                Section {
                    ForEach((section * 100)..<(section * 100 + 10), id: \.self) { id in
                        Text("Row \(id)")
                            .frame(height: 60.0)
                            .accessibilityIdentifier("row-\(id)")
                            .listRowInsets(EdgeInsets())
                    }
                } header: {
                    Text("Header \(section)").accessibilityIdentifier("header-\(section)")
                }
            }
        }
        .listStyle(.plain)
        .accessibilityIdentifier("scroller")
    }
}

/// A `ScrollView` with a position binding: either one tall view with no IDs that starts at the top edge, or fifty rows with
/// a position anchored at the bottom.
struct UserPositionFixture: View {
    let hasIDs: Bool
    @State var position = ScrollPosition(idType: Int.self, edge: .top)

    init(hasIDs: Bool) {
        self.hasIDs = hasIDs
        if hasIDs {
            _position = State(initialValue: ScrollPosition(id: 0, anchor: UnitPoint.bottom))
        }
    }

    var body: some View {
        VStack(spacing: 0.0) {
            Text("By user: \(position.isPositionedByUser)")
            Text("ID: \(position.viewID(type: Int.self) ?? -1)").accessibilityIdentifier("status-id")
            Button("Top") { position.scrollTo(edge: Edge.top) }
            ScrollView {
                VStack(spacing: 0.0) {
                    Text("Top marker").accessibilityIdentifier("top-marker")
                    if hasIDs {
                        ForEach(0..<50, id: \.self) { index in
                            Text("Row \(index)")
                                .frame(height: 60.0)
                                .accessibilityIdentifier("row-\(index)")
                        }
                    } else {
                        Color.blue.frame(height: 3000.0)
                    }
                }
            }
            .accessibilityIdentifier("scroller")
            .scrollPosition($position)
            .frame(height: 300.0)
        }
    }
}
#endif
