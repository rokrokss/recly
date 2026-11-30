import Foundation
import os
import ReclyCore
import RecKit
import SwiftUI
import WatchConnectivity
import WidgetKit

/// docs/13: the phone's four tabs. Named so that a screen can send the user to another one — the
/// Mac opens a window for that, and a phone switches tabs.
enum PhoneTab: Hashable {
    case record
    case recordings
    case settings
}

/// docs/13 I2·I3: the iPhone's screens, as one model — the macOS `MenuModel` with a phone's entry
/// points instead of a menu bar. It owns the one `CoreBridge`, the one recorder and the one
/// executor for the life of the process, because the screen, the Live Activity's stop button and
/// Siri all have to be stopping the same recording, and the list has to be showing the queue the
/// executor is running.
@MainActor
final class RecordingModel: ObservableObject, RecordingCommands {
    /// One for the process. The intents reach the model through this too — an app launched into the
    /// background to serve `StopRecordingIntent` must find the recorder that is running, not a
    /// second one that knows nothing.
    static let shared = RecordingModel()

    /// What the recorder says it is doing. The screen is drawn from this and nothing else.
    @Published private(set) var state: RecorderState = .idle
    let playbackGate = RecordingPlaybackGate()
    /// The line under the button when nothing is being recorded.
    ///
    /// docs/07 rule 3: a *key*, resolved by [status] where the screen draws it, so a note already
    /// on screen follows a language change. [AppStrings.localized] hands a sentence it does not
    /// know back unchanged.
    @Published private(set) var note = "Opening" {
        // The message belongs to the note it was set with; a new note has none until it says so.
        didSet { statusMessage = nil }
    }
    /// docs/07 rule 3: a start the disconnect refused, said on the Record screen where the start was
    /// asked for — RecKit's message rather than a key of this app's, so it is kept as the message
    /// and resolved by [status], as the Mac's own slot is. It outranks the note while it stands.
    @Published private(set) var statusMessage: UiMessage?
    @Published private(set) var processing: ProcessingSettingsModel?
    /// docs/03 "Storage location": Google Drive or the app's iCloud folder, for the settings' storage block.
    @Published private(set) var storage: StorageChoice?
    /// docs/05 "Fixed processing settings": the one speech-model download, shared by the settings row, the
    /// banner, a waiting recording's row and the Record tab's first-run card.
    @Published private(set) var modelDownload: ModelDownload?
    /// docs/09 screen principle 2: the waveform of a recording this phone finalized or received from the
    /// watch, decoded in the background and kept, so its detail opens with the bars already there.
    private var waveforms: WaveformPrecompute?
    /// "Not now" on the first-run card, remembered on this phone so the card does not come back.
    @Published var modelPromptDismissed: Bool = Defaults.modelPromptDismissed {
        didSet { Defaults.modelPromptDismissed = modelPromptDismissed }
    }
    @Published private(set) var elapsed = ""
    /// False until the core is open: there is nothing to record against before that.
    @Published private(set) var isReady = false
    /// docs/03: the title is asked for *after* the recording has ended, and the job is queued once
    /// the answer is in. Non-nil is the prompt on screen.
    @Published var naming: Naming?
    /// docs/13 deliverable 1: a refusal is not something the app can retry its way out of, so the
    /// screen offers the one thing that can undo it — Settings.
    @Published var microphoneDenied = false
    /// docs/13 I3 "list": the last five recordings, refreshed after every executor pass.
    @Published private(set) var recents: [RecentItem] = []
    @Published private(set) var recentsLoading = true
    /// The signed-in Google account, or nil.
    @Published private(set) var account: String?
    /// docs/07 rule 3: what became of the last sign-in attempt, kept as the failure rather than as
    /// words — [authNote] makes the sentence where the settings tab draws it.
    @Published private(set) var authError: Error?
    /// docs/09 screen principle 5: where the settings tab's Connect is, which its button shows in place —
    /// "…" while the sign-in runs, ✓ when Drive is connected, and back to itself when it was not.
    @Published private(set) var signInState: ProcessingState = .idle
    @Published private(set) var transferPrivacy: TransferPrivacyModel?
    @Published var privacyPresented = false
    /// docs/15 §10: the ChatGPT section's sign-in, and the connection a summary uses. Nil until the core is open.
    @Published private(set) var chatGpt: ChatGptSettingsModel?
    /// docs/09 trend 2: where the one operation a ledger row can start — an upload now, a retry —
    /// actually is. `ProcessingButton` owns the *window* around it and this owns the truth, so a
    /// retry that took two seconds looks like two seconds and one that was refused wears no ✓.
    @Published private(set) var action: ProcessingState = .idle
    /// docs/09 screen principle 1·4: this install, for the dashboard's header and the About block. Empty
    /// until the core is open, which is the only thing that knows it.
    @Published private(set) var deviceId = ""
    /// Which of the tabs is on screen, so an action taken on one can land on another —
    /// docs/08 "Errors": "check the key" is on the list and the settings it means are a tab away.
    @Published var tab: PhoneTab = .record {
        // The line under the record button is news from the last start or stop; it does not wait
        // on the tab for the user to come back to it.
        didSet {
            if tab != .record, state == .idle { note = "Waiting" }
        }
    }
    /// docs/03 "Naming rules": why the last import left nothing behind — a core code, said under
    /// `Could not import this file` in the list.
    @Published private(set) var importFailure: String?

    /// A recording that has ended and has not been named yet.
    struct Naming: Identifiable, Equatable {
        let id: String
        var title = ""
    }

    /// docs/10: the user-fixable failures across the queue, folded one line per reason — the
    /// banner at the top of the list, and the local notifications.
    @Published private(set) var alerts: [JobAlert] = []
    /// docs/07 rule 3: what the last delete, disconnect or refused retry had to say, kept as a message
    /// rather than as words so a line still on screen answers a language change.
    @Published private(set) var message: UiMessage? { didSet { messageFailed = false } }
    /// docs/09 "The tone of a status sentence": [message] says a failure — a delete that could not reach the
    /// storage copy — rather than something waiting or blocked.
    @Published private(set) var messageFailed = false
    /// Non-nil while the docs/03 delete dialog is up.
    @Published var deleteRequest: DeleteRequest?
    /// Non-nil while the docs/03 disconnect warning is up, with the count it has to name.
    @Published var disconnectPrompt: DisconnectPrompt?
    /// docs/06: how far the last disconnect got, and so whether one is still owed. Stored, because
    /// a relaunch is the most likely place the retry happens from — the account is gone by then and
    /// this is the only thing that keeps the Disconnect row on screen.
    @Published private(set) var disconnectPhase = DisconnectDefaults.phase
    /// docs/03: true while Google is still listing Recly because the revoke failed. It outlives the
    /// disconnect, the phase and the account — only the user's own word clears it.
    @Published private(set) var revokeDebt = DisconnectDefaults.revokeDebt
    /// docs/12 M8: true while the consent reminder is up and the recording is waiting on it.
    @Published var consentPrompt = false
    /// docs/08 "Organizing": true while the consent to organize is up, before a start from this screen. The recording
    /// starts whatever the answer.
    @Published var organizeConsentPrompt = false
    /// docs/15 "iPhone providers": the destinations a start from this screen was refused for, while the dialog
    /// that says so is up; empty otherwise.
    @Published private(set) var missingDestinations: [TransferTarget] = []
    /// docs/08 "Organizing": the notes of the recording being made, as they arrive — under the waveform.
    @Published private(set) var liveNotes: RecordingNotes?
    /// docs/12 M8 · ADR-011: on until the user turns it off. Switching it back on means "ask me
    /// again", so it clears the answer too — a switch that could never make the reminder appear
    /// again would be a dead one.
    @Published var consentReminder: Bool = Defaults.consentReminder {
        didSet {
            Defaults.consentReminder = consentReminder
            if consentReminder { Defaults.consentAsked = false }
        }
    }
    /// docs/11 A5 · parity with Android's `settings_wifi_only`: off until the user turns it on, and
    /// the *next* chunk is what it reaches — the one in flight keeps the network it left on
    /// ([UploadNetwork]).
    @Published var wifiOnly: Bool = UploadNetwork.wifiOnly {
        didSet { UploadNetwork.wifiOnly = wifiOnly }
    }

    private let logger = Logger(subsystem: CoreBridge.appName, category: "shell")
    private let dataDirectory: URL
    /// ADR-006: the wall-clock length the recorder cuts a segment at. Nothing on screen says it —
    /// docs/09 screen principle 1 keeps segment boundaries out of the UI.
    private let segmentSec: Int
    private var bridge: CoreBridge?
    private var recorder: SegmentedRecorder?
    private var session: RecorderSession?
    private let activity = RecordingLiveActivity()
    /// docs/06: the core's `TokenProvider`, and the sign-in that fills it.
    private let tokens = AppleTokenProvider()
    private var auth: GoogleAuth?
    /// docs/13 I3 "runner": the same `JobRunner` the Mac runs (docs/12), plus the phone's own
    /// trigger — the app becoming active.
    private var runner: JobRunner?
    /// ADR-015 · docs/13 I4. Built here rather than inside [load] so that an app relaunched into
    /// `handleEventsForBackgroundURLSession` can reconnect the session without waiting for the
    /// database to open.
    private let transport: BackgroundTransport
    private lazy var background = BackgroundJobs(pass: { [weak self] in await self?.runOneJobPass() }, localPass: { [weak self] in
        guard let core = self?.bridge?.core else { return }
        _ = try? await CoreJobQueue(core: core).runLocalJobs()
    })
    /// docs/03 "Disconnect" · docs/06: the whole of a disconnect, which is RecKit's and not this
    /// model's — the Mac runs the same one. Lazy because every one of its closures reads `self`.
    private lazy var disconnectFlow = DisconnectFlow(
        device: .phone,
        logger: logger,
        core: { [weak self] in self?.bridge?.core },
        auth: { [weak self] in self?.auth },
        // A capture that is running has no job yet, so `core.disconnect`'s own busy guard — which
        // is over the queue — does not cover it.
        isRecording: { [weak self] in (self?.state ?? .idle) != .idle },
        phase: { [weak self] in self?.disconnectPhase ?? .none },
        debt: { [weak self] in self?.revokeDebt ?? false },
        publishPhase: { [weak self] in self?.disconnectPhase = $0 },
        publishDebt: { [weak self] in self?.revokeDebt = $0 },
        publishMessage: { [weak self] in self?.message = $0 },
        accountChanged: { [weak self] in self?.account = $0 },
        accountRevoked: { [weak self] in
            self?.account = nil
            self?.authError = nil
        },
        refresh: { [weak self] in await self?.refreshRecents() }
    )
    /// docs/13 I6 · M5-L4 deliverable 3: the watch's parts arrive here. Held for the life of the
    /// process because it is `WCSession`'s delegate, which the session does not retain.
    private var watchReceiver: WatchReceiver?
    /// What [watchReceiver] files the parts into — there once the core is open and the executor exists.
    private var watchTransfer: CoreWatchTransfer?
    private var activeObserver: NSObjectProtocol?
    /// docs/07 rule 3: the two things the picker has to reach that are not SwiftUI bodies — the
    /// watch and the Live Activity's own process.
    private var languageObserver: NSObjectProtocol?
    /// docs/10 "iPhone": `UNUserNotificationCenter` local notifications + a banner at the top of
    /// the list. Nothing else in this process claims the notification delegate, so this is the one
    /// that takes it — from [installNotificationDelegate], which the app calls at launch.
    ///
    /// Built with the model rather than lazily at the first reading of the queue: the delegate has
    /// to be Notification Center's before the response of a tap that *launched* the app is
    /// delivered, which is long before the core is open.
    private let alertNotifier = JobAlertNotifier(subsystem: CoreBridge.appName)
    /// Where that tap waits while there is no screen to take it to (docs/10).
    private let alertRouter = AlertRouter<JobAlert>()
    /// The dead-man, the reminders, the battery stop and the pause of a long recording; their
    /// responses come through [alertNotifier], the one delegate.
    private let notices = RecordingNotices(stopKey: "Stop")
    private var ticker: Timer?
    /// The recording being made, for the notes the screen follows.
    @Published private(set) var recordingId: String?
    /// docs/08 "Memo": the memo of the recording being made, for its row and its editor.
    @Published private(set) var liveMemo = ""
    /// docs/08 "Memo": signed in to ChatGPT and agreed to organizing — the memo's editor says the notes read it.
    @Published private(set) var notesAgreed = false
    /// The recording the memo's editor writes to: the one being made — and still the one just made, for the last
    /// keystrokes the editor saves as Stop closes it.
    private var memoRecordingId: String?
    /// When the recording on screen began — the Live Activity counts up from it.
    private var startedAt: Date?
    /// docs/13 "iPhone" Display: when the paired Apple Watch's recording began, while it records. Read
    /// back from the widget's file to begin with, so the widget does not go blank between this launch
    /// and the session's activation, which brings the watch's newest state (docs/03 "Watch → phone
    /// transfer contract").
    private var watchStartedAt = PhoneStatusStore.load().watchStartedAt
    /// The one load. Everything an intent can reach waits for it: the app may have been launched
    /// into the background by Siri a moment ago and the core is opened asynchronously.
    private var loading: Task<Void, Never>?

    /// The device's Keychain, and the one seam the tests replace. `xctest` is not the app: its host
    /// has no keychain-access-group entitlement, so every `SecItem*` this process makes answers
    /// `errSecMissingEntitlement` — and the core is right to treat that as a store it cannot read
    /// rather than an empty one, which leaves a test bundle killing itself on a real failure it has
    /// no business producing. The tests hand in an in-memory store and never reach the Keychain.
    private let secureStore: any ReclyCore.SecureStore

    init(
        dataDirectory: URL = CoreBridge.defaultDataDirectory,
        segmentSec: Int = CoreBridge.configuredSegmentSec,
        secureStore: any ReclyCore.SecureStore = KeychainSecureStore()
    ) {
        self.dataDirectory = dataDirectory
        self.segmentSec = segmentSec
        self.secureStore = secureStore
        transport = BackgroundTransport(
            staging: dataDirectory.appendingPathComponent("chunks", isDirectory: true)
        )
        // Before the load and not after it: a cold launch from Siri, the action button or the
        // Control runs `perform()` as soon as the process is up, and an intent that found nothing
        // registered would report success and record nothing. Everything the intents call waits on
        // [loaded] instead.
        RecordingIntentTarget.commands = self
        // The same argument for a notification tap, which is what launched the app just as often:
        // the response is delivered as soon as the launch finishes, and there is nothing to route
        // it to until [load] has opened the core — so it is buffered rather than dropped.
        alertNotifier.onFix = { [weak self] alert in self?.alertRouter.deliver(alert) }
        alertNotifier.forward = { [notices] response in notices.handle(response: response) }
        // A reminder's Stop and the battery stop end the recording the way the Live Activity's
        // Stop does: nobody is asked for a title.
        notices.onStop = { [weak self] in Task { await self?.stopFromIntent() } }
        // Before the load, so that a language picked while the core is still opening is not lost.
        observeLanguage()
        loading = Task { await load() }
    }

    /// docs/10: Notification Center's delegate, installed from `RecPhoneApp.init` — the earliest
    /// this shell runs any code of its own, and long before the core is open. Nothing else in this
    /// process claims the delegate.
    ///
    /// The app's call and not the model's own initialiser: reaching Notification Center is only
    /// legal from an app, and a unit test that builds a model to check the intent registration must
    /// not be made to launch one.
    func installNotificationDelegate() {
        alertNotifier.adoptDelegate()
        RecordingNotices.withdrawPending()
    }

    /// docs/13 I2: open the core, finish whatever the last run left behind, then offer to record.
    private func load() async {
        // docs/09 "Quick start": no recording outlives the process that made it, so whatever the widget's
        // file says from a run that was killed, this one is idle — said before anything can fail to
        // open, and said again below once recovery has settled.
        publishStatus()
        do {
            let bridge = try await CoreBridge.make(
                dataDirectory: dataDirectory,
                secureStore: secureStore,
                tokenProvider: tokens,
                transport: transport
            )
            self.bridge = bridge
            let recorder = SegmentedRecorder(
                core: bridge.core,
                segmentSec: segmentSec,
                // docs/03: the phone records one `mono` track and says `phone` in every meta.
                source: Source.phone
            ) { [weak self] error in
                self?.captureFailed(error)
            }
            recorder.onEvent = { [notices] event in notices.apply(event) }
            recorder.onPartFiled = { [core = bridge.core] recordingId in
                Task { try? await core.backUpRecording(recordingId: recordingId) }
            }
            self.recorder = recorder
            let recovery = RecordingRecovery(core: bridge.core)
            let session = RecorderSession(
                capture: recorder,
                recover: { await recovery.reconcile() },
                onState: { [weak self] state in
                    Task { @MainActor in self?.adopt(state) }
                },
                setPlaybackBlocked: { [playbackGate] blocked in
                    await playbackGate.setBlocked(blocked)
                }
            )
            self.session = session
            // docs/13 deliverable 2: `RecordingRecovery` before anything else at launch — before
            // anything can touch the directories a killed run left parts in.
            let recovered = await session.recoverIfIdle()
            // docs/03 "Watch → phone transfer contract": parts that never got their meta are rubbish 24 hours after the
            // last of them, so a watch that gave up mid transfer cannot leave a row receiving here for good. Every launch
            // looks, a watch's wake included (the Android phone's `RecApp` · `RecListenerService` do the same).
            do {
                _ = try await bridge.core.transfer.purgeOrphans(now: bridge.core.deps.clock.now())
            } catch {
                logger.error("transfer.purge.failed error=\(String(describing: error), privacy: .public)")
            }
            // docs/09 "Quick start": a run killed while recording left the widget's file saying so, and
            // the state recovery settles in is already idle, so no transition would ever rewrite it.
            publishStatus()
            // And before the first pill of this run: the last one's is still counting up.
            await activity.endStale()
            // The watch's pill it kept, held to what this run knows of the watch.
            await updateActivity()
            let download = ModelDownload(core: bridge.core)
            download.capturing = state != .idle
            // The recordings the download resumed are due now.
            download.onFinished = { [weak self] in self?.runner?.jobsDue() }
            await download.refresh()
            modelDownload = download
            let waveforms = WaveformPrecompute(core: bridge.core)
            waveforms.capturing = state != .idle
            self.waveforms = waveforms
            let processing = ProcessingSettingsModel(core: bridge.core, download: download)
            await processing.reload()
            processing.onSaved = { [weak self] in
                self?.objectWillChange.send()
                self?.runner?.jobsDue()
                Task { await download.refresh() }
            }
            self.processing = processing
            let storage = StorageChoice(core: bridge.core)
            storage.onChanged = { [weak processing] in await processing?.storageChanged() }
            storage.onFolderPicked = { [weak self] in
                self?.runner?.jobsDue()
                self?.background.schedule()
            }
            self.storage = storage
            observeJobs(core: bridge.core)
            observeRecordings(core: bridge.core)
            observeFills(core: bridge.core)
            observeOrganizing(core: bridge.core)
            transferPrivacy = TransferPrivacyModel(core: bridge.core)
            // Read once at launch, so a recording's More menu knows the sign-in before Settings is opened.
            let chatGpt = ChatGptSettingsModel(core: bridge.core)
            self.chatGpt = chatGpt
            Task { await chatGpt.refresh() }
            // There is a screen for a tap to land on now, so whatever came in while the core was
            // opening is served (docs/10).
            //
            // A tap on the model notification opens the settings that carry the download, as it
            // always has; the banner's own button is what starts it.
            alertRouter.connect { [weak self] alert in
                if alert.reason.fix == .modelDownload { self?.showProcessingSettings() } else { self?.fix(alert) }
            }
            // Before the executor: a Drive credential restored from Keychain is what decides
            // whether the first pass can do anything at all (docs/06).
            let auth = GoogleAuth(tokens: tokens)
            self.auth = auth
            await auth.restore()
            account = auth.account
            let runner = JobRunner(
                queue: CoreJobQueue(core: bridge.core),
                onPass: { [weak self] _ in self?.passFinished() }
            )
            self.runner = runner
            // Slices a killed run staged for chunks nobody is uploading any more (docs/13 I4).
            //
            // Before the executor, and that order is the whole point: the sweep deletes every
            // staged file the session is not carrying, off a snapshot of the running tasks. A pass
            // started first would stage and start chunks *after* that snapshot was taken, and the
            // sweep would delete the file out from under a task that is uploading it.
            await transport.sweep()
            // docs/12 "Runner" (b)·(c) and a pass now: a job the last run left parked is due.
            runner.start()
            Task { [weak self] in
                for await _ in bridge.core.transferConsents.observe() {
                    guard let self else { return }
                    self.runner?.jobsDue()
                }
            }
            // After the executor exists: the meta's ack is only sent once the recording is queued
            // *and* the executor woken, and the receiver's accepts have been waiting for this.
            watchTransfer = CoreWatchTransfer(core: bridge.core, received: { [weak self] recordingId in
                // Received whole from the watch: its waveform, like a recording made here.
                await MainActor.run { self?.waveforms?.enqueue(recordingId: recordingId) }
            }) { [weak self] in
                await MainActor.run {
                    // The same two triggers a stop of the phone's own recording fires.
                    self?.runner?.jobsDue()
                    self?.background.schedule()
                }
            }
            observeBecomingActive()
            deviceId = bridge.deps.device.deviceId
            isReady = true
            importInbox()
            note = "Waiting"
            // The device id and the container path are the user's; counts are what the line is for
            // (as on macOS).
            logger.info(
                """
                shell.ready device=\(bridge.deps.device.deviceId, privacy: .private) \
                dataDir=\(bridge.dataDirectory.path, privacy: .private) \
                recovered=\(recovered, privacy: .public)
                """
            )
        } catch {
            note = "Core error"
            // A database-open failure puts the file's path in the message.
            logger.error("shell.failed error=\(String(describing: error), privacy: .private)")
        }
    }

    /// The list while a pass is still running. `onPass` only fires once `runDueJobs` has returned,
    /// and the core claims a job `RUNNING` and carries the whole upload out inside that one call —
    /// so a list fed by the pass alone goes straight from `PENDING` to `DONE` and the State node
    /// says `IDLE` for the length of an upload. A job row moving is what moves the badge and the
    /// node through `UPLOADING`, and the core writes that row as it happens.
    private func observeJobs(core: ReclyCore_) {
        Task { [weak self] in
            for await _ in core.jobs.observe() {
                guard let self else { return }
                await self.refreshRecents()
            }
        }
    }

    /// docs/03: a recording another device made and uploaded arrives as a row with no job at all, so
    /// nothing about the queue moves when a pull adopts one — or drops one whose Drive folder is
    /// gone. The recordings table is what changes, and this is what reads it.
    private func observeRecordings(core: ReclyCore_) {
        Task { [weak self] in
            for await _ in core.recordings.observe() {
                guard let self else { return }
                await self.refreshRecents()
            }
        }
    }

    /// docs/09 screen principle 2: the recordings ChatGPT is filling in now, whose rows say `Filling in` — a fill moves
    /// neither the queue nor the recordings table until its answer is applied, so the rows are read again as one
    /// starts and ends.
    private var filling: Set<String> = []

    private func observeFills(core: ReclyCore_) {
        Task { [weak self] in
            for await runs in core.observeFills() {
                guard let self else { return }
                let ids = Set(runs.map(\.recordingId))
                guard ids != self.filling else { continue }
                self.filling = ids
                await self.refreshRecents()
            }
        }
    }

    /// docs/08 "Organizing": the recordings being organized now, whose rows say `Organizing` where they would say
    /// `Done` — a pass of the notes moves neither the queue nor the recordings table, so the rows are read again as
    /// one starts and ends.
    private var organizing: Set<String> = []

    private func observeOrganizing(core: ReclyCore_) {
        Task { [weak self] in
            for await ids in core.notes.observeOrganizing() {
                guard let self else { return }
                let ids = Set(ids)
                guard ids != self.organizing else { continue }
                self.organizing = ids
                await self.refreshRecents()
            }
        }
    }

    /// Waits for the core to be open. An intent is served through this; the screen simply redraws
    /// when [isReady] changes.
    func loaded() async {
        await loading?.value
    }

    var isRecording: Bool {
        if case .recording = state { return true }
        return false
    }

    /// Only a recording that is running can be stopped. While the microphone is still opening the
    /// control is off rather than a Stop — the user waits for the start to answer, as on every shell —
    /// and a stop from an intent in that moment is still parked by the session and served.
    var canStop: Bool { isRecording }

    /// docs/09 screen principle 1: the line under the record button says something only when there is news —
    /// what the last start or stop had to say, while the recorder is idle. What the recorder is doing
    /// is the State node's and the timer's to say, so a working or waiting recorder leaves it empty
    /// (2026-09-29).
    var status: String {
        RecorderStatusLine.news(state: state, note: note, message: statusMessage)
    }

    // MARK: - Start and stop

    /// docs/12 M8 · ADR-011: a local capture shows the other people nothing at all, so the app says
    /// so once before it records for the first time. The Mac asks before every meeting recording; a
    /// phone cannot tell a meeting from anything else, so the trigger is the first recording and the
    /// settings switch says as much.
    func start() {
        statusMessage = nil
        // docs/03: before the question, not after it — a disconnect's clean-up walks the recording
        // directory, and there is nothing to ask about a capture that is about to be refused.
        if let blocker = DisconnectGate.startBlocker() {
            statusMessage = blocker
            logger.info("shell.recording.start.refused reason=disconnecting")
            return
        }
        // docs/08 "Organizing": someone signed in to ChatGPT before the question existed is asked once, here — never
        // from an intent, which has no screen to ask on.
        if OrganizeConsent.asksAtStart(fromScreen: true, needsConsent: chatGpt?.needsOrganizeConsent == true) {
            organizeConsentPrompt = true
            return
        }
        remindThenStart()
    }

    /// The destinations the settings send to, then the consent reminder a first recording owes, then the recording.
    private func remindThenStart() {
        Task {
            // docs/15 "iPhone providers": a start from this screen is refused while the settings send to a
            // destination this device has not allowed, and the dialog says why. After the organize question, whose
            // Continue allows ChatGPT. A store that will not be read refuses nothing: the job waits for the permission
            // as before.
            if let missing = try? await bridge?.core.missingRecordingTargets(), !missing.isEmpty {
                missingDestinations = missing
                logger.info("shell.recording.start.refused reason=destinations")
                return
            }
            guard !Defaults.askConsent else {
                consentPrompt = true
                return
            }
            _ = await startRecording()
        }
    }

    /// The destinations dialog's answer. Allow grants exactly the destinations shown, resumes the jobs waiting on them and
    /// goes on with the start — checked again, so one added meanwhile is asked about too. Cancel records nothing.
    func destinationsAnswered(allow: Bool) {
        let shown = missingDestinations
        missingDestinations = []
        guard allow, !shown.isEmpty, let core = bridge?.core else { return }
        Task {
            do {
                try await core.transferConsents.grant(targets: shown)
                try await core.resumeConsentedJobs()
            } catch {
                statusMessage = .key("Could not save transfer permissions")
                return
            }
            remindThenStart()
        }
    }

    /// The consent sheet's answer: Continue agrees (and allows ChatGPT as a destination), Not now — or a tap outside
    /// it — leaves it to the next start; the recording goes on to start either way.
    func organizeConsentAnswered(_ answer: OrganizeConsent.Answer) {
        organizeConsentPrompt = false
        Task {
            await chatGpt?.answerOrganizeConsent(answer)
            remindThenStart()
        }
    }

    /// The reminder's answer. [suppress] is the "do not ask again" box, which — as on the Mac —
    /// applies whichever button was pressed; only [confirmed] starts the recording, because this is
    /// a question and Cancel has to mean something.
    func consentAnswered(confirmed: Bool, suppress: Bool) {
        consentPrompt = false
        if suppress { consentReminder = false }
        guard confirmed else { return }
        Defaults.consentAsked = true
        Task { _ = await startRecording() }
    }

    func stop() {
        Task { await finish(askingForTitle: true) }
    }

    /// A fatal capture error, from the recorder's own callback: the recording is finalized and queued untitled —
    /// nobody stopped it, so nobody is asked for a name — and the line says it failed.
    private func failed() {
        Task { await finish(askingForTitle: false, failed: true) }
    }

    /// - Returns: what refused the start, or nil when the recorder was asked for one.
    private func startRecording() async -> UiMessage? {
        guard let session, isReady else { return nil }
        var refused: UiMessage?
        // docs/03: the gate is held across the start itself rather than merely read before it —
        // `session.start` suspends, and a disconnect that took the gate inside that wait would be
        // walking the recording directory while this capture wrote into it.
        let opened: Void? = await DisconnectGate.ifOpen {
            do {
                // `nil` means the session was not idle — a second tap, or a stop still finishing.
                // The state it published already says so; there is nothing to tell the user.
                guard let recordingId = try await session.start() else { return }
                self.recordingId = recordingId
                memoRecordingId = recordingId
                liveMemo = ""
                startedAt = Date()
                microphoneDenied = false
                await updateActivity()
                logger.info("shell.recording.start id=\(recordingId, privacy: .public)")
            } catch let error as RecorderError where error.kind == .microphoneDenied {
                // Said once, by the red line and its Open Settings button under the node; the status
                // line above them stays empty rather than say it again.
                note = "Waiting"
                microphoneDenied = true
            } catch let error as RecorderError where error.kind == .notEnoughStorage {
                // docs/03 "Free storage on the device": the recorder logged the free bytes; Siri reads the refusal out.
                note = "Waiting"
                statusMessage = StopLine.notEnoughStorage
                refused = StopLine.notEnoughStorage
            } catch {
                note = "The recording failed"
                logger.error("shell.recording.start.failed error=\(String(describing: error), privacy: .public)")
            }
        }
        guard opened == nil else { return refused }
        // The gate was shut. By a disconnect — which is what to say — or by another start that is
        // already opening, which the session would have refused anyway and has nothing to add.
        let blocker = DisconnectGate.startBlocker()
        if let blocker {
            statusMessage = blocker
            logger.info("shell.recording.start.refused reason=disconnecting")
        }
        return blocker
    }

    /// docs/03: a stop finalizes at once; the title comes after that and the job after the title.
    ///
    /// A stop that came from an intent has nobody to ask — the phone is locked and the app is in
    /// the background — so it queues the job straight away. The name can still be given later, and
    /// a recording left unnamed and unqueued is what `RecordingRecovery` picks up anyway.
    ///
    /// - Parameter failed: the capture ended on an error rather than at a stop: "The recording failed" is what
    ///   the line says, over whatever the queue answered.
    private func finish(askingForTitle: Bool, failed: Bool = false) async {
        guard let session else { return }
        switch await session.stop(title: nil) {
        case .notRecording:
            break

        case .deferred(let recordingId, let pending):
            // Not finalized on purpose: there is nothing to name and nothing to queue until the
            // missing parts are filed, which the next recovery pass does. How many is the log's to
            // say, not the screen's.
            note = "Could not finish saving — it is recovered on the next run"
            logger.error(
                """
                shell.recording.deferred id=\(recordingId, privacy: .public) \
                pending=\(pending, privacy: .public)
                """
            )

        case .finalized(let outcome):
            note = "Waiting"
            waveforms?.enqueue(recordingId: outcome.recordingId)
            logger.info(
                """
                shell.recording.stop id=\(outcome.recordingId, privacy: .public) \
                parts=\(outcome.parts, privacy: .public) \
                durationSec=\(outcome.durationSec, privacy: .public)
                """
            )
            if askingForTitle {
                naming = Naming(id: outcome.recordingId)
            } else {
                await enqueue(recordingId: outcome.recordingId)
                if failed { statusMessage = StopLine.recordingFailed }
            }
        }
    }

    /// docs/08 "Titles and speaker names": a title left empty in the sheet is filled in when the recording is published —
    /// while transcription is on and the ChatGPT plan may be used in the background.
    var titleAutoFill: Bool { chatGpt?.autoFill == true && !(processing?.transcriptionOff ?? false) }

    /// Saves the title prompt's answer and queues the recording, including an empty title.
    ///
    /// - Parameters:
    ///   - participants: how many people were in the room, or nil for "unknown" — docs/03's
    ///     `context.participants`, which docs/08 lets override the settings' speaker hint.
    func finishNaming(with title: String?, participants: Int? = nil) async {
        guard let naming else { return }
        self.naming = nil
        let trimmed = title?.trimmingCharacters(in: .whitespacesAndNewlines)
        let name = (trimmed?.isEmpty ?? true) ? nil : trimmed
        var titleRefused = false
        if name != nil || participants != nil {
            let saved = try? await bridge?.core.recordings.updateTitle(
                recordingId: naming.id,
                title: name,
                participants: participants.map { KotlinInt(int: Int32($0)) }
            )
            titleRefused = saved?.boolValue != true
        }
        await enqueue(recordingId: naming.id)
        // docs/03 "Titles": the job had read the meta already, so the name is not the recording's. Said over the
        // queue's own answer — the one thing on the line the user did not expect.
        if titleRefused { statusMessage = StopLine.titleTooLate }
    }

    /// Claims the pending answer before suspending, so Save cannot queue a discarded recording.
    func cancelNaming() async {
        guard let naming else { return }
        self.naming = nil
        guard let core = bridge?.core else {
            note = "Could not discard the recording"
            return
        }
        let result = await RecordingDeletion.delete(core: core, recordingId: naming.id, deleteDrive: false)
        switch result {
        case .deleted, .notFound:
            // The user asked for it to go, so its going is not news: back to idle.
            note = "Waiting"
        case .busy, .unavailable:
            note = "Could not discard the recording"
        }
        await refreshRecents()
    }

    /// docs/08 Result files: the detail screen of one recent recording.
    func detail(for item: RecentItem) -> RecordingDetailModel? {
        detail(id: item.id, title: item.titleLabel)
    }

    /// The same for a search hit: the page opens on the first match, with the find bar (docs/10 "Search") —
    /// unless only the title matched, when there is nothing in the text to find — or on the notes, when
    /// only the notes matched.
    func detail(for hit: SearchHit, query: String) -> RecordingDetailModel? {
        let title = hit.title?.isEmpty == false ? hit.title! : RecKitStrings.localized("Untitled")
        let detail = detail(id: hit.recordingId, title: title)
        if let first = hit.snippets.first { detail?.find = TranscriptFind(query: query, atSec: first.atSec) }
        detail?.opensOnNotes = hit.onlyInNotes
        detail?.opensOnMemo = hit.onlyInMemo
        return detail
    }

    private func detail(id: String, title: String) -> RecordingDetailModel? {
        guard let core = bridge?.core else { return nil }
        let detail = RecordingDetailModel(core: core, recordingId: id, title: title, playbackGate: playbackGate)
        // 2026-10-08 §7: a recording waiting for Drive offers the connection on its own page.
        detail.connectDrive = { [weak self] in self?.signIn() }
        // Transcribe again queues a job: the executor runs it now rather than at its next timer.
        detail.jobsDue = { [weak self] in
            self?.runner?.jobsDue()
            self?.background.schedule()
        }
        // 2026-10-28: a row opens its page, so the recording's Drive page and Delete are the More menu's, as on the
        // desktops. The link is read off the row when the page opens — a search hit older than the loaded page has none.
        if let item = recents.first(where: { $0.id == id }), item.link != nil {
            detail.openInDrive = { [weak self] in self?.openInDrive(item) }
        }
        detail.delete = { [weak self] in self?.confirmDelete(recordingId: id) }
        return detail
    }

    /// docs/03 "Deleting in the app": the page's Delete asks the question the row's did — off the row as it is when it
    /// is chosen, or off the core for a search hit older than the loaded page.
    private func confirmDelete(recordingId: String) {
        let listed = recents.first { $0.id == recordingId }
        Task {
            var item = listed
            if item == nil, let core = bridge?.core { item = try? await Recents.item(core: core, recordingId: recordingId) }
            guard let item, item.canDelete else { return }
            confirmDelete(item)
        }
    }

    /// docs/08 "Organizing": the recording's notes while it is being made, for as long as the screen shows them.
    func followLiveNotes() async {
        guard let id = recordingId, let core = bridge?.core else { return }
        for await notes in core.notes.observe(recordingId: id) {
            guard !Task.isCancelled, recordingId == id else { return }
            liveNotes = notes
        }
    }

    /// docs/08 "Memo": the memo of the recording being made, for as long as the screen shows it.
    func followLiveMemo() async {
        guard let id = recordingId, let core = bridge?.core else { return }
        for await memo in core.memos.observe(recordingId: id) {
            guard !Task.isCancelled, recordingId == id else { return }
            liveMemo = memo
        }
    }

    func followNotesAgreed() async {
        guard let core = bridge?.core else { return }
        for await agreed in core.notes.observeAgreed() {
            guard !Task.isCancelled else { return }
            notesAgreed = agreed.boolValue
        }
    }

    /// The memo editor's save: kept as typed, and back through [followLiveMemo].
    func saveLiveMemo(_ text: String) {
        guard let id = memoRecordingId, let core = bridge?.core else { return }
        Task {
            do {
                _ = try await core.memos.set(recordingId: id, text: text)
            } catch {
                logger.error("shell.memo.save.failed error=\(String(describing: error), privacy: .private)")
            }
        }
    }

    /// A swipe's delete: gone for good — no later part brings it back.
    func deleteLiveNote(_ item: NoteItem) {
        guard let id = recordingId, let core = bridge?.core else { return }
        Task {
            do {
                _ = try await core.notes.deleteItem(recordingId: id, itemId: item.id)
            } catch {
                logger.error("shell.notes.delete.failed error=\(String(describing: error), privacy: .private)")
            }
        }
    }

    /// docs/10 "Search": titles and the transcripts on this phone, newest first.
    func search(_ query: String) async -> [SearchHit] {
        guard let core = bridge?.core else { return [] }
        return (try? await core.search(query: query, limit: 50)) ?? []
    }

    /// docs/03 "Naming rules" · docs/09 "Import": picked or shared files, one after another, each its own
    /// recording — the row says `IMPORTING` while the file is made into parts.
    func importFiles(_ urls: [URL], removeAfter: Bool = false) {
        guard let core = bridge?.core else { return }
        importFailure = nil
        Task {
            for url in urls {
                let scoped = url.startAccessingSecurityScopedResource()
                defer { if scoped { url.stopAccessingSecurityScopedResource() } }
                // The file's own date, when it has one: a voice memo from last week starts last week. The
                // creation date first, else the date it was last written (a copy made by a share keeps that).
                let values = try? url.resourceValues(forKeys: [.creationDateKey, .contentModificationDateKey])
                let date = values?.creationDate ?? values?.contentModificationDate
                do {
                    let result = try await core.importAudio(
                        sourcePath: url.path,
                        displayName: url.lastPathComponent,
                        startedAt: date.map { KotlinInstant.companion.fromEpochMilliseconds(epochMilliseconds: Int64($0.timeIntervalSince1970 * 1000)) },
                        importer: AppleAudioImporter()
                    )
                    switch onEnum(of: result) {
                    case .imported(let imported):
                        waveforms?.enqueue(recordingId: imported.recordingId)
                        runner?.jobsDue()
                        background.schedule()
                        logger.info("shell.import id=\(imported.recordingId, privacy: .public)")
                    case .failed(let failed):
                        importFailure = failed.reason
                        logger.error("shell.import.failed reason=\(failed.reason, privacy: .public)")
                    }
                } catch {
                    importFailure = CoreMessage.importUnreadable.code(arg: nil, detail: nil)
                    logger.error("shell.import.failed error=\(String(describing: error), privacy: .private)")
                }
                // A file the share extension handed over is the app's copy, gone once read.
                if removeAfter { try? FileManager.default.removeItem(at: url.deletingLastPathComponent()) }
            }
        }
    }

    func dismissImportFailure() {
        importFailure = nil
    }

    /// docs/09 "Import": what the share extension left in the app group — imported when the app opens
    /// and whenever it comes to the front, so a file is never left behind.
    func importInbox() {
        // Claimed at once — its folder moved out of the inbox — so a second activation does not import it again.
        let claimed = ImportInbox.pending().compactMap { folder -> URL? in
            let target = FileManager.default.temporaryDirectory.appendingPathComponent("import-\(UUID().uuidString)", isDirectory: true)
            guard (try? FileManager.default.moveItem(at: folder, to: target)) != nil else { return nil }
            return (try? FileManager.default.contentsOfDirectory(at: target, includingPropertiesForKeys: nil))?.first
        }
        guard !claimed.isEmpty else { return }
        tab = .recordings
        importFiles(claimed, removeAfter: true)
    }

    /// docs/08 AUTH_REJECTED: the key is entered in the recording processing settings, so that is
    /// where "check the key" lands — which on a phone means the settings tab.
    func showProcessingSettings() {
        tab = .settings
    }

    /// The core compiles the fixed plan from the settings the recording froze (docs/05). What the queue made of
    /// it is said on the line under the record node (`StopLine`) — nothing, for a recording queued as asked.
    private func enqueue(recordingId: String) async {
        guard let core = bridge?.core else { return }
        do {
            let result = try await core.enqueue(recordingId: recordingId)
            statusMessage = StopLine.message(result)
            logger.info("shell.recording.enqueued id=\(recordingId, privacy: .public)")
            // docs/12 "Runner" (a): the job exists now, so a pass runs immediately rather than
            // waiting for the five-minute timer …
            runner?.jobsDue()
            // … and docs/13 deliverable 4: right after the stop — the user is about to put the
            // phone in a
            // pocket, and the steps after the upload need the app to be running.
            background.schedule()
        } catch {
            statusMessage = StopLine.enqueueFailed
            logger.error("shell.recording.enqueue.failed error=\(String(describing: error), privacy: .public)")
        }
    }

    /// A fatal capture error ends the recording the way the screen's own stop does, and there is
    /// nobody to ask for a title in the middle of a failure.
    private func captureFailed(_ error: RecorderError) {
        logger.error(
            """
            shell.recording.error fatal=\(error.fatal, privacy: .public) \
            \(error.description, privacy: .public)
            """
        )
        guard error.fatal else { return }
        failed()
    }

    // MARK: - The intents (docs/13 I7)

    /// docs/12 M8 · ADR-011: the start intent opens the app (`openAppWhenRun`), so by the time it runs
    /// the app is in front — and the consent reminder a first recording owes is asked there, on the
    /// Record tab, as the screen's own start asks it. Its confirmation starts the recording; Cancel
    /// leaves it unstarted. Never skipped: a first recording made by saying "Hey Siri" is exactly the
    /// one the reminder is for.
    ///
    /// - Returns: nil when the recording was started or the reminder is up, or the sentence the intent
    ///   reports.
    func startFromIntent() async -> String? {
        await loaded()
        tab = .record
        switch BackgroundStart.next(askConsent: Defaults.askConsent) {
        case .askConsent:
            // docs/03: a disconnect that is running refuses before the question, as the screen's start does.
            if let blocker = DisconnectGate.startBlocker() {
                logger.info("shell.intent.refused reason=disconnecting")
                return blocker.text
            }
            logger.info("shell.intent.consent")
            consentPrompt = true
            return nil
        case .start:
            // docs/03: and the same for a disconnect that is running — the clean-up would delete the
            // recording this intent is about to open. Siri reads the refusal out.
            return await startRecording()?.text
        }
    }

    func stopFromIntent() async {
        await loaded()
        await finish(askingForTitle: false)
    }

    // MARK: - The clock and the Live Activity

    /// The one place the published state moves, so the clock and the pill start and stop with the
    /// recording rather than with whoever asked for it.
    private func adopt(_ next: RecorderState) {
        let wasRecording = isRecording
        state = next
        modelDownload?.capturing = next != .idle
        waveforms?.capturing = next != .idle
        if isRecording, !wasRecording {
            startTicking()
        }
        if !isRecording, wasRecording {
            stopTicking()
            startedAt = nil
            recordingId = nil
            liveNotes = nil
        }
        // 2026-10-08 §4: the timer keeps the recording's length while it is saved, and goes back to
        // `00:00` only once the recorder is idle again.
        if next == .idle { elapsed = "" }
        Task { await updateActivity() }
        // docs/09 "Quick start": on every move back to idle as well, not only when "recording" flips — a
        // widget left saying "recording" is a timer counting up over an idle app.
        if isRecording != wasRecording || next == .idle { publishStatus() }
    }

    /// docs/09 "Quick start": the Home and Lock Screen widgets are drawn by another process from the app group,
    /// so every start and stop writes the file and asks WidgetKit to redraw them.
    private func publishStatus() {
        PhoneStatusStore.save(PhoneStatus(
            recording: isRecording,
            startedAt: isRecording ? (startedAt ?? Date()) : nil,
            // Not this process's recording, so not cleared with it: the watch says when it stops.
            watchStartedAt: watchStartedAt,
            language: AppLanguage.current.code ?? ""
        ))
        WidgetCenter.shared.reloadTimelines(ofKind: PhoneStatusStore.widgetKind)
    }

    private func updateActivity() async {
        await activity.apply(
            RecordingActivityPlan.plan(for: state, startedAt: startedAt, watchStartedAt: watchStartedAt)
        )
    }

    private func startTicking() {
        tick()
        let ticker = Timer(timeInterval: 1, repeats: true) { [weak self] _ in
            Task { @MainActor in self?.tick() }
        }
        RunLoop.main.add(ticker, forMode: .common)
        self.ticker = ticker
    }

    /// The clock stops where the recording did; [adopt] clears it once the save is over.
    private func stopTicking() {
        ticker?.invalidate()
        ticker = nil
    }

    /// Audio actually written, which is what the recorder counts — a device change that cost three
    /// seconds is not three seconds of recording.
    private func tick() {
        let total = Int((recorder?.recordedSec ?? 0).rounded(.down))
        elapsed = LedgerFormat.elapsed(total)
        // docs/13 "renewed at the 8-hour limit", checked here rather than from a timer of its own.
        Task { await activity.refreshIfNeeded() }
    }

    /// docs/09 screen principle 6: the levels behind the live strip under the timer, asked for ten times a
    /// second by the view that draws it — not published, because a `@Published` array at that rate
    /// would redraw the whole screen for a picture. It takes the recorder's own lock and nothing of
    /// the model's, and it answers with an empty array when there is no recording.
    func livePeaks() -> [Float] {
        recorder?.livePeaks() ?? []
    }

    // MARK: - The executor away from the screen (docs/13 I4)

    /// Both `BGTaskScheduler` handlers, from `didFinishLaunching` — the system may be launching the
    /// app *for* one of them, and a handler registered any later is not there when it does.
    func registerBackgroundTasks() {
        background.register()
    }

    /// `application(_:handleEventsForBackgroundURLSession:completionHandler:)`: iOS started the app
    /// again because the upload session has events to deliver. The transport is built in [init], so
    /// by the time this runs the session is already reconnected and the events are on their way.
    func handleBackgroundSessionEvents(completion: @escaping () -> Void) {
        logger.info("shell.upload.relaunch")
        transport.adoptBackgroundEvents(completion: completion)
        // The chunks that just landed are not a finished job: `meta.json` and the transcription are
        // still core work, and the core only runs while the app does.
        background.schedule()
    }

    /// The pass a granted `BGProcessingTask` buys. One pass, not a loop: the successor [JobRunner]
    /// arms is a `Timer`, which does not fire once the app is suspended again — what brings the
    /// next pass is the next grant, and an upload still in flight asks for one through
    /// [handleBackgroundSessionEvents]. It waits for the core because the app may have been
    /// launched into the background for exactly this.
    private func runOneJobPass() async {
        await loaded()
        guard let runner else { return }
        await runner.runCurrent()
    }

    /// The phone's fifth trigger, on top of the four [JobRunner] has of its own: coming back to the
    /// app is the moment a parked job most often becomes runnable — the user just signed in, or the
    /// phone just found a network.
    private func observeBecomingActive() {
        activeObserver = NotificationCenter.default.addObserver(
            forName: UIApplication.didBecomeActiveNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated {
                guard let self else { return }
                // A recording that waits to resume takes the microphone back now, the one moment
                // it can.
                self.recorder?.becameActive()
                _ = self.runner?.run()
                // The system may have installed the speech assets while the app was away.
                Task { await self.modelDownload?.refresh() }
                // Whatever relaunch a latched upload finish belonged to, it ended here: nobody came
                // for it with a system completion handler (docs/13 I4).
                self.transport.clearEarlyFinish()
                // docs/09 "Import": files the share extension handed over while the app was away.
                self.importInbox()
            }
        }
    }

    /// docs/07 rule 3: a language picked in Settings has to reach the surfaces SwiftUI's `\.locale`
    /// does not — the watch, which has no setting of its own (rule 2), and the Live Activity, which
    /// is drawn by another process from what the pill carries. Both are told at once rather than at
    /// their next activation, which for a watch already connected and a pill already on the Lock
    /// Screen would be never.
    private func observeLanguage() {
        languageObserver = NotificationCenter.default.addObserver(
            forName: AppLanguage.didChange,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated {
                guard let self else { return }
                // docs/08 "AI requests": summaries and questions after this one are written in the new
                // language, and Translate offers it — the core opened with the old one.
                self.bridge?.core.summaries.setLocale(tag: AppLanguage.resolvedCode)
                // docs/08 "Organizing": the notes' text says its groups in the new language too.
                self.bridge?.core.notes.setHeadings(headings: NoteGroups.headings)
                // [watchReceiver] is the only proof there is a `WCSession` to publish on: it is
                // set exactly when `isSupported()` was true.
                if self.watchReceiver != nil { self.publishLanguageToWatch() }
                Task { await self.updateActivity() }
                self.publishStatus()
                // A job alert already standing in Notification Center was painted once and is still
                // in the old language; posting it again under the same identifier replaces it.
                Task { await self.alertNotifier.relocalize() }
            }
        }
    }

    // MARK: - The watch (docs/13 I6)

    /// docs/13 deliverable 3: the watch's parts come in here, and the app's language goes out to
    /// the watch on `updateApplicationContext`.
    ///
    /// The context is published from here and nowhere else on purpose: it is a *replacing* snapshot,
    /// so what the watch follows is whatever this session last set, and a watch that was out of
    /// range simply gets it when it comes back.
    ///
    /// From `didFinishLaunching`, before the core is open: the watch wakes this app in the
    /// background to take its transfers (docs/13 "Apple Watch" Transfer), the launch has seconds,
    /// and they are delivered only to an active session. The accepts wait for the load.
    func openWatchSession() {
        guard WCSession.isSupported(), watchReceiver == nil else { return }
        let application = UIApplication.shared
        let receiver = WatchReceiver(
            core: { [weak self] in await self?.openedWatchTransfer() },
            acks: WCSessionAcks(),
            staging: dataDirectory.appendingPathComponent("watch", isDirectory: true),
            holdAwake: { BackgroundHold(application, name: "watch-transfer").release }
        )
        // On every activation, not once: a session that was refused the context while it was still
        // activating would leave the watch on its old language until the next launch.
        receiver.onActivated = { [weak self] in
            Task { @MainActor in self?.publishLanguageToWatch() }
        }
        // The main queue rather than a task each: a start and its stop told back to back have to land in
        // the order they came.
        receiver.onWatchRecording = { [weak self] state in
            DispatchQueue.main.async {
                MainActor.assumeIsolated { self?.watchRecordingChanged(state) }
            }
        }
        watchReceiver = receiver
        WCSession.default.delegate = receiver
        WCSession.default.activate()
    }

    /// docs/03 "Watch → phone transfer contract" · docs/13 "iPhone" Display: the watch's recorder, drawn by the
    /// widgets and the Live Activity — neither of which the core or Drive ever sees.
    private func watchRecordingChanged(_ state: WatchRecordingState) {
        // The context at activation and the live message say the same thing more often than not.
        guard state.startedAt != watchStartedAt else { return }
        watchStartedAt = state.startedAt
        logger.info("watch.recording recording=\(state != .idle, privacy: .public)")
        publishStatus()
        Task { await updateActivity() }
    }

    /// The receiver's core: there once the load has finished, nil if it failed.
    private func openedWatchTransfer() async -> CoreWatchTransfer? {
        await loading?.value
        return watchTransfer
    }

    /// docs/07 rule 2: the app's language, because the watch has no language setting of its own
    /// and following the phone is the only choice a user ever made about it. What rides is the
    /// *resolved* tag rather than the raw choice: `system` read on the watch means the watch's own
    /// locale, which is the one thing the watch must not fall back to while a phone is telling it.
    private func publishLanguageToWatch() {
        do {
            try WCSession.default.updateApplicationContext(
                WatchContext.context(language: AppLanguage.resolvedCode)
            )
            logger.info("watch.context")
        } catch {
            // A session that is not paired refuses the context; there is nothing to do about it and
            // nothing is lost.
            logger.info("watch.context.skipped error=\(String(describing: error), privacy: .public)")
        }
    }

    // MARK: - Sign-in (docs/06 · docs/13 I3)

    /// A Google credential may have no profile email.
    var hasGoogleCredential: Bool {
        auth?.restoration == .restored(hasCredential: true)
    }

    /// False when the build has no usable Google client configuration.
    var canSignIn: Bool { GoogleAuth.isConfigured }

    /// The last sign-in failure in words, made where the settings tab draws it (docs/07 rule 3).
    /// `GoogleAuth.Failure.message` is itself resolved on read; anything else has nothing to say
    /// beyond that it failed.
    var authNote: String? {
        guard let authError else { return nil }
        return (authError as? GoogleAuth.Failure)?.message
            ?? AppStrings.localized("The sign-in failed")
    }

    /// docs/03: why the settings tab's sign-in is refused, or nil when it is not. A second account
    /// signed in over a disconnect that still owes its local clean-up is one the retry could revoke
    /// by mistake, so the sign-in is what waits.
    var signInBlocker: UiMessage? { DisconnectGuard.signInBlocker(pending: disconnectPhase.owed) }

    func signIn() {
        if let blocker = signInBlocker {
            message = blocker
            return
        }
        guard let auth, let anchor = Self.anchor() else { return }
        signInState = .processing
        Task {
            do {
                account = try await auth.signIn(presenting: anchor)
                authError = nil
                // What the last disconnect said is over once Drive is connected again.
                message = nil
                signInState = .done
                logger.info("auth.signIn.ok")
                // docs/06: a job parked in NEEDS_AUTH resumes when the user signs in.
                await unpark()
            } catch GoogleAuth.Failure.canceled {
                // The user closed the consent sheet. Nothing failed, so nothing is said.
                authError = nil
                signInState = .failed
                logger.info("auth.signIn.canceled")
            } catch {
                authError = error
                signInState = .failed
                logger.error("auth.signIn.failed error=\(String(describing: error), privacy: .public)")
            }
        }
    }

    /// docs/06: the account slot belongs to a disconnect until it has finished. A plain sign-out
    /// after `REVOKE_PENDING` would delete the sign-in the retry reads to tell "revoke again" from
    /// "already revoked", and the grant would stand with no debt recorded.
    func signOut() {
        if let blocker = signInBlocker {
            message = blocker
            return
        }
        Task {
            await auth?.signOut()
            account = nil
            authError = nil
            logger.info("auth.signOut")
        }
    }

    /// Every job that was only waiting for a sign-in goes back to `PENDING`, then one pass.
    private func unpark() async {
        guard let core = bridge?.core else { return }
        _ = try? await core.pullRemoteRecordings(force: true)
        await ParkedJobs.unpark(core: core)
        runner?.jobsDue()
    }

    /// AppAuth presents the authorization session from a view controller, and SwiftUI hands none
    /// out — the key window's root is the one the user is looking at.
    private static func anchor() -> UIViewController? {
        UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .flatMap(\.windows)
            .first { $0.isKeyWindow }?
            .rootViewController
    }

    // MARK: - The list (docs/13 I3 "list")

    /// A pass has finished: the list is redrawn from the queue it left behind, and the banner and
    /// the notifications are folded out of the same reading ([publishAlerts]). docs/10 replaced the
    /// sign-in-only banner this used to raise — `NEEDS_AUTH` is one of its seven reasons.
    private func passFinished() {
        Task { await refreshRecents() }
    }

    /// docs/13 I3: the phone's Recordings tab is a screen and not the Mac's popover, so it reads as
    /// deep as Android's list does (`JobsViewModel.LIMIT`) — enough for months of daily recordings,
    /// shallow enough to join in one pass. [Recents.page] is what the desktop ledger reads at a time.
    private static let recentsLimit: Int32 = 100

    func refreshRecents() async {
        guard let core = bridge?.core else { return }
        defer { recentsLoading = false }
        do {
            recents = try await Recents.load(core: core, limit: Self.recentsLimit, filling: filling, organizing: organizing)
            // The states are the list's whole content and none of them is the user's text — the
            // titles are, and they stay out of the log (as on macOS).
            logger.info("shell.recents states=\(self.recents.map(\.state).joined(separator: ","), privacy: .public)")
        } catch {
            logger.error("shell.recents.failed error=\(String(describing: error), privacy: .private)")
        }
        await publishAlerts()
    }

    /// docs/03: what the other devices have uploaded since this one last looked. The list itself is
    /// drawn from what is already here — this runs beside it and never in front of it, and the rows
    /// a pull adopts (or drops) come back through [observeRecordings] whenever Drive answers.
    ///
    /// `force`, because the screen coming up is the user asking: the throttle is for the job pass.
    func pullRemoteRecordings() async {
        guard let core = bridge?.core else { return }
        _ = try? await core.pullRemoteRecordings(force: true)
    }

    // MARK: - The failures a person has to fix (docs/10)

    /// docs/10 rule 3: what is standing is whatever this reading of the queue says, empty included
    /// — a reason that has been cleared is withdrawn from Notification Center by the same call that
    /// takes it off the banner. Every reading goes through here, so the two cannot drift.
    ///
    /// The *queue*, and not [recents]: the ledger is the newest five recordings, so a job blocked
    /// before those had its banner line and its notification taken away by nothing more than five
    /// newer recordings — while it was still blocked.
    private func publishAlerts() async {
        guard let core = bridge?.core else { return }
        do {
            alerts = JobAlerts.fold(try await JobAlerts.sources(core: core))
        } catch {
            // The queue could not be read. Whatever is standing stays standing: withdrawing on a
            // failed read would take a notification down for a job that is still parked.
            logger.error("shell.alerts.failed error=\(String(describing: error), privacy: .private)")
            return
        }
        await alertNotifier.publish(alerts)
    }

    /// docs/10: "A tap goes to the screen that can fix it. It does not end at 'Open app'." On a
    /// phone that means a tab.
    func fix(_ alert: JobAlert) {
        switch alert.reason.fix {
        case .privacy:
            tab = .settings
            privacyPresented = true
        // The banner's Connect Drive is the sign-in itself, as the detail's is — on the Settings tab, where the
        // Drive row says how it went (and where a tap from a cold launch, with no window to present from yet, lands).
        case .signIn:
            tab = .settings
            signIn()

        case .driveStorage:
            openDriveStorage()

        // docs/03 "Storage location": the iCloud uploads parked for space, asked again once there is some.
        case .retryUploads:
            for item in recents where item.alert == alert.reason { retry(item) }

        // docs/08 "Errors": the key is the thing to look at, and it is entered in the recording
        // processing settings.
        case .secrets, .editor:
            tab = .settings

        // docs/05 "Fixed processing settings": downloaded where the banner stands, not in the settings.
        case .modelDownload:
            modelDownload?.start()
        }
    }

    /// docs/10 "Drive out of space": the one fix that leaves the app, because the space is Google's to
    /// give back. Offered on the ledger row as well as on the banner.
    func openDriveStorage() {
        UIApplication.shared.open(driveStorageURL)
    }

    // MARK: - Deleting a recording (docs/03 "Deleting in the app")

    /// The dialog is asked every time, because the Drive half of it is a separate question whose
    /// answer is never remembered. The part count is read here rather than carried on every row —
    /// only the recording being deleted needs it.
    ///
    /// Only the newest ask becomes the question. The count is a trip to the core, so two taps in a
    /// row are two reads in flight, and the slower one finishing last would otherwise replace the
    /// dialog the user is looking at with the row they left behind.
    func confirmDelete(_ item: RecentItem) {
        guard let core = bridge?.core else { return }
        deleteAsked += 1
        let asked = deleteAsked
        Task {
            let unuploaded = await Retention.unuploadedParts(core: core, recordingId: item.id)
            // Another device's recording is Drive's; this iPhone's own may not have a folder yet.
            let storage = item.remote ? item.storage : await Retention.storage(core: core, recordingId: item.id)
            guard asked == self.deleteAsked else { return }
            deleteRequest = DeleteRequest(
                recordingId: item.id,
                title: item.titleLabel,
                unuploaded: unuploaded,
                remote: item.remote,
                hasDriveFolder: item.hasCloudFolder,
                icloud: storage == .icloud,
                folder: storage == .folder
            )
        }
    }

    /// The answer that deletes nothing — and the answer to a question that was never asked, which is
    /// what a dismissal is while a count is still being read: the counter goes up, so the read that
    /// comes back has nothing left to ask about.
    func cancelDelete() {
        deleteAsked += 1
        deleteRequest = nil
    }

    /// How many deletes have been asked about, ever. Not a count anybody reads — it is the generation
    /// [confirmDelete] carries across its await to tell its own answer from a newer one's.
    private var deleteAsked = 0

    /// docs/03: local always, Drive only when the user asked for it — and a Drive that refused does
    /// not undo the local deletion, so what is left to say is that the folder is still there.
    func delete(_ request: DeleteRequest, deleteDrive: Bool) {
        cancelDelete()
        perform {
            guard let core = self.bridge?.core else { return false }
            let outcome = await RecordingDeletion.delete(
                core: core,
                recordingId: request.recordingId,
                deleteDrive: deleteDrive
            )
            guard outcome != .unavailable else { return false }
            defer { Task { await self.refreshRecents() } }
            switch outcome {
            // The core stops an upload before it deletes, so what can still hold a recording here is a
            // transcription on this device that did not stop in time.
            case .busy:
                self.message = .key("Still transcribing on this device — try again once it has finished")
                return false

            case .deleted(let driveError):
                if let driveError {
                    self.message = .key(
                        request.folder ? "Deleted here, but not from the local folder: %@"
                            : request.icloud ? "Deleted here, but iCloud refused: %@" : "Deleted here, but Drive refused: %@",
                        args: [.verbatim(driveError)]
                    )
                    self.messageFailed = true
                }
                return driveError == nil

            case .notFound, .unavailable:
                return false
            }
        }
    }

    // MARK: - Disconnecting (docs/03 "Sign out vs Disconnect" · docs/06)

    /// Opens the docs/03 warning. The count is read first because the dialog has to state it: a
    /// user about to lose the queue deserves to know what is still only on this phone.
    func askToDisconnect() {
        guard !disconnecting else { return }
        guard let core = bridge?.core else { return }
        Task {
            disconnectPrompt = DisconnectPrompt(
                unuploaded: await Retention.unuploadedRecordings(core: core),
                // A capture that is running has no job yet, so `core.disconnect`'s own busy guard —
                // which is over the queue — does not cover it, and "also delete the recordings"
                // would delete the one being written. Read here rather than when the button is
                // pressed so the dialog can say so instead of refusing silently.
                recording: state != .idle
            )
        }
    }

    func cancelDisconnect() {
        disconnectPrompt = nil
    }

    /// docs/03 "Disconnect" · docs/06, all of it in [DisconnectFlow]: the phone and the Mac were running
    /// the same two hundred lines side by side, and what they differ by is what [disconnectFlow]
    /// is built with.
    func disconnect(alsoDeleteRecordings: Bool) {
        // The second half of a double-tap must not catch the re-presented prompt below and confirm a
        // warning nobody has read: from the first activation until its re-read decides, every
        // further activation is a no-op.
        guard let shown = disconnectPrompt, !disconnecting else { return }
        disconnecting = true
        disconnectPrompt = nil
        perform {
            defer { self.disconnecting = false }
            // What the dialog promised is read again before it is acted on; a warning it never
            // showed re-asks instead of destroying quietly (RecKit, and the Mac asks the same).
            if let fresh = await DisconnectPrompt.rewarning(
                core: self.bridge?.core,
                recording: self.state != .idle,
                shown: shown,
                alsoDeleteRecordings: alsoDeleteRecordings
            ) {
                self.disconnectPrompt = fresh
                return false
            }
            self.disconnectPrompt = nil
            return await self.disconnectFlow.run(alsoDeleteRecordings: alsoDeleteRecordings)
        }
    }

    /// Published before work starts and held through revocation and local cleanup.
    @Published private(set) var disconnecting = false

    /// docs/03: the user's own word, and the only thing that clears the debt. Recly cannot ask
    /// Google whether the grant is still listed — it has no account left to ask with — so the row
    /// stays until they say they took it down themselves.
    func revokeDebtSettled() {
        disconnectFlow.debtSettled()
    }

    /// docs/03: the Google account page the disconnect dialog points at, for a user who would
    /// rather do it themselves — and the only thing left to offer when the revoke was refused.
    func openAccountPermissions() {
        guard let url = URL(string: "https://myaccount.google.com/permissions") else { return }
        UIApplication.shared.open(url)
    }

    func dismissMessage() {
        message = nil
    }

    /// docs/10: `FAILED`·`SKIPPED_SHORT`·`NEEDS_AUTH` go back to `PENDING` with a fresh budget.
    ///
    /// docs/13 deliverable 4: a retry is the one thing on this screen that asks for an upload
    /// *now*, so it is what carries the background pass — the foreground executor only runs while
    /// the app is on screen, and a user who taps Retry and locks the phone asked for the upload,
    /// not for the app.
    func retry(_ item: RecentItem) {
        // docs/06: a job waiting for Drive is not one a retry can move — the sign-in is what it waits for,
        // and a sign-in that lands unparks it.
        if item.alert == .needsAuth {
            signIn()
            return
        }
        guard let jobId = item.jobId else { return }
        perform {
            guard let core = self.bridge?.core else { return false }
            guard (try? await core.jobs.retry(jobId: jobId).boolValue) == true else {
                // On the list, where the retry was asked for — not under the Record button.
                self.message = .key("This cannot be retried right now")
                return false
            }
            self.runner?.jobsDue()
            // Unconditionally, and before the iOS 26 path: `uploadNow` is `#available`-gated and
            // does nothing at all below it, so this is the only thing that brings the job back if
            // the user leaves the app before the upload has a background task of its own.
            self.background.schedule()
            // A copy into the local folder needs no network and is quick: the passes above do it, and
            // the system's "Uploading…" progress would name a place it is not going (docs/03 "Storage location").
            if item.storage != .folder {
                self.background.uploadNow(recordingId: item.id, title: item.titleLabel, icloud: item.storage == .icloud)
            }
            return true
        }
    }

    /// A row button's window (docs/09 trend 2): the action reports its own outcome, so a retry that
    /// could not be made due shows no ✓. [action] is moved *before* the `Task`, not inside it: the
    /// button reads it the moment it is tapped, and a hop to the next main-actor turn would let the
    /// previous operation's `.done` be the state a fresh tap sees.
    private func perform(_ work: @escaping () async -> Bool) {
        action = .processing
        Task {
            let succeeded = await work()
            action = succeeded ? .done : .failed
        }
    }

    func openInDrive(_ item: RecentItem) {
        guard let link = item.link else { return }
        UIApplication.shared.open(link)
    }

    // MARK: - Settings

    /// docs/13 deliverable 1: the deep link the microphone refusal is answered with.
    func openSettings() {
        guard let url = URL(string: UIApplication.openSettingsURLString) else { return }
        UIApplication.shared.open(url)
    }

}

/// The shell's own settings. `UserDefaults` and not the core: none of them is worth syncing between
/// devices — whether *this* phone has already been reminded about consent is a fact about it.
///
/// The two a disconnect leaves behind are not here: they are written *before* the credentials they
/// are about are deleted and read back by the same rules on the Mac, so they live in RecKit
/// ([DisconnectDefaults]).
private enum Defaults {
    private static let consentReminderKey = "consentReminder"
    private static let consentAskedKey = "consentAsked"
    private static let modelPromptDismissedKey = "modelPromptDismissed"

    /// docs/12 M8: on until the user turns it off — the one default here that is not `false`, so it
    /// is the absence of the key and not its value that has to be read (the Mac's `Defaults` reads
    /// the same setting the same way).
    static var consentReminder: Bool {
        get { UserDefaults.standard.object(forKey: consentReminderKey) as? Bool ?? true }
        set { UserDefaults.standard.set(newValue, forKey: consentReminderKey) }
    }

    /// True once the reminder has been answered, either way.
    static var consentAsked: Bool {
        get { UserDefaults.standard.bool(forKey: consentAskedKey) }
        set { UserDefaults.standard.set(newValue, forKey: consentAskedKey) }
    }

    /// docs/12 M8: the Mac asks before every meeting recording; a phone cannot tell a meeting from
    /// anything else, so it asks once — the setting *and* the answer together.
    static var askConsent: Bool { consentReminder && !consentAsked }

    /// docs/05 "Fixed processing settings": "Not now" on the first-run model card.
    static var modelPromptDismissed: Bool {
        get { UserDefaults.standard.bool(forKey: modelPromptDismissedKey) }
        set { UserDefaults.standard.set(newValue, forKey: modelPromptDismissedKey) }
    }
}
