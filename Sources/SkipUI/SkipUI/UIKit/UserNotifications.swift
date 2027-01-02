// Copyright 2023–2026 Skip
#if !SKIP_BRIDGE
import Foundation
#if SKIP
import android.Manifest
import android.app.AlarmManager
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.SharedPreferences
import android.content.pm.PackageManager
import android.os.Build
import androidx.core.app.ActivityCompat
import androidx.core.app.NotificationCompat
import androidx.core.content.ContextCompat
import androidx.core.graphics.drawable.IconCompat
import androidx.lifecycle.DefaultLifecycleObserver
import androidx.lifecycle.Lifecycle
import androidx.lifecycle.LifecycleEventObserver
import androidx.lifecycle.LifecycleOwner
import androidx.work.Data
import androidx.work.ExistingWorkPolicy
import androidx.work.Worker
import androidx.work.WorkInfo
import androidx.work.WorkManager
import androidx.work.WorkerParameters
import androidx.work.ListenableWorker
import androidx.work.OneTimeWorkRequestBuilder
import com.google.common.util.concurrent.ListenableFuture
import java.util.HashSet
import java.util.concurrent.TimeUnit
import kotlin.random.Random
import kotlinx.coroutines.flow.first
#endif

// SKIP @bridge
public final class UNUserNotificationCenter {
    private static let shared = UNUserNotificationCenter()

    private init() {
    }

    // SKIP @bridge
    public static func current() -> UNUserNotificationCenter {
        return shared
    }

    // SKIP @bridge
    public func notificationSettings() async -> UNNotificationSettings {
        #if SKIP
        guard Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU else {
            return UNNotificationSettings(authorizationStatus: .authorized)
        }
        let status: UNAuthorizationStatus
        if ContextCompat.checkSelfPermission(ProcessInfo.processInfo.androidContext, Manifest.permission.POST_NOTIFICATIONS) == PackageManager.PERMISSION_GRANTED {
            status = .authorized
        } else if UserDefaults.standard.bool(forKey: "UNNotificationPermissionDenied") {
            status = .denied
        } else {
            status = .notDetermined
        }
        return UNNotificationSettings(authorizationStatus: status)
        #else
        fatalError()
        #endif
    }

    @available(*, unavailable)
    public func setBadgeCount(_ count: Int) async throws {
    }

    public func requestAuthorization(options: UNAuthorizationOptions) async throws -> Bool {
        #if SKIP
        guard Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU else {
            return true
        }
        let defaults = UserDefaults.standard
        if ContextCompat.checkSelfPermission(ProcessInfo.processInfo.androidContext, Manifest.permission.POST_NOTIFICATIONS) == PackageManager.PERMISSION_GRANTED {
            defaults.removeObject(forKey: "UNNotificationPermissionDenied")
            return true
        }
        // Only an activity can show the permission prompt. Without one nothing was asked, so no answer is recorded.
        guard UIApplication.shared.androidActivity != nil else {
            return false
        }
        let granted = UIApplication.shared.requestPermission(Manifest.permission.POST_NOTIFICATIONS)
        if granted {
            defaults.removeObject(forKey: "UNNotificationPermissionDenied")
        } else {
            defaults.set(true, forKey: "UNNotificationPermissionDenied")
        }
        return granted
        #else
        fatalError()
        #endif
    }

    // SKIP @bridge
    public func requestAuthorization(bridgedOptions: Int) async throws -> Bool {
        return try await requestAuthorization(options: UNAuthorizationOptions(rawValue: bridgedOptions))
    }

    // SKIP @bridge
    public var delegate: (any UNUserNotificationCenterDelegate)? {
        didSet {
            #if SKIP
            deliverPendingResponse()
            #endif
        }
    }

    @available(*, unavailable)
    public var supportsContentExtensions: Bool {
        fatalError()
    }

    // SKIP @bridge
    public func add(_ request: UNNotificationRequest) async throws {
        #if SKIP
        // Scheduling does not require a delegate. On iOS, willPresent runs only when a
        // notification fires while the app is in the foreground. Gating enqueue on it
        // drops every request from an app that never set a delegate, and drops
        // background notifications whose presentation options are empty.
        let context = ProcessInfo.processInfo.androidContext

        // Build the data which should be displayed in the notification.
        let dataBuilder = Data.Builder()
            .putString("title", request.content.title)
            .putString("body", request.content.body)
            .putInt("id", request.identifier.hashValue)
            .putString(NotificationWorker.identifierKey, request.identifier)
        
        if let imageAttachment = request.content.attachments.first(where: { $0.type == "public.image" }) {
            dataBuilder.putString("image_url", imageAttachment.url.absoluteString)
        }
        
        for (key, value) in request.content.userInfo {
            if let s = value as? String {
                dataBuilder.putString(key.toString(), s)
            } else if let b = value as? Bool {
                dataBuilder.putBoolean(key.toString(), b)
            } else if let i = value as? Int {
                dataBuilder.putInt(key.toString(), i)
            } else if let d = value as? Double {
                dataBuilder.putDouble(key.toString(), d)
            } else {
                dataBuilder.putString(key.toString(), value.toString())
            }
        }
        UNUserNotificationCenter.putRequestFields(of: request, into: dataBuilder)

        // Get the next trigger date (if any).
        let nextDate = (request.trigger as? UNCalendarNotificationTrigger)?.nextTriggerDate() ??
                       (request.trigger as? UNTimeIntervalNotificationTrigger)?.nextTriggerDate()
        let generation = java.util.UUID.randomUUID().toString()
        let operation = UNUserNotificationCenter.enqueueRequest(identifier: request.identifier, data: dataBuilder.build(), date: nextDate, context: context, generation: generation)
        // Returning once the work is queued lets a later pendingNotificationRequests() list the request.
        try await UNUserNotificationCenter.queued(operation.result, identifier: request.identifier, generation: generation, context: context)

        await UNUserNotificationCenter.cancelWorkOfEarlierVersions(identifiers: [request.identifier], context: context)
        #endif
    }

    // SKIP @bridge
    public func pendingNotificationRequests() async -> [Any /* UNNotificationRequest */] {
        #if SKIP
        // The queued work is what will fire. A saved date can say otherwise: WorkManager can run a request after its date.
        let context = ProcessInfo.processInfo.androidContext

        // SKIP NOWARN
        return await UNUserNotificationCenter.queuedNotificationIdentifiers(WorkManager.getInstance(context)).compactMap {
            UNUserNotificationCenter.pendingRequest(identifier: $0, context: context)
        }
        #else
        fatalError()
        #endif
    }

    // SKIP @bridge
    public func removePendingNotificationRequests(withIdentifiers identifiers: [String]) {
        #if SKIP
        UNUserNotificationCenter.removePendingRequests(identifiers: identifiers, context: ProcessInfo.processInfo.androidContext)
        #else
        fatalError()
        #endif
    }

    // SKIP @bridge
    public func removeAllPendingNotificationRequests() {
        #if SKIP
        UNUserNotificationCenter.removeAllPendingRequests(identifiers: getAllNotificationRequests().map { $0.id }, context: ProcessInfo.processInfo.androidContext)
        #else
        fatalError()
        #endif
    }

    // SKIP @bridge
    public func deliveredNotifications() async -> [Any /* UNNotification */] {
        #if SKIP
        return getDeliveredNotifications()
        #else
        fatalError()
        #endif
    }

    // SKIP @bridge
    public func removeDeliveredNotifications(withIdentifiers identifiers: [String]) {
        #if SKIP
        let context = ProcessInfo.processInfo.androidContext

        // Get all notification identifiers from the shared preferences.
        let preferences = context.getSharedPreferences("__skip_usernotifications", Context.MODE_PRIVATE)
        let editor = preferences.edit()
        let ids = HashSet<String>(preferences.getStringSet("ids", HashSet<String>()) ?? HashSet<String>())

        // Get the notification manager.
        let notificationManager = context.getSystemService(Context.NOTIFICATION_SERVICE) as! NotificationManager

        // Cancel all delivered notifications using the notification manager.
        let now = System.currentTimeMillis()
        for identifier in identifiers {
            // A removed notification's tap is no longer a response.
            editor.remove(UNUserNotificationCenter.responseTokenKey(identifier))
            // A repeating request has posted its earlier occurrences while its date is already the next one.
            notificationManager.cancel(identifier.hashValue)
            let triggerTime = preferences.getLong("date_" + identifier, 0)
            if triggerTime < now {
                ids.remove(identifier)
                editor.remove("date_" + identifier)
            }
        }
        
        // Update the notification identifiers in the shared preferences.
        editor.putStringSet("ids", ids)
        editor.apply()
        #else
        fatalError()
        #endif
    }

    // SKIP @bridge
    public func removeAllDeliveredNotifications() {
        #if SKIP
        let deliveredNotifications = getDeliveredNotifications()
        let identifiers = deliveredNotifications.compactMap { ($0 as? UNNotification)?.request.identifier }
        removeDeliveredNotifications(withIdentifiers: identifiers)
        #else
        fatalError()
        #endif
    }

    @available(*, unavailable)
    public func setNotificationCategories(_ categories: Set<AnyHashable /* UNNotificationCategory */>) {
    }

    @available(*, unavailable)
    public func getNotificationCategories() async -> Set<AnyHashable /* UNNotificationCategory */> {
        fatalError()
    }

    #if SKIP
    /// The tag WorkManager gives every notification's work: its worker's class name.
    private static let notificationWorkTag: String = NotificationWorker.self.java.name
    private static let workNamePrefix = "__skip_usernotifications."

    /// The unique work name of the request with `identifier`, which is also its work's tag.
    static func workName(_ identifier: String) -> String {
        return workNamePrefix + identifier
    }

    /// The prefix of the work data keys that only SkipUI reads: none of them reach a tap's `userInfo`.
    static let requestKeyPrefix = "skip.ui.request."
    static let triggerKey = requestKeyPrefix + "trigger"
    static let intervalTrigger = "interval"
    static let calendarTrigger = "calendar"
    static let repeatsKey = requestKeyPrefix + "repeats"
    static let intervalKey = requestKeyPrefix + "interval"
    static let calendarComponentKeyPrefix = requestKeyPrefix + "calendar."
    static let timeZoneKey = requestKeyPrefix + "timeZone"
    /// The time the work is due, in milliseconds.
    static let fireDateKey = requestKeyPrefix + "fireDate"
    /// Names the request each `add` makes, so an occurrence that runs after its request was removed or replaced
    /// schedules no next one.
    static let generationKey = requestKeyPrefix + "generation"
    static let interruptionLevelKey = requestKeyPrefix + "interruptionLevel"
    static let silentKey = requestKeyPrefix + "silent"

    private static let preferencesName = "__skip_usernotifications"
    /// The work data of each scheduled request by identifier, from which the request is listed, repeated and re-armed.
    private static let requestsPreferencesName = "__skip_usernotifications_requests"
    private static let earlierVersionsSweptKey = "earlier_versions_swept"

    /// Held while a request's saved data and its work change together, so WorkManager applies the operations in
    /// the order the saved data records them.
    private static let requestLock = java.util.concurrent.locks.ReentrantLock()

    /// The date of the delivered notification each pending `add` replaced in the saved list, by the add's
    /// generation, so a failed add can list that notification again. Guarded by `requestLock`.
    private static var replacedDeliveryDates: [String: Int64] = [:]

    /// Writes what NotificationWorker needs beyond the content: the trigger, which it repeats and from which the
    /// request is listed and re-armed, and how the notification interrupts.
    static func putRequestFields(of request: UNNotificationRequest, into builder: Data.Builder) {
        builder.putInt(interruptionLevelKey, request.content.interruptionLevel.rawValue)
        if request.content.sound == nil {
            builder.putBoolean(silentKey, true)
        }
        if let trigger = request.trigger as? UNTimeIntervalNotificationTrigger {
            builder.putString(triggerKey, intervalTrigger)
            builder.putDouble(intervalKey, trigger.timeInterval)
            builder.putBoolean(repeatsKey, trigger.repeats)
        } else if let trigger = request.trigger as? UNCalendarNotificationTrigger, let components = trigger.dateComponents as? DateComponents {
            builder.putString(triggerKey, calendarTrigger)
            builder.putBoolean(repeatsKey, trigger.repeats)
            for (name, value) in UNCalendarNotificationTrigger.componentValues(of: components) {
                builder.putInt(calendarComponentKeyPrefix + name, value)
            }
            if let timeZone = components.timeZone {
                builder.putString(timeZoneKey, timeZone.identifier)
            }
        }
    }

    /// Enqueues the notification work for `identifier`, replacing the identifier's earlier request as iOS
    /// does, and saves the request as `generation` with when it is due: `date`, or now for a request with no
    /// trigger. Returns as soon as the work is handed to WorkManager, with the operation that completes once it
    /// is queued.
    @discardableResult static func enqueueRequest(identifier: String, data: Data, date: Date?, context: Context, generation: String = java.util.UUID.randomUUID().toString()) -> androidx.work.Operation {
        requestLock.lock()
        defer { requestLock.unlock() }
        // The saved list holds one date per identifier, so saving this request drops the identifier's delivered
        // notification from it until a failed enqueue puts it back.
        let preferences = context.getSharedPreferences(preferencesName, Context.MODE_PRIVATE)
        let savedDate = preferences.getLong("date_" + identifier, 0)
        if savedDate > 0 && savedDate <= System.currentTimeMillis() && preferences.getStringSet("ids", HashSet<String>())?.contains(identifier) == true {
            replacedDeliveryDates[generation] = savedDate
        }
        return enqueue(identifier: identifier, data: data, generation: generation, date: date, context: context)
    }

    /// Enqueues and saves a request; the caller holds `requestLock`.
    @discardableResult private static func enqueue(identifier: String, data: Data, generation: String, date: Date?, context: Context) -> androidx.work.Operation {
        let now = System.currentTimeMillis()
        let fireMillis = date?.currentTimeMillis ?? now
        let workData = Data.Builder()
            .putAll(data)
            .putString(generationKey, generation)
            .putLong(fireDateKey, fireMillis)
            .build()
        let workRequest = OneTimeWorkRequestBuilder<NotificationWorker>()
            .setInitialDelay(max(0, fireMillis - now), TimeUnit.MILLISECONDS)
            .setInputData(workData)
            .addTag(workName(identifier))
            .build()
        saveRequest(identifier: identifier, data: workData, fireMillis: fireMillis, context: context)
        // Keep the worker as a fallback if Android revokes exact alarm access and removes the alarm.
        NotificationAlarmReceiver.schedule(identifier: identifier, data: workData, context: context)
        // Unique work replaces the work enqueued under its name.
        return WorkManager.getInstance(context).enqueueUniqueWork(workName(identifier), ExistingWorkPolicy.REPLACE, workRequest)
    }

    /// Suspends until WorkManager has queued the request that `enqueueRequest` saved as `generation`, whose
    /// operation's result is `result`. When the enqueue failed, throws its error, having forgotten the request and
    /// cancelled the work under its name, so the request is absent as after a failed add on iOS, while a delivered
    /// notification it would have replaced stays listed and removable.
    static func queued(_ result: ListenableFuture<androidx.work.Operation.State.SUCCESS>, identifier: String, generation: String, context: Context) async throws {
        do {
            try await applied(result)
        } catch {
            forgetUnqueuedRequest(identifier: identifier, generation: generation, context: context)
            throw error
        }
        requestLock.lock()
        defer { requestLock.unlock() }
        replacedDeliveryDates.removeValue(forKey: generation)
    }

    /// Suspends until the operation whose result is `result` has been applied, and throws the error it failed
    /// with; nothing waits on a thread.
    static func applied(_ result: ListenableFuture<androidx.work.Operation.State.SUCCESS>) async throws {
        kotlin.coroutines.suspendCoroutine<Unit> { continuation in
            // The listener also runs when the operation fails. It runs once the future is done, so get() returns or
            // throws at once, wrapping the operation's error in an ExecutionException.
            result.addListener({
                let thrown = kotlin.runCatching { result.get() }.exceptionOrNull()
                if thrown == nil {
                    continuation.resumeWith(kotlin.Result.success(Unit))
                } else {
                    let cause = (thrown as? java.util.concurrent.ExecutionException)?.cause ?? thrown!
                    continuation.resumeWith(kotlin.Result.failure(cause))
                }
            }, { $0.run() })
        }
    }

    /// Forgets the request saved as `generation`, whose work WorkManager did not queue, and cancels the work under
    /// its name: an earlier request's work outlives a failed replacement, while its saved data does not. The
    /// delivered notification the request replaced in the saved list is listed again with its date. A request
    /// removed or replaced since is left as it is.
    private static func forgetUnqueuedRequest(identifier: String, generation: String, context: Context) {
        requestLock.lock()
        defer { requestLock.unlock() }
        let replacedDeliveryDate = replacedDeliveryDates.removeValue(forKey: generation)
        guard savedRequestData(identifier: identifier, context: context)?.getString(generationKey) == generation else {
            return
        }
        NotificationAlarmReceiver.cancel(identifier: identifier, context: context)
        WorkManager.getInstance(context).cancelUniqueWork(workName(identifier))
        let preferences = context.getSharedPreferences(preferencesName, Context.MODE_PRIVATE)
        let ids = HashSet<String>(preferences.getStringSet("ids", HashSet<String>()) ?? HashSet<String>())
        let editor = preferences.edit()
        if let replacedDeliveryDate {
            ids.add(identifier)
            editor.putLong("date_" + identifier, replacedDeliveryDate)
        } else {
            ids.remove(identifier)
            editor.remove("date_" + identifier)
        }
        editor.putStringSet("ids", ids).apply()
        requestRecords(context).edit().remove(identifier).apply()
    }

    /// Claims one occurrence for either the alarm or the worker. A replacement has a new generation,
    /// while a repeat or a clock change keeps the generation and changes the fire date.
    static func deliverOccurrence(identifier: String, generation: String, fireMillis: Int64, context: Context, fromAlarm: Bool) -> ListenableWorker.Result {
        requestLock.lock()
        defer { requestLock.unlock() }
        guard let data = savedRequestData(identifier: identifier, context: context),
              data.getString(generationKey) == generation, data.getLong(fireDateKey, 0) == fireMillis else {
            return ListenableWorker.Result.success()
        }
        if fromAlarm {
            WorkManager.getInstance(context).cancelUniqueWork(workName(identifier))
        } else {
            NotificationAlarmReceiver.cancel(identifier: identifier, context: context)
        }
        return NotificationWorker.deliver(data, context: context)
    }

    /// Restores future alarms after a reboot or package update, keeping the existing worker delays.
    static func restoreAlarms(context: Context) {
        requestLock.lock()
        defer { requestLock.unlock() }
        let keys = requestRecords(context).getAll().keys.iterator()
        while keys.hasNext() {
            let identifier = keys.next() as! String
            if let data = savedRequestData(identifier: identifier, context: context) {
                NotificationAlarmReceiver.schedule(identifier: identifier, data: data, context: context)
            }
        }
    }

    /// Called by NotificationWorker once it has run a request's occurrence: enqueues the request's next
    /// occurrence when it repeats, and otherwise drops its saved data. A request removed or replaced while this
    /// occurrence ran gets no next occurrence.
    static func scheduleNextOccurrence(of data: Data, context: Context) {
        guard let identifier = data.getString(NotificationWorker.identifierKey), let generation = data.getString(generationKey) else {
            return
        }
        requestLock.lock()
        defer { requestLock.unlock() }
        guard savedRequestData(identifier: identifier, context: context)?.getString(generationKey) == generation else {
            return
        }
        guard data.getBoolean(repeatsKey, false), let next = nextOccurrence(of: data, after: Date(), in: TimeZone.current) else {
            requestRecords(context).edit().remove(identifier).apply()
            return
        }
        enqueue(identifier: identifier, data: data, generation: generation, date: next, context: context)
    }

    /// The occurrence of a repeating request that follows both `date` and the occurrence its work was due at. A
    /// calendar trigger's occurrence is its components' next wall-clock time in `timeZone`, unless the components
    /// name their own zone.
    static func nextOccurrence(of data: Data, after date: Date, in timeZone: TimeZone) -> Date? {
        let due = Date(timeIntervalSince1970: Double(data.getLong(fireDateKey, Int64(0))) / 1000.0)
        let start = due > date ? due : date
        let trigger = data.getString(triggerKey)
        if trigger == calendarTrigger {
            return UNCalendarNotificationTrigger.nextDate(matching: calendarComponents(from: data), after: start, in: timeZone)
        } else if trigger == intervalTrigger {
            let interval = data.getDouble(intervalKey, 0.0)
            guard interval > 0.0 else {
                return nil
            }
            let periods = Int(start.timeIntervalSince(due) / interval) + 1
            return due.addingTimeInterval(Double(periods) * interval)
        }
        return nil
    }

    /// The calendar trigger's components that `putRequestFields` saved in `data`.
    static func calendarComponents(from data: Data) -> DateComponents {
        let values = data.keyValueMap
        var components: [String: Int] = [:]
        for name in UNCalendarNotificationTrigger.componentNames {
            if let value = values[calendarComponentKeyPrefix + name] as? Int {
                components[name] = value
            }
        }
        return UNCalendarNotificationTrigger.dateComponents(values: components, timeZoneIdentifier: data.getString(timeZoneKey))
    }

    /// Enqueues each queued calendar request that is still ahead for its next occurrence in `timeZone`: on iOS a
    /// calendar trigger stays at its components' wall-clock time when the device's zone or clock changes, while
    /// queued work runs after the delay it was enqueued with, counted in elapsed time.
    static func rearmCalendarRequests(in timeZone: TimeZone, context: Context) async {
        // SKIP NOWARN
        let queued = await queuedNotificationIdentifiers(WorkManager.getInstance(context))
        requestLock.lock()
        defer { requestLock.unlock() }
        let now = Date()
        for identifier in queued {
            guard let data = savedRequestData(identifier: identifier, context: context), let generation = data.getString(generationKey) else {
                continue
            }
            guard let next = rearmedDate(of: data, at: now, in: timeZone) else {
                continue
            }
            enqueue(identifier: identifier, data: data, generation: generation, date: next, context: context)
        }
    }

    /// The date a queued calendar request's work is enqueued for again when the zone or clock changes at `now`:
    /// its next occurrence in `timeZone`. After a clock change that is often the date the work already has, and
    /// the work still needs its delay counted from the new clock. A request that is already due keeps its work,
    /// which posts the occurrence the system is holding back, as it does in Doze.
    static func rearmedDate(of data: Data, at now: Date, in timeZone: TimeZone) -> Date? {
        guard data.getString(triggerKey) == calendarTrigger else {
            return nil
        }
        guard data.getLong(fireDateKey, Int64(0)) > now.currentTimeMillis else {
            return nil
        }
        return UNCalendarNotificationTrigger.nextDate(matching: calendarComponents(from: data), after: now, in: timeZone)
    }

    /// Cancels the work of the requests with `identifiers`, whatever their saved dates: work can still be
    /// queued after its date. Returns as soon as the cancellations are handed to WorkManager; the work of
    /// earlier SkipUI versions is swept afterwards, off the caller's thread.
    static func removePendingRequests(identifiers: [String], context: Context) {
        cancelAndForget(identifiers: identifiers, context: context)
        guard !earlierVersionsSwept(context) else {
            return
        }
        // Only an earlier version's work lacks a work name, so a request added after this call is safe from the sweep.
        Task {
            await cancelWorkOfEarlierVersions(identifiers: identifiers, context: context)
        }
    }

    private static func cancelAndForget(identifiers: [String], context: Context) {
        let workManager = WorkManager.getInstance(context)
        requestLock.lock()
        defer { requestLock.unlock() }
        for identifier in identifiers {
            workManager.cancelUniqueWork(workName(identifier))
        }
        forgetRequests(identifiers: identifiers, context: context)
    }

    /// Cancels every request's work, and forgets the requests with `identifiers`: all that are saved.
    static func removeAllPendingRequests(identifiers: [String], context: Context) {
        requestLock.lock()
        defer { requestLock.unlock() }
        // Every notification's work carries this tag, whichever SkipUI version enqueued it, and nothing else does.
        WorkManager.getInstance(context).cancelAllWorkByTag(notificationWorkTag)
        forgetRequests(identifiers: identifiers, context: context)
        requestRecords(context).edit().clear().apply()
    }

    /// The identifiers of the notifications whose work has not run yet.
    static func queuedNotificationIdentifiers(_ workManager: WorkManager) async -> [String] {
        var identifiers: [String] = []
        for work in await notificationWork(taggedWith: notificationWorkTag, workManager) {
            if (work.info.state == WorkInfo.State.ENQUEUED || work.info.state == WorkInfo.State.BLOCKED) && !identifiers.contains(work.identifier) {
                identifiers.append(work.identifier)
            }
        }
        return identifiers
    }

    /// The unfinished work that earlier SkipUI versions enqueued, by request identifier: one request per call,
    /// tagged with the bare identifier. It is looked up the first time a process needs it; no work of that kind
    /// is enqueued any more.
    static var earlierVersionsWork: [String: [java.util.UUID]]? = nil

    /// Whether no work of earlier SkipUI versions is left, so there is none to look up.
    private static func earlierVersionsSwept(_ context: Context) -> Bool {
        return context.getSharedPreferences(preferencesName, Context.MODE_PRIVATE).getBoolean(earlierVersionsSweptKey, false)
    }

    /// Cancels the work that earlier SkipUI versions enqueued for `identifiers`. Only NotificationWorker's work is
    /// cancelled, so the app's own work is never touched, even when it shares a tag with a notification identifier.
    /// Once none is left, later calls look nothing up.
    static func cancelWorkOfEarlierVersions(identifiers: [String], context: Context) async {
        guard !earlierVersionsSwept(context) else {
            return
        }
        let workManager = WorkManager.getInstance(context)
        if earlierVersionsWork == nil {
            var found: [String: [java.util.UUID]] = [:]
            // SKIP NOWARN
            let allWork = await notificationWork(taggedWith: notificationWorkTag, workManager)
            for work in allWork {
                if work.isEarlierVersion && !work.info.state.isFinished {
                    var ids = found[work.identifier] ?? []
                    ids.append(work.info.id)
                    found[work.identifier] = ids
                }
            }
            requestLock.lock()
            if earlierVersionsWork == nil {
                earlierVersionsWork = found
            }
            requestLock.unlock()
        }
        requestLock.lock()
        defer { requestLock.unlock() }
        guard var work = earlierVersionsWork else {
            return
        }
        for identifier in identifiers {
            for id in work[identifier] ?? [] {
                workManager.cancelWorkById(id)
            }
            work[identifier] = nil
        }
        earlierVersionsWork = work
        if work.isEmpty {
            context.getSharedPreferences(preferencesName, Context.MODE_PRIVATE).edit().putBoolean(earlierVersionsSweptKey, true).apply()
        }
    }

    /// The notification work carrying `tag`, each with its request identifier: the work name tag, or the bare
    /// identifier that earlier SkipUI versions tagged it with. Only NotificationWorker's work counts. The read
    /// suspends until WorkManager answers; nothing waits on a thread.
    private static func notificationWork(taggedWith tag: String, _ workManager: WorkManager) async -> [(identifier: String, info: WorkInfo, isEarlierVersion: Bool)] {
        var work: [(identifier: String, info: WorkInfo, isEarlierVersion: Bool)] = []
        // SKIP NOWARN
        let workInfos = await workManager.getWorkInfosByTagFlow(tag).first()
        let iterator = workInfos.iterator()
        while iterator.hasNext() {
            let info = iterator.next() as! WorkInfo
            guard info.tags.contains(notificationWorkTag) else { continue }
            let tags = info.tags.iterator()
            while tags.hasNext() {
                let tag = tags.next() as! String
                if tag.hasPrefix(workNamePrefix) {
                    work.append((identifier: String(tag.dropFirst(workNamePrefix.count)), info: info, isEarlierVersion: false))
                } else if tag != notificationWorkTag {
                    work.append((identifier: tag, info: info, isEarlierVersion: true))
                }
            }
        }
        return work
    }

    private static func requestRecords(_ context: Context) -> SharedPreferences {
        return context.getSharedPreferences(requestsPreferencesName, Context.MODE_PRIVATE)
    }

    /// The work data saved for the request with `identifier`, or nil when there is none.
    static func savedRequestData(identifier: String, context: Context) -> Data? {
        guard let record = requestRecords(context).getString(identifier, nil) else {
            return nil
        }
        return decodeRecord(record)
    }

    /// The request with `identifier` as `pendingNotificationRequests` lists it, rebuilt from its saved work data,
    /// or nil once it was removed. Work that earlier SkipUI versions enqueued saved only its date, and is listed
    /// without content or trigger.
    static func pendingRequest(identifier: String, context: Context) -> UNNotificationRequest? {
        guard let data = savedRequestData(identifier: identifier, context: context) else {
            let preferences = context.getSharedPreferences(preferencesName, Context.MODE_PRIVATE)
            guard preferences.contains("date_" + identifier) else {
                return nil
            }
            return UNNotificationRequest(identifier: identifier, content: UNMutableNotificationContent(), trigger: nil)
        }
        let content = UNMutableNotificationContent()
        content.title = data.getString("title") ?? ""
        content.body = data.getString("body") ?? ""
        content.interruptionLevel = UNNotificationInterruptionLevel(rawValue: data.getInt(interruptionLevelKey, UNNotificationInterruptionLevel.active.rawValue)) ?? UNNotificationInterruptionLevel.active
        if data.getBoolean(silentKey, false) {
            content.sound = nil
        }
        var userInfo: [AnyHashable: Any] = [:]
        for (key, value) in data.keyValueMap {
            if NotificationWorker.isUserInfoKey(key), let value {
                userInfo[key] = value
            }
        }
        content.userInfo = userInfo
        return UNNotificationRequest(identifier: identifier, content: content, trigger: trigger(from: data))
    }

    /// The trigger that `putRequestFields` saved in `data`, with the date its work is due.
    static func trigger(from data: Data) -> UNNotificationTrigger? {
        let repeats = data.getBoolean(repeatsKey, false)
        let trigger = data.getString(triggerKey)
        if trigger == intervalTrigger {
            let result = UNTimeIntervalNotificationTrigger(timeInterval: data.getDouble(intervalKey, 0.0), repeats: repeats)
            result.fireDate = Date(timeIntervalSince1970: Double(data.getLong(fireDateKey, Int64(0))) / 1000.0)
            return result
        } else if trigger == calendarTrigger {
            return UNCalendarNotificationTrigger(dateMatching: calendarComponents(from: data), repeats: repeats)
        }
        return nil
    }

    /// Writes work data as JSON that keeps each value's type.
    private static func encodeRecord(_ data: Data) -> String {
        let json = org.json.JSONObject()
        for (key, value) in data.keyValueMap {
            let entry = org.json.JSONArray()
            if let value = value as? Bool {
                entry.put("b").put(value)
            } else if let value = value as? Int {
                entry.put("i").put(value)
            } else if let value = value as? Int64 {
                entry.put("l").put(value)
            } else if let value = value as? Double {
                entry.put("d").put(value)
            } else if let value = value as? String {
                entry.put("s").put(value)
            } else {
                continue
            }
            json.put(key, entry)
        }
        return json.toString()
    }

    private static func decodeRecord(_ record: String) -> Data? {
        do {
            let json = org.json.JSONObject(record)
            let builder = Data.Builder()
            let keys = json.keys()
            while keys.hasNext() {
                let key = keys.next() as! String
                let entry = json.getJSONArray(key)
                let type = entry.getString(0)
                if type == "b" {
                    builder.putBoolean(key, entry.getBoolean(1))
                } else if type == "i" {
                    builder.putInt(key, entry.getInt(1))
                } else if type == "l" {
                    builder.putLong(key, entry.getLong(1))
                } else if type == "d" {
                    builder.putDouble(key, entry.getDouble(1))
                } else {
                    builder.putString(key, entry.getString(1))
                }
            }
            return builder.build()
        } catch {
            logger.warning("ignoring an unreadable notification request: \(error)")
            return nil
        }
    }

    /// Saves the identifier and its date, so the request can be found and removed later, and its work data, from
    /// which it is listed, repeated and re-armed.
    private static func saveRequest(identifier: String, data: Data, fireMillis: Int64, context: Context) {
        let preferences = context.getSharedPreferences(preferencesName, Context.MODE_PRIVATE)
        let ids = HashSet<String>(preferences.getStringSet("ids", HashSet<String>()) ?? HashSet<String>())
        ids.add(identifier)
        preferences.edit()
            .putStringSet("ids", ids)
            .putLong("date_" + identifier, fireMillis)
            .apply()
        requestRecords(context).edit().putString(identifier, encodeRecord(data)).apply()
    }

    /// Drops the requests with `identifiers` from the saved work data, and those that have not reached their date
    /// from the saved list, which also lists delivered notifications.
    static func forgetRequests(identifiers: [String], context: Context) {
        let preferences = context.getSharedPreferences(preferencesName, Context.MODE_PRIVATE)
        let editor = preferences.edit()
        let records = requestRecords(context).edit()
        let ids = HashSet<String>(preferences.getStringSet("ids", HashSet<String>()) ?? HashSet<String>())
        let now = System.currentTimeMillis()
        for identifier in identifiers {
            NotificationAlarmReceiver.cancel(identifier: identifier, context: context)
            records.remove(identifier)
            if preferences.getLong("date_" + identifier, 0) > now {
                ids.remove(identifier)
                editor.remove("date_" + identifier)
            }
        }
        editor.putStringSet("ids", ids)
        editor.apply()
        records.apply()
    }

    private func getAllNotificationRequests() -> [(id: String, timestamp: Long)] {
        let preferences = ProcessInfo.processInfo.androidContext.getSharedPreferences("__skip_usernotifications", Context.MODE_PRIVATE)
        let ids = preferences.getStringSet("ids", nil) ?? java.util.HashSet<String>()
        
        var all: [(id: String, timestamp: Long)] = []
        let iterator = ids.iterator()
        while iterator.hasNext() {
            let id = iterator.next() as! String
            let time = preferences.getLong("date_" + id, 0)
            all.append((id: id, timestamp: time))
        }
        
        return all
    }

    private func getPendingNotificationRequests() -> [Any /* UNNotificationRequest */] {
        let now = Date().currentTimeMillis
        return getAllNotificationRequests()
            .filter { $0.timestamp > now }
            .map {
                UNNotificationRequest(identifier: $0.id, content: UNMutableNotificationContent(), trigger: nil)
            }
    }

    private func getDeliveredNotifications() -> [Any /* UNNotification */] {
        let now = Date().currentTimeMillis
        return getAllNotificationRequests()
            .filter { $0.timestamp <= now }
            .map {
                let request = UNNotificationRequest(identifier: $0.id, content: UNMutableNotificationContent(), trigger: nil)
                return UNNotification(request: request, date: Date(timeIntervalSince1970: Double($0.timestamp) / 1000.0))
            }
    }

    /// A tap that arrived before there was a delegate to receive it.
    private var pendingResponse: UNNotificationResponse?

    /// Delivers the tap on a notification this center posted, which opened the app's activity
    /// with `intent`, to the delegate's `didReceive` as the default action, as iOS does. Without a
    /// delegate yet, the tap waits for one. Any other intent is ignored. Returns whether the
    /// intent was such a tap.
    @discardableResult func receiveResponse(from intent: Intent) -> Bool {
        guard let response = UNUserNotificationCenter.response(from: intent, context: ProcessInfo.processInfo.androidContext) else {
            return false
        }
        pendingResponse = response
        deliverPendingResponse()
        return true
    }

    /// Reads the tap that launched `activity`, and the taps that reach it while it runs.
    func receiveResponses(in activity: androidx.activity.ComponentActivity) {
        if let intent = activity.intent {
            receiveResponse(from: intent)
        }
        activity.addOnNewIntentListener(NotificationResponseListener())
    }

    private func deliverPendingResponse() {
        guard let delegate, let response = pendingResponse else {
            return
        }
        pendingResponse = nil
        Task {
            await delegate.userNotificationCenter(self, didReceive: response)
        }
    }

    /// Issues the token that a tap on the notification with `identifier` must present, replacing
    /// the token of any notification posted earlier with that identifier.
    static func issueResponseToken(identifier: String, context: Context) -> String {
        let token = java.util.UUID.randomUUID().toString()
        context.getSharedPreferences("__skip_usernotifications", Context.MODE_PRIVATE).edit()
            .putString(responseTokenKey(identifier), token)
            .commit()
        return token
    }

    static func responseTokenKey(_ identifier: String) -> String {
        return "response_token_" + identifier
    }

    /// The default-action response to the tap that opened an activity with `intent`, or nil when
    /// the intent does not present the token of a notification this center posted.
    ///
    /// The activity is exported, so any app can start it with any extras; the token, which only
    /// the notification's own pending intent carries, proves the tap. It is spent here, so the
    /// launch intent the system hands an activity again when it recreates it (after a process
    /// death, or from Recents) yields no second response.
    static func response(from intent: Intent, context: Context) -> UNNotificationResponse? {
        do {
            // Reading an extra unparcels the whole bundle, which throws on a malformed one.
            guard let extras = intent.extras, let identifier = extras.getString(NotificationWorker.identifierKey), let token = extras.getString(NotificationWorker.tokenKey) else {
                return nil
            }
            let preferences = context.getSharedPreferences("__skip_usernotifications", Context.MODE_PRIVATE)
            guard token == preferences.getString(responseTokenKey(identifier), nil) else {
                return nil
            }
            preferences.edit().remove(responseTokenKey(identifier)).commit()

            var userInfo: [AnyHashable: Any] = [:]
            for key in extras.keySet() where key != NotificationWorker.identifierKey && key != NotificationWorker.tokenKey && key != NotificationWorker.dateKey {
                // NotificationWorker writes these types only.
                if let value = extras.get(key), value is String || value is Bool || value is Int || value is Double {
                    userInfo[key] = value
                }
            }
            let content = UNMutableNotificationContent()
            content.userInfo = userInfo
            let request = UNNotificationRequest(identifier: identifier, content: content, trigger: nil)
            let date = Date(timeIntervalSince1970: Double(extras.getLong(NotificationWorker.dateKey, 0)) / 1000.0)
            return UNNotificationResponse(actionIdentifier: UNNotificationDefaultActionIdentifier, notification: UNNotification(request: request, date: date))
        } catch {
            logger.warning("ignoring an unreadable intent: \(error)")
            return nil
        }
    }
    #endif
}

#if SKIP
struct NotificationResponseListener : androidx.core.util.Consumer<Intent> {
    override func accept(value: Intent) {
        UNUserNotificationCenter.current().receiveResponse(from: value)
    }
}
#endif

// SKIP @bridge
public protocol UNUserNotificationCenterDelegate {
    func userNotificationCenter(_ center: UNUserNotificationCenter, didReceive notification: UNNotificationResponse) async

    func userNotificationCenter(_ center: UNUserNotificationCenter, willPresent notification: UNNotification) async -> UNNotificationPresentationOptions

    func userNotificationCenter(_ center: UNUserNotificationCenter, openSettingsFor notification: UNNotification?)
}

extension UNUserNotificationCenterDelegate {
    public func userNotificationCenter(_ center: UNUserNotificationCenter, didReceive notification: UNNotificationResponse) async {
    }

    public func userNotificationCenter(_ center: UNUserNotificationCenter, willPresent notification: UNNotification) async -> UNNotificationPresentationOptions {
        return []
    }

    public func userNotificationCenter(_ center: UNUserNotificationCenter, openSettingsFor notification: UNNotification?) {
    }
}

public struct UNAuthorizationOptions : OptionSet {
    public let rawValue: Int

    public init(rawValue: Int) {
        self.rawValue = rawValue
    }

    public static let badge = UNAuthorizationOptions(rawValue: 1 << 0) // For bridging
    public static let sound = UNAuthorizationOptions(rawValue: 1 << 1) // For bridging
    public static let alert = UNAuthorizationOptions(rawValue: 1 << 2) // For bridging
    public static let carPlay = UNAuthorizationOptions(rawValue: 1 << 3) // For bridging
    public static let criticalAlert = UNAuthorizationOptions(rawValue: 1 << 4) // For bridging
    public static let providesAppNotificationSettings = UNAuthorizationOptions(rawValue: 1 << 5) // For bridging
    public static var provisional = UNAuthorizationOptions(rawValue: 1 << 6) // For bridging
}

// SKIP @bridge
public final class UNNotification {
    // SKIP @bridge
    public let request: UNNotificationRequest
    // SKIP @bridge
    public let date: Date

    // SKIP @bridge
    public init(request: UNNotificationRequest, date: Date) {
        self.request = request
        self.date = date
    }
}

// SKIP @bridge
public final class UNNotificationRequest : @unchecked Sendable {
    // SKIP @bridge
    public let identifier: String
    // SKIP @bridge
    public let content: UNNotificationContent
    public let trigger: UNNotificationTrigger?
    // SKIP @bridge
    public var bridgedTimeIntervalTrigger: UNTimeIntervalNotificationTrigger? {
        return trigger as? UNTimeIntervalNotificationTrigger
    }
    // SKIP @bridge
    public var bridgedCalendarTrigger: UNCalendarNotificationTrigger? {
        return trigger as? UNCalendarNotificationTrigger
    }

    // SKIP @bridge
    public init(identifier: String, content: UNNotificationContent, trigger: UNNotificationTrigger?) {
        self.identifier = identifier
        self.content = content
        self.trigger = trigger
    }

    // SKIP @bridge
    public convenience init(identifier: String, content: UNNotificationContent) {
        self.init(identifier: identifier, content: content, trigger: UNPushNotificationTrigger(repeats: false))
    }
}

public let UNNotificationDefaultActionIdentifier = "UNNotificationDefaultActionIdentifier" // For bridging
public let UNNotificationDismissActionIdentifier = "UNNotificationDismissActionIdentifier" // For bridging

// SKIP @bridge
public final class UNNotificationResponse {
    // SKIP @bridge
    public let actionIdentifier: String
    // SKIP @bridge
    public let notification: UNNotification

    @available(*, unavailable)
    public var targetScene: Any? /* UIScene? */ {
        fatalError()
    }

    // SKIP @bridge
    public init(actionIdentifier: String = "UNNotificationDefaultActionIdentifier" /* UNNotificationDefaultActionIdentifier */, notification: UNNotification) {
        self.actionIdentifier = actionIdentifier
        self.notification = notification
    }
}

// SKIP @bridge
public struct UNNotificationPresentationOptions : OptionSet {
    // SKIP @bridge
    public let rawValue: Int

    // SKIP @bridge
    public init(rawValue: Int) {
        self.rawValue = rawValue
    }

    public static let badge = UNNotificationPresentationOptions(rawValue: 1 << 0) // For bridging
    public static let banner = UNNotificationPresentationOptions(rawValue: 1 << 1) // For bridging
    public static let list = UNNotificationPresentationOptions(rawValue: 1 << 2) // For bridging
    public static let sound = UNNotificationPresentationOptions(rawValue: 1 << 3) // For bridging
    public static let alert = UNNotificationPresentationOptions(rawValue: 1 << 4) // For bridging
}

// SKIP @bridge
public class UNNotificationContent {
    // SKIP @bridge
    public var title: String
    // SKIP @bridge
    public var subtitle: String
    // SKIP @bridge
    public var body: String
    public var badge: NSNumber?
    // SKIP @bridge
    public var bridgedBadge: Int? {
        return badge?.intValue
    }
    // SKIP @bridge
    public var sound: UNNotificationSound?
    // SKIP @bridge
    public var launchImageName: String
    public var userInfo: [AnyHashable: Any]
    // SKIP @bridge
    public var bridgedUserInfo: [AnyHashable: Any] {
        return userInfo.filter { entry in
            let value = entry.value
            return value is Bool || value is Double || value is Float || value is Int || value is Int64 || value is String || value is Array<Any> || value is Dictionary<AnyHashable, Any> || value is Set<AnyHashable>
        }
    }
    // SKIP @bridge
    public var attachments: [UNNotificationAttachment]
    // SKIP @bridge
    public var categoryIdentifier: String
    // SKIP @bridge
    public var threadIdentifier: String
    // SKIP @bridge
    public var targetContentIdentifier: String?
    // SKIP @bridge
    public var summaryArgument: String
    // SKIP @bridge
    public var summaryArgumentCount: Int
    // SKIP @bridge
    public var filterCriteria: String?
    /// Chooses the notification channel the notification posts to: each level has its own importance.
    public var interruptionLevel: UNNotificationInterruptionLevel = UNNotificationInterruptionLevel.active
    // SKIP @bridge
    public var bridgedInterruptionLevel: Int {
        get {
            return interruptionLevel.rawValue
        }
        set {
            interruptionLevel = UNNotificationInterruptionLevel(rawValue: newValue) ?? UNNotificationInterruptionLevel.active
        }
    }

    public init(title: String = "", subtitle: String = "", body: String = "", badge: NSNumber? = nil, sound: UNNotificationSound? = UNNotificationSound.default, launchImageName: String = "", userInfo: [AnyHashable: Any] = [:], attachments: [UNNotificationAttachment] = [], categoryIdentifier: String = "", threadIdentifier: String = "", targetContentIdentifier: String? = nil, summaryArgument: String = "", summaryArgumentCount: Int = 0, filterCriteria: String? = nil) {
        self.title = title
        self.subtitle = subtitle
        self.body = body
        self.badge = badge
        self.sound = sound
        self.launchImageName = launchImageName
        self.userInfo = userInfo
        self.attachments = attachments
        self.categoryIdentifier = categoryIdentifier
        self.threadIdentifier = threadIdentifier
        self.targetContentIdentifier = targetContentIdentifier
        self.summaryArgument = summaryArgument
        self.summaryArgumentCount = summaryArgumentCount
        self.filterCriteria = filterCriteria
    }

    // SKIP @bridge
    public static func bridgedContent(title: String, subtitle: String, body: String, badge: Int?, sound: UNNotificationSound?, launchImageName: String, userInfo: [AnyHashable: Any], attachments: [UNNotificationAttachment], categoryIdentifier: String, threadIdentifier: String, targetContentIdentifier: String?, summaryArgument: String, summaryArgumentCount: Int, filterCriteria: String?) -> UNNotificationContent {
        return UNNotificationContent(title: title, subtitle: subtitle, body: body, badge: badge == nil ? nil : NSNumber(value: Int32(badge!)), sound: sound, launchImageName: launchImageName, userInfo: userInfo, attachments: attachments, categoryIdentifier: categoryIdentifier, threadIdentifier: threadIdentifier, targetContentIdentifier: targetContentIdentifier, summaryArgument: summaryArgument, summaryArgumentCount: summaryArgumentCount, filterCriteria: filterCriteria)
    }
}

public final class UNMutableNotificationContent : UNNotificationContent {
    public override var title: String {
        get { super.title }
        set { super.title = newValue }
    }
    public override var subtitle: String {
        get { super.subtitle }
        set { super.subtitle = newValue }
    }
    public override var body: String {
        get { super.body }
        set { super.body = newValue }
    }
    public override var badge: NSNumber? {
        get { super.badge }
        set { super.badge = newValue }
    }
    public override var sound: UNNotificationSound? {
        get { super.sound }
        set { super.sound = newValue }
    }
    public override var launchImageName: String {
        get { super.launchImageName }
        set { super.launchImageName = newValue }
    }
    public override var userInfo: [AnyHashable: Any] {
        get { super.userInfo }
        set { super.userInfo = newValue }
    }
    public override var attachments: [UNNotificationAttachment] {
        get { super.attachments }
        set { super.attachments = newValue }
    }
    public override var categoryIdentifier: String {
        get { super.categoryIdentifier }
        set { super.categoryIdentifier = newValue }
    }
    public override var threadIdentifier: String {
        get { super.threadIdentifier }
        set { super.threadIdentifier = newValue }
    }
    public override var targetContentIdentifier: String? {
        get { super.targetContentIdentifier }
        set { super.targetContentIdentifier = newValue }
    }
    public override var summaryArgument: String {
        get { super.summaryArgument }
        set { super.summaryArgument = newValue }
    }
    public override var summaryArgumentCount: Int {
        get { super.summaryArgumentCount }
        set { super.summaryArgumentCount = newValue }
    }
    public override var filterCriteria: String? {
        get { super.filterCriteria }
        set { super.filterCriteria = newValue }
    }
    public override var interruptionLevel: UNNotificationInterruptionLevel {
        get { super.interruptionLevel }
        set { super.interruptionLevel = newValue }
    }
}

public enum UNNotificationInterruptionLevel : Int, @unchecked Sendable {
    case passive = 0
    case active = 1
    case timeSensitive = 2
    case critical = 3
}

// SKIP @bridge
public final class UNNotificationSound {
    public let name: UNNotificationSoundName
    // SKIP @bridge
    public var bridgedName: String {
        return name.rawValue
    }
    // SKIP @bridge
    public let volume: Float

    // SKIP @bridge
    public static var `default`: UNNotificationSound {
        return UNNotificationSound(named: UNNotificationSoundName(rawValue: "default"))
    }

    // SKIP @bridge
    public static var defaultCriticalSound: UNNotificationSound {
        return UNNotificationSound(named: UNNotificationSoundName(rawValue: "default_critical"))
    }

    // SKIP @bridge
    public static func defaultCriticalSound(withAudioVolume volume: Float) -> UNNotificationSound {
        return UNNotificationSound(named: UNNotificationSoundName(rawValue: "default_critical"), volume: volume)
    }

    public init(named name: UNNotificationSoundName, volume: Float = Float(0.0)) {
        self.name = name
        self.volume = volume
    }

    // SKIP @bridge
    public convenience init(named name: String, volume: Float) {
        self.init(named: UNNotificationSoundName(rawValue: name), volume: volume)
    }

    public static func soundNamed(_ name: UNNotificationSoundName) -> UNNotificationSound {
        return UNNotificationSound(named: name)
    }
}

public struct UNNotificationSoundName: RawRepresentable, Hashable {
    public let rawValue: String

    public init(rawValue: String) {
        self.rawValue = rawValue
    }
}

public let UNNotificationAttachmentOptionsTypeHintKey = "UNNotificationAttachmentOptionsTypeHintKey"
public let UNNotificationAttachmentOptionsThumbnailHiddenKey = "UNNotificationAttachmentOptionsThumbnailHiddenKey"
public let UNNotificationAttachmentOptionsThumbnailClippingRectKey = "UNNotificationAttachmentOptionsThumbnailClippingRectKey"
public let UNNotificationAttachmentOptionsThumbnailTimeKey = "UNNotificationAttachmentOptionsThumbnailTimeKey"

// SKIP @bridge
public class UNNotificationAttachment {
    // SKIP @bridge
    public let identifier: String
    // SKIP @bridge
    public let url: URL
    // SKIP @bridge
    public let type: String
    // SKIP @bridge
    public let timeShift: TimeInterval

    // SKIP @bridge
    public init(identifier: String, url: URL, type: String = "public.data", timeShift: TimeInterval = 0) {
        self.identifier = identifier
        self.url = url
        self.type = type
        self.timeShift = timeShift
    }

    public static func attachment(withIdentifier identifier: String, url: URL, options: [AnyHashable: Any]? = nil) throws -> UNNotificationAttachment {
        return UNNotificationAttachment(identifier: identifier, url: url, type: "public.data")
    }
}

// SKIP @bridge
public class UNNotificationTrigger {
    
    // SKIP @bridge
    public let repeats: Bool

    // SKIP @bridge
    public init(repeats: Bool) {
        self.repeats = repeats
    }
}

// SKIP @bridge
public final class UNTimeIntervalNotificationTrigger: UNNotificationTrigger {
    
    // SKIP @bridge
    public let timeInterval: TimeInterval
    /// The date the request fires, once it is scheduled.
    var fireDate: Date?
    // SKIP @bridge
    public var bridgedFireDate: Date? {
        return fireDate
    }

    // SKIP @bridge
    public init(timeInterval: TimeInterval, repeats: Bool) {
        self.timeInterval = timeInterval
        super.init(repeats: repeats)
    }

    // SKIP @bridge
    public func nextTriggerDate() -> Date? {
        let now = Date()
        guard let fireDate else {
            return now.addingTimeInterval(self.timeInterval)
        }
        guard fireDate <= now else {
            return fireDate
        }
        // A trigger that has fired has a next date only when it repeats.
        guard repeats && timeInterval > 0.0 else {
            return nil
        }
        let periods = Int(now.timeIntervalSince(fireDate) / timeInterval) + 1
        return fireDate.addingTimeInterval(Double(periods) * timeInterval)
    }
}

// SKIP @bridge
public final class UNCalendarNotificationTrigger: UNNotificationTrigger {
    
    // SKIP @bridge
    public let dateComponents: Any /* DateComponents */
    
    // SKIP @bridge
    public init(dateMatching dateComponents: Any /* DateComponents */, repeats: Bool) {
        self.dateComponents = dateComponents
        super.init(repeats: repeats)
    }

    /// A trigger from components that a bridge can carry: each set component's value by its name in
    /// `componentNames`, and the identifier of the time zone the components name, if any.
    // SKIP @bridge
    public static func bridgedTrigger(components: [String: Int], timeZoneIdentifier: String?, repeats: Bool) -> UNCalendarNotificationTrigger {
        return UNCalendarNotificationTrigger(dateMatching: dateComponents(values: components, timeZoneIdentifier: timeZoneIdentifier), repeats: repeats)
    }

    // SKIP @bridge
    public var bridgedComponents: [String: Int] {
        return UNCalendarNotificationTrigger.componentValues(of: dateComponents as! DateComponents)
    }

    // SKIP @bridge
    public var bridgedTimeZoneIdentifier: String? {
        return (dateComponents as! DateComponents).timeZone?.identifier
    }

    // SKIP @bridge
    public func nextTriggerDate() -> Date? {
        let now = Date()
        guard let nextDate = UNCalendarNotificationTrigger.nextDate(matching: dateComponents as! DateComponents, after: now, in: TimeZone.current) else {
            return nil
        }

        if !self.repeats && nextDate <= now {
            return nil
        }

        return nextDate
    }

    /// The first time after `date` that matches `components`, in the current calendar: at the components'
    /// wall-clock time in their own time zone, or in `timeZone` when they name none. A time that a
    /// daylight-saving change skips falls on the next existing time; one it repeats, on its first instance.
    public static func nextDate(matching components: DateComponents, after date: Date, in timeZone: TimeZone) -> Date? {
        var calendar = components.calendar ?? Calendar.current
        calendar.timeZone = components.timeZone ?? timeZone
        var matching = components
        matching.calendar = nil
        matching.timeZone = nil
        return calendar.nextDate(after: date, matching: matching, matchingPolicy: .nextTime, repeatedTimePolicy: .first, direction: .forward)
    }

    /// The names of the components a calendar trigger carries across a bridge and in its saved work data.
    static let componentNames = ["era", "year", "month", "day", "hour", "minute", "second", "nanosecond", "weekday", "weekdayOrdinal", "quarter", "weekOfMonth", "weekOfYear", "yearForWeekOfYear"]

    /// Each component set in `components`, by its name in `componentNames`.
    static func componentValues(of components: DateComponents) -> [String: Int] {
        var values: [String: Int] = [:]
        if let era = components.era { values["era"] = era }
        if let year = components.year { values["year"] = year }
        if let month = components.month { values["month"] = month }
        if let day = components.day { values["day"] = day }
        if let hour = components.hour { values["hour"] = hour }
        if let minute = components.minute { values["minute"] = minute }
        if let second = components.second { values["second"] = second }
        if let nanosecond = components.nanosecond { values["nanosecond"] = nanosecond }
        if let weekday = components.weekday { values["weekday"] = weekday }
        if let weekdayOrdinal = components.weekdayOrdinal { values["weekdayOrdinal"] = weekdayOrdinal }
        if let quarter = components.quarter { values["quarter"] = quarter }
        if let weekOfMonth = components.weekOfMonth { values["weekOfMonth"] = weekOfMonth }
        if let weekOfYear = components.weekOfYear { values["weekOfYear"] = weekOfYear }
        if let yearForWeekOfYear = components.yearForWeekOfYear { values["yearForWeekOfYear"] = yearForWeekOfYear }
        return values
    }

    /// The components that `componentValues(of:)` named, in the time zone with `timeZoneIdentifier`.
    static func dateComponents(values: [String: Int], timeZoneIdentifier: String?) -> DateComponents {
        var components = DateComponents()
        if let timeZoneIdentifier {
            components.timeZone = TimeZone(identifier: timeZoneIdentifier)
        }
        components.era = values["era"]
        components.year = values["year"]
        components.month = values["month"]
        components.day = values["day"]
        components.hour = values["hour"]
        components.minute = values["minute"]
        components.second = values["second"]
        components.nanosecond = values["nanosecond"]
        components.weekday = values["weekday"]
        components.weekdayOrdinal = values["weekdayOrdinal"]
        components.quarter = values["quarter"]
        components.weekOfMonth = values["weekOfMonth"]
        components.weekOfYear = values["weekOfYear"]
        components.yearForWeekOfYear = values["yearForWeekOfYear"]
        return components
    }
}

public final class UNLocationNotificationTrigger: UNNotificationTrigger {
    public let region: Any /* CLRegion */

    public init(region: Any /* CLRegion */, repeats: Bool) {
        self.region = region
        super.init(repeats: repeats)
    }
}

public final class UNPushNotificationTrigger: UNNotificationTrigger {
    public override init(repeats: Bool) {
        super.init(repeats: repeats)
    }
}

// SKIP @bridge
public enum UNAuthorizationStatus : Int, @unchecked Sendable {
    case notDetermined = 0
    case denied = 1
    case authorized = 2
    @available(iOS 12.0, *)
    case provisional = 3
    @available(iOS 14.0, *)
    case ephemeral = 4
}

@available(iOS 11.0, *)
public enum UNShowPreviewsSetting : Int, @unchecked Sendable {
    case always = 0
    case whenAuthenticated = 1
    case never = 2
}

public enum UNNotificationSetting : Int, @unchecked Sendable {
    case notSupported = 0
    case disabled = 1
    case enabled = 2
}

public enum UNAlertStyle : Int, @unchecked Sendable {
    case none = 0
    case banner = 1
    case alert = 2
}

// SKIP @bridge
public class UNNotificationSettings : NSObject {
    private let _authorizationStatus: UNAuthorizationStatus
    
    // SKIP @bridge
    public var authorizationStatus: UNAuthorizationStatus {
        return _authorizationStatus
    }
    
    public init(authorizationStatus: UNAuthorizationStatus) {
        self._authorizationStatus = authorizationStatus
        super.init()
    }

    @available(*, unavailable)
    public var soundSetting: UNNotificationSetting {
        fatalError()
    }

    @available(*, unavailable)
    public var badgeSetting: UNNotificationSetting {
        fatalError()
    }

    @available(*, unavailable)
    public var alertSetting: UNNotificationSetting {
        fatalError()
    }

    @available(*, unavailable)
    public var notificationCenterSetting: UNNotificationSetting {
        fatalError()
    }

    @available(*, unavailable)
    public var lockScreenSetting: UNNotificationSetting {
        fatalError()
    }

    @available(*, unavailable)
    public var carPlaySetting: UNNotificationSetting {
        fatalError()
    }

    @available(*, unavailable)
    public var alertStyle: UNAlertStyle {
        fatalError()
    }

    @available(iOS 11.0, *)
    @available(*, unavailable)
    public var showPreviewsSetting: UNShowPreviewsSetting {
        fatalError()
    }

    @available(iOS 12.0, *)
    @available(*, unavailable)
    public var criticalAlertSetting: UNNotificationSetting {
        fatalError()
    }

    @available(iOS 12.0, *)
    @available(*, unavailable)
    public var providesAppNotificationSettings: Bool {
        fatalError()
    }

    @available(iOS 13.0, *)
    @available(*, unavailable)
    public var announcementSetting: UNNotificationSetting {
        fatalError()
    }

    @available(iOS 15.0, *)
    @available(*, unavailable)
    public var timeSensitiveSetting: UNNotificationSetting {
        fatalError()
    }

    @available(iOS 15.0, *)
    @available(*, unavailable)
    public var scheduledDeliverySetting: UNNotificationSetting {
        fatalError()
    }

    @available(iOS 15.0, *)
    @available(*, unavailable)
    public var directMessagesSetting: UNNotificationSetting {
        fatalError()
    }
}

#if SKIP
public class NotificationWorker : Worker {
    /// The extra that carries a notification's request identifier on the intent its tap opens,
    /// which also marks the intent as a tap.
    static let identifierKey = "skip.ui.UNNotificationRequest.identifier"
    /// The extra that carries the time the notification was posted, in milliseconds.
    static let dateKey = "skip.ui.UNNotification.date"
    /// The extra that carries the token proving the intent came from the notification.
    static let tokenKey = "skip.ui.UNNotificationResponse.token"

    public init(context: Context, params: WorkerParameters) {
        super.init(context, params)
    }
    
    public override func doWork() -> ListenableWorker.Result {
        let inputData = getInputData()
        let context = getApplicationContext()
        if let identifier = inputData.getString(NotificationWorker.identifierKey),
           let generation = inputData.getString(UNUserNotificationCenter.generationKey) {
            return UNUserNotificationCenter.deliverOccurrence(identifier: identifier, generation: generation, fireMillis: inputData.getLong(UNUserNotificationCenter.fireDateKey, 0), context: context, fromAlarm: false)
        }
        // Older versions queued work without saving the full request.
        return NotificationWorker.deliver(inputData, context: context)
    }

    /// Posts the current occurrence and advances its schedule even if posting fails.
    static func deliver(_ inputData: Data, context: Context) -> ListenableWorker.Result {
        // A repeating request's next occurrence is enqueued even when posting this one throws, as it does for an
        // icon that no longer resolves. The enqueue comes after posting: it replaces this work, and WorkManager
        // runs this work again after a process death only while it is still the work under its name.
        let error = kotlin.runCatching { postNotification(inputData, context: context) }.exceptionOrNull()
        UNUserNotificationCenter.scheduleNextOccurrence(of: inputData, context: context)
        if let error {
            android.util.Log.e("SkipUI", "Could not post notification \(inputData.getString(NotificationWorker.identifierKey) ?? "")", error)
            return ListenableWorker.Result.failure()
        }
        return ListenableWorker.Result.success()
    }

    /// Posts the notification that the work data describes.
    private static func postNotification(_ inputData: Data, context: Context) {
        let id = inputData.getInt("id", 0)
        let title = inputData.getString("title") ?? ""
        let body = inputData.getString("body") ?? ""
        let imageAttachmentUrl = inputData.getString("image_url")
        
        let intent = context.getPackageManager().getLaunchIntentForPackage(context.getPackageName())
        intent?.addFlags(android.content.Intent.FLAG_ACTIVITY_CLEAR_TOP)
        
        let bundle = android.os.Bundle()
        let allData = inputData.keyValueMap
        for (key, value) in allData where key == NotificationWorker.identifierKey || NotificationWorker.isUserInfoKey(key) {
            if let s = value as? String {
                bundle.putString(key, s)
            } else if let b = value as? Bool {
                bundle.putBoolean(key, b)
            } else if let i = value as? Int {
                bundle.putInt(key, i)
            } else if let d = value as? Double {
                bundle.putDouble(key, d)
            } else {
                bundle.putString(key, value.toString())
            }
        }
        bundle.putLong(NotificationWorker.dateKey, System.currentTimeMillis())
        if let identifier = inputData.getString(NotificationWorker.identifierKey) {
            bundle.putString(NotificationWorker.tokenKey, UNUserNotificationCenter.issueResponseToken(identifier: identifier, context: context))
        }
        intent?.putExtras(bundle)
        
        // Create the notification channel.
        let level = UNNotificationInterruptionLevel(rawValue: inputData.getInt(UNUserNotificationCenter.interruptionLevelKey, UNNotificationInterruptionLevel.active.rawValue)) ?? UNNotificationInterruptionLevel.active
        let silent = inputData.getBoolean(UNUserNotificationCenter.silentKey, false)
        let channel = NotificationWorker.channel(level: level, silent: silent)
        let notificationManager = context.getSystemService(Context.NOTIFICATION_SERVICE) as! NotificationManager
        if Build.VERSION.SDK_INT >= Build.VERSION_CODES.O {
            notificationManager.createNotificationChannel(NotificationWorker.notificationChannel(channel, context: context))
        }

        // Build the notification.
        let pendingIntent = PendingIntent.getActivity(context, id, intent, PendingIntent.FLAG_IMMUTABLE | PendingIntent.FLAG_UPDATE_CURRENT)
        let builder = NotificationCompat.Builder(context, channel.id)
            .setContentTitle(title)
            .setContentText(body)
            .setAutoCancel(true)
            .setContentIntent(pendingIntent)
            .setPriority(channel.priority)
            .setSilent(channel.silent)
        
        // Update the notification icon.
        if let url = imageAttachmentUrl {
            builder.setSmallIcon(IconCompat.createWithContentUri(url))
        } else {
            // Notification icon: must be a resource with transparent background and white logo
            // eg: to be used as a default icon must be added in the AndroidManifest.xml with the following code:
            // <meta-data
            // android:name="com.google.firebase.messaging.default_notification_icon"
            // android:resource="@drawable/ic_notification" />
            var resId = context.getResources().getIdentifier("ic_notification", "drawable", context.getPackageName())
            if resId == 0 {
                resId = context.getResources().getIdentifier("ic_launcher", "mipmap", context.getPackageName())
            }
            // createWithResource throws when the id is 0, which fails the worker and
            // the notification is never posted. A platform status icon always exists.
            // createWithResource records the package of the Context it is given, so a
            // framework id is not found in the app package. Load it from the android package.
            if resId == 0 {
                let androidContext = context.createPackageContext("android", 0)
                builder.setSmallIcon(IconCompat.createWithResource(androidContext, android.R.drawable.stat_notify_chat))
            } else {
                builder.setSmallIcon(IconCompat.createWithResource(context, resId))
            }
        }
        
        // Display the notification.
        notificationManager.notify(id, builder.build())
    }

    /// Whether the work data `key` carries a value of the request's `userInfo`.
    static func isUserInfoKey(_ key: String) -> Bool {
        return key != "title" && key != "body" && key != "id" && key != "image_url" && key != identifierKey && !key.hasPrefix(UNUserNotificationCenter.requestKeyPrefix)
    }

    /// A notification channel: its importance and sound are fixed once it exists, so each combination of
    /// interruption level and sound has its own.
    struct Channel {
        let id: String
        /// The name the system's settings show, unless the app has a string resource named after `id`.
        let name: String
        let importance: Int
        /// The importance before Android 8, which set it per notification.
        let priority: Int
        let silent: Bool
    }

    /// The channel for `level` and sound. An active notification with sound posts to the channel that every
    /// notification posted to before each level had its own.
    static func channel(level: UNNotificationInterruptionLevel, silent: Bool) -> Channel {
        switch level {
        case UNNotificationInterruptionLevel.passive:
            // A low-importance channel makes no sound either way.
            return Channel(id: "skip.ui.notifications.passive", name: "Passive", importance: NotificationManager.IMPORTANCE_LOW, priority: NotificationCompat.PRIORITY_LOW, silent: false)
        case UNNotificationInterruptionLevel.active:
            if silent {
                return Channel(id: "skip.ui.notifications.active.silent", name: "Silent", importance: NotificationManager.IMPORTANCE_DEFAULT, priority: NotificationCompat.PRIORITY_DEFAULT, silent: true)
            }
            // Match AndroidManifest.xml; the name is the app's.
            return Channel(id: "tools.skip.firebase.messaging", name: "", importance: NotificationManager.IMPORTANCE_DEFAULT, priority: NotificationCompat.PRIORITY_DEFAULT, silent: false)
        case UNNotificationInterruptionLevel.timeSensitive:
            if silent {
                return Channel(id: "skip.ui.notifications.timeSensitive.silent", name: "Time Sensitive, Silent", importance: NotificationManager.IMPORTANCE_HIGH, priority: NotificationCompat.PRIORITY_HIGH, silent: true)
            }
            return Channel(id: "skip.ui.notifications.timeSensitive", name: "Time Sensitive", importance: NotificationManager.IMPORTANCE_HIGH, priority: NotificationCompat.PRIORITY_HIGH, silent: false)
        case UNNotificationInterruptionLevel.critical:
            if silent {
                return Channel(id: "skip.ui.notifications.critical.silent", name: "Critical, Silent", importance: NotificationManager.IMPORTANCE_HIGH, priority: NotificationCompat.PRIORITY_MAX, silent: true)
            }
            return Channel(id: "skip.ui.notifications.critical", name: "Critical", importance: NotificationManager.IMPORTANCE_HIGH, priority: NotificationCompat.PRIORITY_MAX, silent: false)
        }
    }

    /// The Android channel for `channel`, named by the app's string resource named after the channel's ID
    /// (`skip_ui_notifications_timeSensitive` for `skip.ui.notifications.timeSensitive`) when it has one.
    static func notificationChannel(_ channel: Channel, context: Context) -> NotificationChannel {
        var name = channel.name
        let resource = context.getResources().getIdentifier(channel.id.replacingOccurrences(of: ".", with: "_"), "string", context.getPackageName())
        if resource != 0 {
            name = context.getString(resource)
        } else if name.isEmpty {
            name = context.getApplicationInfo().loadLabel(context.getPackageManager()).toString()
        }
        let notificationChannel = NotificationChannel(channel.id, name, channel.importance)
        if channel.silent {
            notificationChannel.setSound(nil, nil)
        }
        return notificationChannel
    }
}

/// Wakes the app for scheduled notifications when the host has opted into exact alarms.
/// Only the occurrence identity travels in the intent. The content stays in private storage.
public class NotificationAlarmReceiver : BroadcastReceiver {
    public init() {
        super.init()
    }

    /// Identifies the alarm for `identifier` independently of its scheduled time.
    private static func alarmIntent(_ identifier: String, context: Context) -> Intent {
        // Intent extras do not distinguish PendingIntents, and request identifier hashes can collide.
        return Intent(context, NotificationAlarmReceiver.self.java).setAction(UNUserNotificationCenter.workName(identifier))
    }

    /// Schedules the saved occurrence when exact alarms are available. The worker remains queued as a fallback.
    static func schedule(identifier: String, data: Data, context: Context) {
        let fireMillis = data.getLong(UNUserNotificationCenter.fireDateKey, 0)
        guard fireMillis > System.currentTimeMillis(), let generation = data.getString(UNUserNotificationCenter.generationKey) else {
            cancel(identifier: identifier, context: context)
            return
        }
        let manager = context.getSystemService(Context.ALARM_SERVICE) as! AlarmManager
        guard Build.VERSION.SDK_INT < 31 || manager.canScheduleExactAlarms() else {
            return
        }
        let intent = alarmIntent(identifier, context: context)
            .putExtra(NotificationWorker.identifierKey, identifier)
            .putExtra(UNUserNotificationCenter.generationKey, generation)
            .putExtra(UNUserNotificationCenter.fireDateKey, fireMillis)
        let pending = PendingIntent.getBroadcast(context, 0, intent, PendingIntent.FLAG_IMMUTABLE | PendingIntent.FLAG_UPDATE_CURRENT)
        do {
            manager.setExactAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, fireMillis, pending)
        } catch {
            // Access may change between the check and scheduling, or the app may reach its alarm limit.
            pending.cancel()
            logger.warning("Using notification work after exact alarm scheduling failed: \(error)")
        }
    }

    /// Cancels the alarm for `identifier` without creating a pending intent if none exists.
    static func cancel(identifier: String, context: Context) {
        if let pending = PendingIntent.getBroadcast(context, 0, alarmIntent(identifier, context: context), PendingIntent.FLAG_IMMUTABLE | PendingIntent.FLAG_NO_CREATE) {
            let manager = context.getSystemService(Context.ALARM_SERVICE) as! AlarmManager
            manager.cancel(pending)
            pending.cancel()
        }
    }

    /// Restores alarms after a system broadcast or delivers the occurrence identified by the alarm intent.
    public override func onReceive(context: Context, intent: Intent) {
        if intent.action == Intent.ACTION_BOOT_COMPLETED || intent.action == Intent.ACTION_MY_PACKAGE_REPLACED {
            UNUserNotificationCenter.restoreAlarms(context: context)
            return
        }
        guard let identifier = intent.getStringExtra(NotificationWorker.identifierKey),
              let generation = intent.getStringExtra(UNUserNotificationCenter.generationKey) else {
            return
        }
        let fireMillis = intent.getLongExtra(UNUserNotificationCenter.fireDateKey, 0)
        _ = UNUserNotificationCenter.deliverOccurrence(identifier: identifier, generation: generation, fireMillis: fireMillis, context: context, fromAlarm: true)
    }
}

/// Re-arms the calendar requests when the device's time zone or clock changes, so each fires at its components'
/// wall-clock time where the device is, as on iOS. SkipUI's manifest registers it.
public class NotificationTimeChangeReceiver : BroadcastReceiver {
    public init() {
        super.init()
    }

    public override func onReceive(context: Context, intent: Intent) {
        guard intent.action == Intent.ACTION_TIMEZONE_CHANGED || intent.action == Intent.ACTION_TIME_CHANGED else {
            return
        }
        // The broadcast names the new zone, which the process's default zone may not have adopted yet.
        var timeZone = TimeZone.current
        if let identifier = intent.getStringExtra(Intent.EXTRA_TIMEZONE), let named = TimeZone(identifier: identifier) {
            timeZone = named
        }
        let applicationContext = context.getApplicationContext()
        let result = goAsync()
        Task {
            await UNUserNotificationCenter.rearmCalendarRequests(in: timeZone, context: applicationContext)
            result.finish()
        }
    }
}
#endif
#endif
