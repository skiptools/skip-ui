// Copyright 2023–2026 Skip
#if !SKIP_BRIDGE
import Foundation
#if SKIP
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.runtime.Composable
import androidx.compose.runtime.mutableStateMapOf
#endif

/// Adopted by `Renderables` that produce lazy items.
protocol LazyItemFactory {
    #if SKIP
    /// Whether to produce this factory's content as lazy items or to use the standard pipeline.
    func shouldProduceLazyItems() -> Bool

    /// Use the given collector to add individual lazy items and ranges of items.
    func produceLazyItems(collector: LazyItemCollector, modifiers: kotlin.collections.List<ModifierProtocol>, level: Int)
    #endif
}

#if SKIP
final class LazyScrollHandoff {
    let layout: LazyScrollLayout
    let scrollsHorizontal: Bool
    let scrollsVertical: Bool
    let insets: EdgeInsets?

    init(layout: LazyScrollLayout, scrollsHorizontal: Bool, scrollsVertical: Bool, insets: EdgeInsets?) {
        self.layout = layout
        self.scrollsHorizontal = scrollsHorizontal
        self.scrollsVertical = scrollsVertical
        self.insets = insets
    }
}

extension EnvironmentValues {
    /// Whether a lazy container lays out all of its items and leaves the scrolling to the enclosing `ScrollView`.
    ///
    /// A lazy container that is all of a `ScrollView`'s content scrolls in its place. One with siblings can't: they have to scroll too.
    @Composable func isLazyContentShared(vertical: Bool) -> Bool {
        return _isScrollViewShared && _scrollViewAxes.contains(vertical ? Axis.Set.vertical : Axis.Set.horizontal)
    }

    @Composable func lazyScrollHandoff(vertical: Bool) -> LazyScrollHandoff? {
        guard let handoff = _lazyScrollHandoff, handoff.layout.accepts(vertical: vertical) else {
            return nil
        }
        return handoff
    }

    @Composable func lazyContentPadding(handoff: LazyScrollHandoff?, isShared: Bool, barPadding: PaddingValues? = nil) -> PaddingValues {
        var padding = _contentPadding.asPaddingValues()
        // The enclosing ScrollView already applies the margins to all of its content if it scrolls
        if !isShared, let contentMargins = _contentMargins?.asComposePaddingValues(for: .automatic) {
            padding = padding.adding(contentMargins)
        }
        if let barPadding {
            padding = padding.adding(barPadding)
        }
        if let handoff, let insets = handoff.insets {
            padding = handoff.layout.childPadding(padding: padding, insets: insets.asPaddingValues(), scrollsHorizontal: handoff.scrollsHorizontal, scrollsVertical: handoff.scrollsVertical)
        }
        return padding
    }
}

extension LazyItemFactory {
    func shouldProduceLazyItems() -> Bool {
        return true
    }
}

extension View {
    /// Expands views with the given lazy item level set in the environment.
    @Composable public final func EvaluateLazyItems(level: Int, context: ComposeContext) -> kotlin.collections.List<Renderable> {
        let renderables = Evaluate(context: context, options: EvaluateOptions(lazyItemLevel: level).value)
        guard level > 0 else {
            return renderables
        }
        return renderables.map { renderable in
            if !(renderable.strip() is LazyLevelRenderable) {
                return LazyLevelRenderable(content: renderable, level: level)
            } else {
                return renderable
            }
        }
    }
}

/// Use to render lazy items at the appropriate level.
final class LazyLevelRenderable: Renderable, LazyItemFactory {
    let content: Renderable
    let level: Int

    init(content: Renderable, level: Int) {
        // Do not copy view
        // SKIP REPLACE: this.content = content
        self.content = content
        self.level = level
    }

    @Composable override func Render(context: ComposeContext) {
        content.Render(context: context)
    }

    override func strip() -> Renderable {
        return content.strip()
    }

    override func forEachModifier<R>(perform action: (ModifierProtocol) -> R?) -> R? {
        return content.forEachModifier(perform: action)
    }

    override func produceLazyItems(collector: LazyItemCollector, modifiers: kotlin.collections.List<ModifierProtocol>, level: Int) {
        if let lazyItemFactory = content as? LazyItemFactory, lazyItemFactory.shouldProduceLazyItems() {
            lazyItemFactory.produceLazyItems(collector: collector, modifiers: modifiers, level: self.level)
        } else {
            collector.item(ModifiedContent.apply(modifiers: modifiers, to: content), self.level)
        }
    }
}

/// Add to lazy items to render a section header.
final class LazySectionHeader: Renderable, LazyItemFactory {
    let content: kotlin.collections.List<Renderable>
    /// The section's `Section(isExpanded:)` binding, if any.
    let isExpanded: Binding<Bool>?
    /// The identity of the `Section` that produced this header, stable across recompositions.
    let identity: String?

    init(content: kotlin.collections.List<Renderable>, isExpanded: Binding<Bool>? = nil, identity: String? = nil) {
        self.content = content
        self.isExpanded = isExpanded
        self.identity = identity
    }

    @Composable override func Render(context: ComposeContext) {
        content.forEach { $0.Render(context: context) }
    }

    override func produceLazyItems(collector: LazyItemCollector, modifiers: kotlin.collections.List<ModifierProtocol>, level: Int) {
        let modified = content.map { ModifiedContent.apply(modifiers: modifiers, to: $0) }
        collector.sectionHeader(modified, identity ?? LazyItemCollector.sectionIdentity(from: modifiers), isExpanded)
        collector.beginSection(isExpanded: isExpanded)
    }
}

/// Add to lazy items to render a section footer.
final class LazySectionFooter: Renderable, LazyItemFactory {
    let content: kotlin.collections.List<Renderable>

    init(content: kotlin.collections.List<Renderable>) {
        self.content = content
    }

    @Composable override func Render(context: ComposeContext) {
        content.forEach { $0.Render(context: context) }
    }

    override func produceLazyItems(collector: LazyItemCollector, modifiers: kotlin.collections.List<ModifierProtocol>, level: Int) {
        let modified = content.map { ModifiedContent.apply(modifiers: modifiers, to: $0) }
        collector.sectionFooter(modified)
        collector.endSection()
    }
}

extension ModifiedContent: LazyItemFactory {
    override func shouldProduceLazyItems() -> Bool {
        return (renderable as? LazyItemFactory)?.shouldProduceLazyItems() == true
    }

    override func produceLazyItems(collector: LazyItemCollector, modifiers: kotlin.collections.List<ModifierProtocol>, level: Int) {
        (renderable as? LazyItemFactory)?.produceLazyItems(collector: collector, modifiers: modifiers.plus(modifier), level: level)
    }
}

/// Whether a block of lazy items has shown an ID that repeats, remembered from one pass over the block to the next.
final class LazyItemKeyRepeats {
    var found = false
}

/// The Compose keys of one `ForEach` block's items.
///
/// Compose requires the keys of a lazy layout to be unique, while SwiftUI accepts an ID that repeats within a `ForEach` or
/// across `ForEach` blocks. A key is `<block>|<id>#<occurrence>`: the block's unique prefix, the escaped ID, and how many
/// earlier items of the block have the same ID.
///
/// Counting occurrences reads the ID of every earlier item, which in a long block scrolled far down is most of the block
/// on each pass. A block therefore counts only once it has shown a repeat: two items with one ID asked for in the same
/// pass. Until then every item is occurrence 0 and a key reads one ID. From the pass after the repeat is found, occurrences
/// are counted in data order, so an item's key is the same however often and in whatever order Compose asks for keys.
final class LazyItemKeys {
    /// The block's prefix, unique within the lazy layout.
    let prefix: String
    private let identity: (Int) -> Any?
    private let repeats: LazyItemKeyRepeats
    /// The keys given out in this pass, by position, and the position each was given to.
    private let keys: kotlin.collections.MutableMap<Int, String> = mutableMapOf()
    private let positions: kotlin.collections.MutableMap<String, Int> = mutableMapOf()
    /// The escaped ID and occurrence of each item counted so far, in data order from the block's first item.
    private let countedIDs: kotlin.collections.MutableList<String> = mutableListOf()
    private let countedOccurrences: kotlin.collections.MutableList<Int> = mutableListOf()
    private let occurrenceCounts: kotlin.collections.MutableMap<String, Int> = mutableMapOf()

    /// - Parameters:
    ///   - prefix: The block's prefix, unique within the lazy layout.
    ///   - identity: Returns the ID of the item at a position in the block's data.
    ///   - repeats: What earlier passes over the block learned about its IDs.
    init(prefix: String, identity: (Int) -> Any?, repeats: LazyItemKeyRepeats = LazyItemKeyRepeats()) {
        self.prefix = prefix
        self.identity = identity
        self.repeats = repeats
    }

    /// The key of the item at the given position in the block's data.
    func key(at position: Int) -> String {
        if let key = keys[position] {
            return key
        }
        var id = ""
        var occurrence = 0
        if !repeats.found {
            id = Self.escape(composeBundleString(for: identity(position)))
            if positions["\(prefix)|\(id)#0"] != nil {
                repeats.found = true
            }
        }
        if repeats.found {
            while countedIDs.size <= position {
                let countedID = Self.escape(composeBundleString(for: identity(countedIDs.size)))
                let count = occurrenceCounts[countedID] ?? 0
                occurrenceCounts[countedID] = count + 1
                countedIDs.add(countedID)
                countedOccurrences.add(count)
            }
            id = countedIDs[position]
            occurrence = countedOccurrences[position]
        }
        var key = "\(prefix)|\(id)#\(occurrence)"
        // In the pass that finds a repeat, keys given out before it stay with their items, so a counted key can be
        // taken already; the item then takes its ID's next free occurrence for the rest of that pass.
        while positions[key] != nil {
            occurrence += 1
            key = "\(prefix)|\(id)#\(occurrence)"
        }
        keys[position] = key
        positions[key] = position
        return key
    }

    /// Escape the characters that separate the parts of a key, so a literal ID never reads as a generated suffix.
    static func escape(_ string: String) -> String {
        guard string.contains("%") || string.contains("#") || string.contains("|") else {
            return string
        }
        return string
            .replacingOccurrences(of: "%", with: "%25")
            .replacingOccurrences(of: "#", with: "%23")
            .replacingOccurrences(of: "|", with: "%7C")
    }
}

/// Collect lazy content added by `LazyItemFactory` instances.
public final class LazyItemCollector {
    private(set) var item: (Renderable, Int) -> Void = { _, _ in }
    private(set) var indexedItems: (Range<Int>, ((Any) -> AnyHashable?)?, String?, ((IndexSet) -> Void)?, ((IndexSet, Int) -> Void)?, Int, @Composable (Int, ComposeContext) -> Renderable) -> Void = { _, _, _, _, _, _, _ in  }
    private(set) var objectItems: (RandomAccessCollection<Any>, (Any) -> AnyHashable?, String?, ((IndexSet) -> Void)?, ((IndexSet, Int) -> Void)?, Int, @Composable (Any, ComposeContext) -> Renderable) -> Void = { _, _, _, _, _, _, _ in }
    private(set) var objectBindingItems: (Binding<RandomAccessCollection<Any>>, (Any) -> AnyHashable?, String?, EditActions, ((IndexSet) -> Void)?, ((IndexSet, Int) -> Void)?, Int, @Composable (Binding<RandomAccessCollection<Any>>, Int, ComposeContext) -> Renderable) -> Void = { _, _, _, _, _, _, _, _ in }
    /// Takes the header content, the section identity, and the section's `Section(isExpanded:)` binding, if any.
    private(set) var sectionHeader: (kotlin.collections.List<Renderable>, Any?, Binding<Bool>?) -> Int = { _, _, _ in 0 }
    private(set) var sectionFooter: (kotlin.collections.List<Renderable>) -> Int = { _ in 0 }
    /// Whether the container renders collapsed sections itself, or the collector drops their content.
    private var keepsCollapsedSections = false
    /// A `Section` that encloses the content being collected.
    private final class EnclosingSection {
        let key: String
        /// The section's `Section(isExpanded:)` binding, if any.
        let isExpanded: Binding<Bool>?
        /// How many runs of content the section has had chrome for. A nested section splits its parent's content into
        /// runs: the content before it, which the parent's header opens, and the content after it.
        var runCount = 1

        init(key: String, isExpanded: Binding<Bool>?) {
            self.key = key
            self.isExpanded = isExpanded
        }
    }

    /// The enclosing `Section`s, outermost first.
    ///
    /// Sections can nest, while the header and footer callbacks are flat, so this tracks only real sections and not the
    /// section chrome the collector adds around loose items.
    private var enclosingSections: [EnclosingSection] = []

    /// The number of `Section`s enclosing the content being collected.
    var sectionDepth: Int {
        return enclosingSections.count
    }

    /// Whether any enclosing section is collapsed, for containers that do not keep collapsed sections.
    private var isInCollapsedSection: Bool {
        guard !keepsCollapsedSections else {
            return false
        }
        for section in enclosingSections {
            if section.isExpanded?.wrappedValue == false {
                return true
            }
        }
        return false
    }

    /// Enter a `Section`, after producing its header.
    func beginSection(isExpanded: Binding<Bool>?) {
        enclosingSections.append(EnclosingSection(key: currentSectionKey ?? runKey(), isExpanded: isExpanded))
    }

    /// Leave the current `Section`, after producing its footer.
    func endSection() {
        if !enclosingSections.isEmpty {
            enclosingSections.removeLast()
        }
    }
    private var currentSectionItemCount: Int? = nil
    private let emptyItemIndices = mutableStateMapOf<Int, Bool>()
    private var currentSectionFirstItemIndex: Int? = nil
    private var sectionFirstItemIndices: Set<Int> = []
    private var currentSectionLastItemIndex: Int? = nil
    private var sectionLastItemIndices: Set<Int> = []
    private var startItemIndex = 0
    /// Whether `ForEach` items register as targets of the enclosing `ScrollView`, which scrolls in place of the container.
    private(set) var registersScrollTargets = false
    private var collectedItemCount = 0
    private var containsBindingItems = false

    /// How often each key base has been used in this pass; the count becomes the `#n` suffix that makes the key unique.
    private let keyOccurrences: kotlin.collections.MutableMap<String, Int> = mutableMapOf()
    /// The number of sections without an identity seen so far in this pass.
    private var implicitSectionIndex = 0
    /// The key of the section chrome that is open: its header has been produced and its footer has not.
    private var currentSectionKey: String? = nil
    private var unidentifiedBlockCount = 0
    /// What the last pass and this one learned about each block's IDs, by block prefix. A block that is collected in
    /// neither is forgotten.
    private var previousBlockRepeats: kotlin.collections.MutableMap<String, LazyItemKeyRepeats> = mutableMapOf()
    private var blockRepeats: kotlin.collections.MutableMap<String, LazyItemKeyRepeats> = mutableMapOf()

    /// Return `base` with a suffix that makes it unique within this pass.
    private func uniqueKey(_ base: String) -> String {
        let occurrence = keyOccurrences[base] ?? 0
        keyOccurrences[base] = occurrence + 1
        return "\(base)#\(occurrence)"
    }

    /// Return the keys for a block of items.
    ///
    /// A block with an identity (the `ForEach`'s, remembered where it was evaluated) keeps its keys when other blocks or
    /// sections are inserted, removed or moved. A block without one is keyed by its position within the current section.
    private func blockKeys(blockIdentity: String?, identity: (Int) -> Any?) -> LazyItemKeys {
        let base: String
        if let blockIdentity {
            base = "foreach:\(LazyItemKeys.escape(blockIdentity))"
        } else {
            base = "foreach:\(LazyItemKeys.escape(currentSectionKey ?? ""))/\(unidentifiedBlockCount)"
            unidentifiedBlockCount += 1
        }
        let prefix = uniqueKey(base)
        let repeats = previousBlockRepeats[prefix] ?? LazyItemKeyRepeats()
        blockRepeats[prefix] = repeats
        return LazyItemKeys(prefix: prefix, identity: identity, repeats: repeats)
    }

    /// Return the key of a `Section` whose header starts here.
    private func newSectionKey(identity: Any?) -> String {
        if let identity {
            return uniqueKey("id-\(LazyItemKeys.escape(composeBundleString(for: identity)))")
        }
        // Sections without an identity are tracked by their order among such sections, so they keep their keys
        // when identified sections are inserted or removed.
        let key = uniqueKey("index-\(implicitSectionIndex)")
        implicitSectionIndex += 1
        return key
    }

    /// Return the key of section chrome that no header of its own section opens.
    ///
    /// Inside a `Section` this is the section's next run of content: the rows after a nested section, or the section's
    /// footer where it follows a nested section's. The key is the section's own with the run's number, so it depends
    /// on nothing outside the section. At the top level it is an anonymous section around loose items.
    private func runKey() -> String {
        if let section = enclosingSections.last {
            let key = "\(section.key)+\(section.runCount)"
            section.runCount += 1
            return key
        }
        return newSectionKey(identity: nil)
    }

    /// Track emitted body items for the current section, excluding section header/footer chrome.
    private func incrementCurrentSectionItemCount(by count: Int) {
        if count > 0 {
            if currentSectionFirstItemIndex == nil {
                currentSectionFirstItemIndex = startItemIndex + self.count - count
            }
            currentSectionLastItemIndex = startItemIndex + self.count - 1
        }
        if let countInSection = currentSectionItemCount {
            currentSectionItemCount = countInSection + count
        }
    }

    /// Initialize the content factories.
    ///
    /// Item callbacks receive the keys of their items, `nil` for an indexed block without an identifier, and section
    /// callbacks receive the section's key; both are unique within the pass. Section callbacks return the number of lazy
    /// items they actually emitted. `List` needs this because grouped section chrome can emit extra lazy items, such as the
    /// gap before non-top sections.
    ///
    /// Containers that pass `keepsCollapsedSections` receive the items of collapsed sections and must hide them, which
    /// keeps item indices stable. Otherwise the collector leaves out the items and footer of collapsed sections.
    func initialize(
        startItemIndex: Int,
        registersScrollTargets: Bool = false,
        item: (Renderable, Int) -> Void,
        indexedItems: (Range<Int>, LazyItemKeys?, Int, ((IndexSet) -> Void)?, ((IndexSet, Int) -> Void)?, Int, @Composable (Int, ComposeContext) -> Renderable) -> Void,
        objectItems: (RandomAccessCollection<Any>, LazyItemKeys, Int, ((IndexSet) -> Void)?, ((IndexSet, Int) -> Void)?, Int, @Composable (Any, ComposeContext) -> Renderable) -> Void,
        objectBindingItems: (Binding<RandomAccessCollection<Any>>, LazyItemKeys, Int, EditActions, ((IndexSet) -> Void)?, ((IndexSet, Int) -> Void)?, Int, @Composable (Binding<RandomAccessCollection<Any>>, Int, ComposeContext) -> Renderable) -> Void,
        sectionHeader: (kotlin.collections.List<Renderable>, String, Binding<Bool>?) -> Int,
        sectionFooter: (kotlin.collections.List<Renderable>, String, Int?) -> Int,
        keepsCollapsedSections: Bool = false
    ) {
        self.startItemIndex = startItemIndex
        self.registersScrollTargets = registersScrollTargets
        self.keepsCollapsedSections = keepsCollapsedSections
        enclosingSections = []

        content.clear()
        collectedItemCount = 0
        containsBindingItems = false
        currentSectionItemCount = nil
        currentSectionLastItemIndex = nil
        sectionLastItemIndices.removeAll()
        currentSectionFirstItemIndex = nil
        sectionFirstItemIndices.removeAll()
        keyOccurrences.clear()
        implicitSectionIndex = 0
        currentSectionKey = nil
        unidentifiedBlockCount = 0
        previousBlockRepeats = blockRepeats
        blockRepeats = mutableMapOf()

        // Open section chrome under the given key.
        let openSection: (kotlin.collections.List<Renderable>, String, Binding<Bool>?) -> Int = { renderables, sectionKey, isExpanded in
            currentSectionKey = sectionKey
            unidentifiedBlockCount = 0
            // A collapsed enclosing section hides a nested section's header
            let headerRenderables = isInCollapsedSection ? listOf<Renderable>() : renderables
            let renderedCount = max(1, sectionHeader(headerRenderables, sectionKey, isExpanded))
            content.add(Content.sectionHeader(renderedCount))
            collectedItemCount += renderedCount
            currentSectionItemCount = 0
            currentSectionFirstItemIndex = nil
            currentSectionLastItemIndex = nil
            return renderedCount
        }

        self.item = { renderable, level in
            guard !isInCollapsedSection else {
                return
            }
            // If this is an item after a section, add a header before it
            if case .sectionFooter = lastContent {
                _ = openSection(listOf(), runKey(), nil)
            }
            item(renderable, level)
            let id = TagModifier.on(content: renderable, role: .id)?.value
            content.add(Content.items(0, 1, { _ in id }, nil))
            collectedItemCount += 1
            incrementCurrentSectionItemCount(by: renderable.isSwiftUIEmptyView ? 0 : 1)
        }
        self.indexedItems = { range, identifier, blockIdentity, onDelete, onMove, level, factory in
            guard !isInCollapsedSection else {
                return
            }
            if case .sectionFooter = lastContent {
                _ = openSection(listOf(), runKey(), nil)
            }
            let keys = identifier == nil ? nil : blockKeys(blockIdentity: blockIdentity, identity: { identifier!(range.start + $0) })
            indexedItems(range, keys, count, onDelete, onMove, level, factory)
            let itemCount = range.endExclusive - range.start
            content.add(Content.items(range.start, itemCount, identifier, onMove))
            collectedItemCount += itemCount
            incrementCurrentSectionItemCount(by: itemCount)
        }
        self.objectItems = { objects, identifier, blockIdentity, onDelete, onMove, level, factory in
            guard !isInCollapsedSection else {
                return
            }
            if case .sectionFooter = lastContent {
                _ = openSection(listOf(), runKey(), nil)
            }
            let keys = blockKeys(blockIdentity: blockIdentity, identity: { identifier(objects[$0]) })
            objectItems(objects, keys, count, onDelete, onMove, level, factory)
            content.add(Content.objectItems(objects, identifier, onMove))
            collectedItemCount += objects.count
            incrementCurrentSectionItemCount(by: objects.count)
        }
        self.objectBindingItems = { binding, identifier, blockIdentity, editActions, onDelete, onMove, level, factory in
            guard !isInCollapsedSection else {
                return
            }
            if case .sectionFooter = lastContent {
                _ = openSection(listOf(), runKey(), nil)
            }
            let keys = blockKeys(blockIdentity: blockIdentity, identity: { identifier(binding.wrappedValue[$0]) })
            objectBindingItems(binding, keys, count, editActions, onDelete, onMove, level, factory)
            content.add(Content.objectBindingItems(binding, identifier, onMove))
            containsBindingItems = true
            incrementCurrentSectionItemCount(by: binding.wrappedValue.count)
        }
        self.sectionHeader = { renderables, sectionIdentity, isExpanded in
            // If this is a header after an item, add a section footer before it
            switch lastContent {
            case .sectionFooter, nil:
                break
            default:
                _ = self.sectionFooter(listOf())
            }
            return openSection(renderables, newSectionKey(identity: sectionIdentity), isExpanded)
        }
        self.sectionFooter = { renderables in
            if let firstIndex = currentSectionFirstItemIndex {
                sectionFirstItemIndices.insert(firstIndex)
            }
            currentSectionFirstItemIndex = nil
            if let lastIndex = currentSectionLastItemIndex {
                sectionLastItemIndices.insert(lastIndex)
            }
            currentSectionLastItemIndex = nil
            let footerRenderables = isInCollapsedSection ? listOf<Renderable>() : renderables
            // A footer with no chrome open ends its section right after a nested section's footer, or closes the items
            // that precede the first section.
            let footerKey = currentSectionKey ?? runKey()
            currentSectionKey = nil
            unidentifiedBlockCount = 0
            let renderedCount = max(1, sectionFooter(footerRenderables, footerKey, currentSectionItemCount))
            content.add(Content.sectionFooter(renderedCount))
            collectedItemCount += renderedCount
            currentSectionItemCount = nil
            return renderedCount
        }
    }

    /// Return the section identity supplied by an enclosing ForEach, if one exists.
    static func sectionIdentity(from modifiers: kotlin.collections.List<ModifierProtocol>) -> Any? {
        for modifier in modifiers {
            if modifier.role == ModifierRole.tag, let tagModifier = modifier as? TagModifier {
                return tagModifier.value
            }
        }

        return nil
    }

    /// The current number of content items, including section chrome.
    ///
    /// Value-backed ranges are counted as they are collected, so creating many sections remains linear.
    /// Binding-backed ranges retain live counting because their collections can change independently.
    var count: Int {
        guard containsBindingItems else { return collectedItemCount }

        var itemCount = 0
        for element in self.content {
            let content: Content = element
            switch content {
            case .items(_, let count, _, _): itemCount += count
            case .objectItems(let objects, _, _): itemCount += objects.count
            case .objectBindingItems(let binding, _, _): itemCount += binding.wrappedValue.count
            case .sectionHeader(let count): itemCount += count
            case .sectionFooter(let count): itemCount += count
            }
        }
        return itemCount
    }

    /// If the current collected content ends with a section footer.
    var endsWithSectionFooter: Bool {
        if case .sectionFooter = lastContent {
            return true
        }
        return false
    }

    /// Return the list index for the given item ID, or nil.
    ///
    /// - Parameter landsOnHeader: Whether a section's first item returns its header's index instead.
    func index(for id: Any, landsOnHeader: Bool = false) -> Int? {
        var index = startItemIndex
        // The header of the current section while no item has followed it
        var headerIndex: Int? = nil
        for element in self.content {
            let content: Content = element
            switch content {
            case .items(let start, let count, let idMap, _):
                for i in start..<(start + count) {
                    let itemID: Any?
                    if let idMap {
                        itemID = idMap(i)
                    } else {
                        itemID = i
                    }
                    if itemID == id {
                        return headerIndex ?? index
                    }
                    index += 1
                    headerIndex = nil
                }
            case .objectItems(let objects, let idMap, _):
                for object in objects {
                    let itemID = idMap(object)
                    if itemID == id {
                        return headerIndex ?? index
                    }
                    index += 1
                    headerIndex = nil
                }
            case .objectBindingItems(let binding, let idMap, _):
                for object in binding.wrappedValue {
                    let itemID = idMap(object)
                    if itemID == id {
                        return headerIndex ?? index
                    }
                    index += 1
                    headerIndex = nil
                }
            case .sectionHeader(let count):
                headerIndex = landsOnHeader ? index : nil
                index += count
            case .sectionFooter(let count):
                headerIndex = nil
                index += count
            }
        }
        return nil
    }

    /// Records conditional empty rows once their lazy content has been evaluated.
    func recordEmptyItem(_ index: Int, isEmpty: Bool) {
        if isEmpty {
            emptyItemIndices[index] = true
        } else {
            emptyItemIndices.remove(index)
        }
    }

    /// Discards row positions when the collected layout changes.
    func resetEmptyItems() {
        emptyItemIndices.clear()
    }

    /// Whether the row is the first visible body item in its section.
    func isFirstInSection(_ index: Int) -> Bool {
        var firstIndex = index
        while emptyItemIndices[firstIndex - 1] == true {
            firstIndex -= 1
        }
        return sectionFirstItemIndices.contains(firstIndex) || currentSectionFirstItemIndex == firstIndex
    }

    /// Whether the row is the last visible body item in its section.
    func isLastInSection(_ index: Int) -> Bool {
        var lastIndex = index
        while emptyItemIndices[lastIndex + 1] == true {
            lastIndex += 1
        }
        return sectionLastItemIndices.contains(lastIndex) || currentSectionLastItemIndex == lastIndex
    }

    /// Returns the current layout identities in one pass, including section chrome placeholders.
    var layoutIDs: [AnyHashable?] {
        var ids: [AnyHashable?] = []
        for element in self.content {
            let content: Content = element
            switch content {
            case .items(let start, let count, let idMap, _):
                for index in start..<(start + count) {
                    ids.append(idMap?(index) ?? index)
                }
            case .objectItems(let objects, let idMap, _):
                for object in objects {
                    ids.append(idMap(object))
                }
            case .objectBindingItems(let binding, let idMap, _):
                for object in binding.wrappedValue {
                    ids.append(idMap(object))
                }
            case .sectionHeader(let count):
                ids.append(contentsOf: Array(repeating: nil, count: count))
            case .sectionFooter(let count):
                ids.append(contentsOf: Array(repeating: nil, count: count))
            }
        }
        return ids
    }

    /// Return the item ID for the given list index, or nil.
    func id(for index: Int) -> AnyHashable? {
        var currentIndex = startItemIndex
        for element in self.content {
            let content: Content = element
            switch content {
            case .items(let start, let count, let idMap, _):
                if index >= currentIndex && index < currentIndex + count {
                    let i = start + (index - currentIndex)
                    if let idMap {
                        return idMap(i)
                    } else {
                        return i
                    }
                }
                currentIndex += count
            case .objectItems(let objects, let idMap, _):
                if index >= currentIndex && index < currentIndex + objects.count {
                    let object = objects[index - currentIndex]
                    return idMap(object)
                }
                currentIndex += objects.count
            case .objectBindingItems(let binding, let idMap, _):
                let count = binding.wrappedValue.count
                if index >= currentIndex && index < currentIndex + count {
                    let object = binding.wrappedValue[index - currentIndex]
                    return idMap(object)
                }
                currentIndex += count
            case .sectionHeader(let count):
                if index >= currentIndex && index < currentIndex + count {
                    return nil
                }
                currentIndex += count
            case .sectionFooter(let count):
                if index >= currentIndex && index < currentIndex + count {
                    return nil
                }
                currentIndex += count
            }
        }
        return nil
    }

    private var moving: (fromIndex: Int, toIndex: Int)?
    private var moveTrigger = 0

    /// Re-map indexes for any in-progress operations.
    func remapIndex(_ index: Int, from offset: Int) -> Int {
        guard let moving else {
            return index
        }
        // While a move is in progress we have to make the list appear reordered even though we don't change
        // the underlying data until the user ends the drag
        let offsetIndex = index + offset + startItemIndex
        if offsetIndex == moving.toIndex {
            return moving.fromIndex - offset - startItemIndex
        }
        if moving.fromIndex < moving.toIndex && offsetIndex >= moving.fromIndex && offsetIndex < moving.toIndex {
            return index + 1
        } else if moving.fromIndex > moving.toIndex && offsetIndex > moving.toIndex && offsetIndex <= moving.fromIndex {
            return index - 1
        } else {
            return index
        }
    }

    /// Whether a move operation is currently active.
    var hasActiveMove: Bool {
        return moving != nil
    }

    /// Commit the current active move operation, if any.
    func commitMove() {
        guard let moving else {
            return
        }
        let fromIndex = moving.fromIndex
        let toIndex = moving.toIndex
        self.moving = nil
        performMove(fromIndex: fromIndex, toIndex: toIndex)
    }

    /// Call this function during an active move operation with the current move progress.
    func move(from fromIndex: Int, to toIndex: Int, trigger: (Int) -> Void) {
        if moving == nil {
            if fromIndex != toIndex {
                moving = (fromIndex, toIndex)
                trigger(++moveTrigger) // Trigger recompose to see change
            }
        } else {
            // Keep the original fromIndex, not the in-progress one. The framework assumes we move one position at a time
            if moving!.fromIndex == toIndex {
                moving = nil
            } else {
                moving = (moving!.fromIndex, toIndex)
            }
            trigger(++moveTrigger) // Trigger recompose to see change
        }
    }

    private func performMove(fromIndex: Int, toIndex: Int) {
        var itemIndex = startItemIndex
        for element in self.content {
            let content: Content = element
            switch content {
            case .items(_, let count, _, let onMove):
                if performMove(fromIndex: fromIndex, toIndex: toIndex, itemIndex: &itemIndex, count: count, onMove: onMove) {
                    return
                }
            case .objectItems(let objects, _, let onMove):
                if performMove(fromIndex: fromIndex, toIndex: toIndex, itemIndex: &itemIndex, count: objects.count, onMove: onMove) {
                    return
                }
            case .objectBindingItems(let binding, _, let onMove):
                if performMove(fromIndex: fromIndex, toIndex: toIndex, itemIndex: &itemIndex, count: binding.wrappedValue.count, onMove: onMove, customMove: {
                    if let element = (binding.wrappedValue as? RangeReplaceableCollection<Any>)?.remove(at: fromIndex - itemIndex) {
                        (binding.wrappedValue as? RangeReplaceableCollection<Any>)?.insert(element, at: toIndex - itemIndex)
                    }
                }) {
                    return
                }
            case .sectionHeader(let count):
                if performMove(fromIndex: fromIndex, toIndex: toIndex, itemIndex: &itemIndex, count: count, onMove: nil) {
                    return
                }
            case .sectionFooter(let count):
                if performMove(fromIndex: fromIndex, toIndex: toIndex, itemIndex: &itemIndex, count: count, onMove: nil) {
                    return
                }
            }
        }
    }

    private func performMove(fromIndex: Int, toIndex: Int, itemIndex: inout Int, count: Int, onMove: ((IndexSet, Int) -> Void)?, customMove: (() -> Void)? = nil) -> Bool {
        guard min(fromIndex, toIndex) >= itemIndex && max(fromIndex, toIndex) < itemIndex + count else {
            itemIndex += count
            return false
        }
        if let onMove {
            let indexSet = IndexSet(integer: fromIndex - itemIndex)
            onMove(indexSet, fromIndex < toIndex ? toIndex - itemIndex + 1 : toIndex - itemIndex)
        } else if let customMove {
            customMove()
        }
        return true
    }

    /// Whether a given move would be permitted.
    func canMove(from fromIndex: Int, to toIndex: Int) -> Bool {
        if fromIndex == toIndex {
            return true
        }
        var itemIndex = startItemIndex
        for element in self.content {
            let content: Content = element
            switch content {
            case .items(_, let count, _, _):
                if let ret = canMove(fromIndex: fromIndex, toIndex: toIndex, itemIndex: &itemIndex, count: count) {
                    return ret
                }
            case .objectItems(let objects, _, _):
                if let ret = canMove(fromIndex: fromIndex, toIndex: toIndex, itemIndex: &itemIndex, count: objects.count) {
                    return ret
                }
            case .objectBindingItems(let binding, _, _):
                if let ret = canMove(fromIndex: fromIndex, toIndex: toIndex, itemIndex: &itemIndex, count: binding.wrappedValue.count) {
                    return ret
                }
            case .sectionHeader(let count):
                if let ret = canMove(fromIndex: fromIndex, toIndex: toIndex, itemIndex: &itemIndex, count: count) {
                    return ret
                }
            case .sectionFooter(let count):
                if let ret = canMove(fromIndex: fromIndex, toIndex: toIndex, itemIndex: &itemIndex, count: count) {
                    return ret
                }
            }
        }
        return false
    }

    private func canMove(fromIndex: Int, toIndex: Int, itemIndex: inout Int, count: Int) -> Bool? {
        if fromIndex >= itemIndex && fromIndex < itemIndex + count {
            return toIndex >= itemIndex && toIndex < itemIndex + count
        } else {
            itemIndex += count
            return nil
        }
    }

    private enum Content {
        case items(Int, Int, ((Int) -> AnyHashable?)?, ((IndexSet, Int) -> Void)?)
        case objectItems(RandomAccessCollection<Any>, (Any) -> AnyHashable?, ((IndexSet, Int) -> Void)?)
        case objectBindingItems(Binding<RandomAccessCollection<Any>>, (Any) -> AnyHashable?, ((IndexSet, Int) -> Void)?)
        case sectionHeader(Int)
        case sectionFooter(Int)
    }

    // This collector owns its storage exclusively. A Swift value array would copy the growing
    // buffer on each property mutation after a read, making section construction quadratic.
    private let content: kotlin.collections.MutableList<Content> = mutableListOf()

    /// The most recently collected range or section chrome.
    private var lastContent: Content? {
        return content.lastOrNull()
    }
}

#endif
#endif
