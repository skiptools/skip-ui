// Copyright 2023–2026 Skip
#if SKIP
import android.content.Context
import android.content.ContextWrapper
import androidx.activity.ComponentActivity
import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.WindowInsetsSides
import androidx.compose.foundation.layout.asPaddingValues
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.only
import androidx.compose.foundation.layout.windowInsetsPadding
import androidx.compose.material3.MaterialTheme
import androidx.compose.runtime.Composable
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.saveable.Saver
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.ui.Modifier
import androidx.compose.ui.geometry.Rect
import androidx.compose.ui.layout.boundsInWindow
import androidx.compose.ui.layout.onGloballyPositioned
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.platform.LocalLayoutDirection
import androidx.compose.ui.platform.LocalView
import kotlin.math.abs

/// The root of a presentation, such as the root presentation or a sheet.
@Composable public func PresentationRoot(defaultColorScheme: ColorScheme? = nil, backgroundColor: Color? = nil, absoluteSystemBarEdges systemBarEdges: Edge.Set = .all, context: ComposeContext, content: @Composable (ComposeContext) -> Void) {
    PresentationRootContent(defaultColorScheme: defaultColorScheme, backgroundColor: backgroundColor, systemBarEdges: systemBarEdges, context: context, content: content)
}

@Composable func PresentationRootContent(defaultColorScheme: ColorScheme? = nil, backgroundColor: Color?, systemBarEdges: Edge.Set, sheetTop: (() -> Int)? = nil, context: ComposeContext, content: @Composable (ComposeContext) -> Void) {
    launchUIApplicationActivity()

    let preferredColorScheme = rememberSaveableState(stateSaver: context.stateSaver) { Preference<PreferredColorScheme>(key: PreferredColorSchemePreferenceKey.self) }
    let preferredColorSchemeCollector = remember(preferredColorScheme) { PreferenceCollector<PreferredColorScheme>(key: PreferredColorSchemePreferenceKey.self, state: preferredColorScheme) }
    PreferenceValues.shared.collectPreferences([preferredColorSchemeCollector]) {
        let computedMaterialColorScheme = (preferredColorScheme.value.reduced.colorScheme ?? defaultColorScheme)?.asMaterialTheme() ?? MaterialTheme.colorScheme
        // `asMaterialTheme` makes a new instance on every call, and MaterialTheme provides it in a static composition
        // local, so a new instance recomposes everything beneath it, even if it has the same colors. Keep the previous
        // instance while the colors are the same, e.g. when the content first contributes a preferred scheme that
        // matches the default
        let materialColorScheme = remember(materialColors(of: computedMaterialColorScheme)) { computedMaterialColorScheme }
        MaterialTheme(colorScheme: materialColorScheme) {
            let presentationBounds = remember { mutableStateOf(Rect.Zero) }
            let density = LocalDensity.current
            let layoutDirection = LocalLayoutDirection.current
            var rootModifier = Modifier
                .background(backgroundColor != nil ? androidx.compose.ui.graphics.Color.Transparent : androidx.compose.ui.graphics.Color.Black)
                .fillMaxSize()
            if systemBarEdges.contains(.leading) {
                rootModifier = rootModifier.windowInsetsPadding(windowSafeDrawingInsets().only(WindowInsetsSides.Start))
            }
            if systemBarEdges.contains(.trailing) {
                rootModifier = rootModifier.windowInsetsPadding(windowSafeDrawingInsets().only(WindowInsetsSides.End))
            }
            let view = LocalView.current
            let keyboard = windowKeyboardInsets()
            if systemBarEdges.contains(.bottom) {
                rootModifier = rootModifier.windowInsetsPadding(keyboard)
            }
            // Resolve adaptive colors under this presentation's preferred color scheme.
            let presentationLayout = remember { PresentationLayout() }
            rootModifier = rootModifier.background((backgroundColor ?? Color.background).colorImpl())
                .onGloballyPositioned { coordinates in
                    presentationLayout.coordinates = coordinates
                    let bounds = coordinates.boundsInWindow()
                    if let sheetTop {
                        let size = coordinates.size
                        guard size.height > 0, abs(bounds.width - Float(size.width)) < Float(0.5) else {
                            return
                        }
                        if presentationBounds.value != Rect.Zero && isKeyboardAnimating(view: view, bottom: keyboard.getBottom(density)) {
                            return
                        }
                        // Compose against the resting frame while edge checks follow the moving coordinates.
                        let top = Float(sheetTop())
                        presentationBounds.value = Rect(left: bounds.left, top: top, right: bounds.right, bottom: top + Float(size.height))
                    } else if bounds != Rect.Zero {
                        presentationBounds.value = bounds
                    }
                }
            Box(modifier: rootModifier) {
                guard presentationBounds.value != Rect.Zero else {
                    return
                }
                // Cannot get accurate WindowInsets until we're in the content box. We only check top and bottom
                // because we've padded the content to within horizontal safe insets already, mirroring standard
                // Android app behavior like e.g. Settings
                var (safeLeft, safeTop, safeRight, safeBottom) = presentationBounds.value
                if systemBarEdges.contains(.top) {
                    safeTop += windowSafeDrawingInsets().getTop(density)
                }
                if systemBarEdges.contains(.bottom) {
                    safeBottom -= remainingBottomInsetPx(density: density)
                }
                let safeBounds = Rect(left: safeLeft, top: safeTop, right: safeRight, bottom: safeBottom)
                let safeArea = SafeArea(presentation: presentationBounds.value, safe: safeBounds, absoluteSystemBars: systemBarEdges, presentationLayout: presentationLayout)
                EnvironmentValues.shared.setValues {
                    // Detect whether the app is edge to edge mode based on whether we're padding horizontally (landscape)
                    // or we have a top/bttom safe area (portrait)
                    if $0._isEdgeToEdge == nil {
                        $0.set_isEdgeToEdge(safeBounds != presentationBounds.value)
                    }
                    $0.set_safeArea(safeArea)
                    // A presentation is a new layout root: scroll axes inherited from the presenting
                    // context (e.g. a sheet presented from a button inside a ScrollView) must not
                    // leak in. Otherwise expanding content in the presentation is sized with
                    // IntrinsicSize as if it were in the presenter's scroll direction, which crashes
                    // when that content contains a lazy container: intrinsic measurement of
                    // SubcomposeLayout-based components is unsupported in Compose
                    $0.set_layoutScrollAxes(Axis.Set(rawValue: 0))
                    // Nor does the presenter's floating navigation bar slide this content
                    $0.set_floatingTopBar(nil)
                    $0.set_scrollEdgeEffectBarBounds(nil)
                    $0.set_isVerticalScrollContent(false)
                    $0.set_scrollAxes(Axis.Set(rawValue: 0))
                    $0.set_lazyScrollHandoff(nil)
                    return ComposeResult.ok
                } in: {
                    Box(modifier: Modifier.fillMaxSize().padding(safeArea), contentAlignment = androidx.compose.ui.Alignment.Center) {
                        content(context)
                    }
                }
            }
        }
    }
}

/// All of a material color scheme's colors, to compare schemes by value, since `ColorScheme` doesn't implement `equals`.
/// When upgrading Material 3, include any new color roles here so changes to those colors invalidate the cached scheme.
private func materialColors(of colorScheme: androidx.compose.material3.ColorScheme) -> kotlin.collections.List<androidx.compose.ui.graphics.Color> {
    return listOf(colorScheme.primary, colorScheme.onPrimary, colorScheme.primaryContainer,
        colorScheme.onPrimaryContainer, colorScheme.inversePrimary, colorScheme.secondary, colorScheme.onSecondary,
        colorScheme.secondaryContainer, colorScheme.onSecondaryContainer, colorScheme.tertiary,
        colorScheme.onTertiary, colorScheme.tertiaryContainer, colorScheme.onTertiaryContainer,
        colorScheme.background, colorScheme.onBackground, colorScheme.surface, colorScheme.onSurface,
        colorScheme.surfaceVariant, colorScheme.onSurfaceVariant, colorScheme.surfaceTint,
        colorScheme.inverseSurface, colorScheme.inverseOnSurface, colorScheme.error, colorScheme.onError,
        colorScheme.errorContainer, colorScheme.onErrorContainer, colorScheme.outline, colorScheme.outlineVariant,
        colorScheme.scrim, colorScheme.surfaceBright, colorScheme.surfaceDim, colorScheme.surfaceContainer,
        colorScheme.surfaceContainerHigh, colorScheme.surfaceContainerHighest, colorScheme.surfaceContainerLow,
        colorScheme.surfaceContainerLowest, colorScheme.primaryFixed, colorScheme.primaryFixedDim,
        colorScheme.onPrimaryFixed, colorScheme.onPrimaryFixedVariant, colorScheme.secondaryFixed,
        colorScheme.secondaryFixedDim, colorScheme.onSecondaryFixed, colorScheme.onSecondaryFixedVariant,
        colorScheme.tertiaryFixed, colorScheme.tertiaryFixedDim, colorScheme.onTertiaryFixed,
        colorScheme.onTertiaryFixedVariant)
}

@Composable func launchUIApplicationActivity() {
    // Modern Skip projects will set the launch activity in Main.kt. This function exists for older projects
    var context: Context? = LocalContext.current
    var activity: ComponentActivity? = nil
    while context != nil {
        if let a = context as? ComponentActivity {
            activity = a
            break
        } else if let w = context as? ContextWrapper {
            context = w.baseContext
        } else {
            break
        }
    }
    if let activity {
        UIApplication.launch(activity)
    }
}

#endif
