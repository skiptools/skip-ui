// Copyright 2026 Skip
import SwiftUI

/// Transpiled fixtures for `AccessibilityElementTests.kt`, which reads the semantics tree TalkBack sees.
func accessibilityElementFixture(children: AccessibilityChildBehavior) -> some View {
    return accessibilityElementRow()
        .accessibilityElement(children: children)
        .accessibilityIdentifier("element")
}

func accessibilityElementDefaultFixture() -> some View {
    return accessibilityElementRow()
        .accessibilityElement()
        .accessibilityIdentifier("element")
}

private func accessibilityElementRow() -> some View {
    return VStack {
        Text("Ibuprofen")
        Text("400 mg")
        Button("Log") { }
    }
}

func accessibilityElementLabelFixture() -> some View {
    return VStack {
        Text("Ibuprofen")
        Text("400 mg")
    }
    .accessibilityElement(children: .ignore)
    .accessibilityLabel("Ibuprofen, 400 milligrams")
    .accessibilityIdentifier("element")
}

func accessibilityElementCombinedLabelFixture() -> some View {
    return VStack {
        Text("Ibuprofen")
        Text("400 mg")
    }
    .accessibilityElement(children: .combine)
    .accessibilityLabel("Ibuprofen, 400 milligrams")
    .accessibilityIdentifier("element")
}
