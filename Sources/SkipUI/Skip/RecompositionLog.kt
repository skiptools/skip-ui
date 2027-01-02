// Copyright 2026 Skip
package skip.ui

import android.os.Handler
import android.os.Looper
import android.os.SystemClock
import android.util.Log
import android.view.Choreographer
import androidx.compose.runtime.snapshots.ObserverHandle
import androidx.compose.runtime.snapshots.Snapshot

/**
 * Diagnostics for finding views whose `body` is evaluated more often than expected.
 *
 * SkipUI view bodies are not `@Composable` functions of their own: they're evaluated inside container `Render` calls,
 * so Android Studio's Layout Inspector recomposition counts can't see them. When enabled, this counts body evaluations
 * and `Compose` calls per view type and logs them to logcat with tag [TAG]: a line per frame listing the bodies
 * evaluated since the previous line, and a summary per burst of activity (separated by [QUIET_MS] of quiet) that
 * includes the global snapshot state writes made during the burst, with their call sites.
 *
 * Off by default. Enable it with `adb shell setprop log.tag.SkipRecompose DEBUG` before launching the app, or by
 * calling [enable]. While disabled, each hook costs one boolean check.
 */
public object RecompositionLog {
    const val TAG = "SkipRecompose"
    const val QUIET_MS = 300L
    private const val MAX_LINES = 20
    private const val MAX_CALL_SITES_PER_BURST = 1000

    @Volatile public var enabled = false
        private set

    /// View type names (as logged) whose body evaluations also log the composition call stack that ran them.
    @Volatile @JvmField var tracedViews: Set<String> = emptySet()

    private val lock = Any()
    private val handler by lazy { Handler(Looper.getMainLooper()) }
    private var writeObserver: ObserverHandle? = null // Main thread only

    // Guarded by lock
    private val totalBodies = Counts()
    private val totalComposes = Counts()
    private val frameBodies = Counts()
    private val burstBodies = Counts()
    private val burstComposes = Counts()
    private val burstWrites = Counts()
    private var burstStartMs = 0L
    private var lastActivityMs = 0L
    private var callSites = 0
    private var flushScheduled = false
    private var frameLogScheduled = false

    private val frameworkPrefixes = listOf("java.", "javax.", "jdk.", "sun.", "dalvik.", "kotlin", "android", "com.android.", "org.robolectric.")
    private val stateWrapperPrefixes = listOf("skip.lib.", "skip.model.", "skip.ui.State", "skip.ui.Binding", "skip.ui.AppStorage")

    /// Start counting, and observe global snapshot state writes. Call on the main thread.
    public fun enable() {
        enabled = true
        // Not under our lock: Compose calls write observers while holding its own lock
        if (writeObserver == null) writeObserver = Snapshot.registerGlobalWriteObserver(::recordWrite)
    }

    /// Stop counting. Counts are kept until [reset]. Call on the main thread.
    public fun disable() {
        enabled = false
        writeObserver?.dispose()
        writeObserver = null
    }

    /// Clear all counts.
    public fun reset() {
        synchronized(lock) {
            listOf(totalBodies, totalComposes, frameBodies, burstBodies, burstComposes, burstWrites).forEach { it.drain() }
            burstStartMs = 0L
            callSites = 0
        }
    }

    /// Body evaluations of the given view type (e.g. `"ContentView"`) since the last [reset].
    public fun bodyCount(viewType: String): Int = synchronized(lock) { totalBodies[viewType] }

    /// `Compose` calls on the given view type since the last [reset].
    public fun composeCount(viewType: String): Int = synchronized(lock) { totalComposes[viewType] }

    /// Log a line in sequence with the counts. The message is only built while enabled.
    public inline fun note(message: () -> String) {
        if (enabled) log("  note: ${message()}")
    }

    @Suppress("NOTHING_TO_INLINE")
    inline fun body(view: Any) {
        if (enabled) recordBody(view)
    }

    @Suppress("NOTHING_TO_INLINE")
    inline fun compose(view: Any) {
        if (enabled) recordCompose(view)
    }

    @PublishedApi internal fun recordBody(view: Any) {
        val name = shortName(view.javaClass.name)
        val scheduleFrameLog: Boolean
        synchronized(lock) {
            if (!enabled) return
            totalBodies.add(name)
            burstBodies.add(name)
            frameBodies.add(name)
            scheduleFrameLog = !frameLogScheduled
            frameLogScheduled = true
            markActivityLocked()
        }
        if (name in tracedViews) log("  $name body via ${compositionStack()}")
        // Bodies are usually evaluated during a frame, so this logs on the next one
        if (scheduleFrameLog) handler.post { Choreographer.getInstance().postFrameCallback { logFrame() } }
    }

    @PublishedApi internal fun recordCompose(view: Any) {
        val name = shortName(view.javaClass.name)
        synchronized(lock) {
            if (!enabled) return
            totalComposes.add(name)
            burstComposes.add(name)
            markActivityLocked()
        }
    }

    /// Called with Compose's snapshot lock held, so it must not call back into the snapshot system.
    private fun recordWrite(state: Any) {
        if (!enabled) return
        val withCallSite = synchronized(lock) { ++callSites <= MAX_CALL_SITES_PER_BURST }
        var key = state.javaClass.simpleName
        if (withCallSite) key += " @ ${callSite()}"
        synchronized(lock) {
            if (!enabled) return
            burstWrites.add(key)
            markActivityLocked()
        }
    }

    private fun markActivityLocked() {
        val now = SystemClock.uptimeMillis()
        if (burstStartMs == 0L) burstStartMs = now
        lastActivityMs = now
        if (!flushScheduled) {
            flushScheduled = true
            handler.postDelayed(::flushWhenQuiet, QUIET_MS)
        }
    }

    private fun shortName(className: String) = className.substringAfterLast('.')

    private fun stackTrace(skipping: kotlin.collections.List<String>): kotlin.collections.List<StackTraceElement> {
        return Thread.currentThread().stackTrace.filter { frame ->
            frame.className.substringBefore('$') != RecompositionLog::class.java.name && skipping.none { frame.className.startsWith(it) }
        }
    }

    /// The innermost few app frames that made a state write.
    private fun callSite(): String {
        val frames = stackTrace(skipping = frameworkPrefixes + stateWrapperPrefixes).take(3)
        return if (frames.isEmpty()) "(framework)" else frames.joinToString(" < ") { "${shortName(it.className)}.${it.methodName}:${it.lineNumber}" }
    }

    /// The Skip and app frames on the current composition stack, outermost first.
    private fun compositionStack(): String {
        return stackTrace(skipping = frameworkPrefixes).asReversed()
            .joinToString(" > ") { "${shortName(it.className)}.${it.methodName.substringBefore('-')}" }
    }

    private fun logFrame() {
        val counts = synchronized(lock) {
            frameLogScheduled = false
            frameBodies.drain()
        }
        if (counts.isNotEmpty()) {
            log("frame t=${SystemClock.uptimeMillis()}ms bodies=${counts.sumOf { it.second }}: " + counts.take(8).joinToString(", ") { "${it.first}×${it.second}" })
        }
    }

    private fun flushWhenQuiet() {
        val burst = synchronized(lock) {
            val wait = QUIET_MS - (SystemClock.uptimeMillis() - lastActivityMs)
            if (wait > 0) {
                handler.postDelayed(::flushWhenQuiet, wait)
                return
            }
            flushScheduled = false
            drainBurstLocked()
        }
        logBurst(burst)
    }

    /// Log the current burst's summary and start a new burst.
    public fun flush() {
        logBurst(synchronized(lock) { drainBurstLocked() })
    }

    private class Burst(val startMs: Long, val endMs: Long, val sections: kotlin.collections.List<Pair<String, kotlin.collections.List<Pair<String, Int>>>>)

    private fun drainBurstLocked(): Burst {
        val burst = Burst(burstStartMs, lastActivityMs, listOf("body" to burstBodies.drain(), "compose" to burstComposes.drain(), "write" to burstWrites.drain()))
        burstStartMs = 0L
        callSites = 0
        return burst
    }

    private fun logBurst(burst: Burst) {
        if (burst.sections.all { it.second.isEmpty() }) return
        val (bodies, composes, writes) = burst.sections.map { section -> section.second.sumOf { it.second } }
        log("=== burst t=${burst.startMs}..${burst.endMs}ms (${burst.endMs - burst.startMs}ms) bodies=$bodies composes=$composes writes=$writes")
        for ((label, counts) in burst.sections) {
            counts.take(MAX_LINES).forEach { log("  $label ${it.second}× ${it.first}") }
            if (counts.size > MAX_LINES) {
                log("  $label … ${counts.size - MAX_LINES} more (${counts.drop(MAX_LINES).sumOf { it.second }} total)")
            }
        }
    }

    @PublishedApi internal fun log(message: String) {
        Log.i(TAG, message)
    }

    // Last, so that every property is initialized first
    init {
        if (Log.isLoggable(TAG, Log.DEBUG)) {
            enabled = true
            // Register the write observer after this object finishes initializing. An observer registered now could be
            // called on another thread that holds Compose's snapshot lock and then blocks waiting for initialization.
            handler.post { if (enabled) enable() }
        }
    }

    private class Counts {
        private val map = HashMap<String, Int>()

        fun add(key: String) {
            map[key] = (map[key] ?: 0) + 1
        }

        operator fun get(key: String): Int = map[key] ?: 0

        /// Return the counts, largest first, and clear them.
        fun drain(): kotlin.collections.List<Pair<String, Int>> {
            val sorted = map.entries.map { Pair(it.key, it.value) }.sortedByDescending { it.second }
            map.clear()
            return sorted
        }
    }
}
