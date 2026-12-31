// Copyright 2023–2026 Skip
#if SKIP
import androidx.compose.runtime.Composable
import androidx.compose.runtime.Stable
import androidx.compose.runtime.saveable.Saver
import androidx.compose.ui.Modifier

/// Context to provide modifiers, etc to composables.
///
/// This type is often used as an argument to internal `@Composable` functions and is not mutated by reference, so mark `@Stable`
/// to avoid excessive recomposition.
@Stable public struct ComposeContext: Equatable {
    /// Modifiers to apply.
    public var modifier: Modifier = Modifier

    /// Mechanism for a parent view to change how a child view is composed.
    public var composer: Composer?

    /// Use in conjunction with `rememberSaveable` to store view state.
    public var stateSaver: Saver<Any?, Any> = ComposeStateSaver()
    
    /// The scope of the current composition (so users can call scoped modifiers).
    public var scope: AnyObject?

    /// How to align content that overflows its frame. A container that doesn't take the size of its content must set its own.
    var overflowAlignment = Alignment.center

    public init(modifier: Modifier = Modifier, composer: Composer? = nil, stateSaver: Saver<Any?, Any> = ComposeStateSaver(), scope: AnyObject? = nil) {
        self.modifier = modifier
        self.composer = composer
        self.stateSaver = stateSaver
        self.scope = scope
    }

    /// The context to pass to child content of a container view.
    ///
    /// By default, modifiers and the `composer` are reset for child content.
    public func content(modifier: Modifier = Modifier, composer: Composer? = nil, stateSaver: Saver<Any?, Any>? = nil, scope: AnyObject? = nil) -> ComposeContext {
        return ComposeContext(
            modifier: modifier,
            composer: composer,
            stateSaver: stateSaver ?? self.stateSaver,
            scope: scope
        ).aligningOverflow(overflowAlignment)
    }

    func aligningOverflow(_ alignment: Alignment) -> ComposeContext {
        var context = self
        context.overflowAlignment = alignment
        return context
    }
}

#endif
