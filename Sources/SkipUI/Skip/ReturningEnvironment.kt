// Copyright 2026 Skip
package skip.ui

import androidx.compose.runtime.Composable
import androidx.compose.runtime.Composer
import androidx.compose.runtime.CompositionLocal
import androidx.compose.runtime.CompositionLocalMap
import androidx.compose.runtime.InternalComposeApi
import androidx.compose.runtime.ProvidedValue
import androidx.compose.runtime.ReadOnlyComposable
import androidx.compose.runtime.RecomposeScope
import androidx.compose.runtime.currentComposer
import androidx.compose.runtime.snapshots.Snapshot

/**
 * Active returning providers on this thread; entries exist only during synchronous evaluation.
 * This is call-stack ownership, not a cache of the composition tree. A child can recompose later
 * without its provider being called, so an absent entry must always mean an ordinary tracked read.
 */
private class ReturningEnvironmentProvider(
    val composer: Composer,
    val scope: RecomposeScope?,
    val bindings: Map<CompositionLocal<*>, Any>,
    val previous: ReturningEnvironmentProvider?
)

// A second composition can run on the same thread before the first one returns. Keep a stack,
// and check composer identity as well as scope identity before attributing a read to a provider.
private val returningEnvironmentProvider = ThreadLocal<ReturningEnvironmentProvider?>()

/**
 * Provide values during returning evaluation without introducing another restart scope.
 * Returning composables share their caller's scope. Remember that scope only for this call so a
 * bridged reader can distinguish a provider's self-read from an independently restartable reader.
 *
 * A fresh opaque bridge wrapper compares unequal even when the Swift value has not changed.
 * Subscribing the supplying scope to that wrapper can make every evaluation schedule another one.
 * Dynamic locals are still needed: replacing them with static locals invalidates non-readers too.
 */
@Composable
@OptIn(InternalComposeApi::class)
internal fun <R> WithReturningEnvironmentValues(
    values: Array<out ProvidedValue<*>>,
    content: @Composable () -> R
): R {
    val composer = currentComposer
    val previous = returningEnvironmentProvider.get()
    val scope = composer.recomposeScope
    val inherited = composer.currentCompositionLocalMap
    // These provider calls were already required by returning evaluation. Scope identity is an
    // additional dependency on Compose internals: rerun ReturningEnvironmentTests when upgrading
    // the runtime/compiler, especially its movable-content and separate-composition cases.
    composer.startProviders(values)
    // Record the value holder each supplied local is now bound to. A dynamic provider keeps its holder across passes
    // and writes each new value into it, so a later read of the same holder is a read of this provider's own value.
    // A providesDefault that loses to an inherited binding installs no holder, and a computed value gets its own.
    val current = composer.currentCompositionLocalMap
    val bindings = buildMap {
        for (provided in values) {
            val local = provided.compositionLocal
            val inheritedBinding = inherited.binding(local)
            if (provided.canOverride || inheritedBinding == null) {
                val binding = current.binding(local)
                // The production providers are concrete non-null values (including Unit).
                // Computed entries have a null ProvidedValue.value and must remain tracked.
                if (provided.value != null && binding != null && binding !== inheritedBinding) {
                    put(local, binding)
                } else {
                    remove(local)
                }
            }
        }
    }
    val provider = ReturningEnvironmentProvider(composer, scope, bindings, previous)
    val result = withReturningEnvironmentProvider(provider) { content() }
    composer.endProviders()
    return result
}

/**
 * Restore thread-local ownership on failure as well as normal return, outside Compose's groups.
 * A failed nested composition is discarded by its caller; its tracking entry must not survive
 * and hide a still-active outer provider. The ordinary inline helper also keeps try/finally out
 * of composable control flow, which the Compose compiler does not support here.
 */
private inline fun <R> withReturningEnvironmentProvider(
    provider: ReturningEnvironmentProvider,
    content: () -> R
): R {
    returningEnvironmentProvider.set(provider)
    try {
        return content()
    } finally {
        returningEnvironmentProvider.set(provider.previous)
    }
}

/**
 * Read an environment value, omitting only a returning provider's dependency on its own supplied
 * value. Every environment getter reads through this, so termination never depends on the value's
 * `equals`: a fresh, unequal value (a class, a closure, a `Color` made from components, an app's
 * non-Equatable struct) can't make its provider's scope invalidate itself.
 *
 * The provider already evaluates when the inputs that produce that value change. Reads from other
 * restart scopes, inherited values, and all state read after this lookup remain observed normally.
 *
 * Ownership is decided by the holder the local currently resolves to, not by the value: another
 * provider of the same key in this scope (Compose's inline `withCompositionLocal`, a computed
 * override, or a `providesDefault` that didn't override) resolves to a different holder even if it
 * happens to hold the same object, so its dependencies stay observed.
 *
 * Raw `local.current` reads (for example from Compose interop code) still subscribe normally.
 */
@ReadOnlyComposable
@Composable
@OptIn(InternalComposeApi::class)
internal fun <T> ReadEnvironmentValue(local: CompositionLocal<T>): T {
    var provider = returningEnvironmentProvider.get() ?: return local.current
    val composer = currentComposer
    val scope = composer.recomposeScope ?: return local.current
    // Resolve the effective holder at most once, and only if some provider owns a binding for this local.
    var resolved: Any? = null
    var isResolved = false
    do {
        if (provider.composer === composer && provider.scope === scope) {
            val binding = provider.bindings[local]
            if (binding != null) {
                if (!isResolved) {
                    resolved = composer.currentCompositionLocalMap.binding(local)
                    isResolved = true
                }
                if (resolved === binding) {
                    return Snapshot.withoutReadObservation { composer.consume(local) }
                }
            }
        }
        provider = provider.previous ?: break
    } while (true)
    return local.current
}

/**
 * The value holder that [local] is bound to in this map. Compose's persistent composition-local map is a `Map` from
 * locals to holders; if a future Compose release changes that, this returns null and every read falls back to ordinary
 * observation. ReturningEnvironmentTests.compositionLocalMapMapsLocalsToHolders fails clearly if that happens.
 */
internal fun CompositionLocalMap.binding(local: CompositionLocal<*>): Any? =
    (this as? Map<*, *>)?.get(local)
