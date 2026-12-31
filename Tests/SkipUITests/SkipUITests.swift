// Copyright 2023–2026 Skip
import Foundation
import Observation
import OSLog
import SwiftUI
import XCTest

#if SKIP
import android.os.Build
import android.graphics.Bitmap
import android.graphics.Canvas

import androidx.compose.foundation.ExperimentalFoundationApi
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.interaction.FocusInteraction
import androidx.compose.foundation.interaction.Interaction
import androidx.compose.foundation.interaction.MutableInteractionSource
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.IntrinsicSize
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxHeight
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.requiredHeight
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.layout.wrapContentSize

import androidx.compose.material3.Text
import androidx.compose.material3.Button

import androidx.compose.runtime.Composable
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.runtime.MutableState
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.runtime.saveable.Saver
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue

import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.drawBehind
import androidx.compose.ui.focus.onFocusChanged
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Rect
import androidx.compose.ui.graphics.asAndroidBitmap
import androidx.compose.ui.graphics.ImageBitmap
import androidx.compose.ui.graphics.RectangleShape
import androidx.compose.ui.graphics.Shadow
import androidx.compose.ui.graphics.SolidColor
import androidx.compose.ui.graphics.toPixelMap
import androidx.compose.ui.graphics.drawscope.drawIntoCanvas
import androidx.compose.ui.input.key.KeyEvent
import androidx.compose.ui.input.key.NativeKeyEvent
import androidx.compose.ui.layout.onGloballyPositioned
import androidx.compose.ui.platform.ComposeView
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.platform.LocalFocusManager
import androidx.compose.ui.platform.LocalFontFamilyResolver
import androidx.compose.ui.platform.LocalTextInputService
import androidx.compose.ui.platform.LocalTextToolbar
import androidx.compose.ui.platform.LocalView
import androidx.compose.ui.platform.TextToolbar
import androidx.compose.ui.platform.TextToolbarStatus
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.semantics.LiveRegionMode
import androidx.compose.ui.semantics.SemanticsActions
import androidx.compose.ui.semantics.SemanticsNode
import androidx.compose.ui.semantics.SemanticsConfiguration
import androidx.compose.ui.semantics.SemanticsProperties
import androidx.compose.ui.semantics.getOrNull
import androidx.compose.ui.test.ExperimentalTestApi
import androidx.compose.ui.test.SemanticsMatcher
import androidx.compose.ui.test.SemanticsNodeInteraction
import androidx.compose.ui.test.assert
import androidx.compose.ui.test.assertCountEquals
import androidx.compose.ui.test.assertHasClickAction
import androidx.compose.ui.test.assertIsFocused
import androidx.compose.ui.test.assertIsDisplayed
import androidx.compose.ui.test.assertIsEnabled
import androidx.compose.ui.test.assertIsNotEnabled
import androidx.compose.ui.test.assertTextEquals
import androidx.compose.ui.test.captureToImage
import androidx.compose.ui.test.click
import androidx.compose.ui.test.down
import androidx.compose.ui.test.hasText
import androidx.compose.ui.test.hasTextExactly
import androidx.compose.ui.test.hasClickAction
import androidx.compose.ui.test.hasImeAction
import androidx.compose.ui.test.hasSetTextAction
import androidx.compose.ui.test.isFocused
import androidx.compose.ui.test.isNotFocused
import androidx.compose.ui.test.junit4.StateRestorationTester
import androidx.compose.ui.test.junit4.createComposeRule
import androidx.compose.ui.test.junit4.ComposeContentTestRule
import androidx.compose.ui.test.longClick
import androidx.compose.ui.test.moveTo
import androidx.compose.ui.test.onAllNodesWithTag
import androidx.compose.ui.test.onAllNodesWithText
import androidx.compose.ui.test.onFirst
import androidx.compose.ui.test.onNodeWithTag
import androidx.compose.ui.test.onNodeWithText
import androidx.compose.ui.test.onRoot
import androidx.compose.ui.test.performClick
import androidx.compose.ui.test.printToLog
import androidx.compose.ui.test.performImeAction
import androidx.compose.ui.test.performKeyPress
import androidx.compose.ui.test.performSemanticsAction
import androidx.compose.ui.test.performTextClearance
import androidx.compose.ui.test.performTextInput
import androidx.compose.ui.test.performTextInputSelection
import androidx.compose.ui.test.performTouchInput
import androidx.compose.ui.test.performGesture
import androidx.compose.ui.test.swipeDown
import androidx.compose.ui.test.swipeUp
import androidx.compose.ui.test.up
import androidx.compose.ui.text.AnnotatedString
import androidx.compose.ui.text.ExperimentalTextApi
import androidx.compose.ui.text.ParagraphStyle
import androidx.compose.ui.text.SpanStyle
import androidx.compose.ui.text.TextLayoutResult
import androidx.compose.ui.text.TextRange
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.text.UrlAnnotation
import androidx.compose.ui.text.VerbatimTtsAnnotation
import androidx.compose.ui.text.buildAnnotatedString
import androidx.compose.ui.text.font.Font
import androidx.compose.ui.text.font.FontStyle
import androidx.compose.ui.text.font.FontSynthesis
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.font.toFontFamily
import androidx.compose.ui.text.input.CommitTextCommand
import androidx.compose.ui.text.input.EditCommand
import androidx.compose.ui.text.input.ImeAction
import androidx.compose.ui.text.input.OffsetMapping
import androidx.compose.ui.text.input.PasswordVisualTransformation
import androidx.compose.ui.text.input.PlatformTextInputService
import androidx.compose.ui.text.input.TextFieldValue
import androidx.compose.ui.text.input.TextFieldValue.Companion.Saver
import androidx.compose.ui.text.input.TextInputService
import androidx.compose.ui.text.input.TransformedText
import androidx.compose.ui.text.intl.Locale
import androidx.compose.ui.text.intl.LocaleList
import androidx.compose.ui.text.style.BaselineShift
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.text.style.TextDecoration
import androidx.compose.ui.text.style.TextDirection
import androidx.compose.ui.text.style.TextGeometricTransform
import androidx.compose.ui.text.style.TextIndent
import androidx.compose.ui.text.toUpperCase
import androidx.compose.ui.text.withAnnotation
import androidx.compose.ui.text.withStyle
import androidx.compose.ui.unit.Density
import androidx.compose.ui.unit.IntSize
import androidx.compose.ui.unit.toSize
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.em
import androidx.compose.ui.unit.sp

import androidx.test.ext.junit.runners.AndroidJUnit4

import kotlin.test.assertFailsWith
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.launch
import kotlinx.coroutines.runBlocking

import org.junit.Ignore
import org.junit.Rule
import org.junit.Test

// needed to override M3.Text
import skip.ui.Text
#endif


fileprivate let logger: Logger = Logger(subsystem: "test", category: "SkipUITests")

final class SkipUITests: SkipUITestCase {
    // SKIP INSERT: @get:Rule val composeRule = createComposeRule()

    func testSkipUI() throws {
        XCTAssertEqual(3, 1 + 2)
    }

    func check(_ rule: any SkipUIEvaluator, id: String, hasText text: String, exactly: Bool = true) throws {
        #if !SKIP
        #if os(macOS)
        // TODO: we would like to use the accessibility API to find the NSView/UIView with the accessibility identifier, but it the view hierarchy does not seem to set the accessibility identifier of the views
        guard let hostView = rule.hostView,
              let view = traverse(hostView, \.subviews).first(where: { view in
            //view.identifier?.rawValue == id
            //printAccessibilityInformation(for: view)
            return view.accessibilityIdentifier() == id
        }) else {
            //XCTFail("Cannot locate subview with accessibilityIdentifier=\"\(id)\"")
            return
        }
        
        let title = view.accessibilityTitle()
        if exactly {
            XCTAssertEqual(text, title)
        } else {
            XCTAssertTrue(title?.contains(text) == true, "view accessibilityTitle '\(title ?? "NONE")' does not match '\(text)'")
        }
        #endif

        throw XCTSkip("UI testing not yet supported on Darwin platforms")
        #else
        rule.onNodeWithTag(id).assert(hasTextExactly(text))
        #endif
    }

    func testUI<V: View>(@ViewBuilder view: () throws -> V, eval: (any SkipUIEvaluator) throws -> ()) throws {
        #if !SKIP
        try eval(HostingController(rootView: try view()))
        #else
        composeRule.setContent {
            view().Compose()
        }
        eval(composeRule)
        #endif
    }

    // MARK: -

    func testButton() throws {
        try testUI(view: {
            ButtonTestView().accessibilityIdentifier("test-view")
        }, eval: { rule in
            try check(rule, id: "label", hasText: "Counter: 1")
            #if SKIP
            rule.onNodeWithTag("button").performClick()
            try check(rule, id: "label", hasText: "Counter: 2")
            #endif
        })
    }
    struct ButtonTestView: View {
        @State var counter = 1
        var body: some View {
            VStack {
                Text("Counter: \(counter)")
                    .accessibilityIdentifier("label")
                Button("Increment") {
                    counter += 1
                }
                .accessibilityIdentifier("button")
                .buttonStyle(.bordered) // Required to use Compose Button
            }
        }
    }

    func testCustomButtonStyles() throws {
        try testUI(view: {
            CustomButtonStyleTestView().accessibilityIdentifier("test-view")
        }, eval: { rule in
            try check(rule, id: "label", hasText: "Counter: 0")
            #if SKIP
            // ButtonStyle: makeBody renders around the label and the tap fires the action
            // The body's text is merged into the clickable button node, and the disabled button uses the same style
            rule.onAllNodesWithTag("styled.body", useUnmergedTree: true)[0].assertIsDisplayed()
            rule.onNodeWithTag("styled").performClick()
            try check(rule, id: "label", hasText: "Counter: 1")

            // PrimitiveButtonStyle whose Button(configuration) hands off to the outer .bordered style without recursing
            rule.onNodeWithTag("primitive").performClick()
            try check(rule, id: "label", hasText: "Counter: 11")

            // Disabled custom-styled button doesn't fire
            rule.onNodeWithTag("disabled").performClick()
            try check(rule, id: "label", hasText: "Counter: 11")

            let nestedButton = rule.onNodeWithTag("disabled.inherited")
            nestedButton.assertIsNotEnabled()
            nestedButton.performClick()
            try check(rule, id: "label", hasText: "Counter: 11")

            // Two custom styles stacked on one container keep working after the parent recomposes
            rule.onNodeWithTag("stacked").performClick()
            try check(rule, id: "label", hasText: "Counter: 1011")
            #endif
        })
    }
    func testListRowNestedDisabled() throws {
        try testUI(view: {
            ListRowDisabledTestView().accessibilityIdentifier("test-view")
        }, eval: { rule in
            try check(rule, id: "label", hasText: "Counter: 0")
            #if SKIP
            rule.onNodeWithText("Enabled row").performClick()
            try check(rule, id: "label", hasText: "Counter: 1")

            // An outer .disabled(false) must not re-enable a row disabled closer to its content
            rule.onNodeWithText("Disabled row").performClick()
            try check(rule, id: "label", hasText: "Counter: 1")
            #endif
        })
    }
    func testListRowButtonStyleSettles() throws {
        #if SKIP
        let policy = androidx.test.espresso.IdlingPolicies.getMasterIdlingPolicy()
        androidx.test.espresso.IdlingPolicies.setMasterPolicyTimeout(Long(10), java.util.concurrent.TimeUnit.SECONDS)
        defer { androidx.test.espresso.IdlingPolicies.setMasterPolicyTimeout(policy.getIdleTimeout(), policy.getIdleTimeoutUnit()) }
        #endif
        try testUI(view: {
            ListRowButtonStyleTestView().accessibilityIdentifier("test-view")
        }, eval: { rule in
            try check(rule, id: "label", hasText: "Counter: 0")
            #if SKIP
            rule.onNodeWithText("Plain row").performClick()
            try check(rule, id: "label", hasText: "Counter: 1")
            rule.onNodeWithText("Bordered row").performClick()
            try check(rule, id: "label", hasText: "Counter: 11")
            #endif
        })
    }
    struct ListRowButtonStyleTestView: View {
        @State var counter = 0
        var body: some View {
            VStack {
                Text("Counter: \(counter)")
                    .accessibilityIdentifier("label")
                List {
                    Button("Plain row") { counter += 1 }
                        .buttonStyle(.plain)
                    Button("Bordered row") { counter += 10 }
                        .buttonStyle(.bordered)
                }
            }
        }
    }
    struct ListRowDisabledTestView: View {
        @State var counter = 0
        var body: some View {
            VStack {
                Text("Counter: \(counter)")
                    .accessibilityIdentifier("label")
                List {
                    Button("Enabled row") { counter += 1 }
                    Button("Disabled row") { counter += 100 }
                        .disabled(true)
                        .disabled(false)
                }
            }
        }
    }
    struct CustomButtonStyleTestView: View {
        @State var counter = 0
        var body: some View {
            VStack {
                Text("Counter: \(counter)")
                    .accessibilityIdentifier("label")
                Button("Styled") { counter += 1 }
                    .buttonStyle(TestButtonStyle())
                    .accessibilityIdentifier("styled")
                VStack {
                    Button("Primitive") { counter += 10 }
                        .buttonStyle(TestPrimitiveButtonStyle())
                        .accessibilityIdentifier("primitive")
                }
                .buttonStyle(.bordered)
                Button("Disabled") { counter += 100 }
                    .buttonStyle(TestButtonStyle())
                    .disabled(true)
                    .accessibilityIdentifier("disabled")
                VStack {
                    Button("Stacked") { counter += 1000 }
                        .accessibilityIdentifier("stacked")
                }
                .buttonStyle(TestPrimitiveButtonStyle())
                .buttonStyle(TestButtonStyle())
                VStack {
                    Button("Disabled by parent") { counter += 100 }
                        .buttonStyle(TestButtonStyle())
                        .disabled(false)
                        .accessibilityIdentifier("disabled.inherited")
                }
                .disabled(true)
            }
        }
    }
    struct TestButtonStyle: ButtonStyle {
        func makeBody(configuration: Configuration) -> some View {
            HStack {
                configuration.label
                Text(configuration.isPressed ? "pressed" : "idle")
                    .accessibilityIdentifier("styled.body")
            }
            .padding()
        }
    }
    struct TestPrimitiveButtonStyle: PrimitiveButtonStyle {
        func makeBody(configuration: Configuration) -> some View {
            Button(configuration)
                .padding()
        }
    }

    func testToggleStyleConfigurationIsOn() throws {
        #if !SKIP
        throw XCTSkip("SwiftUI's ToggleStyleConfiguration has no public initializer")
        #else
        var value = false
        let binding = Binding(get: { value }, set: { value = $0 })
        let configuration = ToggleStyleConfiguration(label: ToggleStyleConfiguration.Label(content: Text("Label")), isOn: binding)

        // isOn reads and writes through the binding
        XCTAssertFalse(configuration.isOn)
        configuration.isOn = true
        XCTAssertTrue(value)
        value = false
        XCTAssertFalse(configuration.isOn)

        // $isOn is the binding itself
        configuration.$isOn.wrappedValue = true
        XCTAssertTrue(value)
        XCTAssertTrue(configuration.isOn)
        #endif
    }

    func testCustomToggleStyles() throws {
        try testUI(view: {
            CustomToggleStyleTestView().accessibilityIdentifier("test-view")
        }, eval: { rule in
            try check(rule, id: "checkbox.state", hasText: "checkbox: false")
            try check(rule, id: "binding.state", hasText: "binding: false")
            try check(rule, id: "nested.state", hasText: "nested: false")
            #if SKIP
            // A style that reads and toggles `configuration.isOn` as a Bool
            rule.onAllNodesWithText("unchecked", useUnmergedTree: true).assertCountEquals(2)
            rule.onNodeWithTag("checkbox").performClick()
            try check(rule, id: "checkbox.state", hasText: "checkbox: true")
            rule.onAllNodesWithText("checked", useUnmergedTree: true).assertCountEquals(1)
            rule.onNodeWithTag("checkbox").performClick()
            try check(rule, id: "checkbox.state", hasText: "checkbox: false")
            rule.onAllNodesWithText("checked", useUnmergedTree: true).assertCountEquals(0)

            // A style that passes `configuration.$isOn` on to another toggle
            rule.onNodeWithTag("binding.switch", useUnmergedTree: true).performClick()
            try check(rule, id: "binding.state", hasText: "binding: true")

            // Nested styles: the border style's Toggle(configuration) renders in the checkbox style it overrides
            rule.onNodeWithText("bordered", useUnmergedTree: true).assertExists()
            rule.onNodeWithText("Nested", useUnmergedTree: true).performClick()
            try check(rule, id: "nested.state", hasText: "nested: true")
            rule.onAllNodesWithText("checked", useUnmergedTree: true).assertCountEquals(1)
            #endif
        })
    }
    struct CustomToggleStyleTestView: View {
        @State var checkbox = false
        @State var binding = false
        @State var nested = false
        var body: some View {
            VStack {
                Text(verbatim: "checkbox: \(checkbox)")
                    .accessibilityIdentifier("checkbox.state")
                Text(verbatim: "binding: \(binding)")
                    .accessibilityIdentifier("binding.state")
                Text(verbatim: "nested: \(nested)")
                    .accessibilityIdentifier("nested.state")
                Toggle("Checkbox", isOn: $checkbox)
                    .toggleStyle(TestCheckboxToggleStyle())
                    .accessibilityIdentifier("checkbox")
                Toggle("Binding", isOn: $binding)
                    .toggleStyle(TestBindingToggleStyle())
                VStack {
                    Toggle("Nested", isOn: $nested)
                }
                .toggleStyle(TestBorderToggleStyle())
                .toggleStyle(TestCheckboxToggleStyle())
            }
        }
    }
    struct TestCheckboxToggleStyle: ToggleStyle {
        func makeBody(configuration: Configuration) -> some View {
            Button {
                configuration.isOn.toggle()
            } label: {
                HStack {
                    configuration.label
                    Text(configuration.isOn ? "checked" : "unchecked")
                }
            }
        }
    }
    struct TestBindingToggleStyle: ToggleStyle {
        func makeBody(configuration: Configuration) -> some View {
            HStack {
                configuration.label
                Toggle("Switch", isOn: configuration.$isOn)
                    .labelsHidden()
                    .accessibilityIdentifier("binding.switch")
            }
        }
    }
    struct TestBorderToggleStyle: ToggleStyle {
        func makeBody(configuration: Configuration) -> some View {
            HStack {
                Text("bordered")
                Toggle(configuration)
            }
            .padding()
            .border(Color.red)
        }
    }

    func testSlider() throws {
        if isAndroid {
            throw XCTSkip("Test not working on Android emulator")
        }
        // TODO: https://github.com/tikurahul/androidx/blob/ccac66729a5e461b3a05944014f42e2dc55337d6/compose/material/material/src/androidAndroidTest/kotlin/androidx/compose/material/ButtonTest.kt#L48
        // https://github.com/tikurahul/androidx/blob/ccac66729a5e461b3a05944014f42e2dc55337d6/compose/material/material/src/androidAndroidTest/kotlin/androidx/compose/material/SliderTest.kt

        try testUI(view: {
            SliderTestView().accessibilityIdentifier("test-view")
        }, eval: { rule in
            try check(rule, id: "label", hasText: "0%")
            #if SKIP
            // https://developer.android.com/jetpack/compose/testing-cheatsheet
            rule.onNodeWithTag("label").assertIsDisplayed()
            rule.onNodeWithTag("label").assert(hasTextExactly("0%"))
            rule.onNodeWithTag("slider").performGesture {
                down(Offset(Float(10.0), Float(20.0)))
                moveTo(Offset(Float(1000.0), Float(20.0)))
                up()
            }
            //DISABLE rule.onNodeWithTag("label").assert(hasTextExactly("100%"))
            #endif
            try check(rule, id: "label", hasText: "100%")
        })
    }
    struct SliderTestView: View {
        @State var sliderValue = 0.0
        var body: some View {
            VStack {
                Text("\(Int(sliderValue * 100.0))%")
                    .accessibilityIdentifier("label")
                Slider(value: $sliderValue, in: 0.0...1.0)
                    .accessibilityIdentifier("slider")
            }
        }
    }

    // Regression test for https://github.com/skiptools/skip-ui/issues/371:
    // .onLongPressGesture must still fire on a Text whose body contains a
    // markdown link. Before the fix, the link-tap pointerInput in Text
    // consumed the down event so the parent gesture's long-press timer
    // never started. The whole label is a link, so the long press lands on
    // the link itself, and it must not also open the link.
    func testLongPressOnTextWithMarkdownLink() throws {
        try testUI(view: {
            LongPressLinkTestView().accessibilityIdentifier("test-view")
        }, eval: { rule in
            try check(rule, id: "status", hasText: "no")
            #if SKIP
            rule.onNodeWithTag("text").performTouchInput { longClick() }
            #endif
            try check(rule, id: "status", hasText: "yes")
            try check(rule, id: "opened", hasText: "no")
            try check(rule, id: "tapped", hasText: "no")
        })
    }
    // A tap on a link opens it and also fires the parent's .onTapGesture
    func testTapOnMarkdownLinkOpensURL() throws {
        try testUI(view: {
            LongPressLinkTestView().accessibilityIdentifier("test-view")
        }, eval: { rule in
            try check(rule, id: "opened", hasText: "no")
            #if SKIP
            rule.onNodeWithTag("text").performTouchInput { click() }
            #endif
            try check(rule, id: "opened", hasText: "yes")
            try check(rule, id: "tapped", hasText: "yes")
            try check(rule, id: "status", hasText: "no")
        })
    }
    struct LongPressLinkTestView: View {
        @State var pressed = false
        @State var opened = false
        @State var tapped = false
        var body: some View {
            VStack {
                Text("[Long press me](example://long-press)")
                    .environment(\.openURL, OpenURLAction { _ in
                        opened = true
                        return OpenURLAction.Result.handled
                    })
                    .accessibilityIdentifier("text")
                    .onLongPressGesture { pressed = true }
                    .onTapGesture { tapped = true }
                Text(pressed ? "yes" : "no")
                    .accessibilityIdentifier("status")
                Text(opened ? "yes" : "no")
                    .accessibilityIdentifier("opened")
                Text(tapped ? "yes" : "no")
                    .accessibilityIdentifier("tapped")
            }
        }
    }

    func testSimultaneousGestureTapObserver() throws {
        #if !SKIP
        throw XCTSkip("simultaneousGesture partial parity is a Compose behavior")
        #else
        let gestureTapCount = mutableStateOf(0)
        let simultaneousTapCount = mutableStateOf(0)
        try testUI(view: {
            SimultaneousGestureTapTestView(
                gestureAction: { gestureTapCount.value += 1 },
                simultaneousAction: { simultaneousTapCount.value += 1 }
            )
            .accessibilityIdentifier("test-view")
        }, eval: { rule in
            rule.onNodeWithTag("simultaneous.tap.target").performClick()
            rule.waitForIdle()
            XCTAssertEqual(gestureTapCount.value, 1)
            XCTAssertEqual(simultaneousTapCount.value, 1)
        })
        #endif
    }

    func testSimultaneousGestureNoneMaskDoesNotFire() throws {
        #if !SKIP
        throw XCTSkip("simultaneousGesture partial parity is a Compose behavior")
        #else
        let gestureTapCount = mutableStateOf(0)
        let simultaneousTapCount = mutableStateOf(0)
        try testUI(view: {
            SimultaneousGestureNoneMaskTestView(
                gestureAction: { gestureTapCount.value += 1 },
                simultaneousAction: { simultaneousTapCount.value += 1 }
            )
            .accessibilityIdentifier("test-view")
        }, eval: { rule in
            rule.onNodeWithTag("simultaneous.none.target").performClick()
            rule.waitForIdle()
            XCTAssertEqual(gestureTapCount.value, 1)
            XCTAssertEqual(simultaneousTapCount.value, 0)
        })
        #endif
    }

    func testSimultaneousDragGestureObservesScrollViewWithoutBlockingScroll() throws {
        #if !SKIP
        throw XCTSkip("simultaneousGesture drag observation is a Compose behavior")
        #else
        let dragChangeCount = mutableStateOf(0)
        try testUI(view: {
            SimultaneousGestureScrollViewTestView {
                dragChangeCount.value += 1
            }
            .accessibilityIdentifier("test-view")
        }, eval: { rule in
            rule.waitForIdle()

            rule.onNodeWithTag("simultaneous.scroll.content").performTouchInput { swipeUp() }
            rule.waitForIdle()
            XCTAssertGreaterThan(dragChangeCount.value, 0)

            XCTAssertTrue(rule.onRoot().fetchSemanticsNode().containsScrollAction())
        })
        #endif
    }

    struct SimultaneousGestureTapTestView: View {
        let gestureAction: () -> Void
        let simultaneousAction: () -> Void

        var body: some View {
            VStack {
                Text("Tap")
                    .accessibilityIdentifier("simultaneous.tap.target")
                    .gesture(
                        TapGesture().onEnded { _ in
                            gestureAction()
                        }
                    )
                    .simultaneousGesture(
                        TapGesture().onEnded { _ in
                            simultaneousAction()
                        }
                    )
            }
        }
    }

    struct SimultaneousGestureNoneMaskTestView: View {
        let gestureAction: () -> Void
        let simultaneousAction: () -> Void

        var body: some View {
            VStack {
                Text("Tap")
                    .accessibilityIdentifier("simultaneous.none.target")
                    .gesture(
                        TapGesture().onEnded { _ in
                            gestureAction()
                        }
                    )
                    .simultaneousGesture(
                        TapGesture().onEnded { _ in
                            simultaneousAction()
                        },
                        including: .none
                    )
            }
        }
    }

    struct SimultaneousGestureScrollViewTestView: View {
        let simultaneousAction: () -> Void

        var body: some View {
            ScrollView {
                VStack(spacing: 0) {
                    ForEach(0..<30) { index in
                        Text("Row \(index)")
                            .frame(height: 40)
                            .accessibilityIdentifier("simultaneous.scroll.row.\(index)")
                    }
                }
                .accessibilityIdentifier("simultaneous.scroll.content")
            }
            .frame(height: 220)
            .accessibilityIdentifier("simultaneous.scroll.container")
            .simultaneousGesture(
                DragGesture().onChanged { _ in
                    simultaneousAction()
                }
            )
        }
    }

    func testRefreshableScrollViewTakesPullBelowShortContent() throws {
        #if !SKIP
        throw XCTSkip("Pull to refresh is a Compose behavior")
        #else
        let refreshCount = mutableStateOf(0)
        try testUI(view: {
            ScrollView {
                Text("Short")
                    .accessibilityIdentifier("refresh.content")
            }
            .refreshable { refreshCount.value += 1 }
            .frame(height: 400)
            .accessibilityIdentifier("refresh.container")
        }, eval: { rule in
            let container = rule.onNodeWithTag("refresh.container").fetchSemanticsNode().boundsInRoot
            let content = rule.onNodeWithTag("refresh.content").fetchSemanticsNode().boundsInRoot
            XCTAssertLessThan(content.bottom, container.top + container.height / 4, "The pull would start on the content")
            rule.onNodeWithTag("refresh.container").performTouchInput { swipeDown(startY: centerY / 2, endY: bottom) }
            rule.waitForIdle()
            XCTAssertEqual(refreshCount.value, 1, "A pull starting below the content did not refresh")
        })
        #endif
    }

    func testConditionalTabDoesNotRenderBlankNavigationItem() throws {
        #if !SKIP
        throw XCTSkip("TabView navigation item count is a Compose behavior")
        #else
        try testUI(view: {
            ConditionalTabTestView()
                .accessibilityIdentifier("test-view")
        }, eval: { rule in
            rule.waitForIdle()
            rule.onAllNodes(hasClickAction()).assertCountEquals(2)
            rule.onNodeWithText("First").assertIsDisplayed()
            rule.onNodeWithText("Second").assertIsDisplayed()
        })
        #endif
    }

    func testTitlelessRootNavigationStackDoesNotReserveTopBarSpace() throws {
        #if !SKIP
        throw XCTSkip("Navigation top bar measurement is a Compose behavior")
        #else
        try testUI(view: {
            TitlelessNavigationStackTestView()
                .accessibilityIdentifier("test-view")
        }, eval: { rule in
            rule.waitForIdle()
            let topBounds = rule.onNodeWithTag("navigation.titleless.top").fetchSemanticsNode().boundsInRoot
            let defaultTopBarHeightPx = with(rule.density) { 112.dp.toPx() }
            XCTAssertLessThan(topBounds.top, defaultTopBarHeightPx)
        })
        #endif
    }

    struct TitlelessNavigationStackTestView: View {
        var body: some View {
            NavigationStack {
                VStack(spacing: 0) {
                    Text("Top")
                        .accessibilityIdentifier("navigation.titleless.top")
                    Spacer()
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
            }
        }
    }

    struct ConditionalTabTestView: View {
        var body: some View {
            TabView {
                Text("First Content")
                    .tabItem {
                        Label("First", systemImage: "house")
                    }
                if false {
                    Text("Hidden Content")
                        .tabItem {
                            Label("Hidden", systemImage: "star")
                        }
                }
                Text("Second Content")
                    .tabItem {
                        Label("Second", systemImage: "gear")
                    }
            }
        }
    }

    func testShadowCopyIsHiddenFromAccessibility() throws {
        #if !SKIP
        throw XCTSkip("Compose semantics")
        #else
        try testUI(view: {
            Text("Shadowed").shadow(radius: 4)
        }, eval: { rule in
            rule.onAllNodesWithText("Shadowed").assertCountEquals(1)
        })
        #endif
    }

    func testShadowCopyOfButtonIsHiddenFromAccessibility() throws {
        #if !SKIP
        throw XCTSkip("Compose semantics")
        #else
        try testUI(view: {
            Button("Tap") { }.shadow(radius: 4, y: 8)
        }, eval: { rule in
            rule.onAllNodes(hasClickAction()).assertCountEquals(1)
        })
        #endif
    }

    func testUpdatesFrequentlyTraitIsPoliteLiveRegion() throws {
        #if !SKIP
        throw XCTSkip("Live regions are a Compose behavior")
        #else
        try testUI(view: {
            VStack {
                Text("Live").accessibilityAddTraits(.updatesFrequently)
                Text("Header").accessibilityAddTraits(.isHeader)
            }
        }, eval: { rule in
            rule.onNodeWithText("Live").assert(SemanticsMatcher.expectValue(SemanticsProperties.LiveRegion, LiveRegionMode.Polite))
            rule.onNodeWithText("Header").assert(SemanticsMatcher.keyNotDefined(SemanticsProperties.LiveRegion))
        })
        #endif
    }

    func testMenuAccessibilityIdentifier() throws {
        try testUI(view: {
            MenuTestView().accessibilityIdentifier("test-view")
        }, eval: { rule in
            try check(rule, id: "status", hasText: "initial")
            #if SKIP
            rule.onNodeWithTag("menu.label").performClick()

            rule.onNodeWithTag("menu.item.tag").assertIsDisplayed()
            rule.onNodeWithTag("menu.item.tag").performClick()

            try check(rule, id: "status", hasText: "tagged")

            rule.onNodeWithTag("menu.item.untag").assertIsDisplayed()
            rule.onNodeWithTag("menu.item.untag").performClick()

            try check(rule, id: "status", hasText: "untagged")

            rule.onNodeWithTag("menu.item.reset").assertIsDisplayed()
            rule.onNodeWithTag("menu.item.reset").performClick()

            try check(rule, id: "status", hasText: "initial")
            #endif
        })
    }

    struct MenuTestView: View {
        @State var status: String = "initial"

        var body: some View {
            VStack {
                Text(verbatim: status)
                    .accessibilityIdentifier("status")
                Menu {
                    Button("Tag item") {
                        status = status == "tagged" ? "untagged" : "tagged"
                    }
                    .accessibilityIdentifier(status == "tagged" ? "menu.item.untag" : "menu.item.tag")

                    Button("Reset item") {
                        status = "initial"
                    }
                    .accessibilityIdentifier("menu.item.reset")
                } label: {
                    Text(verbatim: "Open menu")
                }
                .accessibilityIdentifier("menu.label")
            }
        }
    }
  
    func testMenuDisabledItems() throws {
        try testUI(view: {
            MenuDisabledItemsTestView().accessibilityIdentifier("test-view")
        }, eval: { rule in
            try check(rule, id: "status", hasText: "initial")
            #if SKIP
            rule.onNodeWithTag("menu.label").performClick()

            rule.onNodeWithTag("menu.item.disabled").assertIsDisplayed()
            rule.onNodeWithTag("menu.item.disabled").assertIsNotEnabled()
            rule.onNodeWithTag("menu.item.disabled").performClick()
            try check(rule, id: "status", hasText: "initial")

            rule.onNodeWithTag("menu.item.disabledLabel").assertIsDisplayed()
            rule.onNodeWithTag("menu.item.disabledLabel").assertIsNotEnabled()
            rule.onNodeWithTag("menu.item.disabledLabel").performClick()
            try check(rule, id: "status", hasText: "initial")

            rule.onNodeWithTag("menu.item.inDisabledSection").assertIsDisplayed()
            rule.onNodeWithTag("menu.item.inDisabledSection").assertIsNotEnabled()
            rule.onNodeWithTag("menu.item.inDisabledSection").performClick()
            try check(rule, id: "status", hasText: "initial")

            // As in SwiftUI, a disabled nested menu still opens, but its items are disabled
            rule.onNodeWithTag("menu.item.disabledMenu").assertIsEnabled()
            rule.onNodeWithTag("menu.item.disabledMenu").performClick()
            rule.mainClock.advanceTimeBy(500) // replaceMenu delays before presenting the nested menu
            rule.waitForIdle()
            rule.onNodeWithTag("menu.item.nested").assertIsDisplayed()
            rule.onNodeWithTag("menu.item.nested").assertIsNotEnabled()
            rule.onNodeWithTag("menu.item.nested").performClick()
            try check(rule, id: "status", hasText: "initial")
            #endif
        })
    }

    func testMenuEnabledItem() throws {
        try testUI(view: {
            MenuDisabledItemsTestView().accessibilityIdentifier("test-view")
        }, eval: { rule in
            try check(rule, id: "status", hasText: "initial")
            #if SKIP
            rule.onNodeWithTag("menu.label").performClick()
            rule.onNodeWithTag("menu.item.enabled").assertIsEnabled()
            rule.onNodeWithTag("menu.item.enabled").performClick()
            try check(rule, id: "status", hasText: "enabled")

            rule.mainClock.advanceTimeBy(500) // let the menu finish closing
            rule.onNodeWithTag("menu.item.enabled").assertDoesNotExist()
            rule.onNodeWithTag("menu.label").performClick()
            rule.onNodeWithTag("menu.item.enabledMenu").performClick()
            rule.mainClock.advanceTimeBy(500) // replaceMenu delays before presenting the nested menu
            rule.waitForIdle()
            rule.onNodeWithTag("menu.item.enabledNested").assertIsEnabled()
            rule.onNodeWithTag("menu.item.enabledNested").performClick()
            try check(rule, id: "status", hasText: "enabledNested")
            #endif
        })
    }

    struct MenuDisabledItemsTestView: View {
        @State var status: String = "initial"

        var body: some View {
            VStack {
                Text(verbatim: status)
                    .accessibilityIdentifier("status")
                Menu {
                    Button("Disabled item") {
                        status = "disabled"
                    }
                    .disabled(true)
                    .accessibilityIdentifier("menu.item.disabled")

                    Button(action: { status = "disabledLabel" }) {
                        Label("Disabled label item", systemImage: "heart.fill")
                    }
                    .disabled(true)
                    .accessibilityIdentifier("menu.item.disabledLabel")

                    Menu("Disabled nested menu") {
                        Button("Nested item") {
                            status = "nested"
                        }
                        .accessibilityIdentifier("menu.item.nested")
                    }
                    .disabled(true)
                    .accessibilityIdentifier("menu.item.disabledMenu")

                    Section("Disabled section") {
                        Button("Item in disabled section") {
                            status = "section"
                        }
                        .accessibilityIdentifier("menu.item.inDisabledSection")
                    }
                    .disabled(true)

                    Button("Enabled item") {
                        status = "enabled"
                    }
                    .accessibilityIdentifier("menu.item.enabled")

                    Menu("Enabled nested menu") {
                        Button("Enabled nested item") {
                            status = "enabledNested"
                        }
                        .accessibilityIdentifier("menu.item.enabledNested")
                    }
                    .accessibilityIdentifier("menu.item.enabledMenu")
                } label: {
                    Text(verbatim: "Open menu")
                }
                .accessibilityIdentifier("menu.label")
            }
        }
    }

    func testSheetWithScrollableContentDismissesOnDownwardOverscroll() throws {
        #if !SKIP
        throw XCTSkip("sheet overscroll dismissal is a Compose behavior")
        #else
        let didDismiss = mutableStateOf(false)
        try testUI(view: {
            SheetOverscrollDismissTestView(interactiveDismissDisabled: false, onDismiss: { didDismiss.value = true })
                .accessibilityIdentifier("test-view")
        }, eval: { rule in
            rule.waitForIdle()
            XCTAssertFalse(didDismiss.value)
            rule.onAllNodesWithTag("sheet-list").onFirst().assertIsDisplayed()
            dragSheetListDown(rule)
            rule.waitForIdle()
            XCTAssertTrue(didDismiss.value)
        })
        #endif
    }

    func testSheetWithScrollableContentKeepsOverscrollBlockedWhenInteractiveDismissDisabled() throws {
        #if !SKIP
        throw XCTSkip("sheet overscroll dismissal is a Compose behavior")
        #else
        let didDismiss = mutableStateOf(false)
        try testUI(view: {
            SheetOverscrollDismissTestView(interactiveDismissDisabled: true, onDismiss: { didDismiss.value = true })
                .accessibilityIdentifier("test-view")
        }, eval: { rule in
            rule.waitForIdle()
            XCTAssertFalse(didDismiss.value)
            rule.onAllNodesWithTag("sheet-list").onFirst().assertIsDisplayed()
            dragSheetListDown(rule)
            rule.waitForIdle()
            XCTAssertFalse(didDismiss.value)
        })
        #endif
    }

    #if SKIP
    func dragSheetListDown(_ rule: any SkipUIEvaluator) {
        rule.onAllNodesWithTag("sheet-list").onFirst().performGesture {
            down(Offset(Float(120.0), Float(80.0)))
            moveTo(Offset(Float(120.0), Float(720.0)))
            up()
        }
    }
    #endif

    struct SheetOverscrollDismissTestView: View {
        @State var isPresented = true
        let interactiveDismissDisabled: Bool
        let onDismiss: () -> Void

        var body: some View {
            Text("Sheet Host")
                .sheet(isPresented: $isPresented, onDismiss: onDismiss) {
                    List(0..<40) { index in
                        Text("Row \(index)")
                    }
                    .accessibilityIdentifier("sheet-list")
                    .interactiveDismissDisabled(interactiveDismissDisabled)
                }
        }
    }

    // look up a localized string in the current bundle using the given language
    func localizedBundle(_ lang: String) throws -> Bundle {
        try XCTUnwrap(Bundle(url: XCTUnwrap(Bundle.module.url(forResource: "Localizable", withExtension: "strings", subdirectory: nil, localization: lang)).deletingLastPathComponent()))
    }

    func testLocalizedString() throws {
        #if !SKIP
        // SwiftPM does not handle Localizable.xcstrings (like Xcode does), so no Localizable.strings files are created at runtime
        if Bundle.module.localizations == [] {
            throw XCTSkip("test does not work in SwiftPM due to lack of .process resource for Localizable.xcstrings")
        }
        #endif

        XCTAssertEqual("تم", NSLocalizedString("Done", bundle: try localizedBundle("ar"), comment: ""))
        XCTAssertEqual("Terminé", NSLocalizedString("Done", bundle: try localizedBundle("fr"), comment: ""))
        XCTAssertEqual("סיום", NSLocalizedString("Done", bundle: try localizedBundle("he"), comment: ""))
        XCTAssertEqual("完了", NSLocalizedString("Done", bundle: try localizedBundle("ja"), comment: ""))
        XCTAssertEqual("OK", NSLocalizedString("Done", bundle: try localizedBundle("pt-BR"), comment: ""))
        XCTAssertEqual("Готово", NSLocalizedString("Done", bundle: try localizedBundle("ru"), comment: ""))
        XCTAssertEqual("Klar", NSLocalizedString("Done", bundle: try localizedBundle("sv"), comment: ""))
        XCTAssertEqual("Готово", NSLocalizedString("Done", bundle: try localizedBundle("uk"), comment: ""))
        XCTAssertEqual("完成", NSLocalizedString("Done", bundle: try localizedBundle("zh-Hans"), comment: ""))
    }

    func testLocalizableStringsIndex() throws {
        #if SKIP
        // verify that the resources index contains the localized strings files derived from the `Localizable.xcstrings` file
        XCTAssertNotNil(Bundle.module.url(forResource: "ar.lproj/Localizable.strings", withExtension: ""))
        XCTAssertNotNil(Bundle.module.url(forResource: "fr.lproj/Localizable", withExtension: "strings"))
        //XCTAssertNotNil(Bundle.module.url(forResource: "Localizable", withExtension: "strings", subdirectory: "", localization: "he"))

        XCTAssertNotNil(Bundle.module.url(forResource: "ja.lproj/Localizable.strings", withExtension: ""))
        XCTAssertNotNil(Bundle.module.url(forResource: "pt-BR.lproj/Localizable.strings", withExtension: ""))
        XCTAssertNotNil(Bundle.module.url(forResource: "ru.lproj/Localizable.strings", withExtension: ""))
        XCTAssertNotNil(Bundle.module.url(forResource: "sv.lproj/Localizable.strings", withExtension: ""))
        XCTAssertNotNil(Bundle.module.url(forResource: "uk.lproj/Localizable.strings", withExtension: ""))
        XCTAssertNotNil(Bundle.module.url(forResource: "zh-Hans.lproj/Localizable.strings", withExtension: ""))
        XCTAssertNotNil(Bundle.module.url(forResource: "zh-Hant.lproj/Localizable.strings", withExtension: ""))
        #else
        throw XCTSkip("non-Android platforms do not create a resources index file")
        #endif
    }

    func testLocalizedText() throws {
        #if !SKIP
        if ({ true }()) {
            throw XCTSkip("not running checks on non-Skip platform")
        }
        #endif

        try testUI(view: {
            Text("String: \("ABC") integer: \(123)", bundle: .module, comment: "test localization comment")
                .accessibilityIdentifier("loc-text1")
            Text("String: \("XYZ") integer: \(987)", bundle: .module, comment: "test localization comment")
                .accessibilityIdentifier("loc-text2")

            Text("Done", bundle: .module)
                .accessibilityIdentifier("loc-text3")
                .environment(\.locale, Locale(identifier: "fr"))

            //Group {
            //    Label {
            //        Text("Done: \("XYZ")", bundle: .module)
            //    } icon: {
            //        Image(systemName: "house.fill")
            //    }
            //}
            Text("Done: \("XYZ")", bundle: .module)
                .environment(\.locale, Locale(identifier: "fr"))
                .accessibilityIdentifier("loc-text4")

            Text("Welcome", bundle: .module)
                .accessibilityIdentifier("loc-text5")
                .environment(\.locale, Locale(identifier: "zh-Hans"))

            Text("Welcome", bundle: .module)
                .environment(\.locale, Locale(identifier: "zh-Hant"))
                .accessibilityIdentifier("loc-text6")

        }, eval: { rule in
            try check(rule, id: "loc-text1", hasText: "String: ABC integer: 123")
            try check(rule, id: "loc-text2", hasText: "String: XYZ integer: 987")
            try check(rule, id: "loc-text3", hasText: "Terminé")
            try check(rule, id: "loc-text4", hasText: "Terminé: XYZ")
            try check(rule, id: "loc-text5", hasText: "欢迎") // simplified Chinese "Welcome"
            try check(rule, id: "loc-text6", hasText: "歡迎") // traditional Chinese "Welcome"
        })
    }

    func testEnvironmentObject() throws {
        try testUI(view: {
            EnvironmentObjectOuterView()
                .environmentObject(TestEnvironmentObject(text: "outer"))
                .accessibilityIdentifier("test-view")
        }, eval: { rule in
            try check(rule, id: "outer-label", hasText: "outer")
            try check(rule, id: "inner-label", hasText: "inner")
        })
    }
    class TestEnvironmentObject: ObservableObject {
        @Published var text: String
        init(text: String) {
            self.text = text
        }
    }
    struct EnvironmentObjectOuterView: View {
        @EnvironmentObject var object: TestEnvironmentObject
        var body: some View {
            VStack {
                Text(object.text)
                    .accessibilityIdentifier("outer-label")
                EnvironmentObjectInnerView()
                    .environmentObject(TestEnvironmentObject(text: "inner"))
            }
        }
    }
    struct EnvironmentObjectInnerView: View {
        @EnvironmentObject var object: TestEnvironmentObject
        var body: some View {
            Text(object.text)
                .accessibilityIdentifier("inner-label")
        }
    }

    #if os(iOS) // TODO: enable on macOS once 14 is released
    func testEnvironmentObservable() throws {
        if #available(iOS 17.0, macOS 14.0, *) {
            try testUI(view: {
                EnvironmentObservableOuterView()
                    .environment(TestObservable(text: "outer"))
                    .accessibilityIdentifier("test-view")
            }, eval: { rule in
                #if SKIP
                rule.onNodeWithTag("outer-label").assert(hasTextExactly("outer"))
                rule.onNodeWithTag("inner-label").assert(hasTextExactly("inner"))
                rule.onNodeWithTag("null-label").assert(hasTextExactly("null"))
                #endif
            })
        }
    }
    @available(iOS 17.0, macOS 14.0, *)
    @Observable class TestObservable {
        var text = ""
        init(text: String) {
            self.text = text
        }
    }
    @available(iOS 17.0, macOS 14.0, *)
    struct EnvironmentObservableOuterView: View {
        @Environment(TestObservable.self) var object
        var body: some View {
            VStack {
                Text(object.text)
                    .accessibilityIdentifier("outer-label")
                EnvironmentObservableInnerView(identifier: "inner-label")
                    .environment(TestObservable(text: "inner"))
                EnvironmentObservableInnerView(identifier: "null-label")
                    .environment(nil as TestObservable?)
            }
        }
    }
    @available(iOS 17.0, macOS 14.0, *)
    struct EnvironmentObservableInnerView: View {
        let identifier: String
        @Environment(TestObservable.self) var object: TestObservable?
        var body: some View {
            Text(object?.text ?? "null")
                .accessibilityIdentifier(identifier)
        }
    }
    #endif

    func testCustomEnvironmentValue() throws {
        try testUI(view: {
            EnvironmentValueDefaultView()
                .accessibilityIdentifier("test-view")
        }, eval: { rule in
            try check(rule, id: "default-label", hasText: "default")
            try check(rule, id: "outer-label", hasText: "outer")
            try check(rule, id: "inner-label", hasText: "inner")
        })
    }
    struct EnvironmentValueDefaultView: View {
        @Environment(\.testValue) var environmentValue: String
        var body: some View {
            VStack {
                Text(environmentValue)
                    .accessibilityIdentifier("default-label")
                EnvironmentValueOuterView()
                    .environment(\.testValue, "outer")
            }
        }
    }
    struct EnvironmentValueOuterView: View {
        @Environment(\.testValue) var environmentValue: String
        var body: some View {
            VStack {
                Text(environmentValue)
                    .accessibilityIdentifier("outer-label")
                EnvironmentValueInnerView()
                    .environment(\.testValue, "inner")
            }
        }
    }
    struct EnvironmentValueInnerView: View {
        @Environment(\.testValue) var environmentValue: String
        var body: some View {
            Text(environmentValue)
                .accessibilityIdentifier("inner-label")
        }
    }

    func testIdResetsStateAndKeepsItRestorable() throws {
        #if !SKIP
        throw XCTSkip("Saved state restoration is a Compose behavior")
        #else
        try testUI(view: {
            IdResetTestView()
        }, eval: { rule in
            try check(rule, id: "id.row", hasText: "A:fresh")
            rule.onNodeWithTag("id.row").performClick()
            try check(rule, id: "id.row", hasText: "A:edited")

            // Scrolled out, the row saves its state. A new id while it is out resets that state.
            rule.onNodeWithTag("id.bottom").performClick()
            rule.waitForIdle()
            rule.onNodeWithTag("id.row").assertDoesNotExist()
            rule.onNodeWithTag("id.next").performClick()
            rule.onNodeWithTag("id.top").performClick()
            try check(rule, id: "id.row", hasText: "B:fresh")

            // Returning to the first id is a new incarnation: it neither revives nor loses that id's old state
            rule.onNodeWithTag("id.previous").performClick()
            try check(rule, id: "id.row", hasText: "A:fresh")
        })
        #endif
    }

    func testIdKeepsSavedStateAcrossRecreation() throws {
        #if !SKIP
        throw XCTSkip("Saved state restoration is a Compose behavior")
        #else
        let tester = StateRestorationTester(composeRule)
        tester.setContent {
            IdRecreationTestView().Compose()
        }
        composeRule.onNodeWithTag("id.recreation.list").performTouchInput { swipeUp() }
        composeRule.waitForIdle()
        composeRule.onNodeWithText("Row 0").assertDoesNotExist()

        // The struct id is not Bundle-safe and is lost on recreation; the list's scroll position is not
        tester.emulateSavedInstanceStateRestore()
        composeRule.waitForIdle()
        composeRule.onNodeWithText("Row 0").assertDoesNotExist()
        #endif
    }

    func testIdKeepsStateWhenItsPositionChanges() throws {
        #if !SKIP
        throw XCTSkip("Positional state is a Compose behavior")
        #else
        try testUI(view: {
            IdPositionTestView()
        }, eval: { rule in
            rule.onNodeWithTag("id.row.2").performClick()
            try check(rule, id: "id.row.2", hasText: "2:edited")

            // Row 2 takes row 1's place, under the same id
            rule.onNodeWithTag("id.remove").performClick()
            rule.waitForIdle()
            rule.onNodeWithTag("id.row.1").assertDoesNotExist()
            try check(rule, id: "id.row.2", hasText: "2:edited")
        })
        #endif
    }

    struct IdPositionTestView: View {
        @State var items = [1, 2, 3]

        var body: some View {
            VStack {
                Button("Remove") { items.removeFirst() }
                    .accessibilityIdentifier("id.remove")
                ForEach(items, id: \.self) { item in
                    VStack {
                        IdResetRow(name: "\(item)", identifier: "id.row.\(item)")
                    }
                    .id(item)
                }
            }
        }
    }

    struct IdRecreationKey: Hashable {
        let name: String
    }

    struct IdRecreationTestView: View {
        var body: some View {
            List(0..<40, id: \.self) { index in
                Text(verbatim: "Row \(index)")
            }
            .frame(height: 200)
            .accessibilityIdentifier("id.recreation.list")
            .id(IdRecreationKey(name: "a"))
        }
    }

    struct IdResetTestView: View {
        @State var id = "A"

        var body: some View {
            ScrollViewReader { proxy in
                VStack {
                    Button("Next") { id = "B" }
                        .accessibilityIdentifier("id.next")
                    Button("Previous") { id = "A" }
                        .accessibilityIdentifier("id.previous")
                    Button("Bottom") { proxy.scrollTo(39) }
                        .accessibilityIdentifier("id.bottom")
                    Button("Top") { proxy.scrollTo(0) }
                        .accessibilityIdentifier("id.top")
                    List {
                        // In a ForEach, so the .id is evaluated inside the lazy item and saved with it
                        ForEach(0..<40) { index in
                            if index == 0 {
                                IdResetRow(name: id)
                                    .id(id)
                            } else {
                                Text(verbatim: "Row \(index)")
                            }
                        }
                    }
                    .frame(height: 200)
                }
            }
        }
    }

    final class IdResetBox {
        let label: String

        init(label: String) {
            self.label = label
        }
    }

    struct IdResetRow: View {
        let name: String
        var identifier = "id.row"
        // A class, so it is saved through the ComposeStateSaver rather than in the Bundle
        @State var box = IdResetBox(label: "fresh")

        var body: some View {
            Text(verbatim: "\(name):\(box.label)")
                .onTapGesture { box = IdResetBox(label: "edited") }
                .accessibilityIdentifier(identifier)
        }
    }

//    func testObservability() throws {
//        try testUI(view: {
//            ObservablesOuterView()
//                .environmentObject(TestEnvironmentObject(text: "initialEnvironment"))
//                .accessibilityIdentifier("test-view")
//        }, eval: { rule in
//            #if SKIP
//            rule.onNodeWithTag("state-label").assert(hasTextExactly("initialState"))
//            rule.onNodeWithTag("environment-label").assert(hasTextExactly("initialEnvironment"))
//            rule.onNodeWithTag("observable-state-label").assert(hasTextExactly("initialState"))
//            rule.onNodeWithTag("observable-environment-label").assert(hasTextExactly("initialEnvironment"))
//
//            rule.onNodeWithTag("observable-button").performClick()
//            rule.onNodeWithTag("state-label").assert(hasTextExactly("observableState"))
//            rule.onNodeWithTag("environment-label").assert(hasTextExactly("observableEnvironment"))
//            rule.onNodeWithTag("observable-state-label").assert(hasTextExactly("observableState"))
//            rule.onNodeWithTag("observable-environment-label").assert(hasTextExactly("observableEnvironment"))
//
//            rule.onNodeWithTag("binding-button").performClick()
//            rule.onNodeWithTag("state-label").assert(hasTextExactly("bindingState"))
//            rule.onNodeWithTag("environment-label").assert(hasTextExactly("observableEnvironment"))
//            rule.onNodeWithTag("observable-state-label").assert(hasTextExactly("bindingState"))
//            rule.onNodeWithTag("observable-environment-label").assert(hasTextExactly("observableEnvironment"))
//            #endif
//        })
//    }
//    struct ObservablesOuterView: View {
//        @State var stateObject = TestObservable(text: "initialState")
//        @EnvironmentObject var environmentObject: TestEnvironmentObject
//        var body: some View {
//            VStack {
//                Text(stateObject.text)
//                    .accessibilityIdentifier("state-label")
//                Text(environmentObject.text)
//                    .accessibilityIdentifier("environment-label")
//                ObservablesObservableView(observable: stateObject)
//                    .accessibilityIdentifier("observable-view")
//                ObservablesBindingView(text: $stateObject.text)
//                    .accessibilityIdentifier("binding-view")
//            }
//        }
//    }
//    struct ObservablesObservableView: View {
//        let observable: TestObservable
//        @EnvironmentObject var environmentObject: TestEnvironmentObject
//        var body: some View {
//            Text(observable.text)
//                .accessibilityIdentifier("observable-state-label")
//            Text(environmentObject.text)
//                .accessibilityIdentifier("observable-environment-label")
//            Button("Button") {
//                observable.text = "observableState"
//                environmentObject.text = "observableEnvironment"
//            }
//            .accessibilityIdentifier("observable-button")
//        }
//    }
//    struct ObservablesBindingView: View {
//        @Binding var text: String
//        var body: some View {
//            Button("Button") {
//                text = "bindingState"
//            }
//            .accessibilityIdentifier("binding-button")
//        }
//    }

    // MARK: -

    func testCompose() {
        #if SKIP
        composeRule.setContent {
            androidx.compose.material3.Text(text: "ABC")
        }
        composeRule.onNodeWithText("ABC").assertIsDisplayed()
        #endif
    }

    func testPressButton() {
        #if SKIP
        composeRule.setContent {
            let counter = remember { mutableStateOf(0) }

            androidx.compose.material3.Text(
                text: counter.value.toString(),
                modifier: Modifier.testTag("Counter")
            )
            androidx.compose.material3.Button(onClick = { counter.value++ }) {
                androidx.compose.material3.Text("Increment")
            }
        }

        //XCTAssertEqual(composeRule.onRoot().fetchSemanticsNode().treeString(), """
        //Node:
        //  Node:Text=[0] GetTextLayoutResult=AccessibilityAction(label=null, action=(kotlin.collections.MutableList<androidx.compose.ui.text.TextLayoutResult>) -> kotlin.Boolean) TestTag=Counter
        //  Node:OnClick=AccessibilityAction(label=null, action=() -> kotlin.Boolean) Focused=false RequestFocus=AccessibilityAction(label=null, action=() -> kotlin.Boolean) Role=Button Text=[Increment] GetTextLayoutResult=AccessibilityAction(label=null, action=(kotlin.collections.MutableList<androidx.compose.ui.text.TextLayoutResult>) -> kotlin.Boolean)
        //""")

        composeRule
            .onNodeWithTag("Counter")
            .assertTextEquals("0")
        composeRule
            .onNodeWithText("Increment")
            .performClick()
        composeRule
            .onNodeWithTag("Counter")
            .assertTextEquals("1")

        //XCTAssertEqual(composeRule.onRoot().fetchSemanticsNode().treeString(), """
        //Node:
        //  Node:Text=[1] GetTextLayoutResult=AccessibilityAction(label=null, action=(kotlin.collections.MutableList<androidx.compose.ui.text.TextLayoutResult>) -> kotlin.Boolean) TestTag=Counter
        //  Node:OnClick=AccessibilityAction(label=null, action=() -> kotlin.Boolean) Focused=false RequestFocus=AccessibilityAction(label=null, action=() -> kotlin.Boolean) Role=Button Text=[Increment] GetTextLayoutResult=AccessibilityAction(label=null, action=(kotlin.collections.MutableList<androidx.compose.ui.text.TextLayoutResult>) -> kotlin.Boolean)
        //""")

        #endif
    }

}


#if SKIP

extension SemanticsNode {
    func containsScrollAction() -> Bool {
        if config.getOrNull(SemanticsActions.ScrollBy) != nil {
            return true
        }
        return children.any { child in
            child.containsScrollAction()
        }
    }

    /// Returns a description of this node's hierarchy and attributes
    func treeString(indent: String = "") -> String {
        let nodeDescription = "\(indent)Node:\(attrList())"
        let cdesc = self.children.joinToString(separator = "\n") { child in
            child.treeString(indent + "  ")
        }
        return cdesc.isBlank() ? nodeDescription : (nodeDescription + "\n" + cdesc)
    }

    private func attrList() -> String {
        var desc = ""

        config.forEach { configValue in
            let key = configValue.key.name
            let values = configValue.value
            if !desc.isEmpty {
                desc += " "
            }
            desc += "\(key)=\(values)"
        }

        return desc
    }
}

#endif

// Used in `testCustomEnvironmentValue`
public struct EnvironmentValueTestKey: EnvironmentKey {
    public static let defaultValue = "default"
}

extension EnvironmentValues {
    public var testValue: String {
        get { self[EnvironmentValueTestKey.self] }
        set { self[EnvironmentValueTestKey.self] = newValue }
    }
}
