// Copyright 2023–2026 Skip
#if !SKIP_BRIDGE
import Foundation
#if SKIP
import androidx.compose.foundation.interaction.DragInteraction
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.rememberUpdatedState
import androidx.compose.runtime.snapshotFlow
import androidx.compose.runtime.withFrameNanos
import kotlinx.coroutines.flow.collectLatest
import kotlinx.coroutines.launch
#elseif canImport(CoreGraphics)
import struct CoreGraphics.CGVector
#endif

/// The phase of a scroll view's scrolling.
public enum ScrollPhase : Int, Hashable {
    case idle = 0 // For bridging
    case tracking = 1 // For bridging
    case interacting = 2 // For bridging
    case decelerating = 3 // For bridging
    case animating = 4 // For bridging

    public var isScrolling: Bool {
        return self != .idle
    }
}

/// The geometry and velocity of a scroll view when its scroll phase changes.
public struct ScrollPhaseChangeContext {
    public let geometry: ScrollGeometry
    /// The velocity of the content in points per millisecond, which is zero except as the user flings it.
    ///
    /// This is internal because Kotlin doesn't let a public property have an internal type, and SkipLib has no public
    /// `CGVector`. `onScrollPhaseChange(bridgedAction:)` passes its values to SkipFuseUI, which has its own.
    let velocity: CGVector?

    init(geometry: ScrollGeometry, velocity: CGVector?) {
        self.geometry = geometry
        self.velocity = velocity
    }
}

#if SKIP
/// A two-dimensional vector, which SkipLib's CoreGraphics types don't include.
struct CGVector : Equatable {
    static let zero = CGVector(dx: 0.0, dy: 0.0)
    let dx: Double
    let dy: Double
}
#endif

extension View {
    public func onScrollPhaseChange(_ action: @escaping (_ oldPhase: ScrollPhase, _ newPhase: ScrollPhase) -> Void) -> any View {
        return onScrollPhaseChange { oldPhase, newPhase, _ in
            action(oldPhase, newPhase)
        }
    }

    /// Calls `action` as a scroll view in this view starts and stops scrolling: when the user drags or flings it, and
    /// when the app scrolls it with animation.
    public func onScrollPhaseChange(_ action: @escaping (_ oldPhase: ScrollPhase, _ newPhase: ScrollPhase, _ context: ScrollPhaseChangeContext) -> Void) -> any View {
        #if SKIP
        return ModifiedContent(content: self, modifier: ScrollPhaseModifier(action: action))
        #else
        return self
        #endif
    }

    /// Bridged phase change: `values` are the old and new phases' raw values, `ScrollGeometry.bridgedValues`, and the
    /// velocity's `dx` and `dy`. A single parameter keeps Kotlin from confusing this with the other overloads.
    // SKIP @bridge
    public func onScrollPhaseChange(bridgedAction: @escaping (_ values: [Double]) -> Void) -> any View {
        return onScrollPhaseChange { oldPhase, newPhase, context in
            bridgedAction([Double(oldPhase.rawValue), Double(newPhase.rawValue)] + context.geometry.bridgedValues + [context.velocity?.dx ?? 0.0, context.velocity?.dy ?? 0.0])
        }
    }
}

#if SKIP
/// Reports the modified scroll view's phase changes.
final class ScrollPhaseModifier: RenderModifier {
    init(action: @escaping (ScrollPhase, ScrollPhase, ScrollPhaseChangeContext) -> Void) {
        super.init()
        self.action = { renderable, context in
            // As with onScrollGeometryChange, call any action set further out too
            let outerAction = EnvironmentValues.shared._onScrollPhaseChange
            let phaseAction: (ScrollPhase, ScrollPhase, ScrollPhaseChangeContext) -> Void = outerAction == nil ? action : { oldPhase, newPhase, phaseContext in
                outerAction!(oldPhase, newPhase, phaseContext)
                action(oldPhase, newPhase, phaseContext)
            }
            EnvironmentValues.shared.setValues {
                $0.set_onScrollPhaseChange(phaseAction)
                return ComposeResult.ok
            } in: {
                renderable.Render(context: context)
            }
        }
    }
}

/// Calls `onPhaseChange` as the `driver`'s scroll phase changes.
@Composable func ScrollPhaseEffect(_ driver: ScrollDriver, onPhaseChange: @escaping (ScrollPhase, ScrollPhase, ScrollPhaseChangeContext) -> Void) {
    let action = rememberUpdatedState(onPhaseChange)
    LaunchedEffect(driver) {
        var phase = ScrollPhase.idle
        // From when a drag starts until it has turned into a fling or stopped
        var isUserScrolling = false
        let change: (ScrollPhase, CGVector) -> Void = { newPhase, velocity in
            let oldPhase = phase
            phase = newPhase
            action.value(oldPhase, newPhase, ScrollPhaseChangeContext(geometry: driver.geometry, velocity: velocity))
        }
        // As on iOS, report the idle phase once laid out
        // SKIP INSERT: withFrameNanos { _ -> }
        change(ScrollPhase.idle, CGVector.zero)
        launch {
            // A drag that starts while the last one's fling is being timed replaces it
            driver.interactionSource.interactions.collectLatest { interaction in
                if interaction is DragInteraction.Start {
                    isUserScrolling = true
                    change(ScrollPhase.interacting, CGVector.zero)
                } else if interaction is DragInteraction.Stop || interaction is DragInteraction.Cancel {
                    let velocity = driver.flingVelocity()
                    isUserScrolling = false
                    change(velocity == nil ? ScrollPhase.idle : ScrollPhase.decelerating, velocity ?? CGVector.zero)
                }
            }
        }
        // Scrolling that isn't the user's drag or fling is the app's animation, if it outlasts the frame that an
        // unanimated scroll ends in
        snapshotFlow { driver.isScrollInProgress }.collectLatest { isScrolling in
            guard !isUserScrolling else {
                return
            }
            if !isScrolling && phase != ScrollPhase.idle {
                change(ScrollPhase.idle, CGVector.zero)
            } else if isScrolling && phase == ScrollPhase.idle {
                // SKIP INSERT: withFrameNanos { _ -> }
                if driver.isScrollInProgress && !isUserScrolling && phase == ScrollPhase.idle {
                    change(ScrollPhase.animating, CGVector.zero)
                }
            }
        }
    }
}
#endif
#endif
