// Copyright 2023–2026 Skip
import SwiftUI
import XCTest
import OSLog
import Foundation
#if SKIP
import android.graphics.BitmapFactory
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.material3.Icon
import androidx.compose.ui.graphics.asImageBitmap
import androidx.compose.ui.graphics.painter.BitmapPainter
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.compose.ui.graphics.vector.rememberVectorPainter
import androidx.compose.ui.layout.ContentScale
import androidx.compose.ui.res.vectorResource
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.ColorFilter
#endif

final class ImageTests: XCSnapshotTestCase {

    func img(systemName: String) throws -> some View {
        Image(systemName: systemName)
            .background(Color.black)
            .foregroundStyle(Color.white)
            .frame(width: 16.0, height: 16.0)
    }

    // This renders different in macOS 15 and macOS 14
    func XXXtestSystemImageStar() throws {
        let macOSStar: String
        if #available(macOS 14, *) {
            macOSStar = """
            . . . . . . . . . . . . . . . .
            . . . . . . .     . . . . . . .
            . . . . . . .       . . . . . .
            . . . . . .         . . . . . .
            . . . . . .         . . . . . .
            .
            .
            .                             .
            . .                         . .
            . . . .                 . . . .
            . . . .                 . . . .
            . . . .                   . . .
            . . .                     . . .
            . . .         . .         . . .
            . . .       . . . . .     . . .
            . . . . . . . . . . . . . . . .
            """
        } else {
            macOSStar = """
            . . . . . . . . . . . . . . . .
            . . . . . . . . . . . . . . . .
            . . . . . . . .   . . . . . . .
            . . . . . . .     . . . . . . .
            . . . . . . .     . . . . . . .
            . . . . . . .     . . . . . . .
            . .     . .         . .     . .
            . .                         . .
            . . . .                   . . .
            . . . . .             . . . . .
            . . . . .             . . . . .
            . . . . .             . . . . .
            . . . .       . .       . . . .
            . . . .     . . . . .   . . . .
            . . . . . . . . . . . . . . . .
            . . . . . . . . . . . . . . . .
            """
        }
        XCTAssertEqual(try pixmap(brightness: 0.9, content: img(systemName: "star.fill")), plaf("""
        . . . . . . .       . . . . . .
        . . . . . .         . . . . . .
        . . . . . .           . . . . .
        . . . . . .           . . . . .
        . . . . .             . . . . .



        .
        . .                         . .
        . . .                     . . .
        . . .                       . .
        . . .                       . .
        . .                         . .
        . .           . .             .
        . .         . . . .           .
        """, macos: macOSStar, android: """
        . . . . . . . . . . . . . . . .
        . . . . . . . . . . . . . . . .
        . . . . . . . . . . . . . . . .
        . . . . . . .     . . . . . . .
        . . . . . . .     . . . . . . .
        . . . . . . .     . . . . . . .
        . .                         . .
        . . .                     . . .
        . . . .                 . . . .
        . . . . .             . . . . .
        . . . . .             . . . . .
        . . . . .             . . . . .
        . . . .     . . . .     . . . .
        . . . . . . . . . . . . . . . .
        . . . . . . . . . . . . . . . .
        . . . . . . . . . . . . . . . .
        """, robolectric: """
        . . . . . . . . . . . . . . . .
        . . . . . . . . . . . . . . . .
        . . . . . . . . . . . . . . . .
        . . . . . . . . . . . . . . . .
        . . . . . . .     . . . . . . .
        . . . . . . .     . . . . . . .
        . .                         . .
        . . .                     . . .
        . . . . .             . . . . .
        . . . . .             . . . . .
        . . . . .             . . . . .
        . . . . .     . .     . . . . .
        . . . . .   . . . .   . . . . .
        . . . . . . . . . . . . . . . .
        . . . . . . . . . . . . . . . .
        . . . . . . . . . . . . . . . .
        """))
    }

    // Not yet working, probably because Coil's SubcomposeAsyncImage does not have the image loaded by the time the view is rendered
    func XXXtestCustomSystemSymbol() throws {
        // the dumbbell.fill.svg symbol template is included in Tests/Resources/Assets.xcassets
        let imageName = "dumbbell.fill"

        // when running in Skip, Image(systemName:) only loads from the Main bundle, which isn't the case for the test case bundle; so we need to load the image from the local bundle
        let sysImg = isJava ? Image(imageName, bundle: .module).resizable() : Image(systemName: imageName)

        let systemImage = sysImg
            .aspectRatio(contentMode: .fit)
            .background(Color.black)
            .foregroundStyle(Color.white)
            .frame(width: 16.0, height: 16.0)

        XCTAssertEqual(try pixmap(content: systemImage), """


        . . . . . . . . . . . . . . . .
        . . . . . . . . . . . . . . . .
        . . .     . . . . . .       . .
                  . . . . . .
                  . . . . . .
                  .         .
                  .         .
                  . .       .
                  . . . . . .
        . . .     . . . . . .       . .
        . . .     . . . . . .     . . .
        . . . . . . . . . . . . . . . .


        """)
    }

    // Symbol templates with Baseline/Capline guides keep their designed size relative to the font, like on Darwin,
    // instead of stretching the ink to the font size.
    func testSymbolTemplateSizedByCapHeight() throws {
        #if !SKIP
        throw XCTSkip("Symbol templates are only parsed on Android")
        #else
        let svg = """
        <svg xmlns="http://www.w3.org/2000/svg"><g id="Guides">
        <line id="Baseline-S" x1="263" x2="3036" y1="696" y2="696"/><line id="Capline-S" x1="263" x2="3036" y1="625.541" y2="625.541"/>
        <line id="Baseline-M" x1="263" x2="3036" y1="1126" y2="1126"/><line id="Capline-M" x1="263" x2="3036" y1="1055.54" y2="1055.54"/>
        </g></svg>
        """
        let document = javax.xml.parsers.DocumentBuilderFactory.newInstance().newDocumentBuilder().parse(java.io.ByteArrayInputStream(svg.toByteArray()))
        let capHeights = symbolCapHeights(document)
        XCTAssertEqual(Double(capHeights["S"] ?? Float(0.0)), 70.459, accuracy: 0.01)
        XCTAssertEqual(Double(capHeights["M"] ?? Float(0.0)), 70.46, accuracy: 0.01)
        XCTAssertNil(capHeights["L"])

        // xmark at the medium scale has 77.4 units of ink in a 100-unit em, so it renders at 0.774 em as on Darwin
        let medium = symbolViewport(width: Float(77.43), height: Float(77.42), capHeight: capHeights["M"], scale: "M")
        XCTAssertEqual(Double(Float(77.43) / medium.span * medium.sizeRatio), 0.774, accuracy: 0.002)
        // a small variant is shown at the medium scale, 1.276 times larger
        let small = symbolViewport(width: Float(50.0), height: Float(50.0), capHeight: capHeights["S"], scale: "S")
        XCTAssertEqual(Double(Float(50.0) / small.span * small.sizeRatio), 0.638, accuracy: 0.002)
        // ink wider than an em widens the viewport and the rendered size instead of being clipped
        let wide = symbolViewport(width: Float(124.0), height: Float(114.0), capHeight: capHeights["M"], scale: "M")
        XCTAssertEqual(Double(wide.span), 124.0, accuracy: 0.01)
        XCTAssertEqual(Double(wide.sizeRatio), 1.24, accuracy: 0.002)
        // without guides the ink fills the font size, as before
        let unguided = symbolViewport(width: Float(124.0), height: Float(62.0), capHeight: nil, scale: "S")
        XCTAssertEqual(Double(unguided.span), 124.0, accuracy: 0.01)
        XCTAssertEqual(Double(unguided.sizeRatio), 1.0, accuracy: 0.0001)
        #endif
    }

    func testRenderPNGImageData() throws {
        func save(_ base64EncodedImage: String) throws -> URL {
            let uri = URL(fileURLWithPath: NSTemporaryDirectory() + "/testRenderImageData-\(UUID().uuidString).png")
            try Data(base64Encoded: base64EncodedImage)?.write(to: uri)
            return uri
        }

        #if canImport(AppKit)
        func image(_ base64EncodedImage: String) throws -> Image {
            let uri = try save(base64EncodedImage)
            defer { try? FileManager.default.removeItem(at: uri) }
            #if canImport(UIKit)
            typealias Img = UIImage
            #else
            typealias Img = NSImage
            #endif

            guard let img = Img(contentsOf: uri) else {
                throw CocoaError(.fileReadCorruptFile)
            }
            return Image(nsImage: img)
        }

        // a 5x5 red "dot" from https://en.wikipedia.org/wiki/Data_URI_scheme
        XCTAssertEqual(try render(view: image("iVBORw0KGgoAAAANSUhEUgAAAAUAAAAFCAYAAACNbyblAAAAHElEQVQI12P4//8/w38GIAXDIBKE0DHxgljNBAAO9TXL0Y4OHwAAAABJRU5ErkJggg==")).pixmap,
        plaf("""
        FFFFFF FF0000 FF0000 FF0000 FFFFFF
        FF0000 FF0000 FF0000 FF0000 FF0000
        FF0000 FF0000 FF0000 FF0000 FF0000
        FF0000 FF0000 FF0000 FF0000 FF0000
        FFFFFF FF0000 FF0000 FF0000 FFFFFF
        """))
        #endif
    }


    /// 40×10: red, then blue.
    func overflowingImage() throws -> Image {
        try image(base64: "iVBORw0KGgoAAAANSUhEUgAAACgAAAAKCAIAAABJ+IsHAAAAH0lEQVR42mP8z0A+YGQgXzcTwwCBUYtHLR61eOhbDABjzgITKpYiaAAAAABJRU5ErkJggg==")
    }

    /// 10×40: red above blue.
    func tallOverflowingImage() throws -> Image {
        try image(base64: "iVBORw0KGgoAAAANSUhEUgAAAAoAAAAoCAIAAABINPzXAAAAIElEQVR42mP8z4APMDGMSo9KU0makYHh/2iwjErTQxoA/VUCTcRIE2YAAAAASUVORK5CYII=")
    }

    func image(base64: String) throws -> Image {
        let data = try XCTUnwrap(Data(base64Encoded: base64))
        #if SKIP
        // Except under Robolectric, `UIImage(data:)` makes a hardware bitmap, which `render` can't draw
        let bytes = data.kotlin(nocopy: true)
        let bitmap = try XCTUnwrap(BitmapFactory.decodeByteArray(bytes, 0, bytes.size))
        return Image(painter: BitmapPainter(bitmap.asImageBitmap()), scale: 1.0)
        #elseif canImport(UIKit)
        return Image(uiImage: try XCTUnwrap(UIImage(data: data)))
        #else
        return Image(nsImage: try XCTUnwrap(NSImage(data: data)))
        #endif
    }

    func renderFilled(alignment: Alignment) throws -> String {
        try sampledColors(overflowingImage().resizable().aspectRatio(contentMode: .fill).frame(width: 20.0, height: 10.0, alignment: alignment).clipped())
    }

    func sampledColors<V: View>(_ view: V) throws -> String {
        let rows = try render(view: view).pixmap.split(separator: "\n").map { $0.split(separator: " ") }
        let columnCount = rows[0].count
        return "\(rows[rows.count / 4][columnCount / 4]) \(rows[rows.count * 3 / 4][columnCount * 3 / 4])"
    }

    func testFilledImageOverflowLeadingAligned() throws {
        XCTAssertEqual(try renderFilled(alignment: .leading), "FF0000 FF0000")
    }

    func testFilledImageOverflowCenterAligned() throws {
        XCTAssertEqual(try renderFilled(alignment: .center), "FF0000 0000FF")
    }

    func testFilledImageOverflowTrailingAligned() throws {
        XCTAssertEqual(try renderFilled(alignment: .trailing), "0000FF 0000FF")
    }

    func testFilledImageOverflowTopAligned() throws {
        let view = try tallOverflowingImage().resizable().aspectRatio(contentMode: .fill).frame(width: 10.0, height: 20.0, alignment: .top).clipped()
        XCTAssertEqual(try sampledColors(view), "FF0000 FF0000")
    }

    func testFilledImageOverflowNearestFrameAligns() throws {
        let view = try overflowingImage().resizable().aspectRatio(contentMode: .fill).frame(width: 20.0, height: 10.0).frame(width: 20.0, height: 10.0, alignment: .leading).clipped()
        XCTAssertEqual(try sampledColors(view), "FF0000 0000FF")
    }

    func testFilledImageOverflowFrameAlignsOnlyItsAxes() throws {
        let view = try overflowingImage().resizable().aspectRatio(contentMode: .fill).frame(height: 10.0).frame(width: 20.0, alignment: .leading).clipped()
        XCTAssertEqual(try sampledColors(view), "FF0000 FF0000")
    }

    func testFilledImageOverflowInOverlayAlignedByOverlay() throws {
        let image = try overflowingImage()
        let view = Color.clear.frame(width: 20.0, height: 10.0).overlay { image.resizable().aspectRatio(contentMode: .fill) }.clipped().frame(width: 20.0, height: 10.0, alignment: .leading)
        XCTAssertEqual(try sampledColors(view), "FF0000 0000FF")
    }

    func renderFilled<V: View>(in container: (AnyView) -> V) throws -> String {
        let image = try overflowingImage().resizable().aspectRatio(contentMode: .fill).frame(height: 10.0)
        return try sampledColors(container(AnyView(image)).frame(width: 20.0, height: 10.0, alignment: .leading).clipped())
    }

    func testFilledImageOverflowInVStackAlignedByFrame() throws {
        XCTAssertEqual(try renderFilled { image in VStack(alignment: .trailing) { image } }, "FF0000 FF0000")
    }

    func testFilledImageOverflowInHStackAlignedByFrame() throws {
        XCTAssertEqual(try renderFilled { image in HStack { image } }, "FF0000 FF0000")
    }

    func testFilledImageOverflowInZStackAlignedByFrame() throws {
        XCTAssertEqual(try renderFilled { image in ZStack(alignment: .trailing) { image } }, "FF0000 FF0000")
    }

    func testFilledImageOverflowInScrollViewAlignedByFrame() throws {
        XCTAssertEqual(try renderFilled { image in ScrollView { image } }, "FF0000 FF0000")
    }

    func testFilledImageOverflowInButtonAlignedByFrame() throws {
        XCTAssertEqual(try renderFilled { image in Button(action: {}) { image }.buttonStyle(.plain) }, "FF0000 FF0000")
    }

    func testFilledImageOverflowInNavigationLinkAlignedByFrame() throws {
        #if !SKIP
        throw XCTSkip("macOS dims a link outside a navigation stack")
        #else
        XCTAssertEqual(try renderFilled { image in NavigationLink(destination: { EmptyView() }) { image }.buttonStyle(.plain) }, "FF0000 FF0000")
        #endif
    }

    func testFilledImageOverflowInGroupBoxAlignedByFrame() throws {
        let image = try overflowingImage()
        let view = GroupBox { image.resizable().aspectRatio(contentMode: .fill).frame(height: 100.0) }.frame(width: 100.0, height: 150.0, alignment: .leading).clipped()
        XCTAssertEqual(try sampledColors(view).suffix(6), "FF0000")
    }

    func testFilledImageOverflowUnderOverlayAlignedByFrame() throws {
        XCTAssertEqual(try renderFilled { image in image.overlay { Color.clear } }, "FF0000 FF0000")
    }

    func testFilledImageOverflowInUnlimitedFrameAlignedByOuterFrame() throws {
        XCTAssertEqual(try renderFilled { image in image.frame(maxWidth: .infinity, alignment: .trailing) }, "FF0000 FF0000")
    }

    func testFilledImageOverflowBelowMaximumNotAlignedByIt() throws {
        let view = try overflowingImage().resizable().aspectRatio(contentMode: .fill).frame(height: 10.0).frame(maxWidth: 600.0, alignment: .leading).frame(width: 20.0, height: 10.0).clipped()
        XCTAssertEqual(try sampledColors(view), "FF0000 0000FF")
    }

    func testFilledImageOverflowInFrameWithMinimumAlignedByIt() throws {
        XCTAssertEqual(try renderFilled { image in image.frame(minWidth: 0.0, maxWidth: .infinity, alignment: .trailing) }, "0000FF 0000FF")
    }

    func testFilledImageOverflowPositionedCentered() throws {
        XCTAssertEqual(try renderFilled { image in image.position(x: 10.0, y: 5.0) }, "FF0000 0000FF")
    }

    func testFilledImageOverflowInGeometryReaderAlignedTopLeading() throws {
        let image = try overflowingImage()
        let view = GeometryReader { _ in image.resizable().aspectRatio(contentMode: .fill) }.frame(width: 20.0, height: 10.0, alignment: .trailing).clipped()
        XCTAssertEqual(try sampledColors(view), "FF0000 FF0000")
    }

    #if SKIP // ImageRenderer doesn't draw these containers
    func testFilledImageOverflowInLazyVStackAlignedByStack() throws {
        XCTAssertEqual(try renderFilled { image in LazyVStack { image } }, "FF0000 0000FF")
    }

    func testFilledImageOverflowInTrailingLazyVStackAlignedByStack() throws {
        XCTAssertEqual(try renderFilled { image in LazyVStack(alignment: .trailing) { image } }, "0000FF 0000FF")
    }

    func testFilledImageOverflowInLazyVGridAlignedByCell() throws {
        XCTAssertEqual(try renderFilled { image in LazyVGrid(columns: [GridItem(.flexible(), alignment: .trailing)]) { image } }, "0000FF 0000FF")
    }

    func testFilledImageOverflowInLazyVGridHeaderAlignedByGrid() throws {
        XCTAssertEqual(try renderFilled { image in
            LazyVGrid(columns: [GridItem(.flexible(), alignment: .trailing)]) {
                Section { Color.green } header: { image }
            }
        }, "FF0000 0000FF")
    }

    func testFilledImageOverflowInPageCentered() throws {
        XCTAssertEqual(try renderFilled { image in TabView { image }.tabViewStyle(.page) }, "FF0000 0000FF")
    }

    func testFilledImageOverflowInListCentered() throws {
        let image = try overflowingImage()
        let list = List { image.resizable().aspectRatio(contentMode: .fill).frame(height: 100.0).listRowInsets(EdgeInsets()) }.listStyle(.plain)
        XCTAssertEqual(try sampledColors(list.frame(width: 100.0, height: 100.0, alignment: .leading).clipped()), "FF0000 0000FF")
    }

    func testFilledImageOverflowInNavigationStackCentered() throws {
        let image = try overflowingImage()
        let view = NavigationStack { image.resizable().aspectRatio(contentMode: .fill) }.frame(width: 100.0, height: 400.0, alignment: .leading).clipped()
        XCTAssertEqual(try sampledColors(view), "FF0000 0000FF")
    }
    #endif

    func testRenderVectorDrawableResource() {
        #if SKIP
        throw XCTSkip("Resources in res/ are no longer copied to the project, so SkipUITests/Skip/res/values/strings.xml and SkipUITests/Skip/res/drawable/battery_charging.xml are no longer being found")
        let ctx = ProcessInfo.processInfo.androidContext
        let resources = ctx.getResources()
        let pkg = ctx.getPackageName()
        let stringID = resources.getIdentifier("hello_message", "string", pkg)
        XCTAssertNotEqual(0, stringID, "bad resources ID for hello_message")
        let value = resources.getText(stringID)
        XCTAssertEqual("Hello, World", value, "unexpected resources value")

        let drawableID = resources.getIdentifier("battery_charging", "drawable", pkg)
        XCTAssertNotEqual(0, drawableID, "bad resources ID for battery_charging")

        XCTAssertEqual(try pixmap(content: ZStack {
            ComposeView { context in
                let tintColor = EnvironmentValues.shared._foregroundStyle?.asColor(opacity: 1.0, animationContext: context) ?? Color.primary.colorImpl()
                let imageVector = ImageVector.vectorResource(id: drawableID)
                let painter = rememberVectorPainter(imageVector)
                //Icon(imageVector: imageVector, contentDescription: "demo icon", modifier: Modifier.fillSize(expandContainer: false))
                androidx.compose.foundation.Image(painter: painter, contentDescription: "demo icon", modifier: Modifier.fillSize(), contentScale: ContentScale.Fit, colorFilter: ColorFilter.tint(tintColor))
            }
            .background(Color.black)
            .foregroundStyle(Color.white)
            .frame(width: 16.0, height: 16.0)
        }), """
        . . . . . . . . . . . . . . . .
        . . . . . . . . . . . . . . . .
        . . . . . . . . . . . . . . . .
        . . . . . . . . . . . . . . . .
        . . . . . . . . . . . . . . . .
        . . . . . . . . . . . . . . . .
        . . . . .       . . . . . . . .
        . . . .       .       . . . . .
        . . . .     . .       . . . . .
        . . . .     . . .     . . . . .
        . . . .     . .     . . . . . .
        . . .       .       . . . . . .
        . . .               . . . . . .
        . . .               . . . . . .
        . . . . .         . . . . . . .
        . . . . . . . . . . . . . . . .
        """)

        #endif
    }

}
