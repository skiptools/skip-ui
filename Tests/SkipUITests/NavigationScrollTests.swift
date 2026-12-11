// Copyright 2026 Skip
import SwiftUI
import XCTest

#if SKIP
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.saveable.Saver
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.test.junit4.createComposeRule
import androidx.compose.ui.test.onAllNodesWithTag
import androidx.compose.ui.test.onFirst
import androidx.compose.ui.test.performTouchInput
import androidx.compose.ui.unit.dp

// SKIP INSERT: @org.robolectric.annotation.Config(qualifiers = "xhdpi")
/// Verifies that a `NavigationStack` only holds back scrolling to tuck a search field when it has one.
final class NavigationScrollTests: SkipUITestCase {
    // SKIP INSERT: @get:org.junit.Rule val composeRule = createComposeRule()

    func testDragWithoutSearchFieldMovesContentAsFarAsPlainScrollView() throws {
        let recorder = NavigationSearchScrollRecorder()
        composeRule.setContent { NavigationSearchScrollFixture(recorder: recorder, isSearchable: false).Compose() }
        composeRule.waitForIdle()

        let plainDistance = drag("plain", recorder: recorder)
        let stackDistance = drag("stack", recorder: recorder)
        XCTAssertGreaterThan(plainDistance, 100.0)
        XCTAssertEqual(stackDistance, plainDistance, accuracy: 2.0)
    }

    func testDragWithSearchFieldTucksFieldBeforeMovingContent() throws {
        let recorder = NavigationSearchScrollRecorder()
        composeRule.setContent { NavigationSearchScrollFixture(recorder: recorder, isSearchable: true).Compose() }
        composeRule.waitForIdle()

        let plainDistance = drag("plain", recorder: recorder)
        let stackDistance = drag("stack", recorder: recorder)
        XCTAssertGreaterThan(plainDistance, 100.0)
        // The field takes the start of the drag as it tucks under the bar
        XCTAssertLessThan(stackDistance, plainDistance - 40.0)
    }

    /// Drags the scroller up by 150 points and returns how far its content moved, read before lifting so that a fling can't add to it.
    ///
    /// Points rather than pixels, so that the drag covers the same distance as the offsets it's compared with at any density.
    private func drag(_ tag: String, recorder: NavigationSearchScrollRecorder) -> Double {
        let startOffset = recorder.offsets[tag] ?? 0.0
        composeRule.onAllNodesWithTag(tag).onFirst().performTouchInput {
            down(center)
            moveBy(Offset(x: Float(0.0), y: -150.dp.toPx()))
        }
        composeRule.waitForIdle()
        let distance = (recorder.offsets[tag] ?? 0.0) - startOffset
        composeRule.onAllNodesWithTag(tag).onFirst().performTouchInput { up() }
        composeRule.waitForIdle()
        return distance
    }
}

/// Records the latest content offset each of the fixture's scrollers reports, by tag.
final class NavigationSearchScrollRecorder {
    var offsets: [String: Double] = [:]
}

/// A plain scroll view beside the same scroll view at the root of a `NavigationStack` with an inline title.
struct NavigationSearchScrollFixture: View {
    let recorder: NavigationSearchScrollRecorder
    let isSearchable: Bool
    @State var searchText = ""

    var body: some View {
        HStack(spacing: 0.0) {
            scroller
                .accessibilityIdentifier("plain")
                .onScrollGeometryChange(for: Double.self, of: { $0.contentOffset.y }) { _, newValue in
                    recorder.offsets["plain"] = newValue
                }
                .frame(height: 400.0)
            NavigationStack {
                stackContent
                    .navigationTitle("Title")
                    .navigationBarTitleDisplayMode(.inline)
            }
            .frame(height: 400.0)
        }
    }

    @ViewBuilder private var stackContent: some View {
        if isSearchable {
            stackScroller.searchable(text: $searchText)
        } else {
            stackScroller
        }
    }

    private var stackScroller: some View {
        scroller
            .accessibilityIdentifier("stack")
            .onScrollGeometryChange(for: Double.self, of: { $0.contentOffset.y }) { _, newValue in
                recorder.offsets["stack"] = newValue
            }
    }

    private var scroller: some View {
        ScrollView {
            VStack(spacing: 0.0) {
                ForEach(0..<60, id: \.self) { index in
                    Text("Row \(index)")
                        .frame(height: 56.0)
                }
            }
        }
    }
}
#endif
