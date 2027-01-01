// Copyright 2026 Skip
package skip.ui

import androidx.compose.foundation.IndicationNodeFactory
import androidx.compose.foundation.LocalIndication
import androidx.compose.foundation.clickable
import androidx.compose.foundation.gestures.awaitEachGesture
import androidx.compose.foundation.gestures.awaitFirstDown
import androidx.compose.foundation.gestures.waitForUpOrCancellation
import androidx.compose.foundation.indication
import androidx.compose.foundation.interaction.InteractionSource
import androidx.compose.foundation.interaction.MutableInteractionSource
import androidx.compose.foundation.interaction.PressInteraction
import androidx.compose.material3.ripple
import androidx.compose.runtime.Composable
import androidx.compose.runtime.remember
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.input.InputMode
import androidx.compose.ui.input.pointer.pointerInput
import androidx.compose.ui.node.DelegatableNode
import androidx.compose.ui.node.DelegatingNode
import androidx.compose.ui.platform.LocalInputModeManager
import androidx.compose.ui.semantics.Role
import kotlinx.coroutines.flow.filterNot

/** Opt in only for buttons whose action immediately pushes a destination. */
@Composable
fun Material3ButtonOptions.withNavigationRipple(): Material3ButtonOptions {
    if (interactionSource != null) return this
    val press = rememberNavigationPress(enabled) ?: return this
    return press.button(this).copy(onClick = {
        press.stop()
        onClick()
    })
}

@Composable
internal fun rememberNavigationPress(enabled: Boolean): NavigationPress? {
    if (!enabled || LocalInputModeManager.current.inputMode == InputMode.Keyboard) return null
    return remember { NavigationPress() }
}

/** Let Material own activation, focus and semantics. Observe touch without consuming it. */
internal class NavigationPress {
    private val presses = MutableInteractionSource()
    private var active: PressInteraction.Press? = null
    private var reset: (() -> Unit)? = null

    // A scrollable can defer its press until *after* onClick. Only the separate
    // touch indication should see presses. Keep hover and focus on the control.
    private val source = MutableInteractionSource()
    private val interactions = object : MutableInteractionSource by source {
        override val interactions = source.interactions.filterNot { it is PressInteraction }
    }

    fun stop() {
        active = null
        reset?.invoke()
    }

    @Composable
    fun clickable(modifier: Modifier, action: () -> Unit): Modifier {
        val indication = LocalIndication.current
        if (indication !is IndicationNodeFactory) return modifier.clickable(role = Role.Button, onClick = action)
        return modifier.feedback(indication)
            .clickable(interactions, indication, role = Role.Button, onClick = action)
    }

    fun button(options: Material3ButtonOptions): Material3ButtonOptions {
        if (!options.enabled || options.interactionSource != null) return options
        val modifier = options.modifier.clip(options.shape).feedback(ripple(color = options.colors.contentColor))
        return options.copy(modifier = modifier, interactionSource = interactions)
    }

    private fun Modifier.feedback(factory: IndicationNodeFactory): Modifier =
        indication(presses, Feedback(this@NavigationPress, factory)).pointerInput(this@NavigationPress) {
            awaitEachGesture {
                val down = awaitFirstDown(requireUnconsumed = false)
                val press = PressInteraction.Press(down.position)
                active = press
                presses.tryEmit(press)
                try {
                    waitForUpOrCancellation()
                } finally {
                    // The inner clickable handles up first. A drag, cancellation
                    // or rejected navigation should still fade normally.
                    if (active === press) {
                        active = null
                        presses.tryEmit(PressInteraction.Cancel(press))
                    }
                }
            }
        }

    // Both Release and Cancel animate out. Detach the ripple host synchronously
    // before pushing and re-arm it for a retained page when the user goes Back.
    private data class Feedback(val press: NavigationPress, val factory: IndicationNodeFactory) : IndicationNodeFactory {
        override fun create(interactionSource: InteractionSource): DelegatableNode = object : DelegatingNode() {
            private var indication = delegate(factory.create(interactionSource))
            override fun onAttach() {
                press.reset = {
                    undelegate(indication)
                    indication = delegate(factory.create(interactionSource))
                }
            }
            override fun onDetach() {
                press.reset = null
            }
        }
    }
}
