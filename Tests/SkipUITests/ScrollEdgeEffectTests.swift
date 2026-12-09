// Copyright 2026 Skip
// SPDX-License-Identifier: MPL-2.0
import SwiftUI
import XCTest

#if SKIP
@testable import SkipUI
import androidx.compose.ui.test.assertTextEquals
import androidx.compose.ui.test.junit4.createComposeRule
import androidx.compose.ui.test.onNodeWithTag
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.testTag
#endif

/// Verifies how `scrollEdgeEffectStyle(_:for:)` and `scrollEdgeEffectHidden(_:for:)` combine, and which scroll container draws them.
///
/// Probes describe the effects they see as `top,bottom`, with `-` for an edge that shows no effect.
final class ScrollEdgeEffectTests: SkipUITestCase {
    // SKIP INSERT: @get:org.junit.Rule val composeRule = createComposeRule()

    // MARK: Combining edges

    func testStyleAppliesToItsEdges() throws {
        #if !SKIP
        throw XCTSkip("Android-only")
        #else
        XCTAssertEqual(scrollEdgeEffectsDescription(ScrollEdgeEffects().settingStyle(ScrollEdgeEffectStyle.soft, for: Edge.Set.vertical)), "soft,soft")
        XCTAssertEqual(scrollEdgeEffectsDescription(ScrollEdgeEffects().settingStyle(ScrollEdgeEffectStyle.soft, for: Edge.Set.top)), "soft,-")
        // Effects are only drawn beneath top and bottom bars
        XCTAssertEqual(scrollEdgeEffectsDescription(ScrollEdgeEffects().settingStyle(ScrollEdgeEffectStyle.soft, for: Edge.Set.horizontal)), "-,-")
        #endif
    }

    func testNilStyleRestoresAutomatic() throws {
        #if !SKIP
        throw XCTSkip("Android-only")
        #else
        let effects = ScrollEdgeEffects().settingStyle(ScrollEdgeEffectStyle.soft, for: Edge.Set.all).settingStyle(nil, for: Edge.Set.top)
        XCTAssertEqual(effects.top, nil)
        XCTAssertEqual(scrollEdgeEffectsDescription(effects), "hard,soft")
        #endif
    }

    func testAutomaticGivesEachBarItsStandardLook() throws {
        #if !SKIP
        throw XCTSkip("Android-only")
        #else
        // Hard beneath the top bar, and the bottom bar's usual look
        let effects = ScrollEdgeEffects().settingStyle(ScrollEdgeEffectStyle.automatic, for: Edge.Set.all)
        XCTAssertEqual(scrollEdgeEffectsDescription(effects), "hard,-")
        XCTAssertEqual(effects.effectEdges, Edge.Set.top)
        #endif
    }

    func testHiddenEdgesHideTheirStyle() throws {
        #if !SKIP
        throw XCTSkip("Android-only")
        #else
        let effects = ScrollEdgeEffects().settingStyle(ScrollEdgeEffectStyle.soft, for: Edge.Set.all).settingHidden(true, for: Edge.Set.bottom)
        XCTAssertEqual(scrollEdgeEffectsDescription(effects), "soft,-")
        XCTAssertEqual(scrollEdgeEffectsDescription(effects.settingHidden(false, for: Edge.Set.all)), "soft,soft")
        #endif
    }

    func testHidingKeepsTheStyleForLater() throws {
        #if !SKIP
        throw XCTSkip("Android-only")
        #else
        // Hiding first and setting a style later still leaves the edge hidden
        let effects = ScrollEdgeEffects().settingHidden(true, for: Edge.Set.top).settingStyle(ScrollEdgeEffectStyle.hard, for: Edge.Set.vertical)
        XCTAssertEqual(scrollEdgeEffectsDescription(effects), "-,hard")
        #endif
    }

    func testHidingWithoutAStyleShowsNoEffects() throws {
        #if !SKIP
        throw XCTSkip("Android-only")
        #else
        // Hiding is an opt-out, so hidden or shown edges without a style show nothing
        XCTAssertEqual(scrollEdgeEffectsDescription(ScrollEdgeEffects().settingHidden(true, for: Edge.Set.all)), "-,-")
        XCTAssertEqual(scrollEdgeEffectsDescription(ScrollEdgeEffects().settingHidden(true, for: Edge.Set.bottom)), "-,-")
        XCTAssertEqual(scrollEdgeEffectsDescription(ScrollEdgeEffects().settingHidden(true, for: Edge.Set.all).settingHidden(false, for: Edge.Set.all)), "-,-")
        #endif
    }

    // MARK: Environment

    func testInnerModifierWinsOnSharedEdges() throws {
        #if !SKIP
        throw XCTSkip("Android-only")
        #else
        composeRule.setContent {
            ScrollEdgeEffectProbe(tag: "probe")
                .scrollEdgeEffectStyle(.hard, for: .top)
                .scrollEdgeEffectStyle(.soft, for: .all)
                .Compose()
        }
        composeRule.onNodeWithTag("probe").assertTextEquals("hard,soft")
        #endif
    }

    func testHiddenModifierCombinesWithStyle() throws {
        #if !SKIP
        throw XCTSkip("Android-only")
        #else
        composeRule.setContent {
            ScrollEdgeEffectProbe(tag: "probe")
                .scrollEdgeEffectHidden(true, for: .top)
                .scrollEdgeEffectStyle(.soft, for: .all)
                .Compose()
        }
        composeRule.onNodeWithTag("probe").assertTextEquals("-,soft")
        #endif
    }

    func testBridgedModifiersMatchNativeOnes() throws {
        #if !SKIP
        throw XCTSkip("Android-only")
        #else
        composeRule.setContent {
            ScrollEdgeEffectProbe(tag: "probe")
                .scrollEdgeEffectHidden(true, bridgedEdges: Edge.Set.bottom.rawValue)
                .scrollEdgeEffectStyle(bridgedStyle: ScrollEdgeEffectStyle.soft.rawValue, bridgedEdges: Edge.Set.vertical.rawValue)
                .Compose()
        }
        composeRule.onNodeWithTag("probe").assertTextEquals("soft,-")
        #endif
    }

    // MARK: Which container draws the effects

    func testScrollViewContentDoesNotInheritEffects() throws {
        #if !SKIP
        throw XCTSkip("Android-only")
        #else
        composeRule.setContent {
            ScrollView {
                ScrollEdgeEffectProbe(tag: "probe")
            }
            .scrollEdgeEffectStyle(.soft, for: .all)
            .Compose()
        }
        composeRule.onNodeWithTag("probe").assertTextEquals("-,-")
        #endif
    }

    func testLazyStackItemsDoNotInheritEffects() throws {
        #if !SKIP
        throw XCTSkip("Android-only")
        #else
        composeRule.setContent {
            ScrollView {
                LazyVStack {
                    ScrollEdgeEffectProbe(tag: "probe")
                }
            }
            .scrollEdgeEffectStyle(.soft, for: .all)
            .Compose()
        }
        composeRule.onNodeWithTag("probe").assertTextEquals("-,-")
        #endif
    }

    func testListRowsDoNotInheritEffects() throws {
        #if !SKIP
        throw XCTSkip("Android-only")
        #else
        composeRule.setContent {
            List {
                ScrollEdgeEffectProbe(tag: "probe")
            }
            .scrollEdgeEffectStyle(.hard, for: .all)
            .Compose()
        }
        composeRule.onNodeWithTag("probe").assertTextEquals("-,-")
        #endif
    }

    func testNonScrollingLazyStackPassesEffectsOn() throws {
        #if !SKIP
        throw XCTSkip("Android-only")
        #else
        // A lazy stack outside a ScrollView doesn't scroll, so it leaves the effects to its content
        composeRule.setContent {
            LazyVStack {
                ScrollEdgeEffectProbe(tag: "probe")
            }
            .scrollEdgeEffectStyle(.soft, for: .top)
            .Compose()
        }
        composeRule.onNodeWithTag("probe").assertTextEquals("soft,-")
        #endif
    }

    // MARK: Bars

    func testNavigationStackOffersItsTopBar() throws {
        #if !SKIP
        throw XCTSkip("Android-only")
        #else
        composeRule.setContent {
            NavigationStack {
                ScrollEdgeEffectBarsProbe(tag: "probe")
                    .scrollEdgeEffectStyle(.soft, for: .all)
                    .navigationTitle("Title")
            }
            .Compose()
        }
        composeRule.onNodeWithTag("probe").assertTextEquals("top")
        #endif
    }

    func testNoBarsWithoutEdgeEffects() throws {
        #if !SKIP
        throw XCTSkip("Android-only")
        #else
        composeRule.setContent {
            NavigationStack {
                ScrollEdgeEffectBarsProbe(tag: "probe")
                    .navigationTitle("Title")
            }
            .Compose()
        }
        composeRule.onNodeWithTag("probe").assertTextEquals("none")
        #endif
    }

    func testHiddenEffectsLeaveTheBars() throws {
        #if !SKIP
        throw XCTSkip("Android-only")
        #else
        composeRule.setContent {
            NavigationStack {
                VStack {
                    ScrollEdgeEffectBarsProbe(tag: "hiddenOnly")
                        .scrollEdgeEffectHidden()
                    ScrollEdgeEffectBarsProbe(tag: "hiddenTop")
                        .scrollEdgeEffectHidden(true, for: .top)
                        .scrollEdgeEffectStyle(.soft, for: .all)
                }
                .navigationTitle("Title")
            }
            .Compose()
        }
        composeRule.onNodeWithTag("hiddenOnly").assertTextEquals("none")
        composeRule.onNodeWithTag("hiddenTop").assertTextEquals("none")
        #endif
    }

    func testNoBarsOutsideNavigationStack() throws {
        #if !SKIP
        throw XCTSkip("Android-only")
        #else
        composeRule.setContent {
            ScrollEdgeEffectBarsProbe(tag: "probe")
                .scrollEdgeEffectStyle(.soft, for: .all)
                .Compose()
        }
        composeRule.onNodeWithTag("probe").assertTextEquals("none")
        #endif
    }
}

#if SKIP
/// Describes `effects` as `top,bottom`.
func scrollEdgeEffectsDescription(_ effects: ScrollEdgeEffects?) -> String {
    let edges: [Edge] = [Edge.top, Edge.bottom]
    return edges.map { edge in
        switch effects?.style(for: edge) {
        case ScrollEdgeEffectStyle.automatic:
            // Automatic always resolves to a style or none
            return "unresolved"
        case ScrollEdgeEffectStyle.hard:
            return "hard"
        case ScrollEdgeEffectStyle.soft:
            return "soft"
        case nil:
            return "-"
        }
    }.joined(separator: ",")
}
#endif

/// Shows the bars that a scroll container in its place would extend beneath.
struct ScrollEdgeEffectBarsProbe: View {
    let tag: String

    var body: some View {
        #if SKIP
        ComposeView { _ in
            let bars = scrollEdgeEffectBarEdges(EnvironmentValues.shared._scrollEdgeEffects)
            var names: [String] = []
            if bars.contains(Edge.Set.top) {
                names.append("top")
            }
            if bars.contains(Edge.Set.bottom) {
                names.append("bottom")
            }
            androidx.compose.material3.Text(text: names.isEmpty ? "none" : names.joined(separator: ","), modifier: Modifier.testTag(tag))
        }
        #else
        Text(tag)
        #endif
    }
}

/// Shows the scroll edge effects in its environment.
struct ScrollEdgeEffectProbe: View {
    let tag: String

    var body: some View {
        #if SKIP
        // Read the environment while rendering, as scroll containers do, rather than while evaluating the body
        ComposeView { _ in
            androidx.compose.material3.Text(text: scrollEdgeEffectsDescription(EnvironmentValues.shared._scrollEdgeEffects), modifier: Modifier.testTag(tag))
        }
        #else
        Text(tag)
        #endif
    }
}
