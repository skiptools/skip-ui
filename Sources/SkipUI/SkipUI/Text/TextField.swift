// Copyright 2023–2026 Skip
#if !SKIP_BRIDGE
import Foundation
#if SKIP
import androidx.compose.foundation.interaction.MutableInteractionSource
import androidx.compose.foundation.interaction.collectIsFocusedAsState
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.absoluteOffset
import androidx.compose.foundation.layout.defaultMinSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.text.BasicTextField
import androidx.compose.foundation.text.KeyboardActions
import androidx.compose.foundation.text.KeyboardActionScope
import androidx.compose.foundation.text.input.KeyboardActionHandler
import androidx.compose.foundation.text.KeyboardOptions
import androidx.compose.foundation.text.input.TextFieldDecorator
import androidx.compose.foundation.text.input.TextFieldState
import androidx.compose.foundation.text.input.TextFieldLineLimits
import androidx.compose.runtime.SideEffect
import androidx.compose.runtime.rememberUpdatedState
import androidx.compose.runtime.snapshotFlow
import androidx.compose.material.ContentAlpha
import androidx.compose.material3.LocalTextStyle
import androidx.compose.material3.OutlinedTextField
import androidx.compose.material3.OutlinedTextFieldDefaults
import androidx.compose.material3.TextFieldColors
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.SideEffect
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.alpha
import androidx.compose.ui.focus.FocusManager
import androidx.compose.ui.focus.onFocusChanged
import androidx.compose.ui.input.key.Key
import androidx.compose.ui.input.key.KeyEventType
import androidx.compose.ui.input.key.key
import androidx.compose.ui.input.key.onPreviewKeyEvent
import androidx.compose.ui.input.key.type
import androidx.compose.ui.graphics.SolidColor
import androidx.compose.ui.platform.LocalFocusManager
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.semantics.contentType
import androidx.compose.ui.semantics.clearAndSetSemantics
import androidx.compose.ui.text.TextRange
import androidx.compose.ui.text.TextLayoutResult
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.text.style.ResolvedTextDirection
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.text.input.ImeAction
import androidx.compose.ui.text.input.KeyboardType
import androidx.compose.ui.text.input.PasswordVisualTransformation
import androidx.compose.ui.text.input.TextFieldValue
import androidx.compose.ui.text.input.VisualTransformation
import androidx.compose.ui.unit.dp
#endif

// SKIP @bridge
public struct TextField : View, Renderable {
    let text: Binding<String>
    let selection: Binding<TextSelection?>?
    let label: ComposeBuilder
    let prompt: Text?
    let isSecure: Bool
    let axis: Axis
    /// Whether `text` is a value rendered by a format (`TextField(value:format:)`). Such a binding
    /// reads back the formatted value rather than what was typed ("7." reads "7", an emptied
    /// field reads the last value), so while the field has focus it keeps the typed text and
    /// follows the binding only when the value changes from outside the field. When focus leaves
    /// the field, including on submit, it shows the binding's formatted value and, as SwiftUI
    /// does, writes that text back, so a format that drops precision leaves the value it shows.
    let formatsValue: Bool

    public init(text: Binding<String>, selection: Binding<TextSelection?>? = nil, prompt: Text? = nil, isSecure: Bool = false, axis: Axis = Axis.horizontal, @ViewBuilder label: () -> any View) {
        self.text = text
        self.selection = selection
        self.label = ComposeBuilder.from(label)
        self.prompt = prompt
        self.isSecure = isSecure
        self.axis = axis
        self.formatsValue = false
    }

    // SKIP @bridge
    public init(getText: @escaping () -> String, setText: @escaping (String) -> Void, getSelection: @escaping () -> TextSelection?, setSelection: @escaping (TextSelection?) -> Void, prompt: Text?, isSecure: Bool, bridgedAxis: Int, bridgedLabel: any View) {
        self.init(getText: getText, setText: setText, getSelection: getSelection, setSelection: setSelection, prompt: prompt, isSecure: isSecure, formatsValue: false, bridgedAxis: bridgedAxis, bridgedLabel: bridgedLabel)
    }

    // SKIP @bridge
    public init(getText: @escaping () -> String, setText: @escaping (String) -> Void, getSelection: @escaping () -> TextSelection?, setSelection: @escaping (TextSelection?) -> Void, prompt: Text?, isSecure: Bool, formatsValue: Bool, bridgedAxis: Int, bridgedLabel: any View) {
        self.text = Binding(get: getText, set: setText)
        self.selection = Binding(get: getSelection, set: setSelection)
        self.label = ComposeBuilder.from { bridgedLabel }
        self.prompt = prompt
        self.isSecure = isSecure
        self.axis = Axis(rawValue: bridgedAxis) ?? Axis.horizontal
        self.formatsValue = formatsValue
    }

    public init(_ title: String, text: Binding<String>, selection: Binding<TextSelection?>? = nil, prompt: Text? = nil, axis: Axis = Axis.horizontal) {
        self.init(text: text, selection: selection, prompt: prompt, axis: axis, label: { Text(verbatim: title) })
    }

    public init(_ titleKey: LocalizedStringKey, text: Binding<String>, selection: Binding<TextSelection?>? = nil, prompt: Text? = nil, axis: Axis = Axis.horizontal) {
        self.init(text: text, selection: selection, prompt: prompt, axis: axis, label: { Text(titleKey) })
    }

    public init(_ titleResource: LocalizedStringResource, text: Binding<String>, selection: Binding<TextSelection?>? = nil, prompt: Text? = nil, axis: Axis = Axis.horizontal) {
        self.init(text: text, selection: selection, prompt: prompt, axis: axis, label: { Text(titleResource) })
    }

    #if SKIP
    @Composable override func Render(context: ComposeContext) {
        let contentContext = context.content()
        let textEnvironment = EnvironmentValues.shared._textEnvironment
        let redaction = EnvironmentValues.shared.redactionReasons
        let styleInfo = Text.styleInfo(textEnvironment: textEnvironment, redaction: redaction, context: context)
        let animatable = styleInfo.style.asAnimatable(context: context)
        let colors = Self.colors(styleInfo: styleInfo)
        let keyboardOptions = isSecure ? KeyboardOptions(keyboardType = KeyboardType.Password) : EnvironmentValues.shared._keyboardOptions ?? KeyboardOptions.Default
        let keyboardActions = KeyboardActions(EnvironmentValues.shared._onSubmitState, LocalFocusManager.current)
        let visualTransformation = isSecure ? PasswordVisualTransformation() : VisualTransformation.None
        
        let currentText = text.wrappedValue
        let currentSelection = selection?.wrappedValue?.asComposeTextRange()
        let defaultTextFieldValue = TextFieldValue(text: currentText, selection: TextRange(currentText.count))
        let textFieldValue = remember { mutableStateOf(defaultTextFieldValue) }
        // For a field that formats a value (see `formatsValue`): whether it has focus, and the
        // binding's text as read back after the field's own last edit.
        let isEditing = remember { mutableStateOf(false) }
        let editedBindingText = remember { mutableStateOf<String?>(nil) }
        var currentTextFieldValue = textFieldValue.value
        
        // If the text has been updated externally, use the default value for the current text,
        // which also places the cursor at the end. This mimics SwiftUI behavior for external modifications,
        // such as when applying formatting to the user input.
        let keepsTypedText = formatsValue && isEditing.value && editedBindingText.value == currentText
        let isExternalChange = currentTextFieldValue.text != currentText && !keepsTypedText
        if isExternalChange {
            currentTextFieldValue = defaultTextFieldValue
            if formatsValue {
                SideEffect {
                    // The field now shows the binding, so no earlier edit can keep its text.
                    textFieldValue.value = defaultTextFieldValue
                    editedBindingText.value = nil
                }
            }
        }
        
        // If the selection has been updated externally, update just the selection value.
        if let currentSelection, currentTextFieldValue.selection != currentSelection {
            currentTextFieldValue = currentTextFieldValue.copy(selection = currentSelection)
        }
        
        let textAlign = EnvironmentValues.shared.multilineTextAlignment.asTextAlign()
        let alignedTextStyle = animatable.value.merge(TextStyle(textAlign: textAlign))
        
        // A single-line `OutlinedTextField` only fires its `keyboardActions`
        // callbacks from the IME's action button — a *hardware* Enter (e.g.
        // a USB keyboard, an emulator keyevent, or `adb shell input
        // keyevent 66`) is consumed silently and never reaches `onSubmit`.
        // Intercept those Enter key-downs with `onPreviewKeyEvent` and
        // route them to the same submit state the IME action would.
        let submitState = EnvironmentValues.shared._onSubmitState
        let focusManager = LocalFocusManager.current
        // A vertical field takes Enter as a newline, so only single-line fields submit on it.
        let isVertical = axis == Axis.vertical
        var baseModifier = context.modifier.fillWidth()
        if let listItemTextInputFocused = EnvironmentValues.shared._listItemTextInputFocused {
            baseModifier = baseModifier.onFocusChanged {
                listItemTextInputFocused.value = $0.hasFocus
            }
        }
        if formatsValue {
            // Submitting clears focus too (see `KeyboardActions` and the Enter handler below).
            baseModifier = baseModifier.onFocusChanged {
                if isEditing.value && !$0.hasFocus {
                    // "1.2" with no fraction digits reads "1", and the value becomes 1.
                    let shownText = text.wrappedValue
                    text.wrappedValue = shownText
                }
                isEditing.value = $0.hasFocus
            }
        }
        if !isVertical {
            baseModifier = baseModifier.onPreviewKeyEvent { keyEvent in
                if keyEvent.type == KeyEventType.KeyDown &&
                    (keyEvent.key == Key.Enter || keyEvent.key == Key.NumPadEnter) {
                    if let submitState {
                        submitState.onSubmit(trigger: SubmitTriggers.text)
                        focusManager.clearFocus()
                        return true
                    }
                }
                return false
            }
        }
        // A vertical field grows with its text from the `lineLimit` minimum (a range's lower bound, or the limit
        // itself with `reservesSpace`) up to its maximum.
        let maxLines = isVertical ? max(1, EnvironmentValues.shared.lineLimit ?? Int.max) : 1
        let minLines = isVertical ? min(max(1, EnvironmentValues.shared._lineLimitMinimum ?? 1), maxLines) : 1
        let placeholderLayout = remember { mutableStateOf(nil as TextLayoutResult?) }
        let emptyCursorX = remember { mutableStateOf(Float(0.0)) }
        var options = Material3TextFieldOptions(value: currentTextFieldValue, onValueChange: { value in
            text.wrappedValue = value.text
            if formatsValue {
                editedBindingText.value = text.wrappedValue
            }
            selection?.wrappedValue = TextSelection(range: value.selection.start..<value.selection.end)
            textFieldValue.value = value
        }, placeholder: {
            Self.Placeholder(prompt: prompt ?? label, context: contentContext, onTextLayout: {
                placeholderLayout.value = $0
            })
        }, modifier: baseModifier, textStyle: alignedTextStyle, enabled: EnvironmentValues.shared.isEnabled, singleLine: !isVertical, visualTransformation: visualTransformation, keyboardOptions: keyboardOptions, keyboardActions: keyboardActions, maxLines: maxLines, minLines: minLines, shape: OutlinedTextFieldDefaults.shape, colors: colors)
        if let updateOptions = EnvironmentValues.shared._material3TextField {
            options = updateOptions(options)
        }
        // A plain field has no padding around its text, as in SwiftUI.
        let isPlain = EnvironmentValues.shared._textFieldStyle == TextFieldStyle.plain
        let tfContentPadding = EnvironmentValues.shared._textFieldContentPadding ?? (isPlain ? EdgeInsets() : nil)
        if tfContentPadding != nil || (options.singleLine && options.label == nil && !isSecure) {
            let contentPadding = tfContentPadding?.asPaddingValues() ?? OutlinedTextFieldDefaults.contentPadding()
            let fieldModifier = tfContentPadding == nil ? options.modifier.defaultMinSize(minWidth: OutlinedTextFieldDefaults.MinWidth, minHeight: OutlinedTextFieldDefaults.MinHeight) : options.modifier
            let interactionSource = options.interactionSource ?? remember { MutableInteractionSource() }
            let isFocused = interactionSource.collectIsFocusedAsState()
            let showTruncatedText = !isFocused.value && options.singleLine && !options.value.text.isEmpty && !isSecure && options.visualTransformation == VisualTransformation.None
            LaunchedEffect(showTruncatedText, options.value.text) {
                if showTruncatedText && selection == nil {
                    textFieldValue.value = options.value.copy(selection: TextRange(0))
                }
            }
            let cursorColor = (EnvironmentValues.shared._tint ?? Color.accentColor).colorImpl()
            // Unlike `OutlinedTextField`, `BasicTextField` colors its text solely from the text style, so
            // fold in the foreground color that `styleInfo` hands back separately from the style itself.
            let entryColor = Self.textColor(styleInfo: styleInfo, enabled: options.enabled)
            let entryTextStyle = entryColor == androidx.compose.ui.graphics.Color.Unspecified ? options.textStyle : options.textStyle.copy(color: entryColor)
            let density = LocalDensity.current
            var cursorOffset = 0.dp
            if options.singleLine && options.value.text.isEmpty && !isSecure && options.visualTransformation == VisualTransformation.None,
                let layout = placeholderLayout.value {
                let gap = layout.getParagraphDirection(0) == ResolvedTextDirection.Rtl ? 2.dp : -2.dp
                cursorOffset = with(density) { (layout.getCursorRect(0).left - emptyCursorX.value).toDp() } + gap
            }
            let decorationBox: @Composable (@Composable () -> Void) -> Void = { innerTextField in
                OutlinedTextFieldDefaults.DecorationBox(value: options.value.text, visualTransformation: options.visualTransformation, innerTextField: {
                    Box {
                        Box(modifier: Modifier.fillMaxWidth().absoluteOffset(x: cursorOffset).alpha(showTruncatedText ? Float(0.0) : Float(1.0)), propagateMinConstraints: true) {
                            innerTextField()
                        }
                        if showTruncatedText {
                            androidx.compose.material3.Text(text: options.value.text, modifier: Modifier.fillMaxWidth().clearAndSetSemantics {}, style: entryTextStyle, maxLines: 1, softWrap: false, overflow: TextOverflow.Ellipsis)
                        }
                    }
                }, placeholder: options.placeholder, label: options.label, leadingIcon: options.leadingIcon, trailingIcon: options.trailingIcon, prefix: options.prefix, suffix: options.suffix, supportingText: options.supportingText, singleLine: options.singleLine, enabled: options.enabled, isError: options.isError, interactionSource: interactionSource, colors: options.colors, contentPadding: contentPadding, container: {
                    OutlinedTextFieldDefaults.Container(enabled: options.enabled, isError: options.isError, interactionSource: interactionSource, colors: options.colors, shape: options.shape)
                })
            }
            if options.singleLine && !isSecure && options.visualTransformation == VisualTransformation.None {
                Self.RenderSingleLineField(options: options, modifier: fieldModifier, textStyle: entryTextStyle, interactionSource: interactionSource, cursorColor: cursorColor, decorationBox: decorationBox, onTextLayout: {
                    if options.value.text.isEmpty {
                        emptyCursorX.value = $0.getCursorRect(0).left
                    }
                })
            } else {
                BasicTextField(value: options.value, onValueChange: options.onValueChange, modifier: fieldModifier, enabled: options.enabled, readOnly: options.readOnly, textStyle: entryTextStyle, keyboardOptions: options.keyboardOptions, keyboardActions: options.keyboardActions, singleLine: options.singleLine, maxLines: options.maxLines, minLines: options.minLines, visualTransformation: options.visualTransformation, interactionSource: interactionSource, cursorBrush: SolidColor(cursorColor), onTextLayout: {
                    if options.value.text.isEmpty {
                        emptyCursorX.value = $0.getCursorRect(0).left
                    }
                }, decorationBox: decorationBox)
            }
        } else {
            OutlinedTextField(value: options.value, onValueChange: options.onValueChange, modifier: options.modifier, enabled: options.enabled, readOnly: options.readOnly, textStyle: options.textStyle, label: options.label, placeholder: options.placeholder, leadingIcon: options.leadingIcon, trailingIcon: options.trailingIcon, prefix: options.prefix, suffix: options.suffix, supportingText: options.supportingText, isError: options.isError, visualTransformation: options.visualTransformation, keyboardOptions: options.keyboardOptions, keyboardActions: options.keyboardActions, singleLine: options.singleLine, maxLines: options.maxLines, minLines: options.minLines, interactionSource: options.interactionSource, shape: options.shape, colors: options.colors)
        }
    }

    @Composable private static func RenderSingleLineField(options: Material3TextFieldOptions, modifier: Modifier, textStyle: TextStyle, interactionSource: MutableInteractionSource, cursorColor: androidx.compose.ui.graphics.Color, decorationBox: @Composable (@Composable () -> Void) -> Void, onTextLayout: (TextLayoutResult) -> Void) {
        // Use the state-based editor for cursor and selection-handle auto-scrolling.
        let state = remember { TextFieldState(initialText: options.value.text, initialSelection: options.value.selection) }
        let scrollState = rememberScrollState()
        let isFocused = interactionSource.collectIsFocusedAsState()
        LaunchedEffect(isFocused.value, options.value.text) {
            if !isFocused.value {
                scrollState.scrollTo(0)
            }
        }
        let lastValue = remember { mutableStateOf(options.value) }
        let onValueChange = rememberUpdatedState(options.onValueChange)
        SideEffect {
            if options.value != lastValue.value {
                state.edit {
                    if state.text.toString() != options.value.text {
                        replace(0, length, options.value.text)
                    }
                    selection = options.value.selection
                }
                lastValue.value = options.value
            }
        }
        LaunchedEffect(state) {
            snapshotFlow { TextFieldValue(text: state.text.toString(), selection: state.selection, composition: state.composition) }.collect { value in
                if value != lastValue.value {
                    lastValue.value = value
                    onValueChange.value(value)
                }
            }
        }
        let onKeyboardAction = KeyboardActionHandler { performDefaultAction in
            var action = options.keyboardActions.onDone
            switch options.keyboardOptions.imeAction {
            case ImeAction.Default, ImeAction.Done: break
            case ImeAction.Go: action = options.keyboardActions.onGo
            case ImeAction.Next: action = options.keyboardActions.onNext
            case ImeAction.Previous: action = options.keyboardActions.onPrevious
            case ImeAction.Search: action = options.keyboardActions.onSearch
            case ImeAction.Send: action = options.keyboardActions.onSend
            default: action = nil
            }
            if let action {
                action(TextFieldKeyboardActionScope(performDefaultAction: performDefaultAction))
            } else {
                performDefaultAction()
            }
        }
        BasicTextField(state: state, modifier: modifier, enabled: options.enabled, readOnly: options.readOnly, textStyle: textStyle, keyboardOptions: options.keyboardOptions, onKeyboardAction: onKeyboardAction, lineLimits: TextFieldLineLimits.SingleLine, scrollState: scrollState, interactionSource: interactionSource, cursorBrush: SolidColor(cursorColor), onTextLayout: { getResult in
            if let result = getResult() {
                onTextLayout(result)
            }
        }, decorator: TextFieldDecorator { innerTextField in
            decorationBox(innerTextField)
        })
    }

    @Composable static func textColor(styleInfo: TextStyleInfo, enabled: Bool) -> androidx.compose.ui.graphics.Color {
        guard let color = styleInfo.color else {
            return androidx.compose.ui.graphics.Color.Unspecified
        }
        return enabled ? color : color.copy(alpha: ContentAlpha.disabled)
    }

    @Composable static func colors(styleInfo: TextStyleInfo, outline: Color? = nil) -> TextFieldColors {
        let textColor = textColor(styleInfo: styleInfo, enabled: true)
        let disabledTextColor = textColor(styleInfo: styleInfo, enabled: false)
        let isPlainStyle = EnvironmentValues.shared._textFieldStyle == TextFieldStyle.plain
        if isPlainStyle {
            let clearColor = androidx.compose.ui.graphics.Color.Transparent
            if let tint = EnvironmentValues.shared._tint {
                let tintColor = tint.colorImpl()
                return OutlinedTextFieldDefaults.colors(focusedTextColor: textColor, unfocusedTextColor: textColor, disabledTextColor: disabledTextColor, cursorColor: tintColor, focusedBorderColor: clearColor, unfocusedBorderColor: clearColor, disabledBorderColor: clearColor, errorBorderColor: clearColor)
            } else {
                return OutlinedTextFieldDefaults.colors(focusedTextColor: textColor, unfocusedTextColor: textColor, disabledTextColor: disabledTextColor, focusedBorderColor: clearColor, unfocusedBorderColor: clearColor, disabledBorderColor: clearColor, errorBorderColor: clearColor)
            }
        } else {
            let borderColor = (outline ?? Color.primary.opacity(0.3)).colorImpl()
            if let tint = EnvironmentValues.shared._tint {
                let tintColor = tint.colorImpl()
                return OutlinedTextFieldDefaults.colors(focusedTextColor: textColor, unfocusedTextColor: textColor, disabledTextColor: disabledTextColor, cursorColor: tintColor, focusedBorderColor: borderColor, unfocusedBorderColor: borderColor, disabledBorderColor: Color.separator.colorImpl())
            } else {
                return OutlinedTextFieldDefaults.colors(focusedTextColor: textColor, unfocusedTextColor: textColor, disabledTextColor: disabledTextColor, focusedBorderColor: borderColor, unfocusedBorderColor: borderColor, disabledBorderColor: Color.separator.colorImpl())
            }
        }
    }

    @Composable static func Placeholder(prompt: View?, context: ComposeContext, onTextLayout: ((TextLayoutResult) -> Void)? = nil) {
        guard let prompt else {
            return
        }
        
        EnvironmentValues.shared.setValues {
            $0.set_material3Text { options in
                options.copy(modifier: options.modifier.fillMaxWidth(), onTextLayout: { result in
                    options.onTextLayout?(result)
                    onTextLayout?(result)
                })
            }
            $0.set_foregroundStyle(Color(colorImpl: { Color.primary.colorImpl().copy(alpha: ContentAlpha.disabled) }))
            // The field's own minLines already reserves the lines; the prompt mustn't reserve them again.
            $0.set_lineLimitMinimum(nil)
            return ComposeResult.ok
        } in: {
            prompt.Compose(context: context)
        }
    }
    #else
    public var body: some View {
        stubView()
    }
    #endif
}

public struct TextFieldStyle: RawRepresentable, Equatable {
    public let rawValue: Int

    public init(rawValue: Int) {
        self.rawValue = rawValue
    }

    public static let automatic = TextFieldStyle(rawValue: 0) // For bridging
    public static let roundedBorder = TextFieldStyle(rawValue: 1) // For bridging
    public static let plain = TextFieldStyle(rawValue: 2) // For bridging
}

extension View {
    // SKIP @bridge
    public func autocorrectionDisabled(_ disable: Bool = true) -> any View {
        #if SKIP
        return keyboardOptionsModifierView { options in
            return options == nil ? KeyboardOptions(autoCorrectEnabled: !disable) : options.copy(autoCorrectEnabled: !disable)
        }
        #else
        return self
        #endif
    }

    public func keyboardType(_ type: UIKeyboardType) -> any View {
        #if SKIP
        let keyboardType = type.asComposeKeyboardType()
        return keyboardOptionsModifierView { options in
            return options == nil ? KeyboardOptions(keyboardType: keyboardType) : options.copy(keyboardType: keyboardType)
        }
        #else
        return self
        #endif
    }

    // SKIP @bridge
    public func keyboardType(bridgedType: Int) -> any View {
        return keyboardType(UIKeyboardType(rawValue: bridgedType) ?? .default)
    }

    public func onSubmit(of triggers: SubmitTriggers = .text, _ action: @escaping () -> Void) -> some View {
        #if SKIP
        return ModifiedContent(content: self, modifier: EnvironmentModifier(affectsEvaluate: false) { environment in
            let state = environment._onSubmitState
            let updatedState = state == nil ? OnSubmitState(triggers: triggers, action: action) : state!.appending(triggers: triggers, action: action)
            environment.set_onSubmitState(updatedState)
            return ComposeResult.ok
        })
        #else
        return self
        #endif
    }

    // SKIP @bridge
    public func onSubmit(bridgedTriggers: Int, action: @escaping () -> Void) -> any View {
        return onSubmit(of: SubmitTriggers(rawValue: bridgedTriggers), action)
    }

    @available(*, unavailable)
    public func submitScope(_ isBlocking: Bool = true) -> some View {
        return self
    }

    public func submitLabel(_ submitLabel: SubmitLabel) -> any View {
        #if SKIP
        let imeAction = submitLabel.asImeAction()
        return keyboardOptionsModifierView { options in
            return options == nil ? KeyboardOptions(imeAction: imeAction) : options.copy(imeAction: imeAction)
        }
        #else
        return self
        #endif
    }

    // SKIP @bridge
    public func submitLabel(bridgedLabel: Int) -> any View {
        return submitLabel(SubmitLabel(rawValue: bridgedLabel) ?? .done)
    }

    public func textContentType(_ textContentType: UITextContentType?) -> some View {
        #if SKIP
        guard let ctype = textContentType?._contentType else { return self }
        return ModifiedContent(content: self, modifier: RenderModifier {
            return $0.modifier.semantics { contentType = ctype }
        })
        #else
        return self
        #endif
    }

    // SKIP @bridge
    public func textContentType(bridgedContentType: Int) -> any View {
        return textContentType(UITextContentType(rawValue: bridgedContentType))
    }

    public func textFieldStyle(_ style: TextFieldStyle) -> any View {
        #if SKIP
        return environment(\._textFieldStyle, style, affectsEvaluate: false)
        #else
        return self
        #endif
    }

    // SKIP @bridge
    public func textFieldStyle(bridgedStyle: Int) -> any View {
        return textFieldStyle(TextFieldStyle(rawValue: bridgedStyle))
    }

    public func textInputAutocapitalization(_ autocapitalization: TextInputAutocapitalization?) -> any View {
        #if SKIP
        let capitalization = (autocapitalization ?? TextInputAutocapitalization.sentences).asKeyboardCapitalization()
        return keyboardOptionsModifierView { options in
            return options == nil ? KeyboardOptions(capitalization: capitalization) : options.copy(capitalization: capitalization)
        }
        #else
        return self
        #endif
    }

    // SKIP @bridge
    public func textInputAutocapitalization(bridgedAutocapitalization: Int?) -> any View {
        let autocap: TextInputAutocapitalization? = bridgedAutocapitalization == nil ? nil : TextInputAutocapitalization(rawValue: bridgedAutocapitalization!)
        return textInputAutocapitalization(autocap)
    }

    public func textFieldContentPadding(_ insets: EdgeInsets) -> any View {
        #if SKIP
        return environment(\._textFieldContentPadding, insets, affectsEvaluate: false)
        #else
        return self
        #endif
    }

    // SKIP @bridge
    public func textFieldContentPadding(bridgedTop: Double, bridgedLeading: Double, bridgedBottom: Double, bridgedTrailing: Double) -> any View {
        return textFieldContentPadding(EdgeInsets(top: bridgedTop, leading: bridgedLeading, bottom: bridgedBottom, trailing: bridgedTrailing))
    }

    @available(*, unavailable)
    public func textInputFormattingControlVisibility(_ visibility: Visibility, for placement: TextInputFormattingControlPlacement.Set) -> some View {
        return self
    }

    #if SKIP
    /// Return a modifier view that updates the environment's keyboard options.
    public func keyboardOptionsModifierView(update: (KeyboardOptions?) -> KeyboardOptions) -> View {
        return ModifiedContent(content: self, modifier: EnvironmentModifier { environment in
            let options = environment._keyboardOptions
            let updatedOptions = update(options)
            environment.set_keyboardOptions(updatedOptions)
            return ComposeResult.ok
        })
    }

    /// Compose text field customization.
    public func material3TextField(_ options: @Composable (Material3TextFieldOptions) -> Material3TextFieldOptions) -> View {
        return environment(\._material3TextField, options, affectsEvaluate: false)
    }
    #endif
}

#if SKIP
public struct Material3TextFieldOptions {
    public var value: TextFieldValue
    public var onValueChange: (TextFieldValue) -> Void
    public var modifier: Modifier = Modifier
    public var enabled = true
    public var readOnly = false
    public var textStyle: TextStyle
    public var label: (@Composable () -> Void)? = nil
    public var placeholder: (@Composable () -> Void)? = nil
    public var leadingIcon: (@Composable () -> Void)? = nil
    public var trailingIcon: (@Composable () -> Void)? = nil
    public var prefix: (@Composable () -> Void)? = nil
    public var suffix: (@Composable () -> Void)? = nil
    public var supportingText: (@Composable () -> Void)? = nil
    public var isError = false
    public var visualTransformation: VisualTransformation = VisualTransformation.None
    public var keyboardOptions: KeyboardOptions = KeyboardOptions.Default
    public var keyboardActions: KeyboardActions = KeyboardActions.Default
    public var singleLine = false
    public var maxLines = Int.max
    public var minLines = 1
    public var interactionSource: MutableInteractionSource? = nil
    public var shape: androidx.compose.ui.graphics.Shape
    public var colors: TextFieldColors

    public func copy(
        value: TextFieldValue = self.value,
        onValueChange: (TextFieldValue) -> Void = self.onValueChange,
        modifier: Modifier = self.modifier,
        enabled: Bool = self.enabled,
        readOnly: Bool = self.readOnly,
        textStyle: TextStyle = self.textStyle,
        label: (@Composable () -> Void)? = self.label,
        placeholder: (@Composable () -> Void)? = self.placeholder,
        leadingIcon: (@Composable () -> Void)? = self.leadingIcon,
        trailingIcon: (@Composable () -> Void)? = self.trailingIcon,
        prefix: (@Composable () -> Void)? = self.prefix,
        suffix: (@Composable () -> Void)? = self.suffix,
        supportingText: (@Composable () -> Void)? = self.supportingText,
        isError: Bool = self.isError,
        visualTransformation: VisualTransformation = self.visualTransformation,
        keyboardOptions: KeyboardOptions = self.keyboardOptions,
        keyboardActions: KeyboardActions = self.keyboardActions,
        singleLine: Bool = self.singleLine,
        maxLines: Int = Int.MAX_VALUE,
        minLines: Int = self.minLines,
        interactionSource: MutableInteractionSource? = self.interactionSource,
        shape: androidx.compose.ui.graphics.Shape = self.shape,
        colors: TextFieldColors = self.colors
    ) -> Material3TextFieldOptions {
        return Material3TextFieldOptions(value: value, onValueChange: onValueChange, modifier: modifier, enabled: enabled, readOnly: readOnly, textStyle: textStyle, label: label, placeholder: placeholder, leadingIcon: leadingIcon, trailingIcon: trailingIcon, prefix: prefix, suffix: suffix, supportingText: supportingText, isError: isError, visualTransformation: visualTransformation, keyboardOptions: keyboardOptions, keyboardActions: keyboardActions, singleLine: singleLine, maxLines: maxLines, minLines: minLines, interactionSource: interactionSource, shape: shape, colors: colors)
    }
}
#endif

/// State for `onSubmit` actions.
struct OnSubmitState {
    let actions: [(SubmitTriggers, () -> Void)]

    init(triggers: SubmitTriggers, action: @escaping () -> Void) {
        actions = [(triggers, action)]
    }

    private init(actions: [(SubmitTriggers, () -> Void)]) {
        self.actions = actions
    }

    func appending(triggers: SubmitTriggers, action: @escaping () -> Void) -> OnSubmitState {
        return OnSubmitState(actions: actions + [(triggers, action)])
    }

    func appending(_ state: OnSubmitState) -> OnSubmitState {
        return OnSubmitState(actions: actions + state.actions)
    }

    func onSubmit(trigger: SubmitTriggers) {
        for action in actions {
            if action.0.contains(trigger) {
                action.1()
            }
        }
    }
}

#if SKIP
private final class TextFieldKeyboardActionScope: KeyboardActionScope {
    private let performDefaultAction: () -> Void

    init(performDefaultAction: @escaping () -> Void) {
        self.performDefaultAction = performDefaultAction
    }

    override func defaultKeyboardAction(imeAction: ImeAction) {
        performDefaultAction()
    }
}

/// Create keyboard actions that execute the given submit state.
func KeyboardActions(submitState: OnSubmitState?, clearFocusWith: FocusManager? = nil) -> KeyboardActions {
    return KeyboardActions(onDone: {
        clearFocusWith?.clearFocus()
        submitState?.onSubmit(trigger: .text)
    }, onGo: {
        clearFocusWith?.clearFocus()
        submitState?.onSubmit(trigger: .text)
    }, onNext: {
        clearFocusWith?.clearFocus()
        submitState?.onSubmit(trigger: .text)
    }, onPrevious: {
        clearFocusWith?.clearFocus()
        submitState?.onSubmit(trigger: .text)
    }, onSearch: {
        clearFocusWith?.clearFocus()
        submitState?.onSubmit(trigger: .search)
    }, onSend: {
        clearFocusWith?.clearFocus()
        submitState?.onSubmit(trigger: .text)
    })
}
#endif

/*
import class Foundation.Formatter
import protocol Foundation.ParseableFormatStyle

//extension TextField where Label == Text {

    /// Creates a text field that applies a format style to a bound optional
    /// value, with a label generated from a localized title string.
    ///
    /// Use this initializer to create a text field that binds to a bound optional
    /// value, using a
    /// to convert to and from this type. Changes to the bound value update
    /// the string displayed by the text field. Editing the text field
    /// updates the bound value, as long as the format style can parse the
    /// text. If the format style can't parse the input, the text field
    /// sets the bound value to `nil`.
    ///
    /// Use the ``View/onSubmit(of:_:)`` modifier to invoke an action
    /// whenever the user submits this text field.
    ///
    /// The following example uses an optional
    /// as the bound currency value, and a
    /// instance to convert to and from a representation as U.S. dollars. As
    /// the user types, a `View.onChange(of:_:)` modifier logs the new value to
    /// the console. If the user enters an invalid currency value, like letters
    /// or emoji, the console output is `Optional(nil)`.
    ///
    ///     @State private var myMoney: Double? = 300.0
    ///     var body: some View {
    ///         TextField(
    ///             "Currency (USD)",
    ///             value: $myMoney,
    ///             format: .currency(code: "USD")
    ///         )
    ///         .onChange(of: myMoney) { newValue in
    ///             print ("myMoney: \(newValue)")
    ///         }
    ///     }
    ///
    /// - Parameters:
    ///   - titleKey: The title of the text field, describing its purpose.
    ///   - value: The underlying value to edit.
    ///   - format: A format style of type `F` to use when converting between
    ///     the string the user edits and the underlying value of type
    ///     `F.FormatInput`. If `format` can't perform the conversion, the text
    ///     field sets `binding.value` to `nil`.
    ///   - prompt: A `Text` which provides users with guidance on what to type
    ///     into the text field.
//    @available(iOS 15.0, macOS 12.0, tvOS 15.0, watchOS 8.0, *)
//    public init<F>(_ titleKey: LocalizedStringKey, value: Binding<F.FormatInput?>, format: F, prompt: Text? = nil) where F : ParseableFormatStyle, F.FormatOutput == String { fatalError() }

    /// Creates a text field that applies a format style to a bound optional
    /// value, with a label generated from a title string.
    ///
    /// Use this initializer to create a text field that binds to a bound optional
    /// value, using a
    /// to convert to and from this type. Changes to the bound value update
    /// the string displayed by the text field. Editing the text field
    /// updates the bound value, as long as the format style can parse the
    /// text. If the format style can't parse the input, the text field
    /// sets the bound value to `nil`.
    ///
    /// Use the ``View/onSubmit(of:_:)`` modifier to invoke an action
    /// whenever the user submits this text field.
    ///
    /// The following example uses an optional
    /// as the bound currency value, and a
    /// instance to convert to and from a representation as U.S. dollars. As
    /// the user types, a `View.onChange(of:_:)` modifier logs the new value to
    /// the console. If the user enters an invalid currency value, like letters
    /// or emoji, the console output is `Optional(nil)`.
    ///
    ///     @State private var label = "Currency (USD)"
    ///     @State private var myMoney: Double? = 300.0
    ///     var body: some View {
    ///         TextField(
    ///             label,
    ///             value: $myMoney,
    ///             format: .currency(code: "USD")
    ///         )
    ///         .onChange(of: myMoney) { newValue in
    ///             print ("myMoney: \(newValue)")
    ///         }
    ///     }
    ///
    /// - Parameters:
    ///   - title: The title of the text field, describing its purpose.
    ///   - value: The underlying value to edit.
    ///   - format: A format style of type `F` to use when converting between
    ///     the string the user edits and the underlying value of type
    ///     `F.FormatInput`. If `format` can't perform the conversion, the text
    ///     field sets `binding.value` to `nil`.
    ///   - prompt: A `Text` which provides users with guidance on what to type
    ///     into the text field.
//    @available(iOS 15.0, macOS 12.0, tvOS 15.0, watchOS 8.0, *)
//    public init<S, F>(_ title: S, value: Binding<F.FormatInput?>, format: F, prompt: Text? = nil) where S : StringProtocol, F : ParseableFormatStyle, F.FormatOutput == String { fatalError() }

    /// Creates a text field that applies a format style to a bound
    /// value, with a label generated from a localized title string.
    ///
    /// Use this initializer to create a text field that binds to a bound
    /// value, using a
    /// to convert to and from this type. Changes to the bound value update
    /// the string displayed by the text field. Editing the text field
    /// updates the bound value, as long as the format style can parse the
    /// text. If the format style can't parse the input, the bound value
    /// remains unchanged.
    ///
    /// Use the ``View/onSubmit(of:_:)`` modifier to invoke an action
    /// whenever the user submits this text field.
    ///
    ///
    /// The following example uses a
    /// as the bound value, and a
    /// instance to convert to and from a string representation. As the user types, the bound
    /// value updates, which in turn updates three ``Text`` views that use
    /// different format styles. If the user enters text that doesn't represent
    /// a valid `Double`, the bound value doesn't update.
    ///
    ///     @State private var myDouble: Double = 0.673
    ///     var body: some View {
    ///         VStack {
    ///             TextField(
    ///                 "Double",
    ///                 value: $myDouble,
    ///                 format: .number
    ///             )
    ///             Text(myDouble, format: .number)
    ///             Text(myDouble, format: .number.precision(.significantDigits(5)))
    ///             Text(myDouble, format: .number.notation(.scientific))
    ///         }
    ///     }
    ///
    /// ![A text field with the string 0.673. Below this, three text views
    /// showing the number with different styles: 0.673, 0.67300, and 6.73E-1.](TextField-init-format-1)
    ///
    /// - Parameters:
    ///   - titleKey: The title of the text field, describing its purpose.
    ///   - value: The underlying value to edit.
    ///   - format: A format style of type `F` to use when converting between
    ///     the string the user edits and the underlying value of type
    ///     `F.FormatInput`. If `format` can't perform the conversion, the text
    ///     field leaves `binding.value` unchanged. If the user stops editing
    ///     the text in an invalid state, the text field updates the field's
    ///     text to the last known valid value.
    ///   - prompt: A `Text` which provides users with guidance on what to type
    ///     into the text field.
//    @available(iOS 15.0, macOS 12.0, tvOS 15.0, watchOS 8.0, *)
//    public init<F>(_ titleKey: LocalizedStringKey, value: Binding<F.FormatInput>, format: F, prompt: Text? = nil) where F : ParseableFormatStyle, F.FormatOutput == String { fatalError() }

    /// Creates a text field that applies a format style to a bound
    /// value, with a label generated from a title string.
    ///
    /// Use this initializer to create a text field that binds to a bound
    /// value, using a
    /// to convert to and from this type. Changes to the bound value update
    /// the string displayed by the text field. Editing the text field
    /// updates the bound value, as long as the format style can parse the
    /// text. If the format style can't parse the input, the bound value
    /// remains unchanged.
    ///
    /// Use the ``View/onSubmit(of:_:)`` modifier to invoke an action
    /// whenever the user submits this text field.
    ///
    /// The following example uses a
    /// as the bound value, and a
    /// instance to convert to and from a string representation. As the user types, the bound
    /// value updates, which in turn updates three ``Text`` views that use
    /// different format styles. If the user enters text that doesn't represent
    /// a valid `Double`, the bound value doesn't update.
    ///
    ///     @State private var label = "Double"
    ///     @State private var myDouble: Double = 0.673
    ///     var body: some View {
    ///         VStack {
    ///             TextField(
    ///                 label,
    ///                 value: $myDouble,
    ///                 format: .number
    ///             )
    ///             Text(myDouble, format: .number)
    ///             Text(myDouble, format: .number.precision(.significantDigits(5)))
    ///             Text(myDouble, format: .number.notation(.scientific))
    ///         }
    ///     }
    ///
    /// ![A text field with the string 0.673. Below this, three text views
    /// showing the number with different styles: 0.673, 0.67300, and 6.73E-1.](TextField-init-format-1)
    /// - Parameters:
    ///   - title: The title of the text field, describing its purpose.
    ///   - value: The underlying value to edit.
    ///   - format: A format style of type `F` to use when converting between
    ///     the string the user edits and the underlying value of type
    ///     `F.FormatInput`. If `format` can't perform the conversion, the text
    ///     field leaves `binding.value` unchanged. If the user stops editing
    ///     the text in an invalid state, the text field updates the field's
    ///     text to the last known valid value.
    ///   - prompt: A `Text` which provides users with guidance on what to type
    ///     into the text field.
//    @available(iOS 15.0, macOS 12.0, tvOS 15.0, watchOS 8.0, *)
//    public init<S, F>(_ title: S, value: Binding<F.FormatInput>, format: F, prompt: Text? = nil) where S : StringProtocol, F : ParseableFormatStyle, F.FormatOutput == String { fatalError() }
//}

extension TextField {

    /// Creates a text field that applies a format style to a bound optional
    /// value, with a label generated from a view builder.
    ///
    /// Use this initializer to create a text field that binds to a bound optional
    /// value, using a
    /// to convert to and from this type. Changes to the bound value update
    /// the string displayed by the text field. Editing the text field
    /// updates the bound value, as long as the format style can parse the
    /// text. If the format style can't parse the input, the text field
    /// sets the bound value to `nil`.
    ///
    /// Use the ``View/onSubmit(of:_:)`` modifier to invoke an action
    /// whenever the user submits this text field.
    ///
    /// The following example uses an optional
    /// as the bound currency value, and a
    /// instance to convert to and from a representation as U.S. dollars. As
    /// the user types, a `View.onChange(of:_:)` modifier logs the new value to
    /// the console. If the user enters an invalid currency value, like letters
    /// or emoji, the console output is `Optional(nil)`.
    ///
    ///     @State private var myMoney: Double? = 300.0
    ///     var body: some View {
    ///         TextField(
    ///             value: $myMoney,
    ///             format: .currency(code: "USD")
    ///         ) {
    ///             Text("Currency (USD)")
    ///         }
    ///         .onChange(of: myMoney) { newValue in
    ///             print ("myMoney: \(newValue)")
    ///         }
    ///     }
    ///
    /// - Parameters:
    ///   - value: The underlying value to edit.
    ///   - format: A format style of type `F` to use when converting between
    ///     the string the user edits and the underlying value of type
    ///     `F.FormatInput`. If `format` can't perform the conversion, the text
    ///     field sets `binding.value` to `nil`.
    ///   - prompt: A `Text` which provides users with guidance on what to type
    ///     into the text field.
    ///   - label: A view builder that produces a label for the text field,
    ///     describing its purpose.
//    @available(iOS 15.0, macOS 12.0, tvOS 15.0, watchOS 8.0, *)
//    public init<F>(value: Binding<F.FormatInput?>, format: F, prompt: Text? = nil, @ViewBuilder label: () -> Label) where F : ParseableFormatStyle, F.FormatOutput == String { fatalError() }

    /// Creates a text field that applies a format style to a bound
    /// value, with a label generated from a view builder.
    ///
    /// Use this initializer to create a text field that binds to a bound
    /// value, using a
    /// to convert to and from this type. Changes to the bound value update
    /// the string displayed by the text field. Editing the text field
    /// updates the bound value, as long as the format style can parse the
    /// text. If the format style can't parse the input, the bound value
    /// remains unchanged.
    ///
    /// Use the ``View/onSubmit(of:_:)`` modifier to invoke an action
    /// whenever the user submits this text field.
    ///
    /// The following example uses a
    /// as the bound value, and a
    /// instance to convert to and from a string representation. As the user types, the bound
    /// value updates, which in turn updates three ``Text`` views that use
    /// different format styles. If the user enters text that doesn't represent
    /// a valid `Double`, the bound value doesn't update.
    ///
    ///     @State private var myDouble: Double = 0.673
    ///     var body: some View {
    ///         VStack {
    ///             TextField(
    ///                 value: $myDouble,
    ///                 format: .number
    ///             ) {
    ///                 Text("Double")
    ///             }
    ///             Text(myDouble, format: .number)
    ///             Text(myDouble, format: .number.precision(.significantDigits(5)))
    ///             Text(myDouble, format: .number.notation(.scientific))
    ///         }
    ///     }
    ///
    /// ![A text field with the string 0.673. Below this, three text views
    /// showing the number with different styles: 0.673, 0.67300, and 6.73E-1.](TextField-init-format-1)
    ///
    /// - Parameters:
    ///   - value: The underlying value to edit.
    ///   - format: A format style of type `F` to use when converting between
    ///     the string the user edits and the underlying value of type
    ///     `F.FormatInput`. If `format` can't perform the conversion, the text
    ///     field leaves the value unchanged. If the user stops editing
    ///     the text in an invalid state, the text field updates the field's
    ///     text to the last known valid value.
    ///   - prompt: A `Text` which provides users with guidance on what to type
    ///     into the text field.
    ///   - label: A view builder that produces a label for the text field,
    ///     describing its purpose.
//    @available(iOS 15.0, macOS 12.0, tvOS 15.0, watchOS 8.0, *)
//    public init<F>(value: Binding<F.FormatInput>, format: F, prompt: Text? = nil, @ViewBuilder label: () -> Label) where F : ParseableFormatStyle, F.FormatOutput == String { fatalError() }
}

//extension TextField where Label == Text {

    /// Creates a text field that applies a formatter to a bound
    /// value, with a label generated from a localized title string.
    ///
    /// Use this initializer to create a text field that binds to a bound
    /// value, using a
    /// to convert to and from this type. Changes to the bound value update
    /// the string displayed by the text field. Editing the text field
    /// updates the bound value, as long as the formatter can parse the
    /// text. If the format style can't parse the input, the bound value
    /// remains unchanged.
    ///
    /// Use the ``View/onSubmit(of:_:)`` modifier to invoke an action
    /// whenever the user submits this text field.
    ///
    /// The following example uses a
    /// as the bound value, and a
    /// instance to convert to and from a string representation. The formatter
    /// uses the
    /// style, to allow entering a fractional part. As the user types, the bound
    /// value updates, which in turn updates three ``Text`` views that use
    /// different format styles. If the user enters text that doesn't represent
    /// a valid `Double`, the bound value doesn't update.
    ///
    ///     @State private var myDouble: Double = 0.673
    ///     @State private var numberFormatter: NumberFormatter = {
    ///         var nf = NumberFormatter()
    ///         nf.numberStyle = .decimal
    ///         return nf
    ///     }()
    ///
    ///     var body: some View {
    ///         VStack {
    ///             TextField(
    ///                 "Double",
    ///                 value: $myDouble,
    ///                 formatter: numberFormatter
    ///             )
    ///             Text(myDouble, format: .number)
    ///             Text(myDouble, format: .number.precision(.significantDigits(5)))
    ///             Text(myDouble, format: .number.notation(.scientific))
    ///         }
    ///     }
    ///
    /// - Parameters:
    ///   - titleKey: The key for the localized title of the text field,
    ///     describing its purpose.
    ///   - value: The underlying value to edit.
    ///   - formatter: A formatter to use when converting between the
    ///     string the user edits and the underlying value of type `V`.
    ///     If `formatter` can't perform the conversion, the text field doesn't
    ///     modify `binding.value`.
    ///   - prompt: A `Text` which provides users with guidance on what to enter
    ///     into the text field.
//    @available(iOS 15.0, macOS 12.0, tvOS 15.0, watchOS 8.0, *)
//    public init<V>(_ titleKey: LocalizedStringKey, value: Binding<V>, formatter: Formatter, prompt: Text?) { fatalError() }

    /// Creates a text field that applies a formatter to a bound
    /// value, with a label generated from a title string.
    ///
    /// Use this initializer to create a text field that binds to a bound
    /// value, using a
    /// to convert to and from this type. Changes to the bound value update
    /// the string displayed by the text field. Editing the text field
    /// updates the bound value, as long as the formatter can parse the
    /// text. If the format style can't parse the input, the bound value
    /// remains unchanged.
    ///
    /// Use the ``View/onSubmit(of:_:)`` modifier to invoke an action
    /// whenever the user submits this text field.
    ///
    ///
    /// The following example uses a
    /// as the bound value, and a
    /// instance to convert to and from a string representation. The formatter
    /// uses the
    /// style, to allow entering a fractional part. As the user types, the bound
    /// value updates, which in turn updates three ``Text`` views that use
    /// different format styles. If the user enters text that doesn't represent
    /// a valid `Double`, the bound value doesn't update.
    ///
    ///     @State private var label = "Double"
    ///     @State private var myDouble: Double = 0.673
    ///     @State private var numberFormatter: NumberFormatter = {
    ///         var nf = NumberFormatter()
    ///         nf.numberStyle = .decimal
    ///         return nf
    ///     }()
    ///
    ///     var body: some View {
    ///         VStack {
    ///             TextField(
    ///                 label,
    ///                 value: $myDouble,
    ///                 formatter: numberFormatter
    ///             )
    ///             Text(myDouble, format: .number)
    ///             Text(myDouble, format: .number.precision(.significantDigits(5)))
    ///             Text(myDouble, format: .number.notation(.scientific))
    ///         }
    ///     }
    ///
    /// - Parameters:
    ///   - title: The title of the text field, describing its purpose.
    ///   - value: The underlying value to edit.
    ///   - formatter: A formatter to use when converting between the
    ///     string the user edits and the underlying value of type `V`.
    ///     If `formatter` can't perform the conversion, the text field doesn't
    ///     modify `binding.value`.
    ///   - prompt: A `Text` which provides users with guidance on what to enter
    ///     into the text field.
//    @available(iOS 15.0, macOS 12.0, tvOS 15.0, watchOS 8.0, *)
//    public init<S, V>(_ title: S, value: Binding<V>, formatter: Formatter, prompt: Text?) where S : StringProtocol { fatalError() }
//}

extension TextField {

    /// Creates a text field that applies a formatter to a bound optional
    /// value, with a label generated from a view builder.
    ///
    /// Use this initializer to create a text field that binds to a bound optional
    /// value, using a
    /// to convert to and from this type. Changes to the bound value update
    /// the string displayed by the text field. Editing the text field
    /// updates the bound value, as long as the formatter can parse the
    /// text. If the format style can't parse the input, the bound value
    /// remains unchanged.
    ///
    /// Use the ``View/onSubmit(of:_:)`` modifier to invoke an action
    /// whenever the user submits this text field.
    ///
    /// The following example uses a
    /// as the bound value, and a
    /// instance to convert to and from a string representation. The formatter
    /// uses the
    /// style, to allow entering a fractional part. As the user types, the bound
    /// value updates, which in turn updates three ``Text`` views that use
    /// different format styles. If the user enters text that doesn't represent
    /// a valid `Double`, the bound value doesn't update.
    ///
    ///     @State private var myDouble: Double = 0.673
    ///     @State private var numberFormatter: NumberFormatter = {
    ///         var nf = NumberFormatter()
    ///         nf.numberStyle = .decimal
    ///         return nf
    ///     }()
    ///
    ///     var body: some View {
    ///         VStack {
    ///             TextField(
    ///                 value: $myDouble,
    ///                 formatter: numberFormatter
    ///             ) {
    ///                 Text("Double")
    ///             }
    ///             Text(myDouble, format: .number)
    ///             Text(myDouble, format: .number.precision(.significantDigits(5)))
    ///             Text(myDouble, format: .number.notation(.scientific))
    ///         }
    ///     }
    ///
    /// - Parameters:
    ///   - value: The underlying value to edit.
    ///   - formatter: A formatter to use when converting between the
    ///     string the user edits and the underlying value of type `V`.
    ///     If `formatter` can't perform the conversion, the text field doesn't
    ///     modify `binding.value`.
    ///   - prompt: A `Text` which provides users with guidance on what to enter
    ///     into the text field.
    ///   - label: A view that describes the purpose of the text field.
//    @available(iOS 15.0, macOS 12.0, tvOS 15.0, watchOS 8.0, *)
//    public init<V>(value: Binding<V>, formatter: Formatter, prompt: Text? = nil, @ViewBuilder label: () -> Label) { fatalError() }
}

//extension TextField where Label == Text {

    /// Create an instance which binds over an arbitrary type, `V`.
    ///
    /// Use this initializer to create a text field that binds to a bound optional
    /// value, using a
    /// to convert to and from this type. Changes to the bound value update
    /// the string displayed by the text field. Editing the text field
    /// updates the bound value, as long as the formatter can parse the
    /// text. If the format style can't parse the input, the bound value
    /// remains unchanged.
    ///
    /// Use the ``View/onSubmit(of:_:)`` modifier to invoke an action
    /// whenever the user submits this text field.
    ///
    /// The following example uses a
    /// as the bound value, and a
    /// instance to convert to and from a string representation. The formatter
    /// uses the
    /// style, to allow entering a fractional part. As the user types, the bound
    /// value updates, which in turn updates three ``Text`` views that use
    /// different format styles. If the user enters text that doesn't represent
    /// a valid `Double`, the bound value doesn't update.
    ///
    ///     @State private var myDouble: Double = 0.673
    ///     @State private var numberFormatter: NumberFormatter = {
    ///         var nf = NumberFormatter()
    ///         nf.numberStyle = .decimal
    ///         return nf
    ///     }()
    ///
    ///     var body: some View {
    ///         VStack {
    ///             TextField(
    ///                 value: $myDouble,
    ///                 formatter: numberFormatter
    ///             ) {
    ///                 Text("Double")
    ///             }
    ///             Text(myDouble, format: .number)
    ///             Text(myDouble, format: .number.precision(.significantDigits(5)))
    ///             Text(myDouble, format: .number.notation(.scientific))
    ///         }
    ///     }
    ///
    /// - Parameters:
    ///   - titleKey: The key for the localized title of the text field,
    ///     describing its purpose.
    ///   - value: The underlying value to edit.
    ///   - formatter: A formatter to use when converting between the
    ///     string the user edits and the underlying value of type `V`.
    ///     If `formatter` can't perform the conversion, the text field doesn't
    ///     modify `binding.value`.
//    @available(iOS 13.0, macOS 10.15, tvOS 13.0, watchOS 6.0, *)
//    public init<V>(_ titleKey: LocalizedStringKey, value: Binding<V>, formatter: Formatter) { fatalError() }

    /// Create an instance which binds over an arbitrary type, `V`.
    ///
    /// Use this initializer to create a text field that binds to a bound optional
    /// value, using a
    /// to convert to and from this type. Changes to the bound value update
    /// the string displayed by the text field. Editing the text field
    /// updates the bound value, as long as the formatter can parse the
    /// text. If the format style can't parse the input, the bound value
    /// remains unchanged.
    ///
    /// Use the ``View/onSubmit(of:_:)`` modifier to invoke an action
    /// whenever the user submits this text field.
    ///
    /// The following example uses a
    /// as the bound value, and a
    /// instance to convert to and from a string representation. The formatter
    /// uses the
    /// style, to allow entering a fractional part. As the user types, the bound
    /// value updates, which in turn updates three ``Text`` views that use
    /// different format styles. If the user enters text that doesn't represent
    /// a valid `Double`, the bound value doesn't update.
    ///
    ///     @State private var myDouble: Double = 0.673
    ///     @State private var numberFormatter: NumberFormatter = {
    ///         var nf = NumberFormatter()
    ///         nf.numberStyle = .decimal
    ///         return nf
    ///     }()
    ///
    ///     var body: some View {
    ///         VStack {
    ///             TextField(
    ///                 value: $myDouble,
    ///                 formatter: numberFormatter
    ///             ) {
    ///                 Text("Double")
    ///             }
    ///             Text(myDouble, format: .number)
    ///             Text(myDouble, format: .number.precision(.significantDigits(5)))
    ///             Text(myDouble, format: .number.notation(.scientific))
    ///         }
    ///     }
    ///
    /// - Parameters:
    ///   - title: The title of the text view, describing its purpose.
    ///   - value: The underlying value to edit.
    ///   - formatter: A formatter to use when converting between the
    ///     string the user edits and the underlying value of type `V`.
    ///     If `formatter` can't perform the conversion, the text field doesn't
    ///     modify `binding.value`.
//    @available(iOS 13.0, macOS 10.15, tvOS 13.0, watchOS 6.0, *)
//    public init<S, V>(_ title: S, value: Binding<V>, formatter: Formatter) where S : StringProtocol { fatalError() }
//}
*/
#endif
