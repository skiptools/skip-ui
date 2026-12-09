// Copyright 2026 Skip
import XCTest
import SwiftUI

#if SKIP
// MARK: - Lazy Item Collector Tests
final class LazyItemCollectorTests: XCTestCase {

    func testGroupedOffsetsAndIdentitiesIncludeSectionChrome() {
        // Arrange
        let fixture = CollectorFixture()
        fixture.initialize()

        // Act
        for section in 0..<500 {
            _ = fixture.collector.sectionHeader(listOf(), section, nil)
            fixture.collector.indexedItems(
                0..<3,
                { index in section * 10 + (index as! Int) },
                nil,
                nil,
                nil,
                0,
                { _, _ in EmptyView() }
            )
            _ = fixture.collector.sectionFooter(listOf())
        }

        // Assert
        XCTAssertEqual(fixture.collector.count, 3_500)
        XCTAssertEqual(fixture.offsets.count, 500)
        XCTAssertEqual(fixture.offsets.first, 2)
        XCTAssertEqual(fixture.offsets.last, 3_495)
        XCTAssertEqual(fixture.collector.index(for: 4_992), 3_498)
        XCTAssertEqual(fixture.collector.id(for: 3_498) as? Int, 4_992)
        XCTAssertNil(fixture.collector.id(for: 3_499))
    }

    func testSectionCornersFollowFirstAndLastRowsInEachSection() {
        // Arrange
        let fixture = CollectorFixture()
        fixture.initialize()

        // Act
        _ = fixture.collector.sectionHeader(listOf(), "first", nil)
        fixture.collector.indexedItems(0..<3, nil, nil, nil, nil, 0, { _, _ in EmptyView() })
        _ = fixture.collector.sectionFooter(listOf())
        _ = fixture.collector.sectionHeader(listOf(), "second", nil)
        fixture.collector.indexedItems(0..<1, nil, nil, nil, nil, 0, { _, _ in EmptyView() })
        _ = fixture.collector.sectionFooter(listOf())

        // Assert
        XCTAssertTrue(fixture.collector.isFirstInSection(3))
        XCTAssertFalse(fixture.collector.isLastInSection(3))
        XCTAssertFalse(fixture.collector.isFirstInSection(4))
        XCTAssertFalse(fixture.collector.isLastInSection(4))
        XCTAssertFalse(fixture.collector.isFirstInSection(5))
        XCTAssertTrue(fixture.collector.isLastInSection(5))
        XCTAssertTrue(fixture.collector.isFirstInSection(10))
        XCTAssertTrue(fixture.collector.isLastInSection(10))
        XCTAssertFalse(fixture.collector.isFirstInSection(8))
        XCTAssertFalse(fixture.collector.isLastInSection(9))
    }

    func testConditionalEmptyRowsTransferCornersToRemainingVisibleRow() {
        // Arrange
        let fixture = CollectorFixture()
        fixture.initialize()
        _ = fixture.collector.sectionHeader(listOf(), "section", nil)
        fixture.collector.indexedItems(0..<5, nil, nil, nil, nil, 0, { _, _ in EmptyView() })
        _ = fixture.collector.sectionFooter(listOf())

        // Act
        for index in [3, 4, 6, 7] {
            fixture.collector.recordEmptyItem(index, isEmpty: true)
        }

        // Assert
        XCTAssertTrue(fixture.collector.isFirstInSection(5))
        XCTAssertTrue(fixture.collector.isLastInSection(5))

        // Act
        fixture.collector.recordEmptyItem(4, isEmpty: false)
        fixture.collector.recordEmptyItem(6, isEmpty: false)

        // Assert
        XCTAssertTrue(fixture.collector.isFirstInSection(4))
        XCTAssertFalse(fixture.collector.isFirstInSection(5))
        XCTAssertFalse(fixture.collector.isLastInSection(5))
        XCTAssertTrue(fixture.collector.isLastInSection(6))
    }

    func testLayoutChangeDiscardsPreviousEmptyRowPositions() {
        // Arrange
        let fixture = CollectorFixture()
        fixture.initialize()
        _ = fixture.collector.sectionHeader(listOf(), "section", nil)
        fixture.collector.indexedItems(0..<3, nil, nil, nil, nil, 0, { _, _ in EmptyView() })
        _ = fixture.collector.sectionFooter(listOf())
        fixture.collector.recordEmptyItem(3, isEmpty: true)
        fixture.collector.recordEmptyItem(5, isEmpty: true)
        XCTAssertTrue(fixture.collector.isFirstInSection(4))
        XCTAssertTrue(fixture.collector.isLastInSection(4))

        // Act
        fixture.collector.resetEmptyItems()

        // Assert
        XCTAssertTrue(fixture.collector.isFirstInSection(3))
        XCTAssertFalse(fixture.collector.isFirstInSection(4))
        XCTAssertFalse(fixture.collector.isLastInSection(4))
        XCTAssertTrue(fixture.collector.isLastInSection(5))
    }

    func testDeletingRowsRecomputesSectionBoundaries() {
        // Arrange
        let fixture = CollectorFixture()
        fixture.initialize()
        _ = fixture.collector.sectionHeader(listOf(), "section", nil)
        fixture.collector.indexedItems(0..<3, nil, nil, nil, nil, 0, { _, _ in EmptyView() })
        _ = fixture.collector.sectionFooter(listOf())
        XCTAssertTrue(fixture.collector.isLastInSection(5))

        // Act
        fixture.initialize()
        _ = fixture.collector.sectionHeader(listOf(), "section", nil)
        fixture.collector.indexedItems(0..<1, nil, nil, nil, nil, 0, { _, _ in EmptyView() })
        _ = fixture.collector.sectionFooter(listOf())

        // Assert
        XCTAssertTrue(fixture.collector.isFirstInSection(3))
        XCTAssertTrue(fixture.collector.isLastInSection(3))
        XCTAssertFalse(fixture.collector.isLastInSection(5))
    }

    func testReinitializingResetsCollectedCount() {
        // Arrange
        let fixture = CollectorFixture()

        // Act
        fixture.initialize()
        fixture.collector.item(EmptyView(), 0)

        let initialCount = fixture.collector.count
        fixture.initialize()
        let resetCount = fixture.collector.count

        fixture.collector.indexedItems(0..<4, nil, nil, nil, nil, 0, { _, _ in EmptyView() })

        // Assert
        XCTAssertEqual(initialCount, 1)
        XCTAssertEqual(resetCount, 0)
        XCTAssertEqual(fixture.collector.count, 4)
        XCTAssertEqual(fixture.offsets.last, 0)
    }

    func testBindingRangesRetainLiveOffsets() {
        // Arrange
        let fixture = CollectorFixture()
        fixture.initialize()
        var values: any RandomAccessCollection<Any> = [1, 2]
        let binding = Binding<any RandomAccessCollection<Any>>(
            get: { values },
            set: { values = $0 }
        )

        // Act
        fixture.collector.objectBindingItems(
            binding,
            { $0 as? Int },
            nil,
            EditActions(rawValue: 0),
            nil,
            nil,
            0,
            { _, _, _ in EmptyView() }
        )

        let initialCount = fixture.collector.count
        values = [1, 2, 3, 4]
        fixture.collector.indexedItems(0..<1, nil, nil, nil, nil, 0, { _, _ in EmptyView() })

        // Assert
        XCTAssertEqual(initialCount, 2)
        XCTAssertEqual(fixture.offsets.last, 4)
        XCTAssertEqual(fixture.collector.count, 5)
    }

    func testMixedRangesPreserveMoveBoundariesAndOffsets() {
        // Arrange
        let fixture = CollectorFixture()
        fixture.initialize()
        var movedFrom: Int? = nil
        var movedTo: Int? = nil

        // Act
        _ = fixture.collector.sectionHeader(listOf(), "first", nil)
        fixture.collector.indexedItems(
            10..<13,
            { $0 as? Int },
            nil,
            nil,
            { indexes, destination in
                movedFrom = indexes.first
                movedTo = destination
            },
            0,
            { _, _ in EmptyView() }
        )
        _ = fixture.collector.sectionFooter(listOf())
        fixture.collector.objectItems(["a", "b"], { $0 as? String }, nil, nil, nil, 0, { _, _ in EmptyView() })

        let count = fixture.collector.count
        let objectIndex = fixture.collector.index(for: "a")
        let objectIdentity = fixture.collector.id(for: 11) as? String
        let canMoveWithinSection = fixture.collector.canMove(from: 3, to: 5)
        let canMoveAcrossSections = fixture.collector.canMove(from: 3, to: 10)
        let canMoveToHeader = fixture.collector.canMove(from: 3, to: 2)
        fixture.collector.move(from: 3, to: 5, trigger: { _ in })
        let remappedFirst = fixture.collector.remapIndex(0, from: 2)
        let remappedLast = fixture.collector.remapIndex(2, from: 2)
        fixture.collector.commitMove()

        // Assert
        XCTAssertEqual(count, 11)
        XCTAssertEqual(objectIndex, 10)
        XCTAssertEqual(objectIdentity, "b")
        XCTAssertTrue(canMoveWithinSection)
        XCTAssertFalse(canMoveAcrossSections)
        XCTAssertFalse(canMoveToHeader)
        XCTAssertEqual(remappedFirst, 1)
        XCTAssertEqual(remappedLast, 0)
        XCTAssertEqual(movedFrom, 0)
        XCTAssertEqual(movedTo, 3)
        XCTAssertFalse(fixture.collector.hasActiveMove)
    }

    func testIndexLandsOnHeaderForSectionsFirstItemOnly() {
        // Arrange
        let fixture = CollectorFixture()
        fixture.initialize()

        // Act
        fixture.collector.objectItems(["a"], { $0 as? String }, nil, nil, nil, 0, { _, _ in EmptyView() })
        _ = fixture.collector.sectionHeader(listOf(), "first", nil)
        fixture.collector.indexedItems(10..<13, { $0 as? Int }, nil, nil, nil, 0, { _, _ in EmptyView() })
        _ = fixture.collector.sectionFooter(listOf())

        // Assert
        XCTAssertEqual(fixture.collector.index(for: "a", landsOnHeader: true), 1)
        XCTAssertEqual(fixture.collector.index(for: 10, landsOnHeader: true), 4)
        XCTAssertEqual(fixture.collector.index(for: 11, landsOnHeader: true), 7)
        XCTAssertEqual(fixture.collector.index(for: 10), 6)
    }

    func testBindingShrinkAndReinitializePreserveLiveIdentityLookup() {
        // Arrange
        let fixture = CollectorFixture()
        fixture.initialize()
        var values: any RandomAccessCollection<Any> = [1, 2, 3]
        let binding = Binding<any RandomAccessCollection<Any>>(get: { values }, set: { values = $0 })
        fixture.collector.objectBindingItems(
            binding, { $0 as? Int }, nil, EditActions(rawValue: 0), nil, nil, 0,
            { _, _, _ in EmptyView() }
        )

        // Act
        values = [3]

        let shrunkCount = fixture.collector.count
        let remainingIndex = fixture.collector.index(for: 3)
        let remainingIdentity = fixture.collector.id(for: 1) as? Int
        let removedIndex = fixture.collector.index(for: 2)

        fixture.initialize()
        fixture.collector.indexedItems(0..<2, nil, nil, nil, nil, 0, { _, _ in EmptyView() })
        values = []

        // Assert
        XCTAssertEqual(shrunkCount, 1)
        XCTAssertEqual(remainingIndex, 1)
        XCTAssertEqual(remainingIdentity, 3)
        XCTAssertNil(removedIndex)
        XCTAssertEqual(fixture.collector.count, 2)
    }
}

// MARK: - Lazy Item Key Tests
extension LazyItemCollectorTests {

    func testRepeatedIDsWithinBlockGetDistinctKeys() {
        // Arrange
        let fixture = CollectorFixture()
        fixture.initialize()

        // Act
        fixture.objects(["a", "b", "a", "a"], block: "block")
        let keys = fixture.keys(ofBlock: 0)

        // Assert
        XCTAssertEqual(keys, ["foreach:block#0|a#0", "foreach:block#0|b#0", "foreach:block#0|a#1", "foreach:block#0|a#2"])
    }

    func testSameIDsInSeparateBlocksGetDistinctKeys() {
        // Arrange
        let fixture = CollectorFixture()
        fixture.initialize()

        // Act
        _ = fixture.collector.sectionHeader(listOf(), "first-section", nil)
        fixture.objects(["daily", "weekly"], block: "first-block")
        fixture.objects(["daily"], block: "second-block")
        _ = fixture.collector.sectionFooter(listOf())
        _ = fixture.collector.sectionHeader(listOf(), "second-section", nil)
        fixture.objects(["daily", "weekly"], block: "third-block")
        _ = fixture.collector.sectionFooter(listOf())
        let keys = fixture.allKeys()

        // Assert
        XCTAssertEqual(keys.count, 5)
        XCTAssertEqual(Set(keys).count, 5)
    }

    func testBlockCollectedTwiceKeepsKeysUnique() {
        // Arrange
        let fixture = CollectorFixture()
        fixture.initialize()

        // Act
        fixture.objects(["a", "b"], block: "shared")
        fixture.objects(["a", "b"], block: "shared")
        let first = fixture.keys(ofBlock: 0)
        let second = fixture.keys(ofBlock: 1)

        // Assert
        XCTAssertEqual(first, ["foreach:shared#0|a#0", "foreach:shared#0|b#0"])
        XCTAssertEqual(second, ["foreach:shared#1|a#0", "foreach:shared#1|b#0"])
    }

    func testLiteralIDsCannotForgeGeneratedSuffixes() {
        // Arrange
        let fixture = CollectorFixture()
        fixture.initialize()
        let ids: [Any] = ["a", "a#1", "a", "a|x#0", "a%23", "a#", "%"]

        // Act
        fixture.objects(ids, block: "block#0|x")
        let keys = fixture.keys(ofBlock: 0)

        // Assert
        XCTAssertEqual(Set(keys).count, ids.count)
        XCTAssertEqual(keys[1], "foreach:block%230%7Cx#0|a%231#0")
        XCTAssertEqual(keys[2], "foreach:block%230%7Cx#0|a#1")
        XCTAssertEqual(keys[4], "foreach:block%230%7Cx#0|a%2523#0")
    }

    func testKeysOfABlockKnownToRepeatDoNotDependOnEvaluationOrder() {
        // Arrange: an earlier pass found that the block repeats IDs
        let ids = ["x", "y", "x", "z", "x", "y"]
        let repeats = LazyItemKeyRepeats()
        let inOrder = LazyItemKeys(prefix: "block", identity: { ids[$0] }, repeats: repeats)
        let expected = (0..<ids.count).map { inOrder.key(at: $0) }
        let outOfOrder = LazyItemKeys(prefix: "block", identity: { ids[$0] }, repeats: repeats)

        // Act
        let lastFirst = outOfOrder.key(at: 5)
        let middle = outOfOrder.key(at: 2)
        let repeated = (0..<3).map { _ in outOfOrder.key(at: 4) }
        var actual: [String] = []
        for position in stride(from: ids.count - 1, through: 0, by: -1) {
            actual.insert(outOfOrder.key(at: position), at: 0)
        }

        // Assert
        XCTAssertTrue(repeats.found)
        XCTAssertEqual(lastFirst, expected[5])
        XCTAssertEqual(middle, expected[2])
        XCTAssertEqual(repeated, [expected[4], expected[4], expected[4]])
        XCTAssertEqual(actual, expected)
        XCTAssertEqual(expected, ["block|x#0", "block|y#0", "block|x#1", "block|z#0", "block|x#2", "block|y#1"])
    }

    func testBlockOfUniqueIDsReadsOnlyTheIDsAskedFor() {
        // Arrange
        var readPositions: [Int] = []
        let keys = LazyItemKeys(prefix: "block", identity: {
            readPositions.append($0)
            return "row-\($0)"
        })

        // Act
        let far = keys.key(at: 5000)
        let near = keys.key(at: 4999)
        let again = keys.key(at: 5000)

        // Assert
        XCTAssertEqual(far, "block|row-5000#0")
        XCTAssertEqual(near, "block|row-4999#0")
        XCTAssertEqual(again, far)
        XCTAssertEqual(readPositions, [5000, 4999])
    }

    func testRepeatFoundOutOfOrderKeepsKeysUniqueWithinThePass() {
        // Arrange
        let ids = ["x", "y", "x", "z", "x"]
        let repeats = LazyItemKeyRepeats()
        let findingPass = LazyItemKeys(prefix: "block", identity: { ids[$0] }, repeats: repeats)

        // Act: the last "x" is asked for before the earlier ones
        let last = findingPass.key(at: 4)
        let wasFoundBeforeRepeat = repeats.found
        let first = findingPass.key(at: 0)
        let middle = findingPass.key(at: 2)
        let lastAgain = findingPass.key(at: 4)
        let nextPass = LazyItemKeys(prefix: "block", identity: { ids[$0] }, repeats: repeats)
        let counted = [nextPass.key(at: 4), nextPass.key(at: 0), nextPass.key(at: 2)]

        // Assert
        XCTAssertFalse(wasFoundBeforeRepeat)
        XCTAssertTrue(repeats.found)
        XCTAssertEqual(last, "block|x#0")
        XCTAssertEqual(lastAgain, last)
        XCTAssertEqual(Set([last, first, middle]).count, 3)
        XCTAssertEqual(counted, ["block|x#2", "block|x#0", "block|x#1"])
    }

    func testCollectorRemembersThatABlockRepeatsIDs() {
        // Arrange
        let fixture = CollectorFixture()
        let collect = {
            fixture.initialize()
            fixture.objects(["a", "b", "a"], block: "block")
        }

        // Act: the first pass finds the repeat, so the next counts from its first key on
        collect()
        let found = fixture.keys(ofBlock: 0)
        collect()
        let lastFirst = fixture.blocks[0].keys?.key(at: 2)

        // Assert
        XCTAssertEqual(found, ["foreach:block#0|a#0", "foreach:block#0|b#0", "foreach:block#0|a#1"])
        XCTAssertEqual(lastFirst, found[2])
    }

    func testKeysSurviveConditionalSectionInsertionAndRemoval() {
        // Arrange
        let fixture = CollectorFixture()
        let collectLaterSection = {
            _ = fixture.collector.sectionHeader(listOf(), "later-section", nil)
            fixture.objects(["a", "b"], block: "later-block")
            _ = fixture.collector.sectionFooter(listOf())
        }

        // Act
        fixture.initialize()
        collectLaterSection()
        let before = fixture.allKeys()
        let beforeSection = fixture.headerKeys

        fixture.initialize()
        _ = fixture.collector.sectionHeader(listOf(), "inserted-section", nil)
        fixture.objects(["a", "b"], block: "inserted-block")
        _ = fixture.collector.sectionFooter(listOf())
        collectLaterSection()
        let inserted = fixture.keys(ofBlock: 1)
        let insertedSections = fixture.headerKeys

        fixture.initialize()
        collectLaterSection()
        let removed = fixture.allKeys()

        // Assert
        XCTAssertEqual(inserted, before)
        XCTAssertEqual(removed, before)
        XCTAssertEqual(insertedSections[1], beforeSection[0])
        XCTAssertEqual(Set(fixture.allKeys() + fixture.headerKeys).count, 3)
    }

    func testKeysFollowBlocksWhenSectionsReorder() {
        // Arrange
        let fixture = CollectorFixture()
        let collect: (String) -> Void = { name in
            _ = fixture.collector.sectionHeader(listOf(), "\(name)-section", nil)
            fixture.objects(["shared"], block: "\(name)-block")
            _ = fixture.collector.sectionFooter(listOf())
        }

        // Act
        fixture.initialize()
        collect("first")
        collect("second")
        let before = fixture.allKeys()
        let beforeSections = fixture.headerKeys

        fixture.initialize()
        collect("second")
        collect("first")
        let after = fixture.allKeys()
        let afterSections = fixture.headerKeys

        // Assert
        XCTAssertEqual(after, [before[1], before[0]])
        XCTAssertEqual(afterSections, [beforeSections[1], beforeSections[0]])
    }

    func testRepeatedSectionIdentitiesGetDistinctKeys() {
        // Arrange
        let fixture = CollectorFixture()
        fixture.initialize()

        // Act: one ForEach element yields two sections that carry the element's tag
        _ = fixture.collector.sectionHeader(listOf(), "fruit", nil)
        fixture.objects(["item"], block: nil)
        _ = fixture.collector.sectionFooter(listOf())
        _ = fixture.collector.sectionHeader(listOf(), "fruit", nil)
        fixture.objects(["item"], block: nil)
        _ = fixture.collector.sectionFooter(listOf())

        // Assert
        XCTAssertEqual(fixture.headerKeys, ["id-fruit#0", "id-fruit#1"])
        XCTAssertEqual(fixture.footerKeys, fixture.headerKeys)
        XCTAssertEqual(Set(fixture.allKeys()).count, 2)
    }

    func testImplicitSectionsGetDistinctKeys() {
        // Arrange
        let fixture = CollectorFixture()
        fixture.initialize()

        // Act: loose rows before the first section and after a section get implicit section chrome
        fixture.objects(["a"], block: "leading")
        _ = fixture.collector.sectionHeader(listOf(), nil, nil)
        fixture.objects(["a"], block: "middle")
        _ = fixture.collector.sectionFooter(listOf())
        fixture.objects(["a"], block: "trailing")
        _ = fixture.collector.sectionFooter(listOf())

        // Assert
        let sectionKeys = fixture.headerKeys + fixture.footerKeys
        XCTAssertEqual(fixture.headerKeys.count, 2)
        XCTAssertEqual(fixture.footerKeys.count, 3)
        XCTAssertEqual(Set(sectionKeys).count, 3)
        XCTAssertEqual(Array(fixture.footerKeys.suffix(2)), fixture.headerKeys)
    }

    func testNestedSectionSplitsItsParentIntoKeyedRuns() {
        // Arrange
        let fixture = CollectorFixture()
        fixture.initialize()

        // Act
        fixture.beginSection("outer")
        fixture.objects(["a"], block: nil)
        fixture.beginSection("inner")
        fixture.objects(["a"], block: nil)
        fixture.endSection()
        fixture.objects(["a"], block: nil)
        fixture.endSection()

        // Assert: the parent's rows before and after the nested section each get a header and a footer that share a key
        XCTAssertEqual(fixture.headerKeys, ["id-outer#0", "id-inner#0", "id-outer#0+1"])
        XCTAssertEqual(fixture.footerKeys, fixture.headerKeys)
        XCTAssertEqual(Set(fixture.allKeys()).count, 3)
    }

    func testParentFooterAfterNestedFooterHasItsOwnKey() {
        // Arrange
        let fixture = CollectorFixture()
        fixture.initialize()

        // Act
        fixture.beginSection("outer")
        fixture.beginSection("first")
        fixture.objects(["a"], block: nil)
        fixture.endSection()
        fixture.beginSection("second")
        fixture.objects(["a"], block: nil)
        fixture.endSection()
        fixture.endSection()

        // Assert
        XCTAssertEqual(fixture.headerKeys, ["id-outer#0", "id-first#0", "id-second#0"])
        XCTAssertEqual(fixture.footerKeys, ["id-outer#0", "id-first#0", "id-second#0", "id-outer#0+1"])
    }

    func testNestingLeavesLaterSectionKeysInPlace() {
        // Arrange
        let fixture = CollectorFixture()
        let collectLater = {
            _ = fixture.collector.sectionHeader(listOf(), nil, nil)
            fixture.objects(["a"], block: nil)
            _ = fixture.collector.sectionFooter(listOf())
            fixture.objects(["a"], block: nil)
            _ = fixture.collector.sectionFooter(listOf())
        }

        // Act
        fixture.initialize()
        fixture.beginSection("outer")
        fixture.objects(["a"], block: nil)
        fixture.endSection()
        collectLater()
        let flatHeaders = Array(fixture.headerKeys.suffix(2))
        let flatFooters = Array(fixture.footerKeys.suffix(2))
        let flatRows = Array(fixture.allKeys().suffix(2))

        fixture.initialize()
        fixture.beginSection("outer")
        fixture.beginSection("inner")
        fixture.objects(["a"], block: nil)
        fixture.endSection()
        fixture.objects(["a"], block: nil)
        fixture.endSection()
        collectLater()

        // Assert: sections without an identity, and the rows in them, keep their keys when an earlier section gains a nested one
        XCTAssertEqual(Array(fixture.headerKeys.suffix(2)), flatHeaders)
        XCTAssertEqual(Array(fixture.footerKeys.suffix(2)), flatFooters)
        XCTAssertEqual(Array(fixture.allKeys().suffix(2)), flatRows)
        XCTAssertEqual(flatHeaders, ["index-0#0", "index-1#0"])
    }

    func testUnidentifiedBlocksAreKeyedByPositionWithinTheirSection() {
        // Arrange
        let fixture = CollectorFixture()
        let collectSecondSection = {
            _ = fixture.collector.sectionHeader(listOf(), "second", nil)
            fixture.objects(["a"], block: nil)
            _ = fixture.collector.sectionFooter(listOf())
        }

        // Act
        fixture.initialize()
        _ = fixture.collector.sectionHeader(listOf(), "first", nil)
        fixture.objects(["a"], block: nil)
        _ = fixture.collector.sectionFooter(listOf())
        collectSecondSection()
        let before = fixture.allKeys()

        fixture.initialize()
        _ = fixture.collector.sectionHeader(listOf(), "first", nil)
        fixture.objects(["a"], block: nil)
        fixture.objects(["a"], block: nil)
        _ = fixture.collector.sectionFooter(listOf())
        collectSecondSection()
        let after = fixture.allKeys()

        // Assert
        XCTAssertEqual(before.count, 2)
        XCTAssertEqual(Set(after).count, 3)
        XCTAssertEqual(after[0], before[0])
        XCTAssertEqual(after[2], before[1])
    }

    func testIndexedBlockWithoutIdentifierLeavesKeysToCompose() {
        // Arrange
        let fixture = CollectorFixture()
        fixture.initialize()

        // Act
        fixture.collector.indexedItems(0..<3, nil, "block", nil, nil, 0, { _, _ in EmptyView() })
        fixture.collector.indexedItems(0..<3, { $0 as? Int }, "block", nil, nil, 0, { _, _ in EmptyView() })

        // Assert
        XCTAssertNil(fixture.blocks[0].keys)
        XCTAssertEqual(fixture.keys(ofBlock: 1), ["foreach:block#0|0#0", "foreach:block#0|1#0", "foreach:block#0|2#0"])
    }

    func testScrollTargetsResolveThroughOriginalIDs() {
        // Arrange
        let fixture = CollectorFixture()
        fixture.initialize()

        // Act
        _ = fixture.collector.sectionHeader(listOf(), "first", nil)
        fixture.objects(["daily", "weekly"], block: "first-block")
        _ = fixture.collector.sectionFooter(listOf())
        _ = fixture.collector.sectionHeader(listOf(), "second", nil)
        fixture.objects(["daily", "target"], block: "second-block")
        _ = fixture.collector.sectionFooter(listOf())

        // Assert
        XCTAssertEqual(fixture.collector.index(for: "daily"), 3)
        XCTAssertEqual(fixture.collector.index(for: "target"), 10)
        XCTAssertEqual(fixture.collector.id(for: 9) as? String, "daily")
        XCTAssertNil(fixture.collector.index(for: fixture.keys(ofBlock: 1)[1]))
    }

    func testBindingBlockKeysFollowRowsAcrossMoveAndDelete() {
        // Arrange
        let fixture = CollectorFixture()
        var values: any RandomAccessCollection<Any> = ["a", "b", "a", "c"]
        let binding = Binding<any RandomAccessCollection<Any>>(get: { values }, set: { values = $0 })
        let collect = {
            fixture.initialize()
            fixture.collector.objectBindingItems(
                binding, { $0 as? String }, "block", EditActions(rawValue: 0), nil, nil, 0,
                { _, _, _ in EmptyView() }
            )
        }

        // Act
        collect()
        let before = fixture.keys(ofBlock: 0)
        values = ["c", "a", "b"]
        collect()
        let after = fixture.keys(ofBlock: 0)

        // Assert
        XCTAssertEqual(before, ["foreach:block#0|a#0", "foreach:block#0|b#0", "foreach:block#0|a#1", "foreach:block#0|c#0"])
        XCTAssertEqual(after, [before[3], before[0], before[1]])
    }
}

// MARK: - Helpers
private extension LazyItemCollectorTests {

    final class CollectorFixture {
        let collector = LazyItemCollector()
        var offsets: [Int] = []
        /// The blocks collected since the last `initialize()`, in list order.
        var blocks: [CollectedBlock] = []
        var headerKeys: [String] = []
        var footerKeys: [String] = []

        /// Initializes callbacks with two lazy slots for each section header and footer.
        func initialize() {
            offsets = []
            blocks = []
            headerKeys = []
            footerKeys = []
            collector.initialize(
                startItemIndex: 1,
                item: { _, _ in },
                indexedItems: { range, keys, offset, _, _, _, _ in
                    self.offsets.append(offset)
                    self.blocks.append(CollectedBlock(keys: keys, count: range.endExclusive - range.start))
                },
                objectItems: { objects, keys, offset, _, _, _, _ in
                    self.offsets.append(offset)
                    self.blocks.append(CollectedBlock(keys: keys, count: objects.count))
                },
                objectBindingItems: { binding, keys, offset, _, _, _, _, _ in
                    self.offsets.append(offset)
                    self.blocks.append(CollectedBlock(keys: keys, count: binding.wrappedValue.count))
                },
                sectionHeader: { _, key, _ in
                    self.headerKeys.append(key)
                    return 2
                },
                sectionFooter: { _, key, _ in
                    self.footerKeys.append(key)
                    return 2
                }
            )
        }

        /// Enters a `Section` as `LazySectionHeader` does.
        func beginSection(_ identity: String) {
            _ = collector.sectionHeader(listOf(), identity, nil)
            collector.beginSection(isExpanded: nil)
        }

        /// Leaves a `Section` as `LazySectionFooter` does.
        func endSection() {
            _ = collector.sectionFooter(listOf())
            collector.endSection()
        }

        /// Collects one block of string-identified objects.
        func objects(_ ids: [Any], block: String?) {
            collector.objectItems(ids, { $0 as? String }, block, nil, nil, 0, { _, _ in EmptyView() })
        }

        /// The keys of one collected block, in data order.
        func keys(ofBlock index: Int) -> [String] {
            let block = blocks[index]
            guard let keys = block.keys else {
                return []
            }
            return (0..<block.count).map { keys.key(at: $0) }
        }

        /// Every key the collected blocks produce, in list order.
        func allKeys() -> [String] {
            return blocks.indices.flatMap { keys(ofBlock: $0) }
        }
    }

    struct CollectedBlock {
        let keys: LazyItemKeys?
        let count: Int
    }
}
#endif
