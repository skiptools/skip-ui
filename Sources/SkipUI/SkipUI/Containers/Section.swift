// Copyright 2023–2026 Skip
#if !SKIP_BRIDGE
import Foundation
#if SKIP
import androidx.compose.runtime.Composable
import androidx.compose.runtime.saveable.rememberSaveable
#endif

// SKIP @bridge
public struct Section : View {
    let header: ComposeBuilder?
    let footer: ComposeBuilder?
    let content: ComposeBuilder
    /// Collapses the section's content while false. Lists toggle it from the section header.
    var isExpanded: Binding<Bool>? = nil

    public init(@ViewBuilder content: () -> any View, @ViewBuilder header: () -> any View, @ViewBuilder footer: () -> any View) {
        self.header = ComposeBuilder.from(header)
        self.footer = ComposeBuilder.from(footer)
        self.content = ComposeBuilder.from(content)
    }

    public init(@ViewBuilder content: () -> any View, @ViewBuilder footer: () -> any View) {
        self.header = nil
        self.footer = ComposeBuilder.from(footer)
        self.content = ComposeBuilder.from(content)
    }

    public init(@ViewBuilder content: () -> any View, @ViewBuilder header: () -> any View) {
        self.header = ComposeBuilder.from(header)
        self.footer = nil
        self.content = ComposeBuilder.from(content)
    }

    public init(header: any View, @ViewBuilder content: () -> any View) {
        self.header = ComposeBuilder.from({ header })
        self.footer = nil
        self.content = ComposeBuilder.from(content)
    }

    public init(@ViewBuilder content: () -> any View) {
        self.header = nil
        self.footer = nil
        self.content = ComposeBuilder.from(content)
    }

    public init(_ titleKey: LocalizedStringKey, @ViewBuilder content: () -> any View) {
        self.init(content: content, header: { Text(titleKey) })
    }

    public init(_ titleResource: LocalizedStringResource, @ViewBuilder content: () -> any View) {
        self.init(content: content, header: { Text(titleResource) })
    }

    public init(_ title: String, @ViewBuilder content: () -> any View) {
        self.init(content: content, header: { Text(verbatim: title) })
    }

    public init(_ titleKey: LocalizedStringKey, isExpanded: Binding<Bool>, @ViewBuilder content: () -> any View) {
        self.init(titleKey, content: content)
        self.isExpanded = isExpanded
    }

    public init(_ titleResource: LocalizedStringResource, isExpanded: Binding<Bool>, @ViewBuilder content: () -> any View) {
        self.init(titleResource, content: content)
        self.isExpanded = isExpanded
    }

    public init(_ title: String, isExpanded: Binding<Bool>, @ViewBuilder content: () -> any View) {
        self.init(title, content: content)
        self.isExpanded = isExpanded
    }

    public init(isExpanded: Binding<Bool>, @ViewBuilder content: () -> any View, @ViewBuilder header: () -> any View) {
        self.init(content: content, header: header)
        self.isExpanded = isExpanded
    }

    // SKIP @bridge
    public init(bridgedContent: any View, bridgedHeader: (any View)?, bridgedFooter: (any View)?) {
        self.content = ComposeBuilder.from { bridgedContent }
        self.header = bridgedHeader == nil ? nil : ComposeBuilder.from { bridgedHeader! }
        self.footer = bridgedFooter == nil ? nil : ComposeBuilder.from { bridgedFooter! }
    }

    // SKIP @bridge
    public init(bridgedContent: any View, bridgedHeader: (any View)?, bridgedFooter: (any View)?, getExpanded: @escaping () -> Bool, setExpanded: @escaping (Bool) -> Void) {
        self.init(bridgedContent: bridgedContent, bridgedHeader: bridgedHeader, bridgedFooter: bridgedFooter)
        self.isExpanded = Binding(get: getExpanded, set: setExpanded)
    }

    #if SKIP
    @Composable override func Evaluate(context: ComposeContext, options: Int) -> kotlin.collections.List<Renderable> {
        let isLazy = EvaluateOptions(options).lazyItemLevel != nil
        // Headers and footers aren't lazy items, but they're part of any content that the caller retains
        let headerFooterOptions = EvaluateOptions(isRetainedContent: EvaluateOptions(options).isRetainedContent).value
        var renderables: kotlin.collections.MutableList<Renderable> = mutableListOf()
        let headerRenderables = header?.Evaluate(context: context, options: headerFooterOptions)
        if isLazy {
            // Remembered by position in the view tree, which is how SwiftUI identifies a Section
            let identity = rememberSaveable { UUID().uuidString }
            // Lazy containers keep collapsed rows so their indices stay stable, and hide them when rendering
            renderables.add(LazySectionHeader(content: headerRenderables ?? listOf(), isExpanded: isExpanded, identity: identity))
            renderables.addAll(content.Evaluate(context: context, options: options))
        } else {
            if let headerRenderables {
                renderables.addAll(headerRenderables)
            }
            if isExpanded?.wrappedValue != false {
                renderables.addAll(content.Evaluate(context: context, options: options))
            }
        }
        let footerRenderables = footer?.Evaluate(context: context, options: headerFooterOptions)
        if isLazy {
            renderables.add(LazySectionFooter(content: footerRenderables ?? listOf()))
        } else if let footerRenderables {
            renderables.addAll(footerRenderables)
        }
        return renderables
    }
    #else
    public var body: some View {
        stubView()
    }
    #endif
}

extension View {
    @available(*, unavailable)
    public func sectionIndexLabel(_ label: Text?) -> some View {
        return self
    }

    @available(*, unavailable)
    public func sectionIndexLabel(_ label: String?) -> some View {
        return self
    }
}

#endif
