// Copyright 2026 Skip
import SwiftUI
import XCTest

#if SKIP
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.size
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.test.junit4.createComposeRule
import androidx.compose.ui.test.onAllNodesWithTag
import androidx.compose.ui.test.onFirst
import androidx.compose.ui.test.onNodeWithTag
import androidx.compose.ui.layout.positionInRoot
import androidx.compose.ui.test.hasScrollToIndexAction
import androidx.compose.ui.test.performTouchInput
import androidx.compose.ui.test.swipeUp
import androidx.compose.ui.unit.Density
import androidx.compose.ui.unit.dp

/// Verifies where `safeAreaInset` places its view, and how it and `safeAreaPadding` inset plain and scrolling content.
///
/// Views render in a 240×200pt viewport at a density of 1, so pixels equal points.
final class SafeAreaInsetTests: SkipUITestCase {
    // SKIP INSERT: @get:org.junit.Rule val composeRule = createComposeRule()

    // MARK: Placing the inset

    func testBottomInsetSitsOnTheBottomEdge() throws {
        install(SafeAreaInsetFixture(content: .plain, edge: .bottom))
        assertBounds(of: "inset", left: 0, top: 160, right: 240, bottom: 200)
    }

    func testTopInsetSitsOnTheTopEdge() throws {
        install(SafeAreaInsetFixture(content: .plain, edge: .top))
        assertBounds(of: "inset", left: 0, top: 0, right: 240, bottom: 40)
    }

    func testLeadingInsetSitsOnTheLeadingEdge() throws {
        install(SafeAreaInsetFixture(content: .plain, edge: .leading))
        assertBounds(of: "inset", left: 0, top: 0, right: 40, bottom: 200)
    }

    func testTrailingInsetSitsOnTheTrailingEdge() throws {
        install(SafeAreaInsetFixture(content: .plain, edge: .trailing))
        assertBounds(of: "inset", left: 200, top: 0, right: 240, bottom: 200)
    }

    func testInsetIsCenteredAlongItsEdgeByDefault() throws {
        install(SafeAreaInsetFixture(content: .plain, edge: .bottom, insetWidth: 100.0))
        assertBounds(of: "inset", left: 70, top: 160, right: 170, bottom: 200)
    }

    func testInsetFollowsItsAlignment() throws {
        install(SafeAreaInsetFixture(content: .plain, edge: .bottom, alignment: .leading, insetWidth: 100.0))
        assertBounds(of: "inset", left: 0, top: 160, right: 100, bottom: 200)
    }

    // MARK: Plain content

    func testPlainContentIsPaddedByTheInset() throws {
        install(SafeAreaInsetFixture(content: .plain, edge: .bottom))
        assertBounds(of: "content", left: 0, top: 0, right: 240, bottom: 160)
    }

    func testSpacingAddsToTheInset() throws {
        install(SafeAreaInsetFixture(content: .plain, edge: .top, spacing: 10.0))
        assertBounds(of: "content", left: 0, top: 50, right: 240, bottom: 200)
    }

    func testLeadingInsetPadsPlainContent() throws {
        install(SafeAreaInsetFixture(content: .plain, edge: .leading))
        assertBounds(of: "content", left: 40, top: 0, right: 240, bottom: 200)
    }

    func testNestedInsetsStack() throws {
        install(SafeAreaInsetFixture(content: .plain, edge: .bottom, outerEdge: .bottom))
        assertBounds(of: "content", left: 0, top: 0, right: 240, bottom: 120)
        assertBounds(of: "outer-inset", left: 0, top: 160, right: 240, bottom: 200)
        assertBounds(of: "inset", left: 0, top: 120, right: 240, bottom: 160)
    }

    func testNestedInsetsStackOverScrollingContent() throws {
        install(SafeAreaInsetFixture(content: .scrollView, edge: .bottom, outerEdge: .bottom))
        assertBounds(of: "content", left: 0, top: 0, right: 240, bottom: 120)
        assertBounds(of: "outer-inset", left: 0, top: 160, right: 240, bottom: 200)
        assertBounds(of: "inset", left: 0, top: 120, right: 240, bottom: 160)
    }

    // MARK: Scrolling content runs beneath the inset

    func testScrollViewRunsBeneathTheInset() throws {
        install(SafeAreaInsetFixture(content: .scrollView, edge: .top))
        assertBounds(of: "content", left: 0, top: 40, right: 240, bottom: 200)
        assertBounds(of: "row-0", left: 0, top: 40, right: 240, bottom: 80)
    }

    func testLazyVStackRunsBeneathTheInset() throws {
        install(SafeAreaInsetFixture(content: .lazyVStack, edge: .top))
        assertBounds(of: "content", left: 0, top: 40, right: 240, bottom: 200)
        assertBounds(of: "row-0", left: 0, top: 40, right: 240, bottom: 80)
    }

    func testListRunsBeneathTheInset() throws {
        // A plain list row has 8pt of default top inset
        install(SafeAreaInsetFixture(content: .list, edge: .top))
        assertBounds(of: "content", left: 0, top: 40, right: 240, bottom: 200)
        assertBounds(of: "row-0", left: 16, top: 48, right: 224, bottom: 88)
    }

    func testScrollViewInsideScrollViewDoesNotInsetAgain() throws {
        install(SafeAreaInsetFixture(content: .nestedScrollView, edge: .top))
        assertBounds(of: "nested-row", left: 0, top: 40, right: 240, bottom: 80)
        assertBounds(of: "row-0", left: 0, top: 80, right: 240, bottom: 120)
    }

    func testPaddedLazyVStackAddsItsPaddingToTheInset() throws {
        install(SafeAreaInsetFixture(content: .paddedLazyVStack, edge: .top))
        assertBounds(of: "row-0", left: 10, top: 50, right: 230, bottom: 90)
    }

    func testLazyContainerInListRowDoesNotInsetAgain() throws {
        // A plain list row has 8pt of default top inset
        install(SafeAreaInsetFixture(content: .listWithCarousel, edge: .top))
        assertBounds(of: "carousel-item", left: 16, top: 48, right: 56, bottom: 88)
    }

    // MARK: The inset reaches content nested in other containers, through the safe area

    func testListInNavigationStackRunsBeneathTheInset() throws {
        install(SafeAreaInsetFixture(content: .navigationList, edge: .bottom))
        assertScrollerBottom(200)
        scrollToEnd()
        // The last row ends above the inset, less the plain row's 8pt bottom inset and 1pt separator
        assertBounds(of: "row-9", left: 16, top: 111, right: 224, bottom: 151)
    }

    func testListInVStackRunsBeneathTheInset() throws {
        install(SafeAreaInsetFixture(content: .vstackList, edge: .bottom))
        assertBounds(of: "header", left: 0, top: 0, right: 240, bottom: 40)
        assertScrollerBottom(200)
        scrollToEnd()
        assertBounds(of: "row-9", left: 16, top: 111, right: 224, bottom: 151)
    }

    func testGeometryReaderSafeAreaInsetsIncludeTheInset() throws {
        install(SafeAreaInsetFixture(content: .geometry, edge: .bottom))
        assertBounds(of: "measured-inset", left: 0, top: 0, right: 240, bottom: 40)
    }

    func testIgnoresSafeAreaExtendsBeneathTheInset() throws {
        install(SafeAreaInsetFixture(content: .ignoresSafeArea, edge: .bottom))
        assertBounds(of: "background", left: 0, top: 0, right: 240, bottom: 200)
        assertBounds(of: "inset", left: 0, top: 160, right: 240, bottom: 200)
    }

    func testIgnoresSafeAreaExtendsBeneathSafeAreaPadding() throws {
        install(SafeAreaInsetFixture(content: .ignoresSafeArea, padding: EdgeInsets(top: 30.0, leading: 0.0, bottom: 0.0, trailing: 0.0)))
        assertBounds(of: "background", left: 0, top: 0, right: 240, bottom: 200)
    }

    // MARK: safeAreaPadding

    func testSafeAreaPaddingPadsPlainContent() throws {
        install(SafeAreaInsetFixture(content: .plain, padding: EdgeInsets(top: 0.0, leading: 20.0, bottom: 0.0, trailing: 30.0)))
        assertBounds(of: "content", left: 20, top: 0, right: 210, bottom: 200)
    }

    func testSafeAreaPaddingLetsScrollViewRunBeneathIt() throws {
        install(SafeAreaInsetFixture(content: .scrollView, padding: EdgeInsets(top: 30.0, leading: 0.0, bottom: 0.0, trailing: 0.0)))
        assertBounds(of: "content", left: 0, top: 30, right: 240, bottom: 200)
        assertBounds(of: "row-0", left: 0, top: 30, right: 240, bottom: 70)
    }

    func testSafeAreaPaddingEdgesUseTheGivenLength() throws {
        install(SafeAreaInsetFixture(content: .plain, paddingEdges: .horizontal, paddingLength: 12.0))
        assertBounds(of: "content", left: 12, top: 0, right: 228, bottom: 200)
    }

    func testSafeAreaPaddingDefaultsToSixteenPoints() throws {
        install(SafeAreaInsetFixture(content: .plain, paddingEdges: .vertical))
        assertBounds(of: "content", left: 0, top: 16, right: 240, bottom: 184)
    }
}

private extension SafeAreaInsetTests {
    func install(_ fixture: SafeAreaInsetFixture) {
        composeRule.setContent {
            CompositionLocalProvider(LocalDensity.provides(Density(Float(1.0)))) {
                Box(modifier: Modifier.size(240.dp, 200.dp).testTag("viewport")) {
                    fixture.Compose()
                }
            }
        }
    }

    /// Scroll the scrolling container to its end.
    func scrollToEnd() {
        for _ in 0..<5 {
            // SKIP INSERT: composeRule.onNode(hasScrollToIndexAction()).performTouchInput { swipeUp() }
        }
        composeRule.waitForIdle()
    }

    /// Assert the bottom of the scrolling container's viewport, which may extend beyond its frame beneath insets.
    func assertScrollerBottom(_ bottom: Int) {
        let viewport = composeRule.onNodeWithTag("viewport").fetchSemanticsNode().boundsInRoot
        let scroller = composeRule.onNode(hasScrollToIndexAction()).fetchSemanticsNode()
        // Unclipped, unlike its bounds
        let scrollerBottom = Int(scroller.positionInRoot.y + Float(scroller.size.height) - viewport.top)
        XCTAssertEqual(scrollerBottom, bottom, "bottom of scroller")
    }

    func assertBounds(of tag: String, left: Int, top: Int, right: Int, bottom: Int) {
        let viewport = composeRule.onNodeWithTag("viewport").fetchSemanticsNode().boundsInRoot
        // A List carries its modifiers on both its outer and inner containers, which share the same bounds
        let bounds = composeRule.onAllNodesWithTag(tag, useUnmergedTree: true).onFirst().fetchSemanticsNode().boundsInRoot
        let actual = [Int(bounds.left - viewport.left), Int(bounds.top - viewport.top), Int(bounds.right - viewport.left), Int(bounds.bottom - viewport.top)]
        XCTAssertEqual(actual, [left, top, right, bottom], "bounds (left, top, right, bottom) of \(tag)")
    }
}

struct SafeAreaInsetFixture: View {
    enum Content {
        case plain
        case scrollView
        case lazyVStack
        case list
        case nestedScrollView
        case paddedLazyVStack
        case listWithCarousel
        case navigationList
        case vstackList
        case geometry
        case ignoresSafeArea
    }

    let content: Content
    var edge: Edge? = nil
    var alignment: HorizontalAlignment = .center
    var spacing: CGFloat? = nil
    var insetWidth: CGFloat? = nil
    var outerEdge: Edge? = nil
    var padding: EdgeInsets? = nil
    var paddingEdges: Edge.Set? = nil
    var paddingLength: CGFloat? = nil

    var body: some View {
        var view: any View = contentView.accessibilityIdentifier("content")
        if let edge {
            view = inset(view, edge: edge, identifier: "inset")
        }
        if let outerEdge {
            view = inset(view, edge: outerEdge, identifier: "outer-inset")
        }
        if let padding {
            view = view.safeAreaPadding(padding)
        }
        if let paddingEdges {
            view = view.safeAreaPadding(paddingEdges, paddingLength)
        }
        return view
    }

    private func inset(_ view: any View, edge: Edge, identifier: String) -> any View {
        switch edge {
        case .top, .bottom:
            return view.safeAreaInset(edge: edge == Edge.top ? VerticalEdge.top : VerticalEdge.bottom, alignment: alignment, spacing: spacing) {
                Color.red.frame(width: insetWidth, height: 40.0).accessibilityIdentifier(identifier)
            }
        case .leading, .trailing:
            return view.safeAreaInset(edge: edge == Edge.leading ? HorizontalEdge.leading : HorizontalEdge.trailing, spacing: spacing) {
                Color.red.frame(width: 40.0).accessibilityIdentifier(identifier)
            }
        }
    }

    @ViewBuilder private var contentView: some View {
        switch content {
        case .plain:
            Color.blue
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
        case .list:
            List {
                ForEach(0..<10, id: \.self) { index in
                    Color.white.frame(height: 40.0).accessibilityIdentifier("row-\(index)")
                }
            }
            .listStyle(.plain)
        case .paddedLazyVStack:
            ScrollView {
                LazyVStack(spacing: 0.0) {
                    rows
                }
                .padding(EdgeInsets(top: 10.0, leading: 10.0, bottom: 0.0, trailing: 10.0))
            }
        case .listWithCarousel:
            List {
                ScrollView(.horizontal) {
                    LazyHStack {
                        Color.green.frame(width: 40.0, height: 40.0).accessibilityIdentifier("carousel-item")
                    }
                }
            }
            .listStyle(.plain)
        case .navigationList:
            NavigationStack {
                plainList
            }
        case .vstackList:
            VStack(spacing: 0.0) {
                Color.green.frame(height: 40.0).accessibilityIdentifier("header")
                plainList
            }
        case .geometry:
            GeometryReader { proxy in
                Color.green.frame(height: proxy.safeAreaInsets.bottom).accessibilityIdentifier("measured-inset")
            }
        case .ignoresSafeArea:
            Color.green.accessibilityIdentifier("background").ignoresSafeArea()
        case .nestedScrollView:
            ScrollView {
                VStack(spacing: 0.0) {
                    ScrollView {
                        Color.green.frame(height: 40.0).accessibilityIdentifier("nested-row")
                    }
                    .frame(height: 40.0)
                    rows
                }
            }
        }
    }

    private var plainList: some View {
        List {
            rows
        }
        .listStyle(.plain)
    }

    private var rows: some View {
        ForEach(0..<10, id: \.self) { index in
            Color.white.frame(height: 40.0).accessibilityIdentifier("row-\(index)")
        }
    }
}
#endif
