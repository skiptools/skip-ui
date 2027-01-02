// Copyright 2023–2026 Skip
#if SKIP

/// Manage options used in `View.Evaluate(context:options:)`.
struct EvaluateOptions {
    private static let keepForEach = 1 << 0
    private static let keepNonModified = 1 << 1
    private static let eagerUserViews = 1 << 2
    private static let scopeBody = 1 << 3
    private static let retainedContent = 1 << 4
    // We use values < 1024 for bitwise options and add 1024 per lazy item level (+ 1), which leaves bits 0-9 clear
    private static let lazyItemLevels = 1024

    init(_ value: Int) {
        self.value = value
    }

    init(isKeepForEach: Bool = false, isKeepNonModified: Bool = false, isEagerUserViews: Bool = false, isScopeBody: Bool = false, isRetainedContent: Bool = false, lazyItemLevel: Int? = nil) {
        var options = EvaluateOptions(0)
        options.isKeepForEach = isKeepForEach
        options.isKeepNonModified = isKeepNonModified
        options.isEagerUserViews = isEagerUserViews
        options.isScopeBody = isScopeBody
        options.isRetainedContent = isRetainedContent
        options.lazyItemLevel = lazyItemLevel
        self = options
    }

    private(set) var value: Int

    /// Option to keep `ForEach` instances rather than evaluating them.
    var isKeepForEach: Bool {
        get {
            return (value % Self.lazyItemLevels) & Self.keepForEach == Self.keepForEach
        }
        set {
            if newValue {
                value = value | Self.keepForEach
            } else {
                value = value & ~Self.keepForEach
            }
        }
    }

    /// Option to keep any view that is not a `ModifiedContent` rather than evaluating it.
    ///
    /// If the view is not a `Renderable`, it is wrapped in one.
    ///
    /// - Warning: Only works reliably when evaluating a `ComposeBuilder`.
    var isKeepNonModified: Bool {
        get {
            return (value % Self.lazyItemLevels) & Self.keepNonModified == Self.keepNonModified
        }
        set {
            if newValue {
                value = value | Self.keepNonModified
            } else {
                value = value & ~Self.keepNonModified
            }
        }
    }

    /// Option to evaluate views wrapped in `.androidViewScope()` or marked `AndroidAutoScope` through to their own
    /// renderables rather than returning an opaque scope placeholder.
    ///
    /// Set by containers and modifiers that inspect their content's evaluated renderables, e.g. to check whether the
    /// content is a `NavigationStack`.
    var isEagerUserViews: Bool {
        get {
            return (value % Self.lazyItemLevels) & Self.eagerUserViews == Self.eagerUserViews
        }
        set {
            if newValue {
                value = value | Self.eagerUserViews
            } else {
                value = value & ~Self.eagerUserViews
            }
        }
    }

    /// Option set by an `AndroidViewScope` when it evaluates its own view, so that an `AndroidAutoScope` view evaluates
    /// its body rather than returning another scope placeholder.
    ///
    /// `View.Evaluate` clears this option before evaluating the body, so that the views in the body get their own scopes.
    var isScopeBody: Bool {
        get {
            return (value % Self.lazyItemLevels) & Self.scopeBody == Self.scopeBody
        }
        set {
            if newValue {
                value = value | Self.scopeBody
            } else {
                value = value & ~Self.scopeBody
            }
        }
    }

    /// The caller retains the evaluated content and can skip evaluation on subsequent passes.
    /// Scopes keep state at render time because Compose forgets values remembered in a skipped branch.
    ///
    /// Unlike `isScopeBody`, `View.Evaluate` keeps this option when evaluating a body, so that it reaches views that a
    /// body returns directly.
    var isRetainedContent: Bool {
        get {
            return (value % Self.lazyItemLevels) & Self.retainedContent == Self.retainedContent
        }
        set {
            if newValue {
                value = value | Self.retainedContent
            } else {
                value = value & ~Self.retainedContent
            }
        }
    }

    /// Manage lazy item evaluation.
    ///
    /// - Seealso: `LazyItemFactory`
    var lazyItemLevel: Int? {
        get {
            guard value >= Self.lazyItemLevels else {
                return nil
            }
            return value / Self.lazyItemLevels - 1
        }
        set {
            var value = self.value % Self.lazyItemLevels
            if let newValue {
                value += Self.lazyItemLevels * (newValue + 1)
            }
            self.value = value
        }
    }
}

#endif
