# Recly

**Whichever device records, a fixed process (original upload · transcription · result upload) runs when the recording ends.**

This one document is Recly as it is now. It is neither a history nor a lane log; it states, as they are, the contracts and
rules the current code keeps. The machine-readable source of truth is `spec/*.json` (the recording processing settings,
meta and transcript schemas); this document defines what those schemas mean and the rules the schemas do not hold.

**Section numbers are a contract.** A `docs/NN "subsection"` citation in a code comment points to §NN of this document and
that subsection heading. Section numbers and subsection headings do not change without a reason.

| Section | Contents |
|---|---|
| [0](#0-product-definition--rules-formerly-docs00) | Product definition · principles · rules (formerly ADRs) |
| [1](#1-architecture-formerly-docs01) | Architecture |
| [2](#2-workflow-contract-formerly-docs02) | Workflow contract — the internal step model only (the user document was retired, 2026-09-24) |
| [3](#3-recording--storage-formerly-docs03) | Recording · storage · retention · deletion |
| [4](#4-webhooks-formerly-docs04) | Webhooks — retired (2026-09-24) |
| [5](#5-workflow-storage--secrets-formerly-docs05) | Recording processing settings · secrets (workflow storage and export/import were retired, 2026-09-24) |
| [6](#6-authentication-formerly-docs06) | Google authentication |
| [7](#7-i18n-formerly-docs07) | Localization |
| [8](#8-transcription-formerly-docs08) | `transcribe` |
| [9](#9-design-system-blueprint-formerly-docs09) | Design system "Blueprint" |
| [10](#10-core-kmp-formerly-docs10) | Shared core (KMP) |
| [11](#11-android--wear-formerly-docs11) | Android phone · Galaxy Watch |
| [12](#12-macos-formerly-docs12) | macOS |
| [13](#13-ios--watchos-formerly-docs13) | iPhone · Apple Watch |
| [14](#14-windows-formerly-docs14) | Windows |
| [15](#15-privacy--data-flows-formerly-docs15) | Privacy · data flows |
| [16](#16-personas--pricing-formerly-docs16--proposal-undecided) | Personas · pricing (proposal, undecided) |
| [20](#20-verification-status-formerly-docs20) | Verification status |
| [21](#21-conventions-formerly-docs21) | Conventions — what was left on purpose |
| [Open decisions](#open-decisions) | Remaining user decisions |

---

## 0. Product definition · rules (formerly docs/00)

**Applied 2026-09-24:** A recording runs only the fixed processing plan (§5 "Fixed processing settings") — `drive.upload` →
`transcribe` or `local.transcribe` → `transcript.publish` (→ `notes.organize` since 2026-10-27, §8 "Organizing"). User-editable workflows (the document, the editor, the picker, the
per-device default pointer, export/import, schema 1/2 migration, the watch workflow list) and webhooks are **retired**, and
there is no compatibility layer that reads earlier settings. In the rules table below, entries that decision invalidated are
marked "retired". The phone screen has three tabs: Record, List, Settings.

### One-line definition

A recorder that leaves the original recordings and the transcription results in **the user's own Google Drive**. iPhone and
Mac can choose the user's own iCloud instead of Drive, and iPhone, Mac, Windows and the Android phone a local folder the user picks (ADR-024). Processing runs in the order recording, original upload,
transcription, result upload. The watch handles recording and transfer to the phone; the phone and desktop handle
post-processing.

### Principles

1. **The device that recorded runs it.** The watch hands off to the phone. **There is no Recly server.**
2. **Settings belong to the device.** The recording processing settings, transcription keys and preserved earlier
   definitions are all device-local and are not synchronized. Moving them between devices is the settings export/import
   (§5). Only recordings and result files go up to Drive — and those are the **recording list** the devices share
   (ADR-023, §3 "Recordings from other devices"). Runtime state such as retries and upload sessions lives only locally on
   each device.
3. **The original is not deleted before the ack.**
4. **The files in Drive are the interface.** Transcription is a choice of local, external API or OFF; from summarization on,
   the work belongs to the user's agent (§16, `skills/recly-notes/`) — except a recording's notes, which the user's own ChatGPT
   plan organizes for a user who signed in and agreed, and organizes again when the user asks (§8 "Organizing", 2026-10-27; the
   summary on request of 2026-10-09 was folded into them on 2026-10-28). The default is "my Drive + my automation". Drive is the
   source archive the app writes, so agents only read it. The repository's two skills are **examples** — one way to write
   minutes and keep those notes and later edits in the user's Notion (`skills/recly-notion/`) — and they assume the user
   adapts them to their own format and note app or builds their own (2026-10-01).
5. **There is no stealth mode.** Recording is always indicated while it runs, and on desktop the order is detect → confirm →
   record.

### Rules (formerly ADRs)

These are the decisions code comments cite as `ADR-0NN`. The numbers are a stable contract and stay; the content states only
the current rule.

| Number | Rule |
|---|---|
| ADR-001 | The device records and the original goes to the user's Drive. Transcription and delivery are **optional steps the user puts into their own workflow**, not fixed post-processing. Summarization is not in the pipeline — the pipeline takes on only what a subscription agent cannot do (STT), and what an agent can do (text summarization) is done with an agent skill (`skills/recly-notes/`). (Revised 2026-09-24: user workflows and webhooks retired — transcription is the local, external API or OFF choice in the recording processing settings, §5) (Revised 2026-10-09: one exception — a summary of one recording, asked for in its detail, through the user's own ChatGPT plan with Sign in with ChatGPT. The subscription comes into the app rather than the app holding a key, so the rule "use what the user already pays for, no server" holds. It is never a step of the processing plan and never automatic, and there is no summarization with an API key; §8 "AI requests", §15 §10) (Revised 2026-10-15: a second exception — a recording's title and its speakers' names from the same plan, asked for one recording at a time: ticked in the title sheet after Stop, the publication of its transcript first asks for them, so they go up with it, and the recording's More menu asks for them later (§8 "Titles and speaker names"). Never for a recording nobody asked for: the ticked box is the user's express consent to that background use) (Revised 2026-10-27: a third exception — a recording's notes, its decisions, to-dos and open questions, organized in the background through the same plan for a user who signed in and agreed once: each part while it is recorded, and its transcript after Stop as the processing plan's last step, `notes.organize`, a no-op for anyone else. The consent the sign-in shows — or the question at the first recording of a user signed in before — is the user's express consent to that background use, which OpenAI's terms require; there is no switch beyond it but signing out (§8 "Organizing", §15 §10)) (Revised 2026-10-28: the first exception folded into the third — there is no summary on request any more; a recording's notes take its place, in one shape the user adjusts (notes instructions and up to three sections of their own) and edits, and `Summarize again` runs them once more on request (§8 "AI requests", §8 "Organizing")) (Revised 2026-10-29: the second exception moved under the third's consent — every transcript a signed-in, agreed user's device publishes first asks for its missing title and its speakers' names, with no box in the title sheet, whose empty title field then reads `Filled in automatically`; the More menu still asks on request (§8 "Titles and speaker names")) |
| ADR-002 | The Android phone, iPhone, macOS and Windows run workflows. Galaxy Watch hands files to the phone over the Data Layer, Apple Watch over WatchConnectivity. **The watches have no authentication or network code.** Standalone upload from a cellular watch is out of scope |
| ADR-003 | When the phone and the watch record at the same time, there are two files and they are not linked. `recordingId` is an independent per-device ULID, and there is no session linking (session id) |
| ADR-004 | The workflow engine, Drive client, webhooks, sync and job queue live in a single Kotlin Multiplatform `core/`. Workflow logic is not written twice. (Webhooks retired 2026-09-24) |
| ADR-005 | Shells: Android/Wear are Kotlin + Compose, iOS · watchOS · macOS are SwiftUI + KMP XCFramework, Windows is Compose Desktop (JVM) + a Rust capture helper |
| ADR-006 | Audio is AAC-LC `.m4a`, 16 kHz mono 32 kbps, nominal 300-second segments — the parts a recording is transcribed in while it records (2026-10-29, §8 "Organizing"). Mobile and watch have one track, `mono`; desktop has three tracks, `mic` · `sys` · `mix`. A file the user imports is transcoded on the device into the same format, one `mono` track (2026-10-07, §3 "Naming rules") |
| ADR-007 | Workflow definitions are a single **device-local document**, with no backend and no sync. Moving them between devices is the settings export/import (§5) — the file format is the document serialization as is (retired 2026-09-24) |
| ADR-008 | Workflow JSON carries only the secret's **name** (`secretRef`); the value is in each device's secure storage. On a device without the value, that step fails with `MISSING_SECRET`. Values are not synchronized and never go into an export file — keys are entered on each device. (2026-09-24: workflow JSON retired — the same rule applies to `secretRef` in the recording processing settings) |
| ADR-009 | The only OAuth scope is `drive.file`, and the consent screen is in Production. The full `drive` scope is never requested |
| ADR-010 | Webhook signatures follow Standard Webhooks as is (retired 2026-09-24) |
| ADR-011 | **No bot joins the meeting.** Detection uses microphone use and meeting apps, and the user records with one tap. There is no automatic recording. There are no per-participant streams; two tracks, "me vs. the other side", are the limit |
| ADR-012 | There are three step types: `drive.upload` · `webhook` · `transcribe` (`schema: 3`). There is no `deliver.*` (Notion · Telegram). (2026-09-24: `webhook` retired. The user picks no steps; the fixed plan builds `drive.upload` · `transcribe` or `local.transcribe` · `transcript.publish`, and since 2026-10-27 `notes.organize` after them, §8 "Organizing") |
| ADR-013 | There are no per-step conditions (`if`). There is only the one workflow-level `minDurationSec` |
| ADR-014 | The Drive layout is one folder per recording — the part files and `meta.json` under `{folder}/{base}/` |
| ADR-015 | Resumable upload **separates the protocol (pure functions in the core) from the transport (the platform)**. Apple replaces the transport with a background `URLSession` |
| ADR-016 | Each device picks **one workflow in use** — a pointer that exists only locally and is not synchronized, and every recording on this device (manual, meeting detection, watch) runs it. Picking in the picker is what changes this pointer; there is no temporary per-recording choice (2026-09-02: the earlier "Default (name)" entry and the "default" wording were retired — the same workflow showed up as two entries). The shared document has no `enabled` · `isDefault` · `trigger.sources`, and there is neither a source filter nor a latest-`updatedAt` fallback. If there is no selection, or the workflow it points to is gone, nothing runs and the shell asks "Choose a workflow". The workflow in use can be deleted only after another workflow is selected first (retired 2026-09-24) |
| ADR-017 | The local original is deleted **only when the upload succeeded**. A webhook-only workflow, or a failed upload passed over with `continue`, keeps the original. **Revised 2026-09-03**: even after a successful upload it stays for **7 days** (fixed value, no settings UI) — local parts are a cache with an expiry. The retention sweep on every job pass deletes the parts of a recording that meets "all jobs DONE + every upload succeeded + 7 days past both the file mtime and the last DONE time". When the detail screen plays a part that is not local, it downloads the part again from Drive by the upload output's `fileId` and stores it under the same name (sha256 verified), and that part gets another 7 days. A part that was never uploaded is kept forever |
| ADR-018 | The product name is **Recly** (identifier `recly`). Android `app.recly` · Kotlin package `recly.core`, Apple bundles `app.recly`/`app.recly.watch`/`app.recly.mac`, XCFramework `ReclyCore`. Contracts the user does not see (file name `{base}`, webhook `user-agent: rec/…`, log events `rec.*`, device storage paths `files/rec` · `rec.db`, Data Layer paths `/rec/…`) stay `rec` |
| ADR-019 | Windows encoding uses the **bundled ffmpeg** (LGPL dynamic linking, unmodified, separate process). The Media Foundation AAC MFT accepts only 44.1/48 kHz input and 96 kbps or higher output, so it cannot produce ADR-006's 16 kHz · 32 kbps. The MF path remains as `--encoder mf` and is not the default |
| ADR-020 | The top of the default Drive folder is **`recly/`** — the `drive.upload` `folder` default `recly/{{yyyy}}/{{yyyy}}-{{MM}}`, and `recly/memo/{{yyyy}}-{{MM}}` for the "Memo" default workflow |
| ADR-021 | In `transcribe` (STT + speaker diarization), **the device running the job calls the provider API directly with the user's key**. There is no intermediate server, relay or callback URL |
| ADR-022 | **There is no telemetry.** No analytics, usage statistics, crash reporting, remote log collection, remote config, A/B testing or advertising identifiers. No shell has a Firebase/Crashlytics/Sentry/AppCenter-family dependency. Logs stay only in the device-local platform log and leave the device only when the user exports them |
| ADR-023 | **Drive is the source of truth for the recording list** (2026-09-04). Recordings uploaded by another device on the same account also appear in this device's list — with no separate index file or server, the app lists in Drive the `{base}/` folders (ADR-014) it stamped with a `recordingId` and reads their `meta.json` (§3 "Recordings from other devices"). Such a row has no Job and no original on this device; playback downloads from Drive and caches. A folder that has no `meta.json` yet also appears in the list — as a provisional "Uploading on another device" row. When it disappears from Drive, the row disappears too. Rows this device created itself are left alone whatever Drive says. A device that chose iCloud lists the iCloud folder by the same rules (ADR-024). A local folder is never listed |
| ADR-024 | **Each device picks its storage** (2026-10-02). The default is Google Drive; iPhone and Mac can switch to iCloud (the app's iCloud Drive folder) in Settings, and iPhone, Mac, Windows and the Android phone to a local folder the user picks (2026-10-03). The watches hand their recordings to their phone, which uploads them to its own storage. A recording uploads to the storage fixed when it started, and an uploaded recording is not moved. iCloud adds one folder-properties file to the same layout as Drive, and an upload ends when iCloud says it has received it; a local folder gets the same layout plus a Markdown transcript, is this device's alone (never listed), and an upload ends with the copy (§3 "Storage location") |

Reversing these rules does not end with editing this document. Reversing ADR-022 in particular means also changing
`docs/policy/privacy-policy.md`, the Play "Data safety" form and the App Store privacy labels.

---

## 1. Architecture (formerly docs/01)

### System picture

```
 ┌─ Capture ─────────────────────────────────────────────────────────────────┐
 │ Galaxy Watch   Android phone Apple Watch   iPhone   macOS         Windows │
 │ MediaRecorder  MediaRecorder AVAudioEngine AVAudioEngine  CoreAudio tap  WASAPI │
 └──────┬─────────────┬───────────┬────────────┬──────────┬────────────┬─────┘
        │ Data Layer  │           │ WCSession  │          │            │
        │ ChannelClient           │ transferFile          │            │
        ▼             │           ▼            │          │            │
 (phone receives·ack) │   (phone receives·ack) │          │            │
                      ▼                        ▼          ▼            ▼
 ┌─ Executor (device-local) ──────────────────────────────────────────────────┐
 │  Job(recording × workflow) → step 1 → step 2 → … ; state in local SQLite   │
 │  KMP core: workflow · job · drive · transcribe · sync · storage            │
 └───────────────┬───────────────────────────────────────────┬────────────────┘
                 │                                           │
                 ▼                                           ▼
   Google Drive  {folder}/{base}/ parts + meta.json      STT provider (for external API transcription)
   or iCloud (iPhone·Mac) or a local folder (iPhone·Mac·Windows·Android, ADR-024) — same layout
```

### Components

| Component | Location | Responsibility |
|---|---|---|
| Recorder | Per platform | Microphone capture (system audio only in desktop meeting mode), writing segment files, detecting silenced input, writing `meta.json` |
| Transfer | Wear/watchOS ↔ phone | Transferring parts and meta, sha256 verification, ack, deletion on the watch side after the ack |
| Core | `core/` KMP | Recording processing settings and compiling the fixed plan, job queue, step execution, Drive resumable, transcription provider adapters, settings export/import |
| Scheduler adapter | Per platform | Calls the core's `runDueJobs()` from WorkManager / background URLSession + BGTask / a tray or menu bar timer |
| Auth adapter | Phone · desktop | Google OAuth, supplying the access token (`TokenProvider`) |
| UI | Per platform | Recording start/stop, recording processing settings (phone · desktop), recording list and status |

### Recording lifecycle

```
 start ──► Recording{id, source, workflowId, startedAt}   (local DB, status=recording)
   │        parts written: p001, p002 … (sha256 and bytes recorded per segment)
   │        meta.json updated (at every segment boundary)
   │        each part filed → transcribed on its own and its new notes added, for a user signed in to
   │        ChatGPT who agreed (provisional notes, §8 "Organizing"; a watch's on the phone, as its parts arrive)
 stop ───► finalize: endedAt, durationSec, status=finalized
   │
   ├─ phone·desktop ─► Job created {recordingId, workflowId, steps[] state=PENDING}
   │                   Scheduler adapter calls runDueJobs()
   │                   steps run in order · each step's state persisted · on failure, retry after backoff
   │                   (the fixed plan: upload → transcribe → publish → notes.organize — the final notes, after
   │                   the transcript is out, a no-op unless organizing is on; §5, §8 "Organizing")
   │                   all steps finished → Job DONE
   │                   → retention rule (ADR-017): once all of this recording's Jobs are DONE and one of them
   │                     has SUCCEEDED every drive.upload, **after 7 days** the retention sweep on each pass
   │                     deletes the local parts (otherwise kept + "Not uploaded" in the list; meta.json and
   │                     the DB row are always kept). Playback in the detail screen downloads a deleted part
   │                     again from Drive and caches it for 7 days
   │
   └─ watch ──────► Transfer queue {recordingId, parts[]} — each part queued as soon as it is filed, while recording
                    when the phone connects, transfer per part (the in-progress meta ahead of it) → the phone
                    verifies sha256, then acks, and organizes the part while the watch still records
                    after stop: the last part and meta.json → the phone creates the Job (same as above)
                    → ack-meta → the watch deletes
```

Invariants:

- Part files are not deleted until every Job of the same recording is DONE and one of them has succeeded in all of its
  `drive.upload` steps (ADR-017, §3 Retention · deletion).
- Watch parts are not deleted before the phone's ack.
- A `Job` is unique by `(recordingId, workflowId)`. Running a workflow again on the same recording does not create a new
  Job; it resumes the existing Job from its failed step.
- A start needs 200 MB free on the device and a running recording 50 MB. Under the first nothing is created; under the second the
  recording is stopped the normal way and handed over like any other (§3 "Free storage on the device").

### Long recordings — watchdog · reminders · battery stop · waiting to resume

2026-10-26 (GitHub issue #20). A recording that runs for hours must not stop silently. There is no server to notice, so every
notice is an alarm or a local notification the recording device raises for itself. v1 constants, not settings. 2026-10-27: the same
rules on all six platforms; the two that are pure logic — the silence rule and the battery rule — are the core's (`SilenceReminder`,
`BatteryStop`, §10 "Shared rules for the shells"), and every shell calls them.

| Rule | What happens | Galaxy Watch · Android phone | Apple Watch · iPhone | Mac | Windows |
|---|---|---|---|---|---|
| **Watchdog** | If the recording process dies, `Recording may have stopped` / `Open Recly to check.` Tap → the app (Windows: the click only dismisses it — the helper does not start the app). On the phones, watches and the Mac a notice is scheduled `2 × segmentSec` ahead (10 min at 300 s) when the recording starts and pushed back at every part boundary; the stop, a fatal failure and the wait below withdraw it, and a dead process cannot, so it fires. Windows records in a separate process, the capture helper, which outlives the app: when the app dies under a recording — no `stop`, and the app's end of the helper's stdout gone with its process (a write fails) — the helper closes the open segment (the next launch's recovery files it), raises the same notice at once and then exits (§14 "Long recordings") | ✓ alarm | ✓ | ✓ | ✓ the helper |
| **Reminder** | 2026-10-27: when nobody has spoken for 10 minutes while the recording runs — a recording forgotten or walked away from — `Still recording` / `No one has spoken for 10 minutes.`, posted at once, with one `Stop` that stops like the ongoing notification's or Live Activity's stop — no title is asked, the recording is handed over as it is. Once per silence: after speech, the next 10 silent minutes remind again; never during a conversation. Heard by the recording process itself from the live strip's 0.1 s peak windows — on Windows the capture helper's `level` lines, the strip's windows there (the core's `SilenceReminder`): the floor is the quietest window of the last minute; a window sounds at ≥ floor + 10 dB and ≥ about −55 dBFS, so no microphone gain is assumed; speech is ≥ 2 s of sounding windows within the last 10 s, and only speech resets the 10 minutes (a cough, a door or a chime is shorter). A steady noise — a fan, an air conditioner — becomes the floor within a minute and counts as silence. A window of digital zero (a microphone taken away, e.g. by a call) neither counts nor resets. A reminder's Stop only stops the recording it was posted for. On the desktops the windows are the `mix` track's, so the other side of a call speaking is speech | ✓ | ✓ | ✓ | ✓ a tray balloon **without** `Stop` — an AWT balloon has no buttons; clicking it opens the tray popup, where the stop is |
| **Battery stop** | Battery ≤ 5 % and not charging → the recording is stopped the same way (the open part is filed, the recording handed over, no title asked), then `Recording stopped: battery low`. Not for a recording that **started** at ≤ 5 % unplugged: that was the user's choice, and stopping it at once would leave next to nothing. An unreadable level stops nothing (the core's `BatteryStop`, fed a whole percent). Android reads the sticky `ACTION_BATTERY_CHANGED` at every change; the others every 60 s — `UIDevice` / `WKInterfaceDevice`, the Mac's IOKit power sources (`IOPSCopyPowerSourcesInfo`), Windows' `GetSystemPowerStatus` | ✓ | ✓ | ✓ laptops | ✓ laptops |
| **Waiting to resume** | When a restart after an interruption runs out of its 10 attempts, the recording does not end: the open part is filed where it stands (on the Apple Watch it goes to the phone like any part filed while recording, §3 "Watch → phone transfer contract"), the watchdog and a reminder still shown are withdrawn, `Recording paused` / `Open Recly to keep recording.` is posted. When the app next becomes active it reattaches once; success writes one `gaps` range over the whole wait (reason unchanged) and re-arms the watchdog, failure keeps waiting. No audio arrives while it waits, so the silence reminder's 10 minutes do not run. A stop while waiting finalizes normally. No timeout — a suspended iOS app runs no timers | — | ✓ | — | — |

- **No sound**: a chime would be recorded into the recording it is about. Android posts on its own channel (vibration, no sound);
  iPhone and Mac post silently. The Apple Watch has no haptic-only notification, so the three notices that fire only when nothing is
  recorded (watchdog, `Recording paused`, battery) use the default sound — in silent mode a wrist tap; the reminder stays silent.
  Windows cannot be silent: an AWT balloon has no such option, so the reminder plays the system's notification sound unless the user
  turned it off, and that sound may be in the `sys` and `mix` tracks; the battery balloon and the helper's watchdog come when nothing is
  being recorded.
- **Notification permission** is asked at the first recording start on iPhone, Apple Watch and Mac (after the consent reminder, §12
  "Consent reminder · jurisdiction notices"); without it the notices are not shown and the recording is unaffected. Android uses the app's
  notification permission; Windows asks for none (a tray balloon needs none, though the system's notification settings can hide it).
- **Not covered**: Android alarms do not survive a reboot or a force stop (some vendors' swipe-away is one). On Windows a helper that dies
  with the app — ended together from Task Manager, a power loss — says nothing, and an app that hangs without dying is not noticed. A
  notice scheduled before a language change keeps the old language (on Windows: the language at the recording's start).
- Log events: `rec.watchdog.fired` (Android; an Apple notice fires in a process that is gone; the Windows helper writes it to its stderr,
  which nobody reads once the app is gone), `rec.recorder.batteryStop` (`recordingId`, `level` in whole percent — every platform),
  `rec.recorder.nobodySpeaking` (`recordingId`; Windows, when the reminder is due), `rec.notice.noTray` · `rec.notice.failed` (`notice`;
  Windows, a balloon that could not go up), `rec.recorder.awaitingResume` (`recordingId`, `reason`, `error`); a resume logs the existing
  `rec.recorder.restarted`.
- Not verified on a device yet: delivery after a real process death, the silence reminder against real rooms and microphones, the
  battery stop on Apple (the Mac's IOKit reading included), and the iOS background-to-foreground resume. Emulators confirmed the Android
  watchdog alarm (armed, pushed back, withdrawn) and the battery stop on phone and Wear (2026-10-26). Windows (2026-10-27): only the
  development host has run any of it — the rules, the helper's decision (`cargo test`, against the real binary with its fake source) and
  the shell's wiring over the fake helper; the helper's balloon is only type-checked against the Windows target, and `GetSystemPowerStatus`,
  the AWT balloons and whether Windows keeps the helper's notice after it exits need a Windows PC.

Where a platform does not have a rule, the reason:

- **Battery stop on a desktop** (a Mac with no internal battery, a Windows PC whose `BatteryFlag` says "no system battery"): nothing runs
  down. The first reading says so and the battery is not read again for that recording.
- **Waiting to resume on Android**: Android keeps its recorder through a call — the system silences the input (`isClientSilenced`,
  recorded as `silenced`, §11 `SilenceMonitor`) and it resumes by itself — so there is no restart to run out of attempts.
- **Waiting to resume on the Mac and Windows**: the desktops are never suspended in the background, so a restart that fails there is a
  real failure (the input is gone), and the recording ends as before (§12 "Capture pipeline", §14 "Capture").

### Identifiers · time

- `recordingId` · `workflowId` · `jobId` · `stepRunId`: ULID (26 characters, Crockford base32). Generated in the core.
- `deviceId`: a UUID v4 generated at install, kept in secure storage (`{dataDir}/device.id` on macOS only). A reinstall
  gets a new value.
- All times are UTC ISO-8601 (`2026-08-26T01:00:00.000Z`). The time zone for display is the meta's `timezone`.
- Times in file names are compact UTC (`20260826T010000Z`).

### Repository layout

```
rec/
  core/                       KMP module (:core) — §10
  android/
    app/                      phone app
    wear/                     Galaxy Watch app
    recording/                MediaRecorder-based SegmentedRecorder + RecorderService (shared by phone and watch)
    datalayer/                phone↔watch Data Layer paths and JSON contract (used by both sides)
  apple/
    Rec.xcworkspace
    RecKit/                   Swift package: Recorder, MacCapture, Detect, Transfer, Auth, Transport, Workflow, CoreBridge
    RecMac/ RecPhone/ RecWatch/
  windows/
    app/                      Compose Desktop
    capture-helper/           Rust (wasapi) — capture and detection, reports status as JSON lines
  spec/                       JSON Schema + examples (the contract)
  scripts/                    icon rendering
  docs/                       this document + privacy policy + icon master
```

Build tools: the Gradle wrapper (`core` · `android:*` · `windows/app`), Xcode (`apple`), Cargo (`windows/capture-helper`),
Node (`spec` validation). The root `settings.gradle.kts` includes `:core`, `:android:*` and `:windows:app`, and `apple`
references the `:core:assembleXCFramework` output as a SwiftPM binary target.

### The core ↔ shell boundary

**What the shells give the core** (`CoreDeps`):

- `SecureStore` — reading/writing tokens and secrets (per namespace)
- `TokenProvider` — returns a valid access token (refreshing on expiry is the shell's job)
- `FileSystem` — okio `FileSystem` + the app data directory
- `Transport` — Ktor by default. Apple can replace it with a background URLSession implementation (ADR-015)
- `UbiquityContainer` — the app's iCloud container (optional). Only iPhone and Mac builds signed with the iCloud
  entitlement provide it (§3 "Storage location")
- `LocalFolder` — the local folder the user picked (optional). The Mac and Windows provide it through the core's
  `PathFolder`, the iPhone through a bookmark of the folder picked in Files (`PickedFolder`), the Android phone through the
  Storage Access Framework (§3 "Storage location")
- `AudioTools` — `concat` (lossless remux of parts, §8)
- `Clock`, `Logger`, `DeviceInfo{deviceId, platform, name}`, the `io` dispatcher

**What the core gives the shells** (`ReclyCore(deps, driverFactory)` — the shell opens the SQLDelight driver and passes it
in):

- `recordings` — registering a recording, adding parts, finalize, list, `delete`
- `processingSettings` — reading, saving and importing the recording processing settings (§5 "Fixed processing settings").
  The old `workflows` (document · selection rules) was retired (2026-09-24)
- `jobs` — `enqueue(recordingId, chosenWorkflowId?)`, `runDueJobs(now)`, `retry(jobId)`, observing status
- `secrets` — `SecretsRepository.put/delete/get/names` (the **only** entry point for writing values, §5)
- `secretSync` — `setup`/`disable`/`status`
- `transfer` — helpers for watch→phone receiver-side verification and ack (sending is a platform API, so it is in the
  shell)
- `disconnect(alsoDeleteRecordings)` — the local-cleanup half of disconnecting
- (2026-10-07) `importAudio` · `dropAbandonedImport` (§3 "Naming rules"),
  `retranscribe` (§10 "Re-transcription"), `editTranscript` (§8 "Editing"), `exportFile` (§8 "Exports"), `search` (§10 "Search"), and the
  pure rules every shell applies the same way — `SpeakerTurns`, `SilenceRanges`, and (2026-10-27) `SilenceReminder`, `BatteryStop`
  (§10 "Shared rules for the shells")
- (2026-11-04) `summaries.undoAsk` (§8 "Ask"), `transcriptVersions` · `restoreTranscript` (§8 "Versions") and
  `TranscriptDocument.segmentRanges` (§9 "Transcript reader")
- (2026-10-27) `notes` — a recording's organized notes: `observe`, `get`, `deleteItem`, and the consent
  (`needsConsent`, `observeNeedsConsent`, `consent`) (§8 "Organizing"); `StepReport.notesOnly` for a job with only its notes left

The shells have only audio capture, transfer APIs, the scheduler and the UI. **Workflow semantics never live in a shell.**

Every `suspend` entry point exposed to the shells carries `@Throws(Throwable::class)` — Kotlin/Native kills the process when
an undeclared exception escapes an exported suspend function, even under a Swift `try?`. That includes a member of a core
interface that Swift calls: `Transport.execute`, which the phone's `BackgroundTransport` calls back into, so a request that
fails reaches the core instead of ending the app. A flow the shells observe never fails, for the same reason — a
Swift `for await` over a flow that throws ends the app, and so does a throw in an Android `viewModelScope`. A read that fails emits nothing, or what the flow says a failed read is
(`UNAVAILABLE` for `observeResults`, no grants for `transferConsents.observe`), and the next change reads again.

---

## 2. Workflow contract (formerly docs/02)

> **Retired (2026-09-24)**: The user-editable workflow document (the local document, the export file `recly-workflows.json`,
> schema 1..3) and its schema and example (`spec/workflow.schema.json`, `spec/examples/workflows.json`) were removed. A
> recording runs only the fixed processing plan (§5 "Fixed processing settings"). The `Workflow`/`Step` model remains only as
> the **internal representation** of that plan and of the job snapshot (`job.workflow_json`); it is neither a user document
> nor a public schema. The common step fields, the meaning of `drive.upload` and `transcribe`, and the template variables
> apply to that internal plan unchanged. The subsections on the document, selection and webhooks are a record.

### Document structure

> **Retired (2026-09-24)**: There is no user document (§2 preamble). What follows is a record.

```json
{
  "schema": 2,
  "revision": 12,
  "updatedAt": "2026-08-26T01:00:00.000Z",
  "updatedBy": "3f1c…-deviceId",
  "workflows": [ …workflow ]
}
```

| Field | Meaning |
|---|---|
| `schema` | Currently **3**. When the parser meets a document **higher** than the app supports, it returns `Invalid(UnsupportedSchema)` and the import writes nothing. The UI shows "update the app". Old documents at `MIN_SCHEMA` (=1)..2 (stored locally or imported files) are read under the current rules and saved at the current schema (§5 Schema) |
| `revision` | +1 on every write. Merge decisions use each workflow's `updatedAt`; `revision` is for diagnostics |
| `updatedBy` | The `deviceId` of the device that wrote last |

### Workflows

> **2026-09-24**: There are no user-made workflows. The fixed plan's `Workflow` is an internal value with a fixed id
> (`ProcessingPlan.ID`), `name`, `minDurationSec` (`storage.minDurationSec` in the recording processing settings) and
> `steps`. The description of the device pointer (ADR-016) below is retired.

```json
{
  "id": "01J9ABCDEF0123456789ABCDEF",
  "name": "Meeting",
  "updatedAt": "2026-08-26T01:00:00.000Z",
  "minDurationSec": 30,
  "steps": [ …step ]
}
```

| Field | Meaning |
|---|---|
| `name` | 1–40 characters. Used in the UI as the profile name and shown as is on the watch button |
| `minDurationSec` | A recording shorter than this creates no Job and ends as `SKIPPED_SHORT` (the files are kept locally. 2026-09-02: the list's "Upload now" is gone, so there is no manual upload path — if a length should be uploaded, lower this value). Default 0 |
| `steps` | 1–10, run in order |

The document holds **only definitions**. Which workflow this device uses by default is a device-local pointer and is not
synchronized (ADR-016, principle 2 "one definition, per-device state"). `enabled` · `isDefault` · `trigger` (=`sources`)
disappeared in schema 3 — those fields in old documents are discarded on read, and only `trigger.minDurationSec` moves up
(§5 Schema).

### Steps

Common fields:

| Field | Default | Meaning |
|---|---|---|
| `id` | required | `^[a-z][a-z0-9_]{0,31}$`, unique within the workflow |
| `type` | required | `drive.upload` \| `transcribe` \| `local.transcribe` \| `transcript.publish` \| `notes.organize` (2026-10-27, §8 "Organizing"; `webhook` retired 2026-09-24) |
| `onError` | `abort` | `abort`: later steps do not run, Job FAILED. `continue`: only this step is left FAILED and the next step proceeds |
| `retry.maxAttempts` | 8 | 1–20 |
| `retry.initialDelaySec` | 30 | Starting value of the exponential backoff |
| `retry.maxDelaySec` | 3600 | Backoff cap. Jitter ±20% |

#### `drive.upload`

```json
{ "id": "up", "type": "drive.upload",
  "folder": "recly/{{yyyy}}/{{yyyy}}-{{MM}}",
  "includeMeta": true }
```

- `folder` — a path template relative to the My Drive root. Missing folders are created. Default
  `recly/{{yyyy}}/{{yyyy}}-{{MM}}` (ADR-020).
- The actual layout is under `{folder}/{base}/` (ADR-014, §3 Drive layout).
- Every track in the recording is uploaded. There is no option to choose.
- `includeMeta` — whether to upload `meta.json`. Default true.
- Success condition: every part + the meta is in Drive and `md5Checksum` matches the local copy.
- Idempotent: if the same `{base}` folder already exists it is reused, and a file with the same name and the same md5 is
  skipped.

#### `webhook`

> **Retired (2026-09-24)**: The webhook step was removed (§4). A `webhook` step in a job an earlier build queued does not run either. What follows is a record.

```json
{ "id": "hook", "type": "webhook",
  "url": "https://example.com/rec",
  "secretRef": "hook_main" }
```

- `url` — `https://` required. As an exception, `http://127.0.0.1` and `http://localhost` are allowed (local n8n and the
  like).
- `secretRef` — the signing key name. Without it, the request is sent without signature headers.
- Payload, signature and retry rules are in §4.
- If a `drive.upload` precedes this step, the payload's `files[].drive` is filled in; otherwise `drive` is null. If an
  earlier `transcribe` succeeded, its result files also go into `files[]`.

#### `transcribe`

```json
{ "id": "stt", "type": "transcribe", "provider": "rtzr", "secretRef": "rtzr_key",
  "language": "ko", "diarize": true, "speakers": { "min": 2, "max": 6 } }
```

Fields, providers, result files and polling rules are in §8. Ordering constraint: `transcribe` needs a `drive.upload` before
it (validation error `TranscribeNeedsUpload`).

### Template variables

> **2026-09-24**: The folder in the recording processing settings (`storage.folder`) cannot use `title` or `workflowName` (§5 "Fixed processing settings").
> **2026-10-09**: `storage.folder` applies only to a local folder; Google Drive and iCloud always use `recly/memo/{{yyyy}}-{{MM}}` (§9 principle 4).

Only the names below are allowed inside `{{ }}`. An unknown variable is a validation error.

| Variable | Value |
|---|---|
| `yyyy` `MM` `dd` `HH` `mm` | The recording's `startedAt` converted to the meta's `timezone` |
| `title` | The meta `title`, or the workflow `name` if there is none |
| `source` | `watch` / `phone` / `desktop` |
| `recordingId` | The full ULID |
| `workflowName` | The workflow `name` |
| `device` | The meta `deviceName` |

When used in a path, `/`, `\` and control characters are replaced with `_`, and leading and trailing whitespace is trimmed.

### Selection rules (ADR-016)

> **Retired (2026-09-24)**: There is no workflow to select. Every recording runs the fixed plan, and the device pointer, the
> seeding guess and the workflow list UI rules are gone. What follows is a record.

1. The `workflowId` the caller passes at recording start (or stop), if it **resolves** in the document. The shells **send
   this slot empty** (2026-09-02: the temporary per-recording choice is gone from the UI) — it stays as a core rule so tests
   and harnesses can run a specific workflow.
2. If it is absent or does not resolve, **the workflow in use on this device** (the device pointer), if it resolves.
3. If neither, no Job is created and the recording stays in the list in the `NO_WORKFLOW` state.

There is neither a source filter nor a latest-`updatedAt` fallback. The device pointer and the definitions are both local.
**The delete button of the workflow in use is disabled**, and no separate explanatory text is attached to the row. Deletion
processing also checks the latest device pointer. If there is only one workflow, a new one has to be created and selected
before the existing one can be deleted. When an import replaces the document and the selected definition disappears, the
pointer is cleared and the list and recording screens show "Choose a workflow".

The top of the workflow list shows no count. The create button is `+ New workflow`, offering the symbol and the label as one
touch target. The shared secrets list offers only viewing names and deleting; adding is offered only in the transcription
and webhook steps inside a workflow. On mobile, a row's delete button and form actions are placed on the right. Desktop
applies the same creation path and deletion restriction.

The seeding device's initial pointer is a **revocable guess**: when the shell calls `seed(preferred starter)` it takes effect
immediately (the first device has to work offline too) but is recorded as a guess, and the first decisive sync settles it —
**adopting** the remote document withdraws the guess (a pointer the user already changed is left alone), and this device's
push/publish confirms it. Adoption also clears `seededHere`, so a `seed()` after adoption makes no guess at all. A recording
queued **before** the default is settled (right after recovery or adoption, for example) is parked as `NO_WORKFLOW` and
follows the existing manual-run path — there is no re-queuing.

### Validation rules

> **2026-09-24**: With no user document, the document-level rules (local cache protection, unknown fields, migration ·
> `MigrationBlocked`) and the `webhook.url` scheme rule are retired. Validation of the recording processing settings is
> defined by §5 "Fixed processing settings" and `spec/recording-settings.schema.json`.

- Passes the schema + workflow `id` is a ULID + `name` 1–40 characters + `minDurationSec >= 0` + step `id`s unique +
  template variables valid + the `webhook.url` scheme rule + the `transcribe` ordering constraint +
  `transcribe.provider` is a known value (`UnknownProvider`) + `invokeUrl` only on `clova`.
- A document that fails validation **does not overwrite the local cache**; the UI shows an error (this keeps sync from
  spreading a broken definition).
- Unknown fields are ignored but not preserved on rewrite (forward compatibility comes only through the `schema` version).
  So if an old document has fields the typed model would drop, it is rejected instead of migrated (`MigrationBlocked` in
  §5 Schema). The exception is fields **known to be retired** — schema 1..2's `enabled` · `isDefault` · `trigger` are
  dropped by a name the code knows, so they are not a reason to reject (§5 Schema).

### Example

> **Retired (2026-09-24)**: `spec/examples/workflows.json` was deleted. The settings examples are `spec/examples/recording-settings*.json`.

`spec/examples/workflows.json` — three workflows: "Meeting" (Drive + webhook), "Memo" (Drive only), "Minutes" (Drive +
`transcribe`).

---

## 3. Recording · storage (formerly docs/03)

Schema: [`spec/recording.meta.schema.json`](../spec/recording.meta.schema.json).

### Audio settings

| Item | Value |
|---|---|
| Codec / container | AAC-LC / `.m4a` (MPEG-4) |
| Sample rate | 16,000 Hz (if the device does not support it, fall back to 44,100 Hz and record that in the meta) |
| Channels | Mono |
| Bitrate | 32 kbps |
| Segment | Nominally 300 seconds. Boundaries are lossless — Android uses `setMaxFileSize(300 s × bitrate × 1.07)` + `setNextOutputFile` (`setMaxDuration` is not used because it **stops** the recording instead of rolling over to the next file; the actual length is therefore ± a few % by bytes), Apple swaps the `AVAudioFile`, and on Windows the helper cuts the PCM and hands it to ffmpeg. Each part's `durationSec` is canonical; `audio.segmentSec` is the nominal value. Unavoidable gaps are recorded in the meta's `gaps` |
| **Tracks** | Mobile · watch: `mono`. Desktop: `mic`, `sys`, `mix` — each with the settings above, and they share **the same start time and segment boundaries** |

Size: 14.4 MB per track per hour, 3.6 MB per segment. Desktop with 3 tracks: 43 MB per hour. Because one segment is 3.6 MB,
it also passes the 25 MB upload limit of the OpenAI family.

### Naming rules

```
base  = {yyyyMMdd}T{HHmmss}Z_{source}_{first 8 chars of recordingId}
part  = {base}_p{NNN}_{track}.m4a
meta  = {base}.meta.json
```

Examples:

```
20260826T010000Z_watch_01J9ABCD_p001_mono.m4a
20260826T010000Z_desktop_01J9ZZ12_p003_sys.m4a
20260826T010000Z_desktop_01J9ZZ12.meta.json
```

- The time is `startedAt` in UTC. `NNN` starts at 1 and is not numbered independently per track — **the same time span gets the same number**.
- File names contain no user strings such as the title or the device name (for path safety and machine parsing). The title goes into the meta and into the Drive folder's
  `description`.
- Watch recordings use `_watch_`, matching `"source": "watch"` in the meta.
- **Imports use `_import_`**, matching `"source": "import"` (2026-10-07): an audio or video file the user picked, which the shell
  transcodes into ADR-006 parts on this device (`platform` is this device's, one `mono` track). `ReclyCore.importAudio(sourcePath,
  displayName, startedAt, importer)` names it after the file without its extension, starts it at the file's own date when the shell
  passes one (else now — the `recordingId` carries the same instant, §1 "Identifiers · time"; every shell passes the file's creation date
  where the platform has one, else its modification date, 2026-10-15) — moved on a second at a time while a recording here,
  or another import in flight, already has that base name (files copied together share one date to the second, and the base
  name keeps only that second and the first 8 characters of the id, which tell no two ids of one second apart: such imports
  wrote into one directory and overwrote each other, 2026-11-18) — and queues the fixed plan once it is
  complete; afterwards it is a recording like any other. While the shell's `AudioImporter` transcodes, the row is in the list with
  `status: recording` and no parts (`RecordingRecord.importing`; the shells show `IMPORTING`), and the parts are written to
  `{dataDir}/import-tmp/{recordingId}/` — beside the recordings, so nothing that scans a recording directory meets half of them. Only
  when every part is there are they moved in, registered and finalized in one locked pass. **An import is whole or not there**: a
  failure or a cancellation deletes the row and every file and answers `ImportResult.Failed` with `IMPORT_UNSUPPORTED` (no audio the
  platform can decode) or `IMPORT_UNREADABLE` (the file could not be read), the platform's words as the detail; nothing is kept for
  a failed import. A row a killed process left behind is never finalized by a recorder's crash recovery: recovery hands a
  `source: import` row that still says `recording` to `ReclyCore.dropAbandonedImport`, which drops it unless this process is
  importing it right now.

### Metadata

One `meta.json` per recording. During recording it is rewritten at every segment boundary — **after a crash, everything up to the last boundary is recoverable**,
and the last segment, if the process died before stop, cannot be read because its container was never closed, so recovery quarantines it as `{file}.corrupt` and
does not register it. A recording with no readable part at all (only quarantined files left, or nothing at all) leaves nothing the app can
do, so its row and its directory are deleted, quarantined files included (2026-09-04 user decision; before that it was kept as room for manual recovery, but
all that remained was a `recording` row the user could not touch).
After `stop`, `status: finalized`.

```json
{
  "schema": 1,
  "recordingId": "01J9ABCDEF0123456789ABCDEF",
  "source": "desktop",
  "platform": "macos",
  "deviceId": "7c1e4b2a-0d3f-4a7e-9b1c-2f5e8d6a4c10",
  "deviceName": "MacBook Pro",
  "workflowId": "01J9ABCDEF0123456789ABCDEF",
  "title": "Weekly meeting",
  "startedAt": "2026-08-26T01:00:00.000Z",
  "endedAt": "2026-08-26T02:00:12.400Z",
  "durationSec": 3612.4,
  "timezone": "Asia/Seoul",
  "audio": { "codec": "aac-lc", "container": "m4a", "sampleRateHz": 16000, "channels": 1, "bitrateKbps": 32, "segmentSec": 300 },
  "tracks": ["mic", "sys", "mix"],
  "parts": [
    { "part": 1, "track": "mic", "file": "20260826T010000Z_desktop_01J9ABCD_p001_mic.m4a",
      "bytes": 1201234, "sha256": "…", "startOffsetSec": 0, "durationSec": 300 }
  ],
  "gaps": [ { "startSec": 1800.0, "endSec": 1800.3, "reason": "segment_restart" } ],
  "silenced": [ { "startSec": 120.0, "endSec": 125.5, "reason": "mic_taken" } ],
  "context": {
    "app": "us.zoom.xos",
    "participants": 3
  },
  "drive": {
    "folderId": "1AbCdEfGhIjKlMnOpQrStUvWxYz0123456",
    "folderUrl": "https://drive.google.com/drive/folders/1AbCdEfGhIjKlMnOpQrStUvWxYz0123456"
  },
  "status": "finalized"
}
```

| Field | Notes |
|---|---|
| `source` | `watch` · `phone` · `desktop` · `import` (§3 "Naming rules") |
| `platform` | `wearos` · `android` · `watchos` · `ios` · `macos` · `windows` |
| `title` | Optional. Entered by the user after stop in the phone and desktop shells, or absent (on the watch it is always absent because there is no input UI — it can be added later on the phone). It can be changed at any time on the detail screen and spreads to every device through the Drive folder's `description` (§3 "Recordings from other devices" — Titles) |
| `parts` | The part list. `parts[].sha256` is computed right after a segment is finalized and is used to verify transfer and upload. `startOffsetSec` is the reference for the recording's timeline |
| `gaps` | Spans where audio is missing because of a segment restart, an interruption, tap re-creation and so on |
| `silenced` | Spans where the microphone was taken away, such as Android `isClientSilenced` or an Apple interruption. **Known limitation**: on Android, if stop is delayed (when unregistered parts are left over and handed to recovery), this span stays only in the log and does not go into the meta |
| `context` | Optional. `app` is the bundle id of the detected meeting app, desktop only. `participants` (integer, head count including the user) is filled from the selection in the dialog after stop — the speaker-count hint for `transcribe` (§8). **There is no `context.calendar`** — calendar reading was removed from the whole product |
| `drive` | Optional. This recording's Drive folder `folderId` · `folderUrl` (`webViewLink`). Right after `drive.upload` creates or finds the folder, and **before** it uploads the meta, it writes them to the row and to the local `meta.json` (`RecordingRepository.setDriveFolder`), so the copy in Drive and the devices that adopted it have the same values. Agent skills use it as the "Recording" link on the Notion page (2026-09-05). Absent before upload, or for a folder whose link was not received. Absent for iCloud recordings — there is no web link (§3 "Storage location") |
| `status` | `recording` → `finalized` → (watch) `transferred` |

The participant options are `2 · 3 · 4 · 5 · 6+ · Unknown`, and the default is "Unknown" (unknown) — if the user picks nothing, the field is omitted.
No value (nil) is what "unknown" means, and the workflow's `speakers` default applies. `6+` pairs with §8 capping the speaker hint at
10.

### Local storage

| Platform | Path |
|---|---|
| Android / Wear | `context.filesDir/recordings/{base}/` |
| iOS / watchOS / macOS | `Application Support/app.recly.mac/recordings/{base}/` (app id directory; on iOS `isExcludedFromBackup = true`) |
| Windows | `%LOCALAPPDATA%\Recly\recordings\{base}\` |

For a recording **received** from the watch, the meta arrives last, so `{base}` cannot be known in advance, and the phone puts it in `recordings/{recordingId}/`
(the directory name is stored in the DB row; the Drive layout is still `{base}`). On receipt, `upsertRecording` replaces the whole row but
keeps `drive_folder_id` — even if the watch resends after the phone has already uploaded, the folder is not forgotten.

The recording directory is stored in the DB as `recordings/{directory name}`, relative to the current app data root. Even when an iOS · watchOS update
changes the app container UUID, lookup · transcription · playback · renaming · deletion are handled from the current root. An absolute
path left by a previous version is resolved to the current container only when it lies under the same app's
`Containers/Data/Application/{UUID}/Library/Application Support/{app id}/recordings/`. Existing files are not moved or deleted, and external paths are left as they are.

### Free storage on the device

2026-11-05. A recording must neither fill the device nor break off when its disk is full. All six platforms follow one rule, the core's
`StorageFloor` (§10 "Shared rules for the shells"). Each shell reads its own free-space figure, in bytes, and hands it to the rule. These
are v1 constants, not settings. Megabytes are decimal, as the platforms' storage screens count them.

| When | Floor | What happens |
|---|---|---|
| **Start** | under **200 MB** (`START_BYTES`) free on the volume that holds the app's data directory, the one `recordings/` is under | The start is refused before the microphone is opened or a row, directory or file is created, so no recording exists. The line under the record control says `Not enough storage to record`, and the iPhone's Siri and Shortcuts intents say the same (§9 "What a start or a stop says"). It is not a failure, and it is not `The recording failed` |
| **While recording** | under **50 MB** (`RECORDING_BYTES`) free on the volume that holds the recording's directory | Read at every part boundary (nominally 300 s, §3 "Audio settings"), once that boundary's part is filed. A write that failed is read the same way. Under the floor the recording stops the way the battery stop does (§1 "Long recordings — watchdog · reminders · battery stop · waiting to resume"): the open part is filed, no title is asked, and the recording is handed over as it stands. It is queued and uploaded on a phone or desktop, and a watch's parts go to the phone as usual. Then `Recording stopped: storage full` is posted as a notice. This happens once per recording and is not a failure |

- **Why these numbers**: 200 MB is still about 14 hours of one 32 kbps track, or about 4.6 hours of a desktop's three, so the margin
  is the system's, not the recording's. 50 MB leaves room for the last part to be closed and for `meta.json`. A desktop part boundary
  writes 3 × 3.6 MB, and the floors are the same for its three tracks as for one.
- **An unreadable figure** (negative) refuses nothing and stops nothing, the same as an unreadable battery.
- **A write that failed**: a write refused for lack of space is the storage stop, not `The recording failed`. Android cannot tell
  why a `MediaRecorder` failed, and the Windows helper only dies (exit 1 after a fatal `error` event). So both decide by the reading
  taken right after the failure: under 50 MB it is the storage stop, otherwise the failure it always was. Apple also takes the
  error itself: `ENOSPC`, `NSFileWriteOutOfSpaceError` or Core Audio's `dskFulErr` anywhere in the chain of underlying errors means
  out of space, whatever the reading says.
- **Out of scope**: `NEEDS_SPACE` (the Drive or iCloud account out of space, §10 "Drive out of space — `NEEDS_SPACE`") is about the
  destination and is unchanged. So is a full disk under a local folder destination, which stays an ordinary retryable failure (§3
  "Storage location"). That folder may be on another volume, and nothing in it is being recorded.
- **Log events**: `rec.recorder.storageRefused` (WARN, `freeBytes`) and `rec.recorder.storageStop` (WARN, `recordingId`, `freeBytes`,
  `cause` `boundary` | `write`, with the write's error on Android and Apple). The recorder writes both, on every platform. A write
  failure that became the storage stop is not also reported as a failure: the user never sees `The recording failed`, and Windows
  logs no `rec.helper.died`. The helper's own `rec.helper.error` is still logged.

| Platform | The figure | Where it is read | What says it |
|---|---|---|---|
| Galaxy Watch · Android phone | `StatFs.availableBytes` (the blocks an app may use) on the nearest existing directory | `:android:recording`'s `SegmentedRecorder`: in `start` before anything is created; after each boundary's part is filed; when `MediaRecorder` reports an error, reaches its size limit unarmed, or `setNextOutputFile` fails | The start refusal goes to the screen as `RecorderEvent.NotEnoughStorage`, and the phone's tile and widget start through the activity, as every Wear start does. The stop is the service's notification stop, then a notice on the recording alerts channel (vibration, no sound) |
| iPhone · Mac | `volumeAvailableCapacityForImportantUsage`, which counts what the system would purge on the user's behalf, read from a fresh `URL` each time because a `URL` caches its resource values | RecKit's `SegmentedRecorder`: in `start` before the microphone is authorized; after each boundary's parts are filed; when a segment write or the next segment's open fails | `StopLine.notEnoughStorage` on the status line. The stop is `RecordingNotices`' stop that asks nothing, then the `recording.storage` notice, which is silent |
| Apple Watch | `volumeAvailableCapacity`: watchOS does not have the important-usage key (`API_UNAVAILABLE(watchos)`) | as the iPhone | the status line, then the same notice with the default sound, since nothing is recording any more (§1 "Long recordings — …" "No sound") |
| Windows | `FileStore.usableSpace` for the nearest existing directory. `File.usableSpace` is not used because it answers 0 for a path it cannot read, and 0 would refuse every start | `WindowsRecorder` in the app, not the helper: in `start` before the helper is spawned; at each `part_done`; when the helper's stdout ends without a stop | `Not enough storage to record` on the tray popup's status line. The stop is the tray's stop that asks nothing, then a balloon |

Where a platform cannot follow the rule exactly:

- **Apple Watch** reads the stricter figure, space free right now. It can refuse a start that the iPhone, which counts purgeable
  space, would allow at the same fill.
- **iPhone · Mac**: the important-usage figure can be higher than what a write gets at that moment, while the system has not purged
  yet. So a write can fail for lack of space above 50 MB, and the error code is what makes it the storage stop.
- **Android · Windows** have no error that says "out of space" (see "A write that failed" above). A disk that fills between the
  failure and the reading reads as a failure, and the recording ends as a failed one.
- **Windows**: the helper is unchanged. It still dies on a write that failed, and the parts it closed before dying are what the stop
  files.

Not verified on a device: none of this has run against a really full disk. That includes what `MediaRecorder` and the helper's ffmpeg do
when it fills, what `volumeAvailableCapacityForImportantUsage` and `volumeAvailableCapacity` report on a device, and `FileStore` on an NTFS
volume (only APFS on the development host). Unit tests cover the rule (`StorageFloorTest`), a refused start with an injected figure
(Android `NotEnoughStorageTest`, RecKit `SegmentedRecorderTests`, Windows `WindowsRecorderTest`), a boundary stop (RecKit, Windows; not
Android, whose boundary and `onError` paths have no test), the helper dying on a full disk (Windows), the Apple error codes, and the notices
(`RecordingNoticesTests`).

### Retention · deletion

#### Automatic retention (ADR-017)

Part files are deleted only when **all** of the following are true — ① the Job is DONE, ② the workflow has at least one `drive.upload` step
and all of them SUCCEEDED (a failed upload skipped with `continue` is retained), ③ **every** Job of the same recording is
DONE (FAILED · SKIPPED_SHORT · NEEDS_AUTH · NEEDS_SPACE also block deletion — `retry()` needs the parts), ④ **7 days** have passed since both the file's
mtime and the last DONE time (`Retention.sweep` in every job pass re-evaluates this). Otherwise the files are retained and the list shows "Not uploaded".
**The watch deletes as soon as the phone acks**.

**What is not deleted**: `meta.json`, the DB rows (`recording` · `part` (marked `deleted=1`) · `job` · `step_run`), and
the local copies made by `transcribe` (`{base}.transcript.json/.txt` — they are the detail screen's input, so they stay regardless of the
part retention rule, §8). So even after the parts are deleted, everything the list and the detail need is
still local. This automatic deletion has a window of **7 days after a successful upload** (2026-09-03, fixed value, no setting): there is still
no rule that deletes just because time has passed; the retention sweep in every job pass deletes only when "the upload is done and 7 days have passed". In
between, playback in the detail uses the local parts as they are; after they are deleted, it downloads them from Drive and keeps them another 7 days. Deletion by the user
is always immediate.

#### Deleting in the app — "Delete recording"

The delete action on a list row — on the desktops, the last item of the detail's More menu (2026-10-15). **One recording at a time**, and every
time it asks what to do about Drive.

| Target | Action |
|---|---|
| Local parts · `meta.json` · result files (transcript) · the recording directory | Always deleted |
| DB rows (`recording`, `part`, `job`, `step_run`) | Always deleted |
| The `{base}/` folder in Drive and the files in it | **The user chooses. The default is "Keep in Drive"** |

- The confirmation dialog shows both branches on one screen: `Delete local only` (the default) / `Also delete the Drive folder`. The default is "keep"
  because the files in Drive already **belong to the user**, and downstream automation may already have consumed that folder.
  **The irreversible option is never the default.** A recording whose row has no Drive link (it never reached Drive) has nothing to
  choose, so the two branches are not shown (Android · Apple 2026-09-29, Windows 2026-10-15).
- If there is audio that has not been uploaded yet (the retention rule is keeping it), the dialog says so first — `Audio not yet in Drive is deleted with it.` It does not say how many parts
  (2026-09-29: the part count is data the user does not see).
- A running (`RUNNING`) Job — an upload in progress, or one stuck in it — does not hold the deletion back (2026-10-08): the core
  stops that run first (core rule below), and the Job is deleted along with the recording, like `WAITING`/`NEEDS_AUTH`/`NEEDS_SPACE`/`FAILED`.
  The dialog is the same one; while the upload has not finished, the audio exists only here, and the line above leads it.
  Only a recording still being written — recording, importing — cannot be deleted: its page's `Delete` is disabled
  with the reason (§9 principle 2, "Detail header and More menu"). A recording still receiving from the watch can be (2026-10-30, both phones): a
  transfer the watch gave up on never ends, and only this phone's copy goes (§3 "Watch → phone transfer contract").
- **"Also delete from Drive"** is `files.delete`. **The folder id is read only from what the recording's `drive.upload` step left
  behind** — `output_json.folderId` (when the step finished or is parked), otherwise the resume state `state_json.folderId`.
  **`drive_folder_cache` is not used**: that cache is keyed by the rendered *path* (`recly/memo/2026-08`), so the folder is a parent shared by
  every other recording of that month, and deleting one recording must not delete it. If the call fails, the local deletion still goes ahead and
  leaves "Could not delete from Drive" — once the local copy is gone there is nothing left to retry from, so the user is also shown the Drive
  link.
- For an **iCloud recording** (§3 "Storage location"), the same dialog speaks of iCloud instead of Drive (`Also delete the iCloud folder`), and the folder is
  deleted on every device through a coordinated delete. The failure message is likewise `Deleted here, but iCloud refused`.
- For a **local folder recording** (§3 "Storage location"), the dialog speaks of the local folder (`Also delete from the local folder`), and the
  recording's folder in it is deleted. The failure message is `Deleted here, but not from the local folder`.
- **Drive is the only path by which a deletion reaches other devices.** A recording deleted with "Also delete the Drive folder" disappears, at the next fetch, from the list of
  every other device that **adopted** that folder ("Recordings from other devices" below). The row on the device that **made** the recording stays —
  it is that device's original and Job record, and Drive has no authority to delete it. "Delete local only" reaches no device.
- **Deleting an adopted row** is a Drive deletion only. This device holds nothing but a cache, so "Delete local only" would be undone by the next
  fetch; the dialog does not offer that option, says "Recorded on another device. Deleting removes it from Drive and from every device.",
  and then calls `delete(id, deleteDrive = true)`. The folder id is `recording.drive_folder_id`. The provisional row of a folder another
  device is still uploading into is deleted the same way (2026-10-08): an abandoned upload's folder is simply gone, and a device that is
  still uploading finds its folder gone at its next step (`drive.upload` re-resolves it) and uploads into a new one, so the recording comes back
  once that upload is in.

**Core rule** — `RecordingRepository.delete(recordingId, deleteDrive): DeleteResult`:

- There are only three results. `Deleted(driveDeleted, driveError)` / `Busy` (**nothing is touched**: an on-device transcription of the recording did
  not stop within 5 seconds, or — in a repository no executor is wired to, such as the watch's — a Job is `RUNNING`) / `NotFound`.
- **A running Job is stopped first** (`Executor.stopping`, 2026-10-08). While the deletion runs, no Job of the recording is started; the run in flight
  is cancelled and given 2 seconds to wind down (`job.stopped` with `settled`), and is not waited for beyond that — the iPhone's background upload
  session answers a chunk only once it is sent (§13), and cancelling the coroutine does not reach it. Each Job runs as a coroutine of its own, so the
  pass goes on with the next recording's Job rather than waiting behind one that no longer exists. A run let go of writes nothing when it wakes:
  every store write goes through `withContext(io)`, which does not start for a cancelled coroutine, and those writes are `UPDATE … WHERE id` on rows
  that are gone. A pass that is itself cancelled (WorkManager, a background task's expiry) still waits for its run, as before.
- **Finding the row · reading the folder id · deleting from the four tables (`step_run` · `job` · `part` · `recording`) are one transaction.**
  The schema has neither FKs nor CASCADE, so the tables are deleted one at a time by name (`step_run` goes first because its query reaches
  in through the `job` rows that still exist). The directory is deleted right after the commit, inside the same lock section — this keeps a cancellation from
  slipping in between the commit and the file deletion and leaving a directory that no row points to.
- SQLite's single writer separates this transaction from `JobStore.claimRunning`: a claim that commits second finds **nothing to claim because the row is
  already gone**, and a deletion that commits second has already stopped the run and kept a new one from starting — never a run over files that are gone.
- Drive `files.delete` is called after the commit. A failure is only reported as `Deleted.driveError`; it does not undo the local deletion.

#### Detaching from the account — Sign out vs Disconnect

This is about Google Drive — iCloud and the local folder have no in-app disconnect (§3 "Storage location"). The Google Drive settings offer **a single “Disconnect” button**. The connected account and the button are shown in the same
row and text size as the surrounding settings. Pressing the button opens one confirmation, and confirming performs **the Google grant revocation and the local cleanup on this device**
together. There is no “Disconnect this device only” option and no scope-selection menu.
The confirmation says, in one paragraph, that Recly's Drive access is revoked on every device connected with the same Google account, that pending work continues when the user reconnects to the same account, and that recordings and settings stay.
Recording deletion and the count of items not yet uploaded are not shown in this confirmation. Recordings are deleted only from the list.
The not-connected row carries “Record locally. Connect Drive to upload.” as small secondary text.
The Google permissions management link is normally hidden. It is shown, with an error notice, only when there is a record of a failed Google revocation (`revokeDebt`);
when only the local cleanup is unfinished, the existing “Disconnect” button retries.
Even if the disconnect fails or is interrupted because the app quit, the button keeps the name **“Disconnect”**. While processing, only a waiting notice is shown;
on failure, only an error telling the user to try again in settings. A retry continues the existing processing steps,
and the user is never asked to pick a separate “finish” action or a revocation · local-cleanup step.
As soon as confirm is pressed, the confirmation closes and the button changes to **“Disconnecting…”** and is disabled. This progress state lasts
from the Google revocation through the local cleanup. Even if the credentials or the saved processing step change midway,
it does not turn into the “Connect Drive” button before completion. On completion it switches to the not-connected screen; on failure, to the existing button, which can retry.
The internal `signOut` remains as an on-device credential cleanup used for things like auth recovery, but it is not exposed as a separate user action.

The recording list does not show with separate text whether a recording is stored locally. Recordings that download only the tracks needed for playback and recordings that keep the original tracks are shown by the same list criteria. The display text for `NEEDS_AUTH` is a gray “Upload waiting”, which is separate from local storage · playback. Individual recording rows do not repeat the Drive connection explanation · button. The states, logs and error codes themselves are not changed.

| | Sign out (this device) | Disconnect |
|---|---|---|
| Purpose | Stop using it on this device | Keep Recly from accessing my Drive |
| Tokens | Delete this device's access/refresh token | Same + cancel (revoke) the Google grant |
| Other devices | No effect | **Recly's connection on the same Google account is cut as well** — revoke withdraws the account's approval **per Cloud project**, so even when pressed on the phone it removes the grants received by the Mac · PC clients of the same project (§6) |
| Recording files in Drive | Unchanged | **Unchanged** — they are the user's files and the app has no reason to delete them |
| Recording processing settings | Unchanged | **Unchanged.** They are this device's settings, not something derived from the account (§5), and once deleted they cannot be recovered from anywhere |
| Local secrets (STT keys) | Kept | **Kept** — for the same reason. The decision to detach the account is no reason to delete keys the user entered |
| Local Job · step_run | Kept (continue running after signing in again) | **Unfinished work is kept and paused**, and resumes when the user reconnects to the same Drive account. Finished work records, `drive_folder_cache`, and the "Delete local only" records `remote/ignored/*` are cleared. |
| Local recording files · `meta.json` | Kept | **Kept.** This action does not delete originals that have not been uploaded yet (principle 3). The confirmation briefly says that recordings and settings stay. Recordings are deleted separately, from the list |

- **The disconnect dialog must show that Recly's Drive access is revoked on every device connected with the same Google account.** Google can take time to apply a revocation, so the dialog does not tell the user that other devices' screens switch to not connected immediately. A revocation failure is reported separately through the existing error · recovery path.
  **Only when there is a record of a failed Google revocation does Drive settings show a link for removing the access directly in the Google account settings
  (<https://myaccount.google.com/permissions>).** Even when the local cleanup has finished and the account shows as not connected, the link stays as long as the failure record remains.
- The internal sign-out path does **not** call revoke — the reason and the citations are in §6 (iOS · macOS `signOut` vs `disconnect`,
  the Windows revoke subsection).

**Disconnect has two halves**: the grant revoke (the job of the shell's platform SDK) and the local cleanup (`ReclyCore.disconnect(alsoDeleteRecordings):
DisconnectResult`, the core's job). The core has no means of calling revoke, so the shell calls both **together**.

- **It runs while quiesced.** All of the local cleanup is inside `Executor.quiesced` — a Job that is already running finishes its current step and
  stops, and only after that is anything deleted. The cached access token is invalidated first (`tokenProvider.invalidate()`), and then
  the `tokens` namespace is cleared — in the reverse order, a token the shell held in memory would carry over into the next run.
- **Only four things are deleted**: the `tokens` namespace, finished work records (`job` · `step_run`), the Drive folder cache, and the "Delete local only" records (`kv` `remote/ignored/*`, §3 "Recordings from other devices"). The recording processing settings and the `secrets`
  namespace are left as they are (table above).
- **Resuming unfinished work (2026-09-21)**: applies to work that includes a Drive step. Step outputs · upload sessions · transcription request IDs · retry counts · wait times are kept. `job.drive_account_id` stores the identifier confirmed through Drive `about.get(fields=user(permissionId))`, and the state before the disconnect is kept in `disconnected_status`. With the same account, the previous state is restored and steps that succeeded are not run again. With a different account, the previous work keeps waiting as `NEEDS_AUTH` and sends no upload · transcription. If the account cannot be confirmed, nothing resumes. Work from a previous version whose account was never confirmed is restored only when the identifier of the existing Drive folder's owner matches; if there is no data to confirm the owner, it keeps waiting. Step records that a previous build already deleted cannot be restored.
- **`DisconnectResult(deletedRecordings, busyRecordings)`.** The delete option is kept for the core API's compatibility, but the revocation UI of all four shells always calls with `alsoDeleteRecordings=false`. When an internal API uses the delete option, the ids of recordings the deletion answered `Busy` for
  go into `busyRecordings` (nothing of the queue runs inside the disconnect, so a Job left `RUNNING` goes with its recording). Those recordings and **their Job rows are kept**, and the screen says so —
  pressing again deletes them then.
- **`DisconnectPhase` — `NONE` → `REVOKE_PENDING` → `REVOKED_CLEANUP_OWED` → `NONE`.** It is kept in the shell's settings store
  (the retry may happen in the next launch, and by then the token is already gone). The order is the point: `REVOKE_PENDING` is written **before
  calling** revoke (revoke deletes this device's credentials, so if it were written afterwards, it would be lost along with those credentials).
  `REVOKED_CLEANUP_OWED` is written after revoke returns and **before calling the local cleanup**, and it is cleared to `NONE` only when the cleanup finishes and `busyRecordings`
  is empty. If an exception is thrown, the phase stays as it is — that is the honest state. If the phase · debt is not written
  to the store, the credentials are not touched.
- **A retry does not delete someone else's grant.** A retry from `REVOKED_CLEANUP_OWED` **skips** revoke and only does the overdue local
  cleanup (that grant is already gone). A retry from `REVOKE_PENDING` asks the token store — if a refresh token is still
  there, revoke did not happen, so it calls revoke again; if not, it moves on to the cleanup. While a phase is pending, **sign-in and sign-out are
  held back** (if another account came into the empty slot, that account's grant would be deleted).
- **revoke debt.** When revoke fails, that fact is recorded in the store **before the tokens are deleted** (the phase alone cannot catch it:
  the failure branch also deletes the refresh token, so if the process dies in between, the phase is `REVOKE_PENDING` but there is no token, and that is
  misread as "revoke happened"). While the debt stands, the screen says "Google still lists Recly" plus a link to the permissions
  page, and **only the user's confirmation clears the debt** — not even a later successful revoke clears it. The app does not hold the account's
  identity, so it cannot tell whether the grant it just deleted belongs to the account the debt points to.
- **`DisconnectGate` — starting a recording is refused while a disconnect is in progress.** The "recording right now" value seen when the dialog opened
  goes stale while waiting for revoke (a network round trip). Meanwhile a tile · widget · shortcut · tray menu · meeting detection can start a new recording,
  and that recording has no Job yet, so it is not caught by the core's `Busy` check — the cleanup would end up deleting the files the recorder
  is writing. So there is an app-wide gate, and the disconnect holds it from before revoke until after the cleanup. A start is **refused, not
  queued** ("Disconnecting"), and it says why (§12: it does not stop anything on the user's behalf). The confirm button is also disabled while recording, and
  the value is read once more at the moment of confirmation.
- The gate decision and the actual capture start must be **the same critical section** — if execution suspends after the decision but before the capture opens (for
  example for a workflow list lookup), the disconnect can take the gate in between. Windows achieves this with `DisconnectGate.ifOpen { start() }`,
  Android with a structure in which each side writes its flag before reading the other's and there is no suspension point in between, and Apple with a MainActor
  `tryLock`. Apple has two more rules — if the restoration result is uncertain (`GoogleRestoration.failed`), the phase
  is kept and the user is asked to try again, and if the `UserDefaults` flush fails, the credentials are not touched.

### Drive layout (ADR-014)

```
My Drive/
  {folder template result}/           e.g. recly/memo/2026-08/
    {base}/                           e.g. 20260826T010000Z_desktop_01J9ABCD/
      {base}_p001_mic.m4a
      {base}_p001_sys.m4a
      {base}_p001_mix.m4a
      …
      {base}.meta.json
      {base}.transcript.json / .txt   (when a transcribe step was added)
      {base}.notes.json               (its notes, once organized, §8 "Organizing")
      {base}.memo.json                (the user's memo, once one is written, §8 "Memo")
```

- The folders are created by the app under the `drive.file` scope, so the app can find them again. Folder IDs are cached in the local DB.
- The `{base}` folder records `title` in its `description` and `recordingId` · `workflowId` in its `appProperties`. `description` is
  **the canonical title**, which later renames update ("Recordings from other devices" — Titles, below).
- A recording's final notes are `{base}.notes.json`, the same JSON as the copy kept on the device, and the folder's
  `appProperties.notesAt` is the version it holds (its `updatedAt`), which the list's pull compares before reading the file (2026-10-28).
  A `{base}.summary.json` written before then (a summary the user asked for, removed on 2026-10-28) stays in its folder, unread.
- A recording's memo is `{base}.memo.json` (`spec/memo.schema.json`), the same JSON as the copy kept on the device, and the folder's
  `appProperties.memoAt` is when it last changed (its `updatedAt`), compared the same way (2026-10-30).
- Upload completion is decided by comparing the Drive file's `md5Checksum` with the local md5 (sha256 is for transfer verification; md5 is the value Drive provides).
- Part upload order: per track, starting from part 1. `meta.json` is uploaded last, so that "the meta exists → complete" can serve as a downstream trigger
  condition.

### Recordings from other devices (ADR-023)

**Showing finished recordings that have no work record (2026-09-21).** When a recording has finished and there is no Job on this device, the list and the
detail show its state as `DONE` · “Done”. The same goes for recordings whose work records were deleted by a disconnect. `NO_JOB` is
not exposed and not counted among pending items. This display does not newly decide that a Drive upload succeeded and does not
create a Job. If a real Job exists, its waiting · in-progress · failed state stays as it is, and the receiving · remote-upload · transcription
progress markers also follow the existing rules.

Phones and desktops signed in to the same account see **the same recording list**. There is no server and no index file — Drive already is that
index: the layout above leaves one `{base}/` folder per recording, stamped with `recordingId` in its `appProperties`, so a single folder
query (`mimeType = folder and trashed = false` — under `drive.file` only folders the app created come back, and among them the ones that have
`appProperties.recordingId` are recording folders; Drive rejects `appProperties has { key=… }` without a value with a 400, confirmed on a real account 2026-09-04) returns
every recording of this account.
It does not matter that the folder template differs per workflow, because no path is walked. Core `RemoteRecordings.pull()`:

1. List the folders and group them by `recordingId`. Finished rows already adopted are skipped, and the provisional rows of step 3 below are completed.
   **If a finished recording made on this device has no Job, the Drive copy is verified and restored.** Only when every part's number · track · file name · size ·
   SHA-256 matches the local meta and every Drive file ID is present are `drive_synced = 1` and each part's `drive_file_id`
   stored. The local meta · files · directory · `remote = 0` are kept. No new work record is created, and upload · transcription are not
   run again. An existing Job that is in progress or has failed is not overwritten, because its state is canonical.
   A restored recording shows as `DONE`, and if a valid `transcribe` progress marker remains, it shows as transcribing.
   If there is no local audio, playback downloads it from Drive with the restored file IDs. A copy that is incomplete or has different content is not treated
   as complete. If a restored folder is missing from this account's full list, only the Drive verification state · file IDs are cleared and the original is kept.
   Right after a reconnect, the fetch runs without the rate limit. A disconnect is serialized with any fetch in progress and resets the verification state · file IDs · fetch-throttle
   time, so verification results from the previous account are not used for a connection to another account. The startup recovery scan does not re-queue
   Job-less recordings whose Drive folder is known; it leaves them to this fetch.
2. For an unknown id, list the folder's children once and download `{base}.meta.json` (if there are two folders with the same id — a re-run to a different path —
   the newest one that is complete), and **adopt** the `recording` row (`RecordingRepository.adopt`): `remote = 1`,
   the folder in `drive_folder_id`, and `part` rows that are `deleted = 1` from the start, with `drive_file_id`. The directory is `recordings/{recordingId}/`,
   as for watch receipt, and `meta.json` is written there. **The meta builds paths** (the directory name · part file names), **so it is
   accepted only if it follows the schema**: only when `recordingId` equals the folder's, is in ULID format, and every `parts[].file` is exactly the name the naming rules
   give — otherwise it is rejected with `remote.meta.mismatch`.
3. **A folder without `meta.json` means "another device is uploading"** (2026-09-04). The meta is uploaded last (Drive layout above), so
   that folder is a recording being uploaded right now, and if it were put off to the next fetch, the user would see an empty list until a 20-minute upload finished.
   So a **provisional row** is opened from what the listing gave alone: `remote = 1`, that folder in `drive_folder_id`, and a `meta` with `source` read from the folder name
   `{yyyyMMddTHHmmssZ}_{source}_{ulid8}` (`phone` if unknown) and `startedAt` read from the ULID timestamp of `recordingId`,
   the title from the folder's `description`, empty `tracks` · `parts`, and `status = recording`. `meta.json` is written in the same place as for
   adoption. What the shell sees is `RecordingRecord.remoteUploading`. If the folder's `recordingId` is not a ULID, no row is
   opened — that value is the directory name. **Abandoned uploads**: a folder without a meta whose `createdTime` — or its `pendingAt` when
   later, which a backup during recording refreshes every part (§3 "Storage location") — is more than 24 hours old is
   not adopted, and a provisional row already opened is deleted, once it reaches that age, the same way as when its folder disappears (`drop`). When a later fetch finds
   `meta.json` in that folder, it **swaps the provisional row for the real meta** (`finalized` · parts · `drive_file_id`) — this is the exception
   in step 1.
4. **The folder's `pending` marker**: a device that still has work left after the upload writes that onto the folder — `appProperties.pending` is
   the `type`s of the steps after the upload, joined with commas (`transcribe,transcript.publish`, `local.transcribe,transcript.publish`, or an empty string if there are none;
   `notes.organize` is never in it — no other device waits for the notes, which reach the folder on their own once made, §3 "Drive layout", §8 "Organizing"),
   and `appProperties.pendingAt` is the time it was written. It is written right after `drive.upload` creates or finds the folder (before the first
   byte), every time the runner finishes a step (what remains), and when the job becomes `DONE` · terminal `FAILED` (an empty value). The `appProperties` of `files.update`
   is a merge, so the folder's `recordingId` stays. The marker is **advisory**, so a failure is logged as
   `drive.marker.failed` and skipped. The reader is this fetch: it fills `recording.remote_pending` of every **remote** row with
   its folder's marker (`RecordingRecord.remotePending`), and the value is NULL if the marker is missing or empty or `pendingAt` is older than **8 hours** (the
   longest provider result timeout in §8). A row with `remote = 0` also receives it if its Drive copy was verified without a Job. For a row with a Job, its own job is canonical.
5. If the **folder** of a previously adopted row is no longer listed (another device deleted it, the user deleted it in Drive, or a re-run
   replaced it with another folder), the row and its cache are deleted (`drop` — inside the transaction it checks that `drive_folder_id` is that folder before deleting, so
   if a watch transfer has made the same id this device's own in the meantime, the row is not touched). Deletion comes before adoption, so if the same id
   remains in another folder, it is adopted again from that folder. If a **newer folder completes later** than the adopted row's folder (a re-run
   finished), the row moves there — the new folder's children are looked at once more only when there are two or more folders for that id. All of this happens only when the listing succeeded
   to the end — a failed fetch deletes nothing.
6. **"Delete local only" is remembered.** If a recording this device uploaded is deleted while its Drive folder is kept, the folder keeps being listed, so otherwise
   the next fetch would revive the recording just deleted as one from "another device". So `delete(deleteDrive = false)` leaves, inside the delete transaction,
   `remote/ignored/{recordingId}` → folder id in `kv`, and the fetch does not adopt that id while that folder is listed
   (`adopt` itself also checks this record inside its transaction, so a deletion that slips in during a fetch is not revived either). When the folder
   disappears from Drive, the record is deleted too. "Disconnect" clears all of these records — when the account is attached again, the device sees everything in
   Drive, like a new device. The folder id of a recording this device uploaded is also written **to the row's
   `drive_folder_id`** the moment `drive.upload` creates or finds the folder — because "Delete local only" must know which folder it kept
   even after a disconnect has cleared the queue (the step outputs) (for recordings uploaded before that, it is read from the step output; if there is none, the recording is deleted without a record — and shows up again at the next fetch).

Properties of an adopted row:

- **It has no Job, and none is ever created.** `enqueue` returns `PartsPurged` (Drive already has it, and this device has no original to
  send). Even if the recovery scan sees it as a "finalized row without a Job" and calls enqueue, the answer is the same. Its state in the list is **`DONE`**, not `NO_JOB`
  — it looks exactly like a finished recording (2026-09-04 user decision: a permanent "another device" state is meaningless), and there are no actions other than details · delete ·
  open in Drive (no retry · upload). Only the delete dialog knows that it belongs to another device (the `remote` flag).
- **It has a Drive link** (2026-09-05 user decision). It is a row read from that folder, so the folder is known by definition — the shell's `link` is
  the upload step output's `folderWebViewLink`, otherwise `RecordingRecord.driveFolderUrl` (the meta's `drive.folderUrl`, and if that is also
  missing, the canonical URL built from the folder id, `https://drive.google.com/drive/folders/{id}`). Recordings this device uploaded take the same
  fallback, so they can be opened from the moment the folder exists. The exception is a placeholder row that another device is still uploading (§9 principle 2:
  it has no link or retry until the upload is in; it can be deleted, "Retention · deletion" above).
- **`uploaded()` is true.** It came from Drive, so by definition it is uploaded. The "parts not uploaded" in the delete warning is 0.
- **Playback and transcripts come from Drive.** `AudioParts` downloads by `part.drive_file_id` instead of the upload output, and `RecordingResults`
  finds `{base}.transcript.json` in the folder by name (if another device transcribes later, it shows up the next time the recording is opened). Downloaded parts are
  deleted by the retention sweep after 7 days like any cache — there is no Job, so they age by the file mtime alone (the adoption branch of `claimPurge`).
- **The title's canonical source is the Drive folder's `description`** ("Titles" below).
- **A provisional row has the same properties.** It is `remote = 1`, so it has no Job, `uploaded()` is true, and delete · `enqueue` behave as for an adopted
  row. The only difference is that it has no parts yet (there is nothing to play), and renaming is refused because of `status = recording`
  — it works from the moment the meta arrives.

What the shell uses to draw "what is happening right now" is three values of `RecordingRecord`. None of the three is a Job on this device,
so they cannot be read from the queue.

| Value | Meaning |
|---|---|
| `receiving` | A watch transfer is coming in (`remote = 0` · `source = watch` · `status = recording`) — the phone never records with `source = watch`, so this shape can only be a transfer. The row's `startedAt` is **the ULID timestamp of the `recordingId` the watch created** (§1 "Identifiers · time"): even when a 20-minute recording is handed over after it ends, it sits in its proper place in the list |
| `remoteUploading` | Another device is uploading (`remote = 1` · `status = recording`) — the provisional row of step 3 above |
| `remotePending` | What another device still has to do after the upload (`transcribe` and so on) — the marker of step 4 above |

#### Titles

Right after stop, the title popup in all four shells has a wide `Save` button (minimum width 120pt/dp) at the bottom right and a red `Discard recording` button just to its left
(2026-10-08, user decision: it read `Cancel`, which did not say that it deletes). `Discard recording` is **the action that discards the
recording that just ended**; the popup closes only through its two buttons — no swipe, outside tap, Back or Escape (2026-10-10: a swipe on
the iPhone sheet used to discard the recording without a word). It is not an action that only skips the title. It deletes the local files · meta · DB rows
of the one pending recording ID, and does not create a Job or wake the workflow. Only one of save · cancel can take
that recording, so a save action that arrives late after a cancel does not start an upload. Other recordings and Drive are not
touched, and a refused · failed deletion is shown as an error. The placeholder of the title field is the existing translation `Untitled`.
The input starts empty, and the placeholder is never saved as the actual title. No separate hint is shown for an empty
input. Pressing `Save` with an empty title keeps the date · time name, and the selected head count is applied as well.

Separately from the title entry right after stop (`updateTitle`, only until the Job runs), **the name can be changed at any time on the detail screen**
(`ReclyCore.rename(recordingId, title)`; for this device's recordings and adopted ones alike; an empty string means "Untitled" = the timestamp
name). The rules that keep a title, once uploaded, from differing between devices:

- **Local is immediate.** The row · `meta.json` are written right away, and `title/pending/{recordingId}` → title is left in `kv`. The list
  updates shortly through `recordings.observe()`.
- **Pushing to Drive** (`RemoteRecordings.pushTitles`): the folder `description` is changed with `files.update`, and `{base}.meta.json` in the folder
  is overwritten with the local meta (`updateMedia`). The pending entry is deleted only when **both** succeeded — if the title was changed again in the meantime,
  the value differs and the entry stays (`kvDeleteIfValue`). Only one push runs at a time (a mutex, so that two renames in a row do not reach Drive in
  reversed order). It is tried once right after `rename`, and again at the end of every fetch (job pass). A recording whose folder is not
  known yet (before upload) waits, and so does a recording whose folder is known but that has no `meta.json` yet (upload in progress) — the
  upload in progress may upload a meta with the old title, and a later pass has to fix that. If the folder returns 404, another device deleted it, so the pending entry is
  dropped. When a recording is deleted (by any deletion), its pending entry is deleted too — so that a stale title is not pushed
  if the same folder is adopted again later.
- **Pulling from Drive.** The `description` in the folder list the fetch receives is the title (no extra request; Drive returns only what is listed in `fields`,
  so `RECORDING_FOLDER_FIELDS` includes `description`). If it differs from the row's title, the row is changed
  (`applyTitle`; for adopted rows and this device's own alike). But if that recording has a pending push, **this device's change wins**. If the row
  knows its own folder, it reads that folder's value; if not (uploaded before this version), it reads the newest folder's and **remembers that folder on the row**
  (`rememberFolder`; a folder it already knew is not overwritten) — that gives the recording's renames somewhere to go. If `description` is
  empty, nothing happens — clearing a title does not propagate between devices (only renames propagate).
- If two devices change it at the same time, the one that wrote to Drive later remains. Nothing beyond that.

When to fetch: **every job pass** (the end of `ReclyCore.runDueJobs`, 2-minute throttle) and **when the list comes on screen** (the shell calls
`pullRemoteRecordings(force = true)`, in the background without blocking the screen; on phones, every time the list tab is opened). Phones (Android · iPhone) also run the same fetch
when the list is **pulled down**, and then wait until the fetch finishes — both phones use the platform's pull-to-refresh indicator
as it is. This is the only exception to the ban on system spinners (§9 "Screen principles" 1) (2026-09-29 user decision): when the fetch finishes quickly, the square
loader and `Loading…` flash on and off, whereas the platform indicator follows the finger down and slips back up silently. The throttle is **30 seconds while another device
is doing something** — if at least one row is `remoteUploading` or has `remotePending` (asked of the DB at fetch time; no new state is
added), a list that said something is in progress must be able to change its answer soon. Besides `jobs.observe()`, the shell's list also
subscribes to `recordings.observe()` (changes to the recording table), so adoption · provisional rows · completion · marker changes · deletion show up immediately.
With no sign-in, the fetch is silently skipped (`skipped = "auth"`).

**Premise**: under the `drive.file` scope, files created by different client IDs (the phone's Android client, the Mac's iOS client…) must be
visible to each other within the same Cloud project. The code assumed this even before — it finds the month folder `recly/memo/2026-09` with
`findChild` and reuses it, so otherwise a folder with the same name would have been created again on every device. The official documentation does not state the unit,
so **this is confirmed on a real account**: it holds if Drive has only one folder for the same month. If the files are not visible, this fetch just returns an empty
list and breaks nothing, and the only alternative is the full `drive` scope, which conflicts with ADR-009.

### Storage location (ADR-024)

**2026-10-02 user decision**: by default, recordings and results go to Google Drive, and iPhone · Mac can switch to **iCloud**
in settings. Android phones · Galaxy Watch · Windows cannot use iCloud — iCloud has no official API for Android · Windows, and this difference
is accepted. Apple Watch still hands its recordings to the iPhone (ADR-002), and the iPhone uploads them to its own storage. First run is the same as before.

**2026-10-03 user decision**: Mac, Windows and the Android phone can also choose a **local folder** — a folder the user picks on the device, such as
an Obsidian vault or a folder another tool syncs — as a third storage, with no Google account needed; the iPhone was added the same day, so an Apple
Watch recording reaches an Obsidian vault through its iPhone. Its rules are under "Local folder" below; the watches do not offer it.

- **Where to choose**: in builds that can offer iCloud or a local folder, the top section of settings becomes `Storage` and has the chips `Google Drive` ·
  `iCloud` (product names, so they are not translated; `iCloud` only where it is offered) · `Local folder` (only where it is offered, "Local folder" below). A tap saves immediately (`ProcessingSettingsRepository.setStorage`, §5).
  Below the chips, only the row for the chosen storage appears, in the same shape — for Google Drive, `Drive connected` · `Disconnect` or
  `Drive not connected` · `Connect Drive`; for iCloud, `iCloud connected` or `iCloud not connected` plus where to turn it on (the menu names of system settings
  as they are — iPhone: `Sync this iPhone` in `Settings → [your name] → iCloud → Drive` and Recly under `Saved to iCloud → See All`; Mac:
  `Sync this Mac` in `System Settings → … → Drive` and Recly under `Apps Syncing to iCloud Drive`). The app has no way to sign the user in to iCloud
  or to turn on iCloud Drive, so the iCloud row has no connect button. On the Mac, when not connected, `Open iCloud Settings` (System Settings'
  Apple Account → iCloud) is added; on the iPhone there is no public link that opens the iCloud screen, so only the path is written (a private `App-Prefs:` link
  violates review guideline 2.5.1). The status is checked again when the settings screen appears, when the app becomes active again, and when `NSUbiquityIdentityDidChange` is received
  — turning it on in settings and coming back changes it right away. Once it becomes usable, the first level of the storage folder (`recly`) is created right away, so that even before the first
  recording a Recly folder shows in the Files app · Finder and Recly shows in the system's list of iCloud apps. The list · notifications keep
  using the short sentence of `ICLOUD_UNAVAILABLE`. Switching to iCloud does not disconnect Drive — Drive is still needed to download and
  delete earlier recordings that are in Drive. That disconnect is in the Drive row under the Google Drive chip. In builds that offer neither — an iPhone build without the iCloud
  entitlement — the section is `Google Drive` as before.
- **Fixed per recording**: the storage is `storage.provider` of the recording processing settings, and it is fixed along with the settings when the recording starts (§5). Recordings already
  started and recordings being uploaded go to their original storage. Uploaded recordings are not moved (no migration). A retry the user presses
  does the remaining work with the current settings (§5), so a failed upload retried after switching storage goes to the new storage.
- **Back up during recording** (2026-11-22): while a recording runs, each audio part is uploaded to the recording's own
  folder in Drive or iCloud as soon as the recorder files it — on the iPhone, the Mac, the Android phone and Windows, and on
  the iPhone and the Android phone for an Apple Watch or Galaxy Watch recording as its verified parts arrive (the watches
  themselves never touch storage, §11, §13). There is no setting: a part is about 1 MB, and a longer interval would only widen
  what a crash or a lost device takes with it. Each backup sends the parts not yet sent, then writes
  `{base}.progress.json` (the recording's metadata and the parts in that snapshot) and marks the folder with
  `pending = drive.upload`. A local folder is not backed up: it is on the same device, so a copy adds nothing until Stop.
  Timing depends on the device being able to run and reach the selected storage; a backup that fails leaves its parts
  for the next one, and one still uploading when Stop's job starts is waited for, not skipped. iCloud can deliver the
  files in a different order. Stop writes the authoritative `{base}.meta.json` and starts final processing; the final
  upload reuses matching files and alone makes the recording eligible for local retention. Drive progress stays bound
  to the verified account. Other devices list the folder as an upload in flight (§3 "Recordings from other devices"),
  and its marker keeps a recording longer than a day from being taken for an abandoned one.
- **The place on the iCloud side**: under `Documents` of the container `iCloud.app.recly` (the "Recly" folder in the Files app · Finder), the same
  layout as Drive — parts, `{base}.meta.json` and result files inside `{folder template}/{base}/`. What Drive keeps on the folder itself (the title in
  `description`; `recordingId` · `workflowId` · `pending` · `pendingAt` in `appProperties`) is kept in `{base}.folder.json` inside the folder, and
  because the list reads that file, `createdTime` is written there too. If the folder already exists, that file is not overwritten (just as Drive writes these only when it creates
  the folder). File · folder ids are `icloud:` + the path under `Documents` (`StorageKind.ofId`), so ids left in rows and step outputs
  find their own storage even when the setting changes.
- **Upload and completion**: the upload step (`drive.upload`, `store: icloud`) **copies** the files into the container (coordinated writes),
  and the system uploads them. The step ends when iCloud says it has received every file (`ubiquitousItemIsUploaded`). Until then it is
  `WAITING`, rechecked every 30 seconds, and it does not use up attempts (`ICLOUD_UPLOADING`). In the list it looks the same as a Drive upload —
  badge `UPLOADING`, no reason line under the row, top status `UPLOADING`, not counted among pending items. The reason line of `Waiting for iCloud` (`ICLOUD_UNAVAILABLE`)
  is in the warning color of waiting, not the red of failure. The originals' 7-day
  window (ADR-017) starts after that (principle 3) — the reason for copying instead of moving is that if the user signs out of iCloud before the upload without choosing "Keep a
  Copy", the files in the container are removed from the device. Transcription results are written to the same folder and do not wait for the
  upload.
- **When it cannot be used**: if the user is not signed in to iCloud, Recly's iCloud Drive is turned off, or the build has no entitlement, upload and result publishing
  are `WAITING`, rechecked every 5 minutes (`ICLOUD_UNAVAILABLE`, list `Waiting for iCloud`, `Retry` available). Why not `NEEDS_AUTH`:
  there is nothing the user can do inside the app, and when iCloud comes back the work continues on its own.
- **A file something else holds** (2026-12-31): a coordinated read or write waits until every other reader and writer of the file on the device lets it
  go, and that wait has no end of its own. The queue runs one job at a time (§10 "Concurrency · threading"), so one such wait would hold every recording. The shell
  gives up on it after 60 seconds (`NSFileCoordinator.cancel`, RecKit `FileTurn`), 120 seconds for a file being brought down to this device,
  and the step is then the same `WAITING` as above — no attempt is spent, and the parts already copied are not copied again. Only the wait is given
  up on: a copy that has begun is finished however long it takes, and one given up on never runs, so it cannot land later over a newer file. The log
  names the call, never the file: `icloud.wait.cancelled`, and `icloud.wait.slow` for a wait of 10 seconds or more that ended well. Not covered: a
  call that stops inside the read or write itself, or while the system is asked where the container is. When everything in the storage is held, each
  recording waits its own limit in turn.
- **Space**: if the system cannot upload because the account is out of space (`NSCocoaErrorDomain` 4354), it is `NEEDS_SPACE`, the same as Drive
  (`ICLOUD_STORAGE_FULL`, list `No space in iCloud`). The banner button is `Retry` — there is no public link that opens the iCloud storage screen
  in settings.
- **List (ADR-023)**: the fetch lists Drive (if signed in) and iCloud (if the currently chosen storage is iCloud) together and merges them.
  A device that has not chosen iCloud does not touch the container — otherwise a "Recly" folder would appear in the iCloud Drive of someone who never asked for it.
  Rows of a storage that could not be listed this time are not deleted or changed (adopted-row drop, "Delete local only" records, restored copies,
  progress markers — all of them). iCloud syncs files one at a time in no particular order, so even with `meta.json` present, a recording is complete only when **every part the meta names
  is listed at its size**. Otherwise it is a provisional "another device is uploading" row, and the 24-hour rule is measured by the
  `createdTime` in `{base}.folder.json`. Lists are merged only between devices that use the same storage — if iPhone and Mac both use iCloud, they see the same list; if one of them
  uses Drive, neither sees the other's new recordings.
- **Titles**: the canonical source is `description` in `{base}.folder.json`, and a rename fixes that file and `meta.json` together (the same rule as §3
  "Titles"). If two devices change the same file at the same time, iCloud picks one version as current, and the shell deletes the other versions
  when it reads (`NSFileVersion` — the one written later remains).
- **Progress marker**: `appProperties.pending`/`pendingAt` in `{base}.folder.json`. A step that runs again every 30 seconds while waiting for upload confirmation
  does not rewrite the marker — every write makes every device read that file again.
- **Playback · deletion**: parts deleted by the retention sweep are fetched from the container (a download is requested and waited for up to 2 minutes) and their sha256 is checked.
  "Also delete the iCloud folder" deletes the folder on every device through a coordinated delete. What the user deletes in the Files app stays in iCloud Drive's
  "Recently Deleted" for 30 days (Apple), but whether the same holds for what the app deletes has not been checked — the dialog's default is, as with Drive,
  the option that does not delete.
- **No web link**: an iCloud folder has no fixed web address, so there is no `meta.drive` and no `Open in Drive`. The Mac has `Show in
  Finder`; the iPhone has no action in that place.
- **Not tied to an account (Known limitation)**: Drive work is tied to the Drive account and stops under a different account (§3 "Detaching from
  the account"), but iCloud work is not tied. If the device signs in with a different Apple ID, the remaining uploads go to the new account. There is no in-app
  disconnect either — whether to use iCloud is decided by the user in system settings (iPhone: Settings › [your name] › iCloud, Mac: System Settings › [your name] › iCloud).
- **Build**: iCloud is off in a fresh checkout. It needs the container registration and the App ID capability (`app.recly`, `app.recly.mac`) and a Developer ID provisioning profile
  for Mac Release (§12), and `apple/Config/Local.xcconfig` turns it on
  (`RECLY_ICLOUD_CONTAINER`, `RECLY_PHONE_ENTITLEMENTS`, `RECLY_MAC_ENTITLEMENTS`). In a build that does not turn it on, `ReclyICloudContainer` in Info.plist
  is empty and iCloud is not offered.
- **Agents**: none of Claude · ChatGPT · Gemini has an iCloud connector (checked 2026-10-02). iCloud recordings are read through the Mac's local folder
  (`~/Library/Mobile Documents/iCloud~app~recly/Documents/recly/`) (`skills/recly-notes`).
- **Verification**: it goes as far as the core JVM tests (`ICloudFilesTest` · `ICloudUploadTest` · `ICloudJobTest` · `ICloudRemoteRecordingsTest` ·
  `StorageSettingTest`) and RecKit `ICloudStorageTests` · `ICloudWaitTests` (a held file, in a temporary folder on a Mac). Actual sync between two real devices on the same Apple ID has not been
  checked (§20). In particular, when two devices each create the same month folder (`recly/memo/2026-10`) before syncing, it is unknown whether iCloud merges them into one
  or splits them like `2026-10 2` — the list does not walk paths but looks for the folder property files, so even if they split, the list is correct; the Files app
  just shows two folders.

#### Local folder

- **Where**: iPhone, Mac, Windows and the Android phone (2026-10-03). The `Local folder` chip in `Storage`, and under it one row in the shape of the Drive
  row — `No folder chosen` · `Choose folder`, or the folder's own name (2026-10-11, every shell: the last part of the path as Finder, Files or
  Explorer shows it — the full path only in the tooltip and the accessibility value; a drive root shows itself) ·
  `Change folder`; a folder that cannot be reached adds `This folder cannot be reached. Choose it again.` and offers `Choose folder`. Picking a folder
  releases the uploads waiting for one at once (`ReclyCore.resumeFolderWaits`) and runs the queue. The status is checked again when settings appear and
  when the app becomes active again.
- **How the shell reaches it**: `CoreDeps.localFolder` (`LocalFolder`). The Mac and Windows hand the core's `PathFolder` a function that returns the
  picked path — the Mac app is not sandboxed (§12), so a path is enough. The Android phone uses the Storage Access Framework (`ACTION_OPEN_DOCUMENT_TREE`
  with a persisted read · write grant; an existing file is written over in place, since `createDocument` never replaces and would make `name (1)`, and
  every file is made as `application/octet-stream` so the provider keeps its name exactly). The iPhone is sandboxed: the folder picked in Files
  (`On My iPhone/Obsidian`, a folder in iCloud Drive, another app's provider) is kept as a `.minimalBookmark`, resolved into a security-scoped URL
  whose access is held while the app runs, and every read and write goes through `NSFileCoordinator` (RecKit `PickedFolder`; Apple, "Providing
  access to directories", checked 2026-10-03) — a coordinated read also brings down a file that is only in iCloud. The user can take that access
  back in Settings › Privacy & Security › Files and Folders, which reads as a folder that cannot be reached. Which folder was picked is kept on the
  device — Mac `UserDefaults` `storage.localFolder`, iPhone `UserDefaults` `storage.localFolderBookmark` (with its name in `storage.localFolderName`),
  Windows the shell's preferences, Android the app settings — not in the processing settings, and not exported.
- **Layout**: the same as Drive — inside `{folder template}/{base}/`: the parts, `{base}.meta.json`, and with transcription on
  `{base}.transcript.json/.txt` plus `{base}.transcript.md` (§8 "Result files"). Nothing else: there is no folder-properties file, because the folder
  is never listed and the title is already in `meta.json`, which a rename rewrites together with the `.md`. File · folder ids are `folder:` + the
  path under the picked folder (`StorageKind.ofId`).
- **Upload and completion**: the upload step (`drive.upload`, `store: folder`) **copies** the files, reads each one back for its md5, and is done
  right away — the copy is the upload. It makes no network request, so the copy and the transcript publishing run in the offline pass as well (§5
  "Fixed processing settings") — on Android they wait for neither a connection nor Wi-Fi only. The originals' 7-day window (ADR-017) then starts as it does
  after a Drive upload, and playback after the sweep reads the parts back from the folder. The app deletes nothing in the folder except through "Also delete from the local folder".
- **When it cannot be used**: no folder picked, the folder gone (a removed drive, a deleted or renamed folder), or the Android grant taken back —
  upload and result publishing are `WAITING`, rechecked every 5 minutes (`FOLDER_UNAVAILABLE`, list `Waiting for the local folder`, in the warning
  color of waiting, not the red of failure). Picking the folder again resumes them at once.
- **A file something else holds** (2026-12-31): on the iPhone the wait for a file is given up on as it is for iCloud above, with the same `FileTurn`,
  and the step is the same `WAITING` as for a folder that cannot be used. A write waits 60 seconds and a read 120, because the folder may be in iCloud
  Drive or another provider and the wait for a read is then also the download. The log events are `folder.wait.cancelled` and `folder.wait.slow`. The
  Mac, Windows and Android reach the folder without file coordination, so there is no such wait there.
- **Changing the folder**: later writes go to the new folder under the same relative paths — including the rest of a recording whose upload was cut
  short. Files already copied stay where they are. Because ids keep only the relative path, a folder the user moved and picked again is still found
  for playback and deletion.
- **This device's alone**: a local folder is never listed (§3 "Recordings from other devices") — pointing two devices at one folder that another tool
  syncs does not merge their lists, and a row of this device is never dropped for not being listed. Drive's "Disconnect" leaves local folder jobs as
  they are, as it does iCloud's.
- **No web link**: no `meta.drive` and no `Open in Drive`. The Mac has `Show in Finder` and Windows `Open the folder` for the recording's folder (in
  the folder picked now); the iPhone and the Android phone have no action there.
- **Known limitations**: a full disk is an ordinary retryable failure, not `NEEDS_SPACE`. On Windows, Controlled Folder Access can refuse writes to
  protected folders such as Documents.
- **Verification**: core JVM tests (`FolderUploadTest` · `FolderStorageTest` · `StorageSettingTest`), RecKit `LocalFolderStorageTests` and, on
  the iOS simulator, `PickedFolderTests` (pick, copy, read back, a relaunch through the bookmark, a folder gone, a held file), Windows
  `ShellStorageTest` · `PreferenceSettingsTest`, Android `FolderLabelTest`, and on the `rec36` emulator the real external-storage provider (2026-10-03):
  picking `Documents/…`, a recording landing under its exact names, a rename rewriting `meta.json` in place, a deleted folder making the upload wait
  with `attempts=0`, a new pick releasing it within a second, playback read back from the folder, and both delete options (`SafFolderTest`, opt-in,
  needs a folder picked first). Not checked: a real Windows PC (paths, the `JFileChooser`, Controlled Folder Access, a removed USB drive), a grant
  revoked by the system on Android, the transcript through a real engine on Android, and on a real iPhone: writing while the phone is locked (a
  background pass), a folder in iCloud Drive or another app's provider, and Obsidian picking up what was written (§20).

### Watch → phone transfer contract

- Unit: one part file at a time + `meta.json` last. Android Data Layer paths:
  `/rec/part/{recordingId}/{part}/{track}/{sha256}/{file}`, `/rec/progress/{recordingId}`, `/rec/meta/{recordingId}` — the file name is
  carried in the path because the meta (= `{base}`) arrives last. Apple carries the same values in the `metadata`
  dictionary of `WCSession.transferFile` (`{recordingId, part, track, sha256, file}`, `{recordingId, progress}`, `{recordingId}`).
- **Parts go while the watch is still recording** (2026-10-27, both watches alike). Each part is queued **as soon as its boundary
  files it**, and the pass that sends it puts an **in-progress meta** ahead of it: the recording's `meta.json` as it stands —
  `status: recording`, start time, time zone, segment length, tracks and every part filed so far with its offset
  and length. It is refreshed with each part, never acked, and finalizes nothing; a pass with no new part sends none. Galaxy Watch:
  `/rec/progress/{recordingId}`, one `RecorderHost.onPartFiled` → one WorkManager pass per part. Apple Watch: `{recordingId, progress: n}`
  with `n` the newest part it lists — the key that tells the one for the next part from a resend of this one while `WCSession` still
  carries it — and the pass's usual wake behind it. **The final meta stays last**: the last part and the final meta go once the
  recording is finalized, exactly as before, and registering the recording and creating its Job still happen only on the final meta.
  A phone out of reach changes nothing: the parts wait in the queue and go when it is back, the in-progress meta with them.
- **The phone files what arrives while recording** into its receiving row: the in-progress meta opens the row (or updates it) with
  the watch's fields, keeps it `recording` and the receiver's (`transfer.pending.*`), and its part list gives each part that is here its
  offset and length — a part listed but not here is not added. Each part that is both here and listed — whichever arrived second — goes
  to the provisional pass of §8 "Organizing" (`TransferReceiver.partReceived` → `Notes.partFiled(received = true)`), so the phone
  transcribes that part with its own processing settings, pinned when the first in-progress meta arrived (§5), and adds its items, as
  for its own recordings. Consent, the quote check and placeholders are the core's, unchanged. An in-progress meta for a recording the
  final meta has already filed — or one this device made, or whose body names another recording or is not a watch's — changes
  nothing. The last part, which only the final meta lists, is left to the final pass, as a phone's own last part is.
- **The Apple Watch sends the meta right behind the parts and then wakes the phone** (2026-10-26, GitHub issue #21: recordings stayed
  `Waiting to send` until the iPhone app was opened). A `WCSession` transfer waits until the receiving app runs, and the only thing that launches
  the iPhone app in the background is a live message from the watch (`sendMessage`), which works only while the watch app is in front and the phone
  is in range. A meta that waited for the part acks would need two such launches, with the watch app awake in between to hand it over. So the meta
  goes in the same pass as the parts, with an empty `sendMessage` behind them. `WCSession` delivers in the order things were sent, the phone accepts
  deliveries one at a time in arrival order, and `acceptMeta` files the meta only once every part it lists is on disk with its hash — a part that
  is not comes back as `Incomplete(missing)` and is resent. A part ack is only recorded and sends nothing. The Galaxy Watch still sends the meta once
  every part is acked: the Data Layer starts the phone's listener service for every delivery.
- **The channel is closed after `onOutputClosed`** (2026-09-04, found on a real Watch7). The Task of `ChannelClient.sendFile` ends when the
  **request is accepted**, not when the transfer completes, and the official documentation says not to close the channel right after that and to learn of completion through `onOutputClosed`.
  Closing right away put the CLOSE in line behind the data, and the phone received `onInputClosed(CLOSE_REASON_REMOTE_CLOSE)`,
  discarded the file and did not ack (a 3.8 MB part was sent 6 times over an afternoon, 0 acks). The watch registers the callback before the first byte and
  waits for `CLOSE_REASON_NORMAL` before closing (any other reason is a link failure = `STALLED`). The phone accepts both `NORMAL` · `REMOTE_CLOSE`
  as "everything arrived", and sha256 is the final judge — a disconnect · timeout · local close means a truncated file, which is discarded.
- **The phone's listener service is a new instance for every event** (2026-09-04, found on a real Z Fold7). Play Services delivers
  `onChannelOpened` · `onInputClosed` · `onChannelClosed` each to a newly created `WearableListenerService` instance and
  destroys it 1.5 seconds later. So the list of "channels being received" written to an instance field in `onChannelOpened` was empty at `onInputClosed`,
  and files fully received into the cache were ignored without any log (the second cause of the 0 phone acks). The staging file path is
  a function of the channel path alone (`cache/rec-transfer/{recordingId}/{file}`), and `onInputClosed` computes it again — no in-memory state
  is kept between the two callbacks.
- For each part, the phone verifies the sha256 and sends an ack `{recordingId, part, track, ok}`.
- The watch only **records** part acks and keeps the files; only after receiving `ack-meta ok:true` does it delete the parts · meta · directory · local row
  (if a later part or the meta gets a fatal nack, the parts acked earlier must still be there for resending · recovery to be possible).
  A `SHA256_MISMATCH` nack resends that part once; the second time it is fatal.
- The phone files the meta the watch sent as it is — every field — and
  registers the recording in `recordings` and creates the Job when it receives the meta. The `recordingId` in the meta body must match the one in the path
  (mismatch → `RECORDING_ID_MISMATCH` nack, no core call), and **`ack-meta ok:true` is sent only after enqueue and waking the runner
  have finished** — if something fails before that, it does not ack and leaves it to the watch's resend (`acceptMeta` · `enqueue` are idempotent).
  If 24 hours pass after the **last** part arrived with no final meta, the orphan parts are deleted (2026-10-27: counted from the last part,
  not the first — a three-hour recording sends its first part three hours before its meta). The phones look at every launch — the iPhone's
  since 2026-10-30, a watch's wake included; before that it never looked, and a transfer the watch gave up on stayed receiving for weeks —
  and the Android phone also when the watch appears.
- The user may delete the temporary row before the meta (2026-10-30, both phones, §3 "Deleting in the app"): the row, its parts and the receiver's
  `transfer.pending.*` · `transfer.progress.*` marks go together. Nothing is said to the watch. A watch that still has the recording keeps it until
  `ack-meta ok:true`, so its next part or meta opens a new row, the meta answers `Incomplete(missing)`, and the resend brings the recording back whole;
  a watch that gave up or was reset sends nothing more.
- The temporary row before the meta **belongs to the receiver**: the phone's `RecordingRecovery` skips `recording` rows for which `TransferReceiver.receiving(recordingId)`
  is true (rows with the `transfer.pending.*` mark the receiver left on the first part or in-progress meta, refreshed by every part), and such a row is closed only by the meta arriving, by the
  24-hour orphan cleanup or by the user's delete (above). A temporary row has empty `tracks` and zero-length parts, so finalizing it the way crash recovery does would freeze those empty values into the
  meta, and the Job would fail with `NO_INPUT_TRACK` (2026-10-01, found on a real iPhone that restarted between the parts and the meta).
  `RecordingRecord.receiving` (judging by the row's shape) is not used instead because the watch also revives its **own** `source = watch`
  recordings through the same recovery.
- **Known limitation**: if `ack-meta ok:true` is lost, the watch resends the meta, and even if the phone has already uploaded and cleaned up and
  returns `Incomplete(all parts)`, the watch still has the parts (no deletion before ok), so it resends the parts · meta and the two
  converge (the phone's `acceptPart` overwrites, `enqueue` returns `AlreadyDone`). There is no case in which the watch treats `ack-meta ok:false` as
  completion; if a requested part is missing locally (deleted externally), it is marked failed with `PART_MISSING_LOCALLY` and the rest is kept.
- During the transfer, the recording start time · `recordingId` are the values the watch created, used as they are (the phone does not regenerate them). The temporary row
  before any meta arrives (`TransferReceiver.placeholder`, parts without an in-progress meta) likewise reads its start time from **the ULID timestamp of `recordingId`**
  — using the arrival time would make just that recording jump to the top of the list on a phone that received a 20-minute recording after it ended. What the shell uses to recognize this row
  is `RecordingRecord.receiving` (the table at the end of §3 "Recordings from other devices").
- **The phone shows that the watch is recording** (2026-10-28, both watches alike). The watch publishes its recorder's state apart
  from the parts — `{recordingId, startedAt}` while it records, nothing once it stops — because the first part only comes a segment
  (5 minutes) in. It is written when the recorder starts recording, when it stops, and at app start when nothing is recording, so a
  process that died mid-recording leaves nothing standing once the app runs again. Galaxy Watch: a Data Layer item at `/rec/recording`
  (urgent), its payload hand-written JSON `{"recordingId":"…","startedAt":"…"}` (ISO-8601, UTC), deleted the moment the recorder leaves
  recording (before the finalize) — the watch's own item only, by its node id, so a phone paired with two watches keeps the other's. Apple Watch: the
  watch's application context `{recording: {recordingId, startedAt}}` (`startedAt` in seconds since 1970; the empty context `{}` is
  "not recording"), and the same dictionary as a live message when the phone is reachable, because a context does not wake the iPhone app —
  a launch is activated before it is in reach, so a message not yet sent goes when the session next reports the phone reachable. The phone
  keeps only the newest state and ignores one not shaped like it — an id that fails the transfer's id check, or a start before 2020 or
  more than a day past its own clock — and draws it (§11, §13 "iPhone"); none of it reaches the core or Drive.

---

## 4. Webhooks (formerly docs/04)

> **Retired (2026-09-24)**: webhooks were removed from the product — the `webhook` step, the completion webhook setting, the payload and signature (Standard Webhooks),
> `spec/webhook.payload.schema.json` and the local receiver script are all gone. Webhooks of jobs queued by earlier builds are not sent
> either. This section is a record. **Exception**: the backoff formula in "Response handling" and the "a 429's Retry-After … capped at maxDelaySec" rule
> remain valid as the retry rules of every step (`Executor` cites them). The shape of a result file entry (`files[]`,
> `track: "transcript"`) also remains as step output (§8 "Result files").

### Request

> **Retired (2026-09-24)** — §4 preamble.

```
POST {url}
content-type: application/json
user-agent: rec/{version} ({platform})
webhook-id: {stepRunId ULID}
webhook-timestamp: {unix seconds}
webhook-signature: v1,{base64(HMAC-SHA256(secret, "{webhook-id}.{webhook-timestamp}.{body}"))}
```

- The signature is [Standard Webhooks](https://www.standardwebhooks.com/) as is (ADR-010). Without a `secretRef`, the
  `webhook-signature` header is omitted.
- The secret is the raw bytes in secure storage. In the UI, a generate button creates 32 random bytes and shows them as `whsec_` + base64
  (the Standard Webhooks convention). Signing uses the bytes left after stripping the `whsec_` prefix and base64-decoding. A generated value is **shown only
  once, at that moment**.
- On a retry, `webhook-id` stays the same and `webhook-timestamp` and the signature are made anew. The receiver dedupes by `webhook-id`.
- Timeout 30 seconds. Redirects are not followed.

### Payload

> **Retired (2026-09-24)** — §4 preamble.

```json
{
  "type": "recording.completed",
  "id": "01J9STEPR0N0123456789ABCDE",
  "timestamp": "2026-08-26T02:05:00.000Z",
  "data": {
    "recording": {
      "recordingId": "01J9ABCDEF0123456789ABCDEF",
      "source": "desktop", "platform": "macos",
      "title": "Weekly meeting",
      "startedAt": "2026-08-26T01:00:00.000Z", "endedAt": "2026-08-26T02:00:12.400Z",
      "durationSec": 3612.4, "timezone": "Asia/Seoul",
      "tracks": ["mic", "sys", "mix"],
      "context": { "app": "us.zoom.xos", "participants": 3 }
    },
    "files": [
      { "part": 1, "track": "mix", "name": "20260826T010000Z_desktop_01J9ABCD_p001_mix.m4a",
        "bytes": 3601234, "sha256": "…",
        "drive": { "fileId": "1AbC…", "webViewLink": "https://drive.google.com/file/d/1AbC…/view" } },
      { "part": 1, "track": "meta", "name": "20260826T010000Z_desktop_01J9ABCD.meta.json",
        "bytes": 2210, "sha256": "…", "drive": { "fileId": "…", "webViewLink": "…" } }
    ],
    "folder": { "path": "recly/memo/2026-08/20260826T010000Z_desktop_01J9ABCD",
                "drive": { "folderId": "1XyZ…", "webViewLink": "https://drive.google.com/drive/folders/1XyZ…" } },
    "workflow": { "id": "01J9ABCDEF0123456789ABCDEF", "name": "Meeting" },
    "device": { "id": "7c1e4b2a-…", "platform": "macos", "name": "MacBook Pro" }
  }
}
```

- `files[].drive` and `folder.drive` are filled only when a successful `drive.upload` exists **before** this step. **Otherwise null.**
  `files` holds only the files that upload step uploaded.
- The meta file is included in `files[]` as `track: "meta"`.
- If a preceding `transcribe` step succeeded, its result files are added as `track: "transcript"` (two entries, `{base}.transcript.json` and
  `{base}.transcript.txt`) (§8). If it failed or there is no such step, there are no entries. There is no separate object such as
  `data.transcript` — the receiver only needs to look at `files[]` and Drive.
- `type` is only `recording.completed`. It was there from the start so that receivers branch on `type` when `recording.failed` and others are
  added later.

### Response handling

> **Retired (2026-09-24)**: the table below is webhook-only, so it is a record. The backoff formula below the table and the table's
> "a 429's Retry-After … capped at maxDelaySec" remain valid for every step (§4 preamble).

| Response | Handling |
|---|---|
| 2xx | Success. Body ignored |
| 408 · 425 · 429 · 5xx · network error · timeout | Retry (the `retry` rules). **If a 429 has `Retry-After`, that value takes precedence, capped at `maxDelaySec`** |
| Other 4xx | The step is FAILED immediately (terminal), `onError` applies. The core message is `WEBHOOK_HTTP:{status}` |

Backoff: `min(initialDelaySec × 2^(attempt-1), maxDelaySec)` ± 20% jitter. With the defaults: 30s, 60s, 120s, … capped at 3600s,
8 attempts.

### Receiver-side verification

> **Retired (2026-09-24)** — §4 preamble.

```js
import { Webhook } from "standardwebhooks";
const wh = new Webhook(process.env.REC_SECRET); // "whsec_…"
const payload = wh.verify(rawBody, {
  "webhook-id": req.headers["webhook-id"],
  "webhook-timestamp": req.headers["webhook-timestamp"],
  "webhook-signature": req.headers["webhook-signature"],
});
```

The n8n Webhook node has no signature verification, so either verify with the library above in a Code node or, for a local n8n,
use the `http://127.0.0.1` exception and leave it unsigned.

The repository's local receiver `scripts/webhook-receiver.mjs` was deleted on 2026-09-24 (§20 "Local webhook receiver").

---

## 5. Workflow storage · secrets (formerly docs/05)

> **2026-09-24**: workflow storage (the local document · device default pointer · schema migration · export/import · save/edit · first-run
> seed) was **retired**. What remains valid in this section is "Not synchronized", "Fixed processing settings", "Secrets"
> and "Tokens".

### Not synchronized

**Both the recording processing settings and secret values are per device.** Even when two devices use the same account, they do not see each other's settings,
and a change made on one does not appear on the other by itself. Nothing is kept in Drive `appDataFolder` —
no settings file and no `secrets.enc`, and so no pull/push, merge, freeze or `dirty` marker (replaces ADR-007).
The only thing Recly writes to Drive is recording files, and those go to the user folder under the `drive.file` scope (§3).

The one way to move settings between devices is **export/import** of the recording processing settings (see "Fixed processing settings" below).
Secret values never leave in any file — a new device has no value for the `secretRef`, and the UI shows "No key on this
device".

What is not synchronized likewise includes: Job state, tokens, app settings (language · Wi-Fi only) (Wi-Fi only exists only in the phone
shells: Android WorkManager UNMETERED, iOS allowsCellularAccess; 2026-09-03) (ADR-008). **The recording list is the
exception** — not because it is synchronized, but because the recording folders in Drive are the list (ADR-023, §3 "Recordings from other devices").

### Local state (`sync_state`)

> **Retired (2026-09-24)**: the two rows below (`localDoc` · `deviceDefaultWorkflowId`) are not used. The key currently used in `sync_state` is
> the recording processing settings `processing/settings` (see "Fixed processing settings" below). What follows is a record.

One key/value table with just two rows, both belonging to this device.

| Key | Value |
|---|---|
| `localDoc` | This device's workflow document. Running, editing and display all read this one document (`WorkflowStore`) |
| `deviceDefaultWorkflowId` | This device's default workflow id (ADR-016). It is not inside the document, so an exported file does not carry over another device's choice |

Even when the document cannot be read (a `schema` written by a later version, a step type this build does not know), **the row is left untouched**: being
unable to read something is not the same as it not existing, and seeding the default workflows over it would erase the user's bytes. Such a device runs with the 2 default
workflows and the row stays as is.

### Schema

> **Retired (2026-09-24)**: the schema verdicts for the workflow document and the 1·2 migrations were removed. The format of the recording processing settings is
> `spec/recording-settings.schema.json` v1 (see "Fixed processing settings" below). What follows is a record.

The supported schema is **3** (§2). The verdict the parser reaches applies equally to the local document and to an imported file.

| `schema` | Name | Behavior |
|---|---|---|
| `> 3` | **Newer** | `ParseResult.UnsupportedSchema` → not read. For an import this is the error corresponding to "Update the app"; for the local document, it runs on the defaults and leaves the row, as above |
| `1..2` | **Outdated** | Read with the current rules and raised to the current schema (`ParseResult.Ok.migratedFrom`). The next save writes it back in the current schema |
| `1..2` + retired fields | **Field-retirement migration** | `workflows[i].enabled` · `.isDefault` · `.trigger`, which ADR-016 removed, are **dropped knowingly, by name**. `trigger.minDurationSec` moves up to the top level of the workflow and `trigger.sources` is dropped |
| `1..2` + unknown fields | **MigrationBlocked** | If there are fields the typed model would drop (`ParseResult.MigrationBlocked.fields`), it does not migrate and rejects the document — the moment it is written back, someone else's data would disappear |
| `< 1` | — | `Invalid` |

The lowest readable value is `WorkflowParser.MIN_SCHEMA` (=1). Schema 1 is schema 2 without `transcribe`, and schema 2 is
schema 3 with three more retired fields, so reading with the current parser is the same as reading with each schema's own rules.

### Export · import

> **Retired (2026-09-24)**: workflow export/import (`recly-workflows.json`) was removed. Today's export/import covers
> only the recording processing settings (see "Fixed processing settings" below). What follows is a record.

These are two items in the settings screen, and on the core side there are only `WorkflowRepository.exportJson()` / `importJson(json)`. Picking and
writing the file is the shell's job (Android SAF, iPhone share sheet, Mac save panel, Windows file chooser).

- **Export**: writes the saved document **exactly as serialized**. There is no separate format; the document itself is the format
  (`spec/workflow.schema.json`). The default file name is `recly-workflows.json`. **The device default workflow pointer is not included,
  and neither are secret values** — the file holds only `secretRef` names (ADR-008).
- **Import**: parses and validates the file (§2), then **replaces the whole document.** There is no merge — the two devices' documents are not
  copies of each other, so there is no base to merge against. That is why a confirmation dialog first asks "Replace with N workflows".
  A file written in an old schema is migrated **exactly like** the local document, and a file that fails parsing or validation writes nothing and
  returns the parser's error list as is (the same display as editor validation).
- Even if an import removes this device's default workflow, the pointer is left as is. A pointer with nothing to point to is not an error but
  the state in which `WorkflowSelector` picks nothing, and the shell asks the user to pick again (ADR-016).

### Saving · editing

> **Retired (2026-09-24)**: the workflow editor and its save rules were removed. The concurrent-edit rule for saving settings is the
> revision comparison in "Fixed processing settings" below. What follows is a record.

- A save happens in one go in `WorkflowRepository.save`, in the order validate (§2 parser round trip) → replace `localDoc`. A failure is a save failure,
  and a failed save writes nothing.
- A save stamps the document envelope (`revision += 1`, `updatedAt = now`, `updatedBy = deviceId`), because an exported file must be able to tell
  when and from which device it came.
- Even on one device, two editors (two desktop windows, an import and an editor) can touch the same workflow. `WorkflowMutator`
  rereads the document inside a mutex and rejects with `MutationResult.Stale` if the `updatedAt` from when the editor opened has changed
  — there is no 3-way merge, so making the user reopen is the honest choice.

### First run

> **Retired (2026-09-24)**: there is no seeding of the default workflow ("Memo") and no stamping of the device pointer. First run is the recording processing settings'
> `initialize()` (see "Fixed processing settings" below). What follows is a record.

- There is only one default workflow, "Memo" (Drive, `recly/memo/{{yyyy}}-{{MM}}`, mono) (user decision of 2026-09-04; the "Meeting"
  starter was removed). It is seeded with a fixed ULID (`00000000000000000000RECMEM`) and `updatedAt = 1970-01-01T00:00:00.000Z` — meaning
  nobody has edited it yet; the first edit stamps a real time. The name is created in the app language at the time of the first seed (en: "Memo",
  §7 rule 6).
- `WorkflowRepository.seed(preferredDefaultId)` seeds the document if there is none, and stamps the default the shell picked
  ("Memo" on every device) **only when the pointer is empty**. It never moves a choice the user already made, and once stamped, it is never
  reverted — the remote document that would have justified a revert no longer exists.
- Which path seeded the document first does not matter (a background enqueue's `current()` can run before the shell's `seed()`).
  The only condition is "is the pointer empty".

### Fixed processing settings

2026-09-24: recording is fixed to **record → upload the original → transcribe → upload the transcript** (`ProcessingPlan`:
`drive.upload` → `transcribe` or `local.transcribe` → `transcript.publish` → `notes.organize` (2026-10-27, §8 "Organizing" — a no-op
unless the user signed in to ChatGPT and agreed, `onError: continue`); with transcription OFF, only `drive.upload`).
The phone offers three tabs (Record, List, Settings), the desktop its existing menu/tray plus processing settings, and the watch only recording and transfer.
There are no user-editable workflows and no webhooks, and no compatibility layer that reads or migrates earlier workflow documents or settings.
The overall direction and the conditions for a real-device release follow the [fixed processing flow plan](research/2026-09-24-fixed-recording-flow-plan.md).

- `ReclyCore.processingSettings` uses a separate key `processing/settings` in `sync_state`. There is no new table and no DB version change.
- The format is [`spec/recording-settings.schema.json`](../spec/recording-settings.schema.json) v1. It sets the storage location · minimum length,
  `local`/`external`/`off`, the language, and the external provider/key reference/endpoint/model.
  There is no global step array and no user workflow selection. Key **values** are never read, saved or exported.
- There is no post-completion integration (webhook). The settings format (`spec/recording-settings.schema.json`) has no `webhook` field.
- Export offers only the current recording settings. There is no export of earlier settings and no internal backup for recovery.
- Starting from Siri/Shortcuts (`StartRecordingIntent`, no parameters) also uses the fixed settings.
- **A recording pins the settings in force when it starts, and a retry the user presses does the remaining work with the current settings** (2026-09-25).
  A watch recording pins the phone's settings when its first in-progress meta arrives (2026-10-27, §3 "Watch → phone transfer contract"),
  so the parts organized while it records and its job run the same ones — or, if none arrived, when its final meta is filed.
  Automatic runs and automatic retries follow the job snapshot — saving settings alone never sends a waiting recording to a different provider.
  A manual retry (`JobService.retry`, failed or waiting state) rebuilds the plan with the current settings and merges it: succeeded steps keep
  their row and their definition from that time (the upload is not repeated), and the remaining steps start over with the new definition — a step whose definition
  changed also drops its earlier submission state (`state_json`) — steps missing from the new plan are deleted unless already finished, and newly added
  steps are added. The recording's pinned settings (`processing/recording/{id}`) are also changed to those settings. Retrying a failed recording after changing the key or
  fixing the CLOVA address runs with the new key and address.
- **Storage** (2026-10-02, §3 "Storage location"): the settings' `storage.provider` (`drive` by default · `icloud` · `folder`). The single entry point for changing it is
  `setStorage`, which saves it immediately as the next revision. iCloud is accepted only on a device where the shell provided a container, and the local folder only
  where it provided one (`CoreDeps.localFolder`) — otherwise `Invalid`. Which folder was picked is the shell's, kept on the device, and not in this document.
  Saving the form and importing keep the storage this device has — it is a choice about the account, so each device decides it. If the
  storage changes while the form is open, the form takes the new revision and keeps its draft as is (`storageChanged`).
- Speaker diarization and the minimum/maximum speaker count are not exposed in the UI. A new plan requests diarization automatically on providers/models that support it
  and infers the speaker count with the default range. A stored past `diarize=false` or speaker-count hint does not constrain a new plan.
  Groq and explicitly chosen non-diarizing OpenAI models use plain transcription. If the OpenAI model is left empty, the existing adapter's
  diarization-capable default model is used. An explicitly set model, provider or key is never replaced automatically.
  Local checks `supportsDiarization` at run time and reflects it in the actual request (`LocalTranscriptionRequest.diarize`), together with
  the head count the user gave (`expectedSpeakers` = `context.participants`, or null); an engine without diarization still transcribes.
  An engine that diarizes puts its own label on every segment, and the core renames them `S1, S2, …` in order of appearance and marks the
  transcript `identified` only when every segment has one (§8 "Result files", §10 "Shared rules for the shells").
- **Vocabulary** (2026-10-07): `transcription.vocabulary`, words and names the transcription should expect — at most 50, each trimmed and
  1–40 characters on one line, unique ignoring case, in the order entered. One list for local and external modes. The form trims and drops
  blank entries (`ProcessingDraft.vocabulary`); a duplicate, an over-long entry or an entry with a line break is refused on save and import,
  and the error names its position, never its text. It is frozen into the plan like the other transcription settings (`vocabulary` on the
  `transcribe` / `local.transcribe` step), so a recording keeps the list it started with and a manual retry or a re-transcription takes the
  current one. What each provider receives of it is §8 "Vocabulary"; the settings show "{provider} does not use a vocabulary" where
  `SttProviders.supportsVocabulary(provider, model, language)` is false, and the same for an on-device engine whose
  `LocalEngineInfo.supportsVocabulary` is false (Apple `SpeechTranscriber` has no vocabulary input).
- **Re-transcription** (2026-10-07) runs with the settings as they are when it is asked for — mode, provider, model, language, vocabulary
  (§10 "Re-transcription").
- If no settings are stored, `initialize()` creates the **Ready** state with the defaults (local transcription, memo folder `recly/memo/{{yyyy}}-{{MM}}`).
  It does not inspect old workflow documents or device pointers — there is no migration or review (`NeedsReview`) state.
  On builds and devices where the shell did not pass a local engine (`LocalTranscriptionEngine.installed == false`: Apple below OS 26, Android · Windows with less than
  6 GiB of memory, Android in a 32-bit process, desktops without the sherpa-onnx native library), it prepares OFF instead of local — a method that always fails is never the default. The shell then hides the local option,
  and if local is already stored, shows it only together with a notice that it cannot be used.
- Folder templates do not allow `{{workflowName}}` or `{{title}}` (there are no workflow names).
- Settings that break constraints such as endpoint HTTPS or model length are rejected on save and import. Input is never truncated or silently
  corrected.
- Save and import compare the current revision to prevent concurrent-edit overwrites. An imported revision/device is not adopted;
  the settings are saved as a new revision of this device. Future versions, unknown fields, explicit nulls and corrupt documents are not replaced with defaults.
- Switching to OFF/local preserves valid existing external settings. Incomplete input drafts are managed in the shell, and the stored settings hold
  only values that passed validation, including inactive fields. Changing the method does not erase key values.
- Per-provider `invokeUrl` · `model` are also remembered per provider, like keys (`transcription.providerDetails`, 2026-09-28). Choosing another provider
  and coming back restores them, whether mid-edit or after saving. One provider's values are never carried to another provider. Values that cannot be saved
  (an address with a placeholder left in it, and so on) are not remembered. The `invokeUrl` field is left empty, and the address format
  (`https://clovaspeech-gw.ncloud.com/external/v1/{appId}/{invokeKey}` and so on) appears only as placeholder text.
- `read()`/`observe()` have no initialization side effects. The shell calls `initialize()` at startup. The watch does not run this
  initialization.

- A new recording pins the settings revision in `processing/recording/<id>` when it starts. A watch recording pins the phone's settings after the receipt is validated.
  A settings change does not alter existing recordings or in-progress jobs.
- The runner uses the existing persistent queue with an internal fixed ID (`ProcessingPlan.ID`) and the `local.transcribe`/`transcript.publish` steps.
  It first saves the completed result locally and atomically, so a failed result upload does not rerun the API/model.
- A local run shows `Transcribing on this device`, a wait for automatic resume shows `Transcription pending`, and no forced-retry button is offered.
  A local transcription waiting out its retry interval after a failure (a wait with `last_error` left) is not a wait for automatic resume. Like other steps, it
  shows `Retry pending`, the error and `Retry` (2026-09-27).
  In the settings' API key list, stored keys can be deleted one by one, with a confirmation before deletion.
- The local settings have the same shape in all 4 shells (2026-09-26): a `Speech recognition model` row with the model name (Apple `Apple Speech`, Android · Windows
  `Qwen3-ASR 0.6B` — product names, so not translated); if the model is missing, `To transcribe on this device, download this model once (about 1GB).`
  (Apple leaves out the size because it cannot know it) and a `Download model` button; while downloading, the §9 square loader and `Downloading model…`;
  and `On-device transcription does not separate speakers.` (only where the engine reports no `supportsDiarization`, 2026-10-07). Once
  downloaded, the notice and the button disappear and only the name row remains.
  `Download model` cannot be pressed while a recording is starting, in progress or ending. On a metered connection (mobile data), Android asks first
  (`Download over mobile data?` — Cancel · `Download on Wi-Fi` · Download), and Windows asks when the capture helper's `--network-cost`
  answers metered (`Download over a metered connection?`; if unknown, it does not ask).
- When the transcription method is switched to `On device` and the recording language is `Automatic` or `Korean and English`, the language changes to the app language, or to
  English if the model lacks that language — the local list has only explicit languages, so leaving it as is would make `Save` impossible to press. An explicit language the
  user chose is kept even if the model lacks it, with a line saying it is not supported (Apple · Android, 2026-09-29).
- **Waiting for and downloading the model (2026-09-26).** A recording that cannot be transcribed locally because the model is missing is not a failure but a `NEEDS_MODEL` wait (§10).
  The list row shows `Waiting for speech model` (badge `NEEDS_MODEL`, warning tone) and a `Download model` chip, and the banner shows the same reason and the download
  action — the download happens right there instead of sending the user to settings. In local mode, when the engine exists, the model does not, and no recording is waiting yet,
  a `Transcribe on this device` card appears once above the recording screen (Mac popover, Windows tray) (`Not now` · `Download model`;
  `Not now` is remembered on the device and the card does not appear again). The body says only what gets downloaded — Android · Windows `On-device transcription needs Qwen3-ASR (988 MB), an open-source speech recognition model.`,
  Apple `On-device transcription needs Apple’s speech recognition model.`
  (2026-09-27). The user chooses the transcription method, so the card promises no outcome such as nothing being sent out once the model is downloaded. Once a recording is waiting, the card hides and the banner (with the count) is the only notice.
  Settings, banner, row and card share one download state per shell and show progress as `Downloading model… N%` (Android · Windows also show
  bytes, like `412 MB of 988 MB`; Apple shows only % because it cannot know the size). While downloading, the banner shows the progress and `Cancel download`,
  and waiting rows hide the chip (progress appears in the banner alone). When stopped, the first of a recording's fixes (§9 principle 2) is the emphasized `Download model`. With a partial
  download it is `Resume download`, and cancelling (`Cancel download` — distinct from the form's `Cancel`) keeps the downloaded part. On Android it is a WorkManager foreground job (progress and cancel in the notification), so
  the download continues after leaving the app, and choosing `Download on Wi-Fi` waits for an unmetered connection (`Waiting for Wi-Fi`).
- Apple's local engine is the iOS/macOS 26 `SpeechTranscriber`/`SpeechAnalyzer`, and the user requests the language asset download in settings.
  For a shared asset installation already handed to the OS, the OS manages when it completes and when it is retried.
  The model counts as present when `AssetInventory.status` answers `installed` or `SpeechTranscriber.installedLocales` lists the locale — on
  macOS 26.6 the status still answered `supported` minutes after the system had finished the install, while `installedLocales` already listed it (2026-10-05).
  When a model download finishes, only `NEEDS_MODEL` waits for the same language resume automatically;
  completed uploads, saved transcription progress, other failures and the disconnected state are kept. The download is requested from the system regardless of thermal and power state
  (thermal and power limits apply only to transcription, 2026-09-27). If the request ends and the model is still missing (except on cancel), `The model didn’t finish downloading. Try again.`
  is shown — if only the button came back, pressing it would look as if it did nothing.
  One file is fed to one analyzer, and PCM is read through a bounded buffer. Multiple recording parts are joined losslessly, and temporary files are cleaned up on success, failure or cancellation.
  With speaker separation the transcriber also gives each word's time (`audioTimeRange`, 2026-10-08): a final result can run on across a
  change of speaker (two speakers in each of a 12- and a 17-second result, Korean, macOS 26.6), so a result is cut where its words change speaker. Each word
  takes the turn it overlaps longest (§10 "Shared rules for the shells", `assign`) — counted from where speech starts again when a pause falls
  inside its time, since a word's time begins where the word before it ended. Timing stays per segment; without speaker separation nothing changes.
  At thermal state `serious` or above it waits/stops (relaxed 2026-09-27 — `fair` is common even while charging, and the user cannot guess why it stopped).
  Low Power Mode does not stop it. Confirmed segments are saved, so once the device cools, it resumes automatically at the next chance to run.
- Local computation runs one at a time per device and yields when a new recording starts. A platform run expiry/cancellation also cancels the native analyzer.
  Exception (2026-10-08): on Android and Windows, sherpa-onnx's speaker separation cannot be interrupted inside a block — the library ignores its
  progress callback's return value — so a cancellation waits for the block in progress (up to 20 minutes of audio, a few minutes of CPU) and takes
  effect at the next block boundary or PCM chunk.
  The local-only pass does not run Drive authentication, network requests or result publishing — except the upload and transcript steps bound for a
  local folder (§3 "Storage location"), which write to the device and make no request, so they need no connection and ignore Wi-Fi only, and
  `notes.organize` while organizing is off on the device, which then sends nothing (2026-10-27, §8 "Organizing"). The Wi-Fi
  constraint on network uploads stays as is.
- The local engine on Android · Windows is Qwen3-ASR 0.6B INT8 (`Qwen3Asr`) on sherpa-onnx 1.13.8 (2026-09-26).
  The model (about 1 GB, 7 files) is not bundled in the app and is downloaded only through the user's download action (settings, a waiting recording or the banner, the first-run card) — it is pinned by commit, size and SHA-256, downloaded in 8 MB range
  requests that resume after an interruption, and only files whose hash matches are moved into place (`LocalModelStore`; paths in §15). The folder is Android
  `noBackupFilesDir/models/` and Windows `{dataDir}/models/`, a separate one per model revision. Once downloaded, it is never downloaded again —
  an update that changes only the runtime uses the same folder, and when a new model has been fully downloaded, the previous revision's folder is deleted.
  Silero VAD cuts the recording into speech segments, and segments are split into pieces of 20 seconds or less for decoding — for input beyond the model's context,
  sherpa-onnx returns empty text instead of an error. Confirmed segments are saved per piece, so cancel, resume and waiting take effect at piece boundaries.
  **Repetition guard** (2026-11-05, `RepetitionGuard`): every decoded piece passes through it before it is saved. Qwen3-ASR decodes
  greedily and can loop — transcribe.cpp's input-limits notes list `qwen3_asr` among the families that do — and a piece stuck in a loop
  used to become up to 256 tokens (`MAX_NEW_TOKENS`) of one phrase. sherpa-onnx 1.13.8 stops a loop of at most 3 distinct tokens over
  its last 64 and removes it (its Qwen3-ASR decoder, read 2026-11-05); the guard covers longer blocks and loops that stop by
  themselves. It counts **units of the text**: each Hangul, Han, Kana and Thai character, and each other run of letters, digits and
  marks, compared ignoring case; spaces, punctuation and symbols part units. sherpa-onnx's result tokens are not used as the unit —
  they do not always join up to the text (it removes U+FFFD from the text, not from the tokens), and a word is a different token with
  and without a space before it — only their count, to tell a decode that used up its budget (at least 240 tokens: sherpa-onnx leaves
  out Qwen's "language … <asr_text>" opening, which it looks for in the first 16). A piece that **ends in copies of one block** is cut
  back to what came before them and their first copy, when the copies cover at least 64 units — 8 copies for a block of up to 27 units,
  sliding to 4 by 48, blocks up to 128 (transcribe.cpp's bar, MIT) — or, after a decode that used up its budget, at least 3 copies over
  32 units. The copies start where their boundaries most often meet a space or punctuation, so a cut never splits "감사합니다" just
  because "…니다" also ended the sentence before. A piece where **one unit makes up 75%** of the units or more and occurs at least 16
  times is dropped (LiveSub-Offline-Translator's `NoiseTextFilter`, MIT). Emphatic repetition — "네 네 네", "no, no, no", "좋아요
  좋아요" — is far below both bars, and no piece loses a word for being a particular word. A trim or a drop logs
  `local.repetition.removed` with `action` (`trimmed` · `dropped`), `units`, `removed` and `budgetHit` — counts, never text. It has not
  been checked against real looping Qwen output on a device (§20).
  Timing is per segment; speakers come from sherpa-onnx's `OfflineSpeakerDiarization` where the engine reports `supportsDiarization`
  (the models are §15 "Android · Windows local transcription models"). It runs on 2 CPU threads. Android waits at thermal state `SEVERE` or above (battery saver
  does not stop it, 2026-09-27); Windows has no thermal signal to wait on. Languages are chosen only from those this model knows (Ukrainian excluded; they are passed to the prompt by their English
  names). Windows extracts the native libraries from the jar into `{dataDir}/native/{revision}/` and uses them from there — the sherpa-onnx default
  loader extracts into a new temporary folder on every run, and a loaded DLL cannot be deleted. That folder is user-writable, so on every load
  it compares SHA-256 against the copy inside the app, rewrites it on a mismatch, and deletes previous revision folders (`Natives`). The Android APK includes sherpa-onnx only for the 64-bit
  ABIs (`arm64-v8a` · `x86_64`) and leaves out the C · C++ API libraries that JNI does not use — in a 32-bit process
  the local engine is not created. Inference runs inside the app process and stops when capture starts.
  **Real-device heat, long recordings and accuracy have not been verified** (§20). There is no automatic fallback to heavy CPU inference or an external API.
- Local transcription v2 states `speakerIdentification` and `timing` explicitly. Without diarization — or with a segment the engine left
  unlabelled — it writes `speakers=[]`, `speaker=""`, and it does not present the result as having identified a single speaker. Reading v1 external API results and existing files is kept.

### Secrets

- Name: `^[a-z][a-z0-9_]{0,31}$`. The recording processing settings hold only the name (`secretRef`) (ADR-008). The name is **the provider id as is** (`elevenlabs`, `clova` …, 2026-09-25) — each provider keeps its own key, so switching providers never sends another provider's key, and the settings screen has no name field. The settings screen and the transcription node on the recording screen show the provider by `SttProviders.displayName` (ElevenLabs, CLOVA Speech …, proper nouns that are not translated), while transcript files, logs and settings documents use the id as is.
- Storage:

| Platform | Implementation | Details |
|---|---|---|
| Android phone · Galaxy Watch | `androidx.security:security-crypto` 1.1.0 `EncryptedSharedPreferences` | The master key is `MasterKey` (`AES256_GCM`, wrapped by Android Keystore), key names `AES256_SIV` · values `AES256_GCM`, file `rec_secure`, entry names `{ns}/{key}`. The only thing the watch holds is the installation's device UUID (ADR-002) |
| iPhone · Apple Watch · macOS | Keychain generic password | One item per `(ns, key)`, service is the app-name prefix + ns, accessibility `kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly` |
| Windows | Credential Manager | `CredReadW`/`CredWriteW`/`CredDeleteW`/`CredEnumerateW` via JNA, `CRED_TYPE_GENERIC`, `CRED_PERSIST_LOCAL_MACHINE` (not uploaded to roaming profiles) |

`EncryptedSharedPreferences` · `MasterKey` are deprecated upstream, but **we keep using them** (the code records that fact with
`@Suppress("DEPRECATION")`). With a direct DataStore + Keystore implementation, (a) the seal/unseal code and key
rotation would fall on us, (b) there are zero users to migrate, and (c) `EncryptedSharedPreferences` decrypts even the key names, so
`names(ns)` works without a separate name index (a separate index drifts from the real store through restores and crashes). If the library is
actually removed, we move then.

On the Windows development host (macOS), `DevFileSecureStore` (plaintext base64 JSON) is used instead — it is **development only** and
is never selected on Windows.

- The entry point for values is **`ReclyCore.secrets`** (`SecretsRepository.put/delete/get/names`). The core owns a single namespace,
  and it must have a single entry point, so shells do not write to `SecureStore` directly.
- **Values never leave the device.** Not in files, not in exports, not to the watch. On a new device the user enters them
  again — in exchange, a key leaking from one device does not leak the other devices along with it.
- If the value is missing at run time, that step is FAILED immediately with `MISSING_SECRET` (no retry), and `onError` applies.
- UI: the shared secret (API key) list offers only name lookup and deletion, and appears inside the external transcription item only when external transcription is chosen (2026-09-25; changing the method does not delete keys).
  If the chosen provider's key is stored, an **"API key … ✓ Saved on this device"** row with `Replace key` · `Delete` is shown instead of the input field —
  the ✓ is the same character as the chips' selection mark, in the success color (§9 "Every state is color + text"). The input field is not filled with a fake mask (`••••`),
  and the mask is not used as placeholder text: placeholder text disappears as soon as typing starts and screen readers do not read it properly (W3C WAI · NN/g),
  and Compose M3 keeps the placeholder of a labeled field transparent until focus. Pressing `Replace key` brings up an empty input field and `Cancel`.
  The list below (`Other providers’ keys`) shows only the other providers' keys. The value of a new key is entered in the external transcription item of the recording
  processing settings. The webhook signing key generation action (en `Generate a webhook signing key`) was retired (2026-09-24).
- **An unreadable secure store fails closed.** If the shell's Keychain/Keystore/Credential Manager refuses the list query
  itself (`errSecMissingEntitlement`, `errSecInteractionNotAllowed` on a locked device, an ACL denial), that exception passes through the core
  unchanged — reading it as "none" would wrongly put "No key on this device" on steps that have a `secretRef`, and
  the `tokens` cleanup of `ReclyCore.disconnect` would report a namespace that still holds tokens as emptied. So `disconnect`
  throws, which leaves the shell still owing the cleanup (`REVOKED_CLEANUP_OWED`) and lets it show a retry.
- **Deleting a key runs only after confirmation** (2026-09-10). The key name is shown first.
  Cancelling keeps the key. The confirmation screen does not show the key value. This is common to Android · iPhone · macOS · Windows.
- **"Disconnect" does not delete secrets** (§3). The values are not derived from the account but are this device's settings, and once deleted they cannot be
  recovered from anywhere.

### Tokens

- The Google access/refresh token lives in the same store as secrets, in a different namespace (`tokens`). It is not synchronized.
- The core calls only `TokenProvider.accessToken()`. Refreshing and prompting the user to sign in again are the shell's job (§6).
- The ChatGPT sign-in (§15 §10) is the core's own, in a namespace of its own (`chatgpt`: `host`, `registration`, `session` and its pieces), so a
  Drive disconnect — which empties `tokens` — leaves it alone. The session is split into 2,000-character pieces because a Windows
  credential holds 2,560 bytes: `session.a.0`, `session.a.1`, … with `session` (`a:2`, the generation and the count) written last and the
  next session in the other generation, so a write cut short leaves the previous one whole.

---

## 6. Authentication (formerly docs/06)

This section is about Google Drive authentication. iCloud (§3 "Storage location") has no app authentication — the system uses the device's iCloud account — and
neither does the local folder.

### GCP project

1. Create the project and enable the Drive API.
2. OAuth consent screen: External, **published to Production** (under Testing, the refresh token expires after 7 days). The app name, logo and privacy
   URL are required, and after publishing, an app with only non-sensitive scopes passes without verification.
3. Scope: `https://www.googleapis.com/auth/drive.file` **only.** It is non-sensitive and sees only the files the app created.
   Nothing is kept in appdata any more, so `drive.appdata` is not requested (§5). **Do not add
   other scopes** (calendar and the like are sensitive → they trigger the verification process).
4. Client IDs (one per platform, Google policy):

| Client | Type | Identifier |
|---|---|---|
| Android | Android | Package name + signing SHA-1 (for debug and release each) |
| iOS | iOS | Bundle ID `app.recly` |
| macOS | iOS type (keeps the existing client and callback scheme) | Bundle ID `app.recly.mac` |
| Windows / JVM | Desktop app | loopback redirect `http://127.0.0.1:{port}` |
| Wear OS · watchOS | None | The phone acts on its behalf |

The client files (`google-services.json`, `GoogleService-Info.plist`, `client_secret*.json`) are in `.gitignore` and
are injected locally at build time. If `GIDClientID` in the `Info.plist` of the two Apple apps is a placeholder, the sign-in button is disabled and the Job of a stopped
recording is parked at `NEEDS_AUTH`.

### Android

- Sign-in: Credential Manager `GetSignInWithGoogleOption(serverClientId)` — only the "Sign in with Google" button flow
  is used. Sign-in happens only when the user presses **Connect Drive** in Settings. Google classifies the bottom sheet (`GetGoogleIdOption`) as
  an automatic prompt the app raises on its own and the button flow as the counterpart of a button the user pressed (the Firebase quickstart and
  Flutter `google_sign_in` draw the same line); this app never raises sign-in on its own, so it does not use the bottom sheet.
  The old "allowed accounts → all-accounts bottom sheet → button" ladder never reached the button on Android 17 devices, because the system
  `CredentialSelectorActivity` waited without ever being drawn (2026-10-02). Restoring the account and the Drive permission when the app is
  reopened does not go through this sign-in.
- If the button flow fails with `NoCredentialException`, the result is `SignInResult.NoAccount`. The UI opens the system add-account screen with
  `Intent(Settings.ACTION_ADD_ACCOUNT, EXTRA_ACCOUNT_TYPES=["com.google"])`,
  and on return retries sign-in **only once** (to prevent a loop).
- After a cancellation (`GetCredentialCancellationException`) or a Play Services failure, no other account-picker screen is opened.
- No nonce is used. The ID token is used only to identify the account and is never sent to a server, so there is nothing to bind a replay attack to.
- The add-account branch is logged as `auth.signIn.fallback=addAccount`.
- Authorization: `Identity.getAuthorizationClient(activity).authorize(AuthorizationRequest{scopes: drive.file})` →
  `accessToken` (1 hour). Silent for an account that has already allowed it.
- Refresh: the app does not hold a refresh token itself. `TokenProvider` calls `authorize()` again when the token is within 60 seconds of expiry.
  If `hasResolution() == true` (re-consent needed) comes back in **a WorkManager context with no activity**, the Job is set to `NEEDS_AUTH`
  and a notification asks the user to open the app. **When the app comes to the foreground** (`MainActivity.onStart`), if the user is signed in and there is a `NEEDS_AUTH` Job,
  the activity calls `authorize()` again without the user pressing anything (2026-09-04) — for an account that has already allowed it,
  this passes silently and the Job returns to `PENDING`; if consent is really needed, the consent screen appears right there. If the user cancels, the banner
  stays and the next start asks again. The buttons on the banner and the row make the same call (when signed out, they lead to sign-in in Settings).
- The Drive row in Settings shows connected (account email + `Disconnect`) only when **both the account and the Drive permission are present** (2026-09-29).
  The state where the consent screen was closed after sign-in, leaving only the email saved and no permission, shows, as on iPhone, `Drive not connected` + a `Connect Drive` row,
  and that button tries again (starting from account selection; there is no separate "Allow again" row). Permission = an access token is in secure storage
  (`AndroidTokenProvider.held`). While a disconnect is owed (`disconnectPhase.owed`), it is the disconnect row regardless of the permission.
- **Closing** the account picker or the consent screen **says nothing** (`SignInResult.Cancelled` · `AuthorizeResult.Cancelled`).
  A failure shows only `Could not connect Drive` in the danger color under the row (the same sentence as on iPhone), and
  the Play Services reason is not put on screen but logged (`auth.signIn.failed` · `auth.authorize.failed`, `reason`).
  If the device has no Google account, the same spot shows `Add a Google account, then connect Drive again`. Success is told with no sentence, by the row
  changing to the account (the same as on iPhone).
- Storage: only the access token + its expiry time, plus the account email for picking the same account again (`account/email`), in secure storage.
  Signing out deletes both.

### iOS · macOS

- Uses AppAuth for **OAuth Authorization Code + PKCE (S256) requesting only `drive.file`**.
  `openid` · `email` · `profile` are not requested. The flow is `Connect Drive` → choose a Google account and allow the Drive permission → back to the app,
  with no separate consent to sharing name and email. It follows Google's consent format for a single non-sign-in scope.
- Authentication happens in the system authentication session (`ASWebAuthenticationSession`). The existing app window is used as the presentation anchor, and
  the app shows no notice window of its own such as “Continue signing in in your browser”. Google's authentication screen and the operating system's confirmation remain.
- The existing iOS-type client ID and the `/oauth2callback` of the reversed client ID scheme are kept.
  The `GIDClientID` key in `Info.plist` is a name kept for compatibility with the existing settings and release checks.
- AppAuth handles the random `state` and PKCE verification, the code exchange and token refresh. It requests `access_type=offline`, and
  the connection is shown as complete only after the response's actual Drive permission, client ID and refresh token are verified and saving to the keychain succeeds.
  A denied permission or a cancellation returns to the unconnected state, and a save failure is never shown as a successful connection.
- Credentials are kept as AppAuth state in the `app.recly.drive.oauth` keychain item. The Mac uses the same login keychain as before,
  and the iPhone uses a this-device-only keychain that is accessible after the device is unlocked. A token rotation result is saved before it is returned.
  A token within 60 seconds of expiry is refreshed, and a 401 clears the cache, forces a refresh and then follows the core's retry rules.
- The old GoogleSignIn `auth` keychain item is read with GTMAppAuth, and only credentials that have the Drive permission are migrated.
  The old item and the email sign-in hint are deleted only after the new item is saved. The profile and ID token are not copied into the new item.
  The migration neither revokes Google permissions nor requests new consent. So a previously granted profile permission itself
  is not revoked automatically at Google; when the user disconnects and connects again, the Drive-only request is used.
- A new connection does not request, store or show the account email, and Settings shows `Drive connected`.
- A missing keychain item and a read failure are told apart. A read failure is never treated as unconnected in a way that skips revoking the permission.
  Authentication or refresh results that arrive late during a disconnect are not saved.
- Disconnecting POSTs the refresh token to `https://oauth2.googleapis.com/revoke` and then cleans up the keychain and local work.
  No token is passed in a redirect. The existing disconnect phases, failure recovery and record of revocation failures are kept,
  and a keychain deletion failure is left as a local cleanup failure to retry. Revocation applies per Google Cloud project.
- **Background URLSession**: the token is refreshed before each chunk transfer, and **a 401 replans that chunk** (ADR-015).
- App Review 4.8: Recly has no account creation or authentication of its own; Google authentication is used for access to the user's Drive.
  Recording, and playing back recordings stored on the device, work without a Google connection. Under the current contract, transcription is preceded by a Drive upload.
  The review notes present the actual build's unconnected record · save · play path.

### Windows (JVM)

- Not in the core but in Kotlin in `windows/app`: a Ktor server on a temporary 127.0.0.1 port → the system browser opens
  `https://accounts.google.com/o/oauth2/v2/auth` (PKCE S256, `access_type=offline`) → the code is received →
  exchanged at `https://oauth2.googleapis.com/token`. The refresh token lives in Windows Credential Manager, and refresh is
  `JvmTokenProvider` (60 seconds before expiry).
- The redirect is `http://127.0.0.1:{port chosen by the OS}`. Not `localhost` — RFC 8252 §8.3 "the use of `localhost`
  is NOT RECOMMENDED … avoids inadvertently listening on network interfaces other than the loopback interface".
  The port is not registered (§7.3 "MUST allow any port to be specified at the time of the request"; Desktop-type
  clients do not take redirect URIs at all). The server opens only when sign-in starts and closes when the response arrives.
- `state` is a 128-bit random value, and a mismatch is rejected (§8.9). The redirect is accepted **only once** — any program on this
  device can knock on that port. A second request gets only the "This sign-in has already been handled" page.
- `prompt` is **not attached on the first sign-in** ("the user will be prompted only the first time your project requests
  access", "include `prompt=consent` only when necessary"). Signing in again on a device that already has a refresh token
  means switching accounts, so only then is it `prompt=select_account`.
- `include_granted_scopes` is not used ("Incremental authorization is not supported for installed apps or
  devices"). There is no `login_hint` either — no profile scope is requested (ADR-009), so the app never knows an address to fill in.
  **Windows does not store the account email.**
- Internal sign-out is **local only** and does not call `https://oauth2.googleapis.com/revoke`: "Revocation removes all OAuth
  2.0 scopes previously granted to a **project**, invalidating any issued access or refresh tokens for all clients
  registered under that project." The remaining grant expires after 6 months without use. Only the app's "Disconnect" calls `/revoke`.
- `invalid_grant` during refresh means the grant is dead → discard what is stored and sign in again (`AuthRequiredException`). The same code at the exchange
  step means a PKCE mismatch, so the two are told apart by which call failed.
- A Desktop-type `client_secret` is not a secret ("Installed apps … cannot keep secrets"). Still, it differs per developer,
  so it is not committed.
- Opening the browser has 30 seconds, waiting for consent 5 minutes. `Desktop.browse` blocks, so it is opened in a separate scope and only the **waiting side**
  gives up. The success page is a single inline HTML page — if it loaded even one external resource, this URL, which contains the code,
  would leak out as the `Referer`.

### Wear OS · watchOS

No authentication. The watch does not access Drive (ADR-002). (Sending the workflow summary was retired on 2026-09-24.)

### The core interface

```kotlin
interface TokenProvider {
    /** A valid access token. Throws AuthRequired when refresh fails or re-consent is needed. */
    suspend fun accessToken(): String
    /** Lets the shell force a refresh after a 401 */
    suspend fun invalidate()
}
```

When the core gets a 401, it calls `invalidate()` and retries once; on another 401 it sets the step to `NEEDS_AUTH` (no retry count is
used up; it resumes when the user signs in).

### Refresh token limits

100 per account per client ID. 6 devices × a few reinstalls leave plenty of room. A token expires after 6 months without use — phones and desktops
are fine, and a device that has not been used for a long time signs in again.

---

## 7. i18n (formerly docs/07)

The UI supports **23 languages**: English (en), Korean (ko), Japanese (ja), Simplified Chinese (zh-Hans) · Traditional Chinese (zh-Hant),
Spanish (es), French (fr), German (de), Brazilian Portuguese (pt-BR) · European Portuguese (pt-PT), Arabic (ar), Hindi (hi), Russian (ru),
Italian (it), Polish (pl), Turkish (tr), Filipino (fil), Bengali (bn), Urdu (ur), Swahili (sw), Vietnamese (vi), Persian (fa), Thai (th).
The default language follows the system language and can be changed inside the app (setting name **App language**). The transcription language is a
separate setting from the UI language (§8). Its setting name is **Spoken language** — the language spoken in the recording, not a translation target.

### Rules

1. **The base language is English** (the default value of the resource keys). Region tags are normalized to a supported language, and only an unsupported language falls back to English.
   For Chinese, an explicit Hans/Hant script takes precedence; without one, TW/HK/MO map to Traditional and everything else to Simplified. For Portuguese, a bare `pt` and Brazil map to pt-BR and
   every other region to pt-PT (CLDR). Arabic, Urdu and Persian get an RTL layout.
2. **Language setting values**: `system` (default) and the 23 language tags above. **It is a per-device setting and is not synchronized** (it does not go into
   the recording processing settings). It is stored by platform convention (Android `LocaleManager.applicationLocales` + DataStore, Apple `UserDefaults`,
   Windows `java.util.prefs`). **The settings UI is one row that shows the current language as its value**, and on all 4 shells the list opens from the
   dropdown at the end of the row (value + `▾`, §9 principle 4) (2026-09-29; the phone used a dialog) — however many languages are added, the row stays one line. The list
   has **no** `System default` item: only each language's own name (`English`, `한국어`, `日本語`, `العربية`, etc.); while nothing has been chosen yet,
   the app follows the system language and **that language appears selected** (the row shows its name too) — in exchange, we accept that there is no item that
   returns to following the OS after an explicit choice. The names are not translated in any language. A choice takes
   effect immediately (rule 3), and flags are not used.
3. **Runtime switching**: changing the setting changes the UI without a restart (Android `setApplicationLocales` recreates the activity,
   SwiftUI uses the `\.locale` environment value, Compose recomposes from the locale state). AppKit/UIKit notices (NSAlert,
   UNNotification), the tray menu, Live Activity and complication text are looked up explicitly in the current app language
   (`String(localized:bundle:locale:)`, Android `createConfigurationContext`).
4. **Every user-visible string is a resource**: UI text, notifications, dialogs, error guidance, accessibility labels,
   widgets/complications, the tray. **Not made into resources**: log events and fields (`rec.*`, `shell.*`), file and folder naming rules,
   the recording processing settings JSON, code identifiers. Numbers are numbers — a value such as a participant count is written as a number, not as a sentence, and
   the only values that become sentences are `Unknown` and `6+`.
5. **User strings the core produces**: instead of natural language, the core puts a **message key** (`CoreMessage` enum: `NEEDS_AUTH`,
   `DRIVE_REAUTH`, `MISSING_SECRET`, `FROZEN`, `STALE`, `DRIVE_STORAGE_FULL`, `AUTH_REJECTED`, …) into
   `StepRun.lastError` and exceptions, and each platform translates the key. An argument is attached as `NAME:{arg}` and what the provider said as
   `NAME|{detail}`; the part after `|` is not translated and is shown as is, in monospace, under the sentence. The shells
   read it with `CoreMessageRef.parse`. Old sentences already stored in the DB are shown as they are (compatibility).
6. **Retired (2026-09-24)** — The **default workflow name** is created in the app language at the time of the first seed (en: "Memo"). Changing the language
   later does not change the name, because it is user data. The seed ID is fixed (§5).
7. **Dates, times and numbers use the platform locale formatters** — the pattern itself is a resource, so a Korean device reads "8월 28일 15:04"
   and an English device reads "Aug 28, 3:04 PM". File name timestamps (ISO) do not change.
8. **Jurisdiction-specific consent notices** (§12) are per-language resources, but the links and the list of jurisdictions are shared.
9. **Completeness tests**: each platform has a test that "every key exists in all 23 supported languages" and a check that "no Hangul literal remains
   in UI source" (allow list: logs, tests, comments). RecKit additionally confirms by scanning that "every key a view draws is in the
   catalog" (it fails the day a key with a mismatched spelling, such as a curly apostrophe, is used).
10. **Device name substitution rule**: the word a sentence uses when it refers to this device is fixed per shell — Android and iPhone use
    `phone`, macOS **Mac**, Windows **PC**, and a sentence that does not specify which device it is (the core's
    `CoreMessage`, RecKit sentences shared by several shells) uses `this device`. Sentences with the same meaning must differ across shells
    only in this one word and be otherwise identical letter for letter — "This phone's secrets" / "This Mac's secrets" / "This PC's
    secrets", "Delete on this phone only" / "…this Mac only" / "…this PC only". The watch has no sentences of its own and
    follows the phone's.
11. **Cross-shell dictionary**: a sentence that appears in two or more shells is **identical letter for letter** in those shells (the node
    notation policy of §9 screen principle 1, the words of the status badges, editor field labels, the guidance on the secrets screen, etc.). `CrossShellDictionaryTest` (Android
    jvm test) reads the Windows `.properties` and the RecKit · RecMac · RecPhone catalogs directly and compares en and ko. Format
    arguments are written differently per platform (`%1$s` ↔ `%@`), so they are normalized before comparison. **A dictionary sentence that only one shell says so far** is
    locked by that shell's own test (this test rejects a one-shell line), and it moves here once the other shells have the key —
    `Receiving from the watch` · `Uploading on another device` · `Transcribing on another device` from 2026-09-04 (§9 screen principle 2) were added by three shells
    on the same day, so they are in this dictionary from the start.

The existing English and Korean resources are kept. The shared dictionary for the additional languages lives in `localization/translations/`, and
`scripts/localize.py` generates the Apple String Catalog, Android XML and Windows properties from it.
`python3 scripts/localize.py --check` checks for missing messages, format arguments and that the generated output matches.
Only technical identifiers and the languages' own names are explicitly exempted in `localization/unchanged.json`.
Quantity sentences are written in a form whose grammar does not break with the number, and Android uses the `other` plural resource.

### Platform mapping

| Platform | Resources | Language setting UI | Switching |
|---|---|---|---|
| Android phone | `values/strings.xml` (en) + per-language `values-*/`, `android:localeConfig` | Settings → language row → dropdown | Platform `LocaleManager.applicationLocales` (API 33+; the app is a plain ComponentActivity, so the AppCompat path is a no-op) |
| Galaxy Watch | Same approach (no settings UI) | — | Follows the phone app's language, as the Apple Watch follows the iPhone's: the phone sends its app language over the Data Layer and the watch applies it as its per-app locale (`LocaleManager`, API 33+); the system language until one has arrived (2026-10-15) |
| iPhone · Apple Watch · macOS | String Catalog (`Localizable.xcstrings`) — RecKit has the shared catalog and each app has its own | Settings → language row → dropdown | SwiftUI `\.locale`; AppKit/UIKit strings use an explicit locale lookup; `AppleLanguages` is not touched |
| Windows desktop | `strings_{language}.properties` + `Str` enum keys | Settings window → language row → dropdown | Locale `StateFlow` → recomposition, tray menu rebuilt |
| Core | `CoreMessage` keys | — | — |

### Windows desktop design notes

- **The resource format is `.properties` + a `Str` enum.** Many of the sentences the tray app says are built outside composition —
  `TrayIcon.displayMessage` balloons, the sign-in redirect page Ktor serves, `Recents.stateLabel`. A plain table that can be read immediately from any thread is the only shape that fits. It is read directly as UTF-8
  (`Properties.load(InputStream)` is ISO-8859-1).
- **Type-safe keys:** the `Str` enum is the key list, and a property key is the enum name lowercased with dots
  (`STATUS_WAITING` → `status.waiting`). A string that is not in the table does not compile in the first place, and `StringTableTest` cross-checks the en and ko
  tables against the enum.
- **Argument format:** positional arguments of `String.format(locale, …)` (`%1$s`, `%1$d`) — the same notation as the Android side, so translations
  carry over as is and a translation can change the order.
- **Nesting · verbatim:** `UiMessage` has two cases, `Res(key, args)` / `Text(verbatim)`, and an argument can itself be a `UiMessage`.
  They are resolved together at draw time, so changing the language redraws the whole thing.
- **Switching:** `Localization` holds a single `StateFlow<Strings>`, and composition reads it with `collectAsState()` and passes it down as a
  parameter. Outside composition, code reads `localization.current` on the spot. The tray menu is a pure list built by
  `trayMenu()`, and `Main.kt` only carries it over to AWT items.
- **Storage:** a single `language` key in the `app/recly/windows` node of `java.util.prefs`.

---

## 8. Transcription (formerly docs/08)

`transcribe` (STT + speaker diarization) is the step that goes into the fixed plan when the recording processing settings choose an external API as the transcription method (§5
"Fixed processing settings"; when local, it is `local.transcribe`). It runs where the other steps run, on **the device that runs the
job** (phone · Mac · Windows), and there is no server. The device calls the STT API directly with the user's key and writes the result to the Drive recording folder.

### Principles

- **Serverless** — every call goes device → an API on the user's account (Drive, STT). No intermediate relay, no callback URL. So STT
  providers are used only through a **pollable asynchronous API or a synchronous API** (callback-only modes are not used).
- **BYO key** — the key is a `secretRef` in the existing secret store (§5). If it is missing, `MISSING_SECRET`.
- **Drive is the bus** — result files are placed in the recording folder `{folder}/{base}/` (for a recording that chose iCloud or a local folder, the same folder
  there, §3 "Storage location"). Other devices, agents and the user only need to
  look at those files. There is no separate device-to-device communication.
- **One track, one file** — one file, joined from the parts of one track (`mono` or `mix`) by remux, is uploaded. Per-part transcription
  is not used, because the speaker labels would differ from part to part. The one exception is a recording over the provider's declared
  limit: it goes as a few overlapping pieces of that track, whose labels are matched up again (§8 "Length · size limits").

### Step definition

#### `transcribe`

```json
{ "id": "stt", "type": "transcribe",
  "provider": "clova",
  "secretRef": "clova_key",
  "invokeUrl": "https://clovaspeech-gw.ncloud.com/external/v1/1234/abcd…",
  "language": "ko",
  "diarize": true,
  "speakers": { "min": 2, "max": 6 } }
```

| Field | Default | Meaning |
|---|---|---|
| `provider` | required | `assemblyai` \| `clova` \| `rtzr` \| `openai` \| `groq` \| `together` \| `mistral` \| `elevenlabs` \| `deepgram` \| `azure` \| `daglo` \| `speechmatics` \| `rev` \| `gladia`. A value the client does not know is a validation error (`UnknownProvider`) |
| `secretRef` | required | The provider key. See the provider table for the value format |
| `invokeUrl` | — | Its meaning differs per provider (`WorkflowParser.invokeUrlUse`). **Required**: `clova` (per-app invoke URL) · `azure` (resource endpoint). **Optional**: `openai` · `groq` · `together` · `mistral` · `speechmatics` — empty means the provider's default endpoint; a value takes its place (self-hosting · region). **Others**: a value is a validation error. A trailing `/` is trimmed. The required providers have a template (`WorkflowParser.invokeUrlTemplate`: `clova` → `https://clovaspeech-gw.ncloud.com/external/v1/{appId}/{invokeKey}`, `azure` → `https://{resourceName}.cognitiveservices.azure.com`) that the settings screen fills into an empty field, and a URL with a `{…}` left in it is a validation error (`InvokeUrlPlaceholder`) |
| `language` | `ko` | `ko` \| `en` \| `ko-en` \| `auto`. A value the provider cannot accept is mapped by the adapter to the closest value |
| `diarize` | `true` | Whether to request speaker diarization |
| `speakers.min` / `speakers.max` | 1 / 10 | Speaker count hint. If the meta `context.participants` is present, it **overrides** them with `min = max = participants` (information from the time of recording is more accurate than the workflow default). The upper bound is 10 people, so `6+` means the whole range above it |
| `vocabulary` | `[]` | The words and names of the processing settings (§5 "Fixed processing settings"), frozen with the plan. What reaches the provider is §8 "Vocabulary" |
| `model` | provider default | Provider-specific model name. A free string; the provider does the validation. `clova` · `assemblyai` · `azure` · `rev`, which have a fixed model or no model to choose, do not read this value (`SttProviders.acceptsModel`), so the fixed processing plan does not send it and the settings screen hides the input field. When the provider is changed on the settings screen, the model and `invokeUrl` are filled with the values remembered for that provider (empty if there are none; placeholder text for the address format of a required provider) — so that another provider's name or address does not carry over (§5 `providerDetails`) |

Input track: `mono` if the recording's `tracks` has `mono`, otherwise `mix`. If neither exists, the step is
`FAILED(NO_INPUT_TRACK)` (non-retryable).

Precondition: `drive.upload` must come **before** this step (`TranscribeNeedsUpload`) — because the folder the result files go into is that
step's output. A re-transcription uploads nothing, so its `transcript.publish` names the recording's folder itself (`folderId`, §10
"Re-transcription").

Output: `{ transcript: { jsonFileId, txtFileId, language, speakerCount, durationSec, provider, model }, files: [ … ] }`
— `files[]` is the `name/bytes/sha256/drive{fileId,webViewLink}` of the result files (json · txt) (the shape the webhook payload
read; webhooks were retired on 2026-09-24).

### Providers

The list for a new external transcription setting, and its default choice, follow the order **ElevenLabs → CLOVA → AssemblyAI → RTZR → OpenAI → Groq →
Together → Mistral → Deepgram → Azure → Daglo → Speechmatics → Rev → Gladia**. A saved provider is not changed.
iPhone (App Store) shows only the eight in §15 "iPhone providers", in the same order (2026-09-29).

The transcription languages are the 20 choices `ko`, `en`, `ja`, `zh-cn`, `zh-tw`, `es`, `fr`, `de`, `pt`, `ar`, `hi`, `ru`, `it`, `id`, `tr`,
`vi`, `th`, `nl`, `pl`, `uk`, plus the existing `ko-en` · `auto`. The initial language of a new setting is decided from the device language.
Only the choices the provider and model support are shown. CLOVA keeps Korean · English · mixed · Japanese · Simplified/Traditional Chinese, and Daglo keeps the verified
Korean · English · mixed. Mistral is limited to 13 languages, RTZR sommers to Korean · Japanese, and English-only Groq models and special Deepgram models to English.
Apple local queries `SpeechTranscriber.supportedLocale(equivalentTo:)` on the actual device, and whether the model is installed is shown separately.
If an API accepts only ISO language codes, the two Chinese choices are sent as `zh`, and as `cmn` for Speechmatics · Rev. The Chinese script is not force-converted.
The rationale and implementation scope follow the [global language settings record](research/2026-09-24-global-language-settings.md).

| provider | Auth (`secretRef` value format) | Submit | Polling | Diarization · hints | Language mapping | Default model |
|---|---|---|---|---|---|---|
| `elevenlabs` (Scribe) | Header `xi-api-key`; value = key | `POST https://api.elevenlabs.io/v1/speech-to-text` multipart(`file`, `model_id`, `language_code`, `diarize`, `num_speakers`, `timestamps_granularity=word`, `tag_audio_events=false`), synchronous | None (synchronous) | `diarize`, `num_speakers` (only when a single value is known) | `ko`→`ko`, `en`→`en`, `ko-en`→`ko`, `auto`→omitted | `scribe_v2` |
| `clova` (Naver CLOVA Speech long-form) | Header `X-CLOVASPEECH-API-KEY`; value = key string. `invokeUrl` is a step field | `POST {invokeUrl}/recognizer/upload` multipart(`media`, `params` JSON), `completion: "sync"` (≤2 h; the result is the response body) | None (synchronous). HTTP timeout 15 minutes | `diarization.enable`, `speakerCountMin/Max` (≤10) | `ko`→`ko-KR`, `en`→`en-US`, `ko-en`→`enko`, `auto`→`ko-KR` | — |
| `assemblyai` | Header `authorization`; value = key | Default base URL `https://api.eu.assemblyai.com/v2` (EU region — excluded from training, §15 "Provider retention policies", 2026-09-29). `POST /v2/upload` (bytes) → `upload_url`; `POST /v2/transcript` `{audio_url, speech_models:["universal-3-5-pro","universal-2"], language_code, speaker_labels, speakers_expected?}` | `GET /v2/transcript/{id}` → `queued`/`processing`/`completed`/`error`. `Waiting(30s)` | `speaker_labels`, `speakers_expected` (when min=max) | `ko`→`ko`, `en`→`en`, `ko-en`→`ko`, `auto`→`language_detection: true` | `universal-3-5-pro` → `universal-2` (the documented default routing, 2026-09-25 — a language the first model cannot handle, such as Korean, falls through to the second model. The transcript file's `model` is the response's `speech_model_used`) |
| `rtzr` (Return Zero) | Value = `{clientId}:{clientSecret}`. `POST /v1/authenticate` → JWT (6 h), cached (step state) | `POST /v1/transcribe` multipart(`file`, `config` JSON) → `id` | `GET /v1/transcribe/{id}` → `transcribing`/`completed`/`failed`. `Waiting(30s)` | `use_diarization`, `diarization.spk_count` (passed only when min=max) | `sommers` supports only `ko`/`ja` → `ko`→`sommers`; `en` · `ko-en` · `auto` use `model_name: "whisper"` + `language: "en"`/`"multi"`/`"detect"` | `sommers` |
| `openai` | Header `Authorization: Bearer {key}` | `POST {base}/audio/transcriptions` multipart(`file`, `model`, `language`), synchronous (the response body is the result). base defaults to `https://api.openai.com/v1`, replaceable with `invokeUrl` | None (synchronous) | Decided by the model name — if the name contains `diarize`, `response_format=diarized_json` + `chunking_strategy=auto`; if it starts with `whisper`, `verbose_json` + `timestamp_granularities[]=segment`; otherwise `json`. No speaker count hint | `ko`→`ko`, `en`→`en`, `ko-en`→`ko`, `auto`→omitted (automatic detection) | `gpt-4o-transcribe-diarize` with `diarize`, otherwise `whisper-1` |
| `groq` | Header `Authorization: Bearer {key}` | `POST {base}/audio/transcriptions` multipart, synchronous. base defaults to `https://api.groq.com/openai/v1`, replaceable with `invokeUrl` | None (synchronous) | **None** — Groq has no speaker diarization, so `diarize` is ignored and speakers are `null`. `verbose_json` fixed | Same as above | `whisper-large-v3-turbo` |
| `together` | Header `Authorization: Bearer {key}` | `POST {base}/audio/transcriptions` multipart, synchronous. base defaults to `https://api.together.ai/v1`, replaceable with `invokeUrl` | None (synchronous) | `diarize=true` + `response_format=verbose_json` + `timestamp_granularities=segment`, plus `min_speakers`/`max_speakers` (range) | Same as above, but `auto`→`language=auto` (without `language` this API uses `en` — API reference, 2026-09-25) | `openai/whisper-large-v3` |
| `mistral` (Voxtral) | Header `Authorization: Bearer {key}` | `POST {base}/audio/transcriptions` multipart, synchronous. base defaults to `https://api.mistral.ai/v1`, replaceable with `invokeUrl` | None (synchronous) | `diarize=true` + `timestamp_granularities=segment`. No speaker count hint | Same as above | `voxtral-mini-latest` |
| `deepgram` | Header `Authorization: Token {key}` | `POST https://api.deepgram.com/v1/listen?…` query (`model`, `smart_format=true`, `punctuate=true`, `utterances=true`, model-improvement opt-out `mip_opt_out=true`), the body is the raw file bytes, synchronous | None (synchronous) | Sends only `diarize_model=latest` (sending the old `diarize` flag along with it is rejected). No speaker count hint | `ko`→`language=ko`, `en`→`language=en`, `ko-en`→`language=ko`, `auto`→`detect_language=true` | `nova-3` |
| `azure` (Fast transcription) | Header `Ocp-Apim-Subscription-Key`; value = key. `invokeUrl` is the resource endpoint (step field, **required**) | `POST {invokeUrl}/speechtotext/transcriptions:transcribe?api-version=2025-10-15` multipart(`audio`, `definition` JSON), synchronous | None (synchronous) | `diarization.enabled` + `maxSpeakers` (clamped to the 2..35 the API accepts). With `diarize: false`, `diarization` is left out entirely | `ko`→`["ko-KR"]`, `en`→`["en-US"]`, `ko-en`→`[]` (multiple locales make the whole file be processed as one language, so mixed speech is left to the multilingual model with no locale — recommended by the fast transcription guide, 2026-09-25), `auto`→`[]`. `profanityFilterMode: "None"` (the default `Masked` masks profanity) | — |
| `daglo` (Daglo) | Header `Authorization: Bearer {key}` | `POST https://apis.daglo.ai/stt/v1/async/transcripts` multipart(`file`, `sttConfig` JSON) → `rid` | `GET https://apis.daglo.ai/stt/v1/async/transcripts/{rid}` → `transcribed` (done) / `input_error` · `transcript_error` · `file_error` (terminal failure) / anything else is in progress | `speakerDiarization.enable`, `speakerCountHint` (when a single value is known and is 2 or more) | `ko`→`ko-KR`, `en`→`en-US`, `ko-en`→`mixed`, `auto`→`ko-KR` | `general` |
| `speechmatics` | Header `Authorization: Bearer {key}`. base defaults to `https://eu1.asr.api.speechmatics.com/v2`, replaceable with `invokeUrl` (e.g. a `us1` host) | `POST {base}/jobs` multipart(`data_file`, `config` JSON) → `id` | `GET {base}/jobs/{id}` → `running` (in progress) / `rejected` · `deleted` · `expired` (terminal failure, resubmit) / `done`. On `done`, `GET {base}/jobs/{id}/transcript?format=json-v2` in the same poll | `diarization: "speaker"` (otherwise `"none"`). No speaker count hint | `ko`→`ko`, `en`→`en`, `ko-en`→`ko`, `auto`→`auto` (language identification; the detected language is read from the tokens' `alternatives[].language`. The job config has `language_identification_config.low_confidence_action: "allow"` — the default rejects when it is not confident), `zh-tw`→`cmn` + `output_locale: "cmn-Hant"` (the default output is Simplified) | `enhanced` (`operating_point`) |
| `rev` (Rev AI) | Header `Authorization: Bearer {key}` | `POST https://api.rev.ai/speechtotext/v1/jobs` multipart(`media`, `options` JSON) → `id` | `GET …/jobs/{id}` → `in_progress`/`failed`/`transcribed`. On `transcribed`, `GET …/jobs/{id}/transcript` (`Accept: application/vnd.rev.transcript.v1.0+json`) in the same poll. **Result wait limit of 8 hours** (non-English jobs take up to 6 hours to process, so the default 2 hours is not enough) | `skip_diarization` (= the inverse of `diarize`). No speaker count hint | `ko`→`ko`, `en`→`en`, `ko-en`→`ko`, `auto`→`ko` (leaving the field out means English by default, not detection, so it is always sent) | — (`transcriber: "machine"`) |
| `gladia` | Header `x-gladia-key`; value = key | `POST https://api.gladia.io/v2/upload` multipart(`audio`) → `audio_url`; then `POST https://api.gladia.io/v2/pre-recorded` JSON → `id` | `GET https://api.gladia.io/v2/pre-recorded/{id}` → `queued` · `processing`/`error`/`done` | `diarization`, `diarization_config.number_of_speakers` (when a single value is known) or `min_speakers`/`max_speakers` | `ko`→`["ko"]`, `en`→`["en"]`, `ko-en`→`["ko","en"]` + `code_switching: true`, `auto`→`language_config` omitted | — (`model` is sent only when specified) |

The adapters live in the `transcribe/` package of `core/commonMain` as `interface SttProvider { submit(ctx, file): Submitted;
poll(ctx, ref): PollResult }`, and `TranscribeRunner` knows only remux → submit → poll → normalize →
Drive write, regardless of the provider.

The default model names are updated to each provider's current GA model. Since the user can
change `model`, **the core does not validate the name.**

**OpenAI's two defaults stop working on 2027-02-26.** OpenAI's deprecations page (announced 2026-08-26) shuts down `whisper-1`,
`gpt-4o-transcribe`, `gpt-4o-mini-transcribe` and `gpt-4o-transcribe-diarize` that day and names `gpt-transcribe` as the replacement.
`gpt-transcribe` answers only `json` and `text`: in a real call on 2026-11-05, `verbose_json`, `diarized_json`, `srt` and `vtt` were each
rejected with `400 unsupported_value`, and `stream=true` sent text deltas with no times. As a default it would turn a recording sent as
one file into a single segment with no speaker, so the defaults stay as they are (2026-11-05). In January 2027 we look again for an
OpenAI model that diarizes; without one, the last release before the shutdown makes `gpt-transcribe` the default and stops counting
`openai` as diarizing. A model the user set explicitly is not replaced (§5 "Fixed processing settings").

#### Length · size limits

A one-hour meeting is roughly 14 MB at 32 kbps AAC. Still, every provider has a cap, and going over it gets a 4xx rejection
(`UNSUPPORTED_AUDIO`, not retried).

**Only the limits a 32 kbps recording can realistically reach** are declared by the provider in `SttProvider.limits` (`SttLimits(maxBytes,
maxDurationSec)`). **Limits that vary by tier or plan are not declared** — we would then reject, or split, a recording that a higher plan would
take whole. Such limits, and the limits 32 kbps cannot reach, are still learned only from the provider's 4xx, as before. What the declared
limits decide (2026-10-27, `TranscribeChunks`):

- **Within them** — the track's parts in the meta, `bytes` and `durationSec` summed — the recording goes as one file, as it always has. The
  runner checks the joined file right before uploading and, if it is over after all, fails with `UNSUPPORTED_AUDIO` before sending any bytes
  (not retried). The detail states the actual value together with the limit, like `30 MB exceeds openai's 25 MB` — the shell shows it as is
  under the `UNSUPPORTED_AUDIO` sentence.
- **Over them**, it goes as **overlapping pieces of the same track**, planned from the meta's part list. A piece is consecutive whole parts
  within **90%** of every declared limit (the margin covers the joined file's container), and every piece after the first starts with
  **the last part of the one before** — a whole part, 5 minutes, of overlap — then new parts. The plan has the fewest pieces that fit, as
  even as they can be: `clova`'s 2 hours hold twenty-one parts, so 3 hours (36 parts) go as parts 1–18 and 18–36. Only when no plan can — one
  part alone, or two parts in a row, over 90% of a limit — does it fail with `UNSUPPORTED_AUDIO` before sending any bytes, the detail naming
  both; for a provider that took 25 minutes, `45m exceeds {provider}'s 25m; parts 1 and 2 together are 30m, over 90% of 25m`.
- The pieces go **one after another**, each joined, checked and submitted like a whole recording; a synchronous provider answers each in
  turn, an asynchronous one is polled piece by piece. `state_json` carries the plan, the piece in flight and its ref; a finished piece's
  result goes to `.chunk-{stepRunId}-{n}.json` in the local recording directory (it can run to megabytes, too much for a row every poll
  rewrites) before the state moves past it, and these files are deleted once the result files are written. So a process that dies never
  pays for a finished piece again and goes on polling the one in flight, and a timeout or a provider failure drops only that piece's ref
  ("Polling · status").
- **Putting them back together**: each piece's times move by the length of the parts before its first one, onto the joined file's axis,
  so normalization is the same as for one file. The **seam** lies inside the shared part, where the longest run of words both pieces heard
  — the same text lowercase and without punctuation, starting within 1 second of each other — is cut at the middle of its widest pause
  between consecutive words, the quietest moment both agree on. A run shorter than 3 words takes the earlier piece's widest pause in the
  middle half of the shared part instead; results without words take the middle of the part. The earlier piece keeps what starts before
  the seam and the later one what starts from it; a segment across the seam is split at its words (its text rebuilt from them), and one
  without words goes by its start. **Speakers**: inside the shared part, every pair of labels is scored by how long both speak at the same
  moment, and the largest scores of at least 3 seconds pair up one to one. A label left over — someone the shared part did not hear — is
  then matched **by voice** (2026-10-27) with the device's own speaker-embedding model (`CoreDeps.speakerEmbedder`; on Android and Windows
  the speaker diarization model of §15 "Android · Windows local transcription models", once downloaded; on the iPhone and Mac the bundled
  WeSpeaker embedding of §15 "Apple on-device speech model assets", each span run the way FluidAudio re-embeds one): for each such label
  and each label of the earlier pieces it could be, up to 60 seconds of its segments of 1.5 seconds or more — each trimmed 0.25 s at both
  ends and at most 10 s of it, taken evenly through its time, cut in two where one part file ends — are read from the recording's own part
  files, all asked for at once, and each label gets a centroid, the mean of its unit embeddings. The most similar pairs at the model's own
  cosine threshold or more (`SpeakerEmbedder.linkThreshold`: 0.6, `SpeakerTurns.LINK_THRESHOLD`, on Android and Windows; 0.8 on the iPhone
  and Mac, where different people of one real recording came to 0.77 and one person to 0.83 or more) join one to one, never with an
  earlier label another label of the same piece already took: two labels of one piece stay two people. A label still left over is someone
  new, under a label no one else has — unless the expected speaker count (§8 `speakers`, `context.participants`) is already reached, when
  it joins the label it shares the most with. Without the model, when embedding fails, or for a label without enough speech, the pieces
  pair by the shared part alone, as before — `transcribe.voices.unavailable` or `transcribe.voices.failed` at WARN; `transcribe.voices`
  gives the labels asked and answered. The embeddings exist in memory for the merge only. Labels stay empty where the provider gave none.
  Model and language come from the first piece, and `transcript.json` has no `jobRef` — no single job made it.
- With `language: auto`, the later pieces are **not** told the language the first one found: providers report it in their own forms (a
  locale, an ISO code, a name), and for `rtzr` the language also picks the model, which would change between pieces.

| provider | Limit | Checked before upload |
|---|---|---|
| `openai` | File 25 MB (roughly 1 hour 44 minutes at 32 kbps). `gpt-4o-transcribe-diarize` is reported to accept only up to about 25 minutes, separately from that (unofficial) | 25 MB is checked. The diarize model's 25 minutes is unofficial, so it is not checked |
| `groq` | Free tier file 25 MB | No — it varies by tier |
| `together` | Audio 4 hours (file 80 MB) | Only the 4 hours is checked. 80 MB cannot be reached at 32 kbps |
| `gladia` | Audio 135 minutes (standard plan. Enterprise is 4 hours 15 minutes) | No — it varies by plan |
| `clova` | Synchronous call 2 hours | Yes |
| `azure` | Fast transcription audio 5 hours | Yes |
| `daglo` | Audio 4 hours | Yes |
| `rtzr` | File 4 hours (2 GB) — file STT documentation, 2026-09-25 | Yes |

#### Vocabulary

2026-10-07. The list of §5 "Fixed processing settings" travels on the request each adapter already sends — no new endpoint — in the field
that provider documents, with that provider's caps, **verified against each API reference on 2026-10-07**. The rule is that a vocabulary
never costs a transcription: where the field is not documented for the model or the language, or a combination could fail a request that
works without it, nothing is sent (`Vocabulary.applies`; the settings read it through `SttProviders.supportsVocabulary`). Terms are kept in
the order entered; what a provider would refuse is dropped, never cut. Nothing is sent for an empty list.

| provider | Field | What is sent | Nothing is sent for |
|---|---|---|---|
| `assemblyai` | `keyterms_prompt`, JSON array | ≤ 200 terms (Universal-2's ceiling) of ≤ 6 words and ≤ 50 characters | languages outside Universal-3.5 Pro's set — `ko`, `ru`, `id`, `th`, `pl`, `uk` — and `ko-en`, `auto`: they run on Universal-2, where the effect is not documented. Never `word_boost` or `prompt` |
| `deepgram` | `keyterm` (Nova-3) or `keywords` (Nova-2, Nova, Enhanced, Base), one repeated query parameter per term | `keyterm`: terms up to an estimated 400 tokens — over 500 fails the whole request; `keywords`: single words, ≤ 100, no intensifier. Never both | `auto` (`detect_language` with keyterms is not documented); other models |
| `openai` | `prompt` | the terms joined with ", " up to an estimated 200 tokens (Whisper reads 224) — `whisper-1`, `gpt-4o-transcribe`, `gpt-4o-mini-transcribe` | `gpt-4o-transcribe-diarize`, the plan's default when it diarizes: it takes no prompt |
| `groq` · `together` | `prompt` | the same | a model that is not Whisper |
| `mistral` | `context_bias`, one repeated multipart field per term | ≤ 100; spaces become `_` and commas go (item pattern `^[^,\s]+$`) | any language but `en` (context biasing is "experimental" elsewhere). Its combination with `timestamp_granularities` is undocumented, like the `language` one Recly already sends |
| `elevenlabs` | `keyterms`, one repeated multipart field per term | ≤ 100 (more adds a 20-second minimum bill), under 50 characters, ≤ 5 words, none of `<>{}[]\` | a model that is not `scribe_v2` |
| `clova` | `params.boostings` | one entry `{"words": "a, b, …"}` — the reference's own example — commas taken out of the terms, one-character terms left out (one syllable is not boosted) | `ko-en` (`enko` is not named) and the languages keyword boosting does not cover ("Korean and English only") |
| `rtzr` | `config.keywords` | ≤ 500 of ≤ 20 characters: complete Hangul syllables only on `sommers`, Hangul · Latin · digits on `whisper` | anything but Korean audio |
| `azure` | `definition.phraseList.phrases` | ≤ 2,000 | `ko-en` and `auto` — no locale, the multilingual model, where a phrase list is not documented |
| `daglo` | `sttConfig.keywordBoost {enable, keywords}` | every term; the boost level is left at its default | anything but `ko-KR` (Korean, and `auto`, which this adapter sends as Korean) — add-on features are Korean only |
| `speechmatics` | `transcription_config.additional_vocab [{content}]` | ≤ 1,000 of ≤ 6 words, no `sounds_like`; `auto` included | an `operating_point` other than `enhanced` / `standard` |
| `rev` | `options.custom_vocabularies [{phrases}]` | ≤ 500 without digits, ≤ 12 words, no word over 34 characters, Basic Latin for English and Latin letters for `es` · `fr` · `de` · `pt` | any other language — a list Rev cannot use fails the whole job, and Korean is not documented |
| `gladia` | `custom_vocabulary: true` + `custom_vocabulary_config.vocabulary` | ≤ 500 plain strings (Gladia replaces close matches after transcribing; it is not biasing) | — |

Some providers bill the field as an add-on (pricing pages, 2026-10-07): AssemblyAI keyterms +$0.05 per hour, Deepgram keyterm prompting
$0.0013 per minute pay-as-you-go, ElevenLabs keyterms a surcharge on the transcription. On the device, the Android and Windows Qwen3-ASR
engine may hand the list to sherpa-onnx as its `hotwords` stream option (shell work, `LocalEngineInfo.supportsVocabulary`); Apple
`SpeechTranscriber` has no vocabulary input. Sources: each provider's API reference, feature guide and pricing page, checked on 2026-10-07.

### Audio preparation (remux)

`CoreDeps.audio.concat(parts: List<File>, out: File)` — the shell implements it. It joins the parts of the same track in part-number order
**losslessly** (segment boundaries are lossless, so the AAC frames are copied as is. No re-encoding).

| Platform | Implementation |
|---|---|
| Android | `MediaExtractor` + `MediaMuxer` (AAC track copy, pts continued across parts) |
| Apple | `AVAssetReader` → `AVAssetWriter` (`outputSettings: nil`, passthrough). `AVMutableComposition` + `AVAssetExportSession(presetPassthrough)` fails with `AVErrorOperationNotSupportedForAsset` because each part has a different format description |
| Windows / JVM desktop | Bundled ffmpeg (ADR-019) `-f concat -safe 0 -c copy`. ffmpeg exits 0 with truncated output even when a part is missing, so the existence of the parts is checked first in Kotlin |

Encoder padding (each part has frames ~0.18 s longer than its presented duration) is trimmed by keeping only the frames of which at least half falls within the presented duration
— otherwise the timestamps of the later parts shift further with every part. `gaps` (meta) is ignored — the timeline of the joined file is
"the time where there is audio", and the result timestamps are mapped back to the recording timeline with `parts[].startOffsetSec`
(`start/end` in `transcript.json` are relative to the recording). The output is a temporary file and is deleted when the step ends (unrelated to the part
retention rules).

### Polling · status

The result of `StepRunner.run` includes **`StepOutcome.Waiting(retryAfterSec, state)`** (§10).

- `Waiting` does **not consume** `attempts`. The Job goes to `WAITING(next_run_at = now + retryAfterSec)`, the step stays
  `PENDING`, and `state` (submission ref · token · submission time) is saved. So **while transcription is in progress there is no budget notion of "when"
  to retry** — there is only the next polling time.
- If the time since submission exceeds **the result wait limit the provider declared** (`SttProvider.resultTimeout`, default 2 hours; only `rev` has 8 hours —
  non-English jobs take up to 6 hours to process, so giving up at 2 hours would abandon a live job and pay for the same audio
  again) or the provider returns a **terminal failure state** (`failed`/`error`), the runner **clears the state** and then
  throws `FAILED(RESULT_TIMEOUT | PROVIDER_ERROR)` (retryable) — the Executor
  does not clear state on failure, so it has to be cleared for **the retry to submit anew**. Transient errors during polling (network · 5xx · 429) keep the state
  and keep polling the same ref.
- The shell's scheduler adapter wakes up again at `next_run_at` (Android WorkManager `OneTimeWorkRequest` delay, iOS
  `BGProcessingTaskRequest.earliestBeginDate`, desktop timer). iOS does not guarantee the exact time, so `runDueJobs` is also called when the app
  enters the foreground.
- A synchronous provider (`clova sync`) that receives cooperative cancellation while waiting for the HTTP response drops the request and, instead of `Waiting`,
  **resubmits** (there is no result ref). Synchronous calls are harmless on desktop but can exceed the execution time budget in the mobile background
  — the recommended default provider on mobile is `assemblyai`/`rtzr` (asynchronous).

### Errors

| reason | Retry | Condition |
|---|---|---|
| `MISSING_SECRET` | No | This device has no key with that name |
| `AUTH_REJECTED` | No | 401/403. The UI shows **"Check the key"** + a way into the settings |
| `QUOTA` | Yes (No when the balance or usage limit is exhausted) | 429 (`Retry-After` first), 402. When the provider says the balance or usage limit has run out (Rev `insufficient_balance` · `invoicing_limit_exceeded`, RTZR 429 `A0001`), a retry gets the same answer, so it stops — the notice says "check its limits and billing" (2026-09-25) |
| `PROVIDER_ERROR` | Yes | 5xx, network, timeout, Deepgram 422 (upload interrupted · delayed), provider `failed`/`error` status (message preserved) |
| `UNSUPPORTED_AUDIO` | No | File rejected with a 4xx, a limit exceeded before submission (declared by the provider, the limit in the detail), or a job the provider says failed because of the audio (Gladia `error_code` 4xx, Rev `invalid_media` · `empty_media` · `duration_*`, CLOVA `ERROR_AUDIO_*`) — sending the same file again gets the same answer, so it is not resubmitted (2026-09-25) |
| `NO_INPUT_TRACK` | No | No input track |
| `RESULT_TIMEOUT` | Yes | The provider's result wait limit exceeded after submission (default 2 hours, `rev` 8 hours) |

The reason is written to `step_run.last_error` as a **`CoreMessage` code** (§7 rule 5). Six of them are `NAME|what the provider said` —
the shell renders `NAME` as a sentence in its own language and shows the part after `|` untranslated, as is, under the sentence. Only `MISSING_SECRET` takes an argument
(`MISSING_SECRET:{secretRef}`). For `MISSING_SECRET` · `AUTH_REJECTED`, `StepReport.needsKey` turns on the "Check the key"
action. **The key is fixed in the recording processing settings, so it goes to that screen.**

### Result files

They are written to the recording folder `{folder}/{base}/` under the following names. A copy under the same names is also kept in the local recording directory (for the app's detail
screen; kept regardless of the part deletion rules).

| File | Contents |
|---|---|
| `{base}.transcript.json` | The schema below. The canonical copy for machines |
| `{base}.transcript.txt` | For people and agents. One line = `[HH:MM:SS] S1: text` — or `[HH:MM:SS] Minsu: text` once the user named that speaker (2026-10-07, §8 "Editing"); a segment without a speaker has no label. A line break when the speaker changes or a segment passes 60 seconds. Within a line, segments are joined by a space — by nothing where both sides of the join are Han, Kana or full-width punctuation, as Japanese and Chinese are written; the space stays for Hangul, Thai and Latin and at a mixed join such as Han next to Latin or digits (2026-11-05, `WritingSystem.separator`; files written before stay as they are until the transcript is written again; the reader's paragraphs and the list's first words join the same way, §9 "Transcript reader") |
| `{base}.transcript.md` | **Local folder only** (§3 "Storage location"), for notes apps such as Obsidian that open only Markdown (2026-10-03). Front matter `title` (only when there is one; a JSON string, which YAML reads as a double-quoted scalar) · `recordingId` · `startedAt`, then the lines of `.txt`, each its own paragraph. A rename and an edit rewrite it |

Drive writes follow the same idempotency rule as `drive.upload` (same name + same md5 is skipped; otherwise it is **overwritten** — after a rerun the latest
result is canonical).

**What a version is** (2026-10-07). On Drive the `.json` and `.txt` files carry `appProperties.reclyTranscript` — `transcribed` when a
transcription wrote them (the first one or a re-transcription), `edited` when the user's edit did — set with the content in the same
request: a new file in the `files.create` multipart upload, an existing one with the multipart form of `files.update` on the upload URI
(`PATCH …/upload/drive/v3/files/{id}?uploadType=multipart`, the metadata part `{"appProperties": …}` first and no `parents`, which an
update cannot set; Drive "Upload file data" and `files.update`, checked 2026-10-07). A watcher such as recly-events can so tell a new
transcript from a correction. The recording's folder carries `appProperties.transcriptAt`, the version of the newest transcript in it — its
`editedAt`, else its `createdAt` — written after every publication and pushed edit. It is not advisory: without it the other devices keep
the copy they have, so a publication whose stamp fails fails its step like a file write (the retry skips the files already there by md5
and stamps again), and an edit whose stamp fails stays pending; an iCloud folder keeps it in `{base}.folder.json`, a local folder keeps
nothing. Each pull compares it with
the copy on this device and reads `.transcript.json` again when the folder's is newer — another device edited or transcribed it again —
and reads it once for another device's recording that has never been read here, so a search finds it; at most 10 files a pass, none while
an edit of this device's is still on its way out or the other device is still transcribing, and never over a newer copy here
(`RemoteRecordings.refreshTranscripts`). A version counts as read only once it is written here — a download or a file that fails is
tried again by a later pass, and so is a folder whose stamp names a transcript that is not in it yet; a folder with neither is looked in
once.

`transcript.json` schema: `spec/transcript.schema.json`.

```json
{
  "schema": 1,
  "recordingId": "01J9ABCDEF0123456789ABCDEF",
  "track": "mono",
  "language": "ko",
  "provider": { "name": "rtzr", "model": "sommers", "jobRef": "…" },
  "createdAt": "2026-08-29T03:10:00.000Z",
  "durationSec": 3612.4,
  "speakers": [ { "id": "S1", "name": null }, { "id": "S2", "name": null } ],
  "segments": [
    { "start": 0.0, "end": 3.2, "speaker": "S1", "text": "시작하겠습니다.",
      "words": [ { "start": 0.0, "end": 0.6, "text": "시작하겠습니다." } ] }
  ]
}
```

- Speaker ids are normalized from the provider labels to `S1, S2, …` in order of appearance — an on-device engine's labels too (2026-10-07,
  §5 "Fixed processing settings"). `name` is `null` until the user names the speaker (§8 "Editing").
- `words` is included when the provider gives it and omitted otherwise. `start/end` are seconds (decimal), on the **recording timeline**.
- **A segment with word timings runs no longer than 30 seconds** (2026-12-28, `LongSegments`). Some providers return a whole speaker
  turn as one segment — ElevenLabs' word stream is cut only where the speaker changes or two seconds pass in silence, Speechmatics' and
  Rev AI's only where the speaker changes — so a speaker who does not pause was one segment however long they talked, and the reader's
  paragraphs (§9 "Transcript reader": a minute, 1 200 characters) and the 60-second lines of `.transcript.txt` could not bound it: both
  break only between segments. The core cuts such a segment when it writes the transcript, whichever provider or on-device engine it
  came from. Each piece ends after the last word that ends a sentence and still fits the 30 seconds (`.` `?` `!` `…` `。` `？` `！` `؟`
  `।` `۔`, closing quotes and brackets after it aside), or after the last word that fits when no sentence ends there. The pieces keep
  the speaker, share out the words, and take their text from the segment's own text, punctuation and spacing as the provider wrote
  them. A segment without word timings, one whose words are not in its text in order or do not run forward in time, and a single word
  longer than 30 seconds stay as they are. Transcripts written before stay as they are until the recording is transcribed again.
- With `diarize: false`, `speakers` is the single `[{"id":"S1"}]`, and every segment is `S1`.
- `me: true` marks the person who made the recording, on a desktop recording (§8 "Me and others"); it is absent for everyone else.
- `editedAt` is there once the user has edited the transcript (§8 "Editing").

### Editing

2026-10-07. `ReclyCore.editTranscript(recordingId, edit): EditResult` changes the transcript the detail screen shows, for this device's
recordings and other devices' alike. `TranscriptEdit` is one of four concrete classes:

| Edit | Effect |
|---|---|
| `SetText(segmentIndex, text)` | The segment's words, trimmed. Its `words` (timings) are dropped — they no longer match |
| `SetSpeaker(segmentIndex, speakerId)` | Who says it: an id the transcript has, or with `speakerId` null a new speaker `S{n+1}` after the highest id there is. On a transcript nobody was identified in (`speakerIdentification: unavailable`) the first speaker given is given to **every** segment and the transcript becomes `identified` — the schema allows no mix of named and unnamed segments — and the editor then splits the others off |
| `RenameSpeaker(speakerId, name)` | What the speaker is called, at most 100 characters; null or blank clears it, and the id shows again |
| `Batch(edits)` | The edits in order, all or nothing, so the editor saves once |

- An edit stamps `editedAt`; a speaker no segment uses any more leaves the list; an edit that changes nothing writes nothing.
- It is refused with `EditResult.Busy` while a job of the recording is queued, running or waiting, or the on-device engine is working on it:
  that transcription would write over the edit. A job that has settled — done or failed — does not block it. `Invalid(reason)` is an edit
  that names a segment or speaker the transcript does not have; `NoTranscript` is a recording with none.
- Saved here at once — `.transcript.json`, `.txt`, and the `.md` of a local folder — and `observeResults` emits it without touching the
  player. The folder's copies follow, marked `edited`, with the folder's `transcriptAt`: right away when they can, otherwise with the next
  pull (`transcript/pending/{recordingId}` in `kv`, cleared only by the write it stands for).
- Edits run one at a time, from reading the transcript to marking it pending, under the lock a pull's refresh takes to write a transcript
  it read from the folder (`RemoteRecordings.transcriptWrite`): two quick edits apply in order, the second on the first, and a refresh that
  read the folder before an edit writes nothing while the edit is pending or the copy here is at least as new.
- A publication that failed and is retried after an edit publishes the edited copy — the edit is of that very result (same `createdAt`). A
  re-transcription replaces edits: the shells ask first, and the edited transcript stays in this device's versions (§8 "Versions").

### Versions

2026-11-04 (user decision). Every transcript a recording has on this device is kept as a version, so any change — a manual edit, a
change asked for in Ask, a transcription again — can be undone. `ReclyCore.transcriptVersions(recordingId)` lists them, newest first — the one shown
first, `current` — as `TranscriptVersion(id, kind, at, current)`; `restoreTranscript(recordingId, versionId): EditResult` brings one back.

- **What keeps a version.** Every writer of `{base}.transcript.json` keeps the transcript it writes, under the lock they all take, right
  before it writes — after the copy it replaces, when that one was not kept yet (written before versions existed, or downloaded from the
  folder when opened): `TRANSCRIBED` (a transcription — the first or one again — on either path; the names a publication fills in replace
  that version rather than adding one), `EDITED` (an edit, a speaker renamed or names filled in from the detail), `CORRECTED` (a change asked
  for in Ask, §8 "Ask"), `RESTORED`, and `RECEIVED` (another device's change read from the folder at a pull). `at` is the version's `editedAt`,
  else its `createdAt`. A write of the transcript already kept last keeps nothing new.
- **Only this device's** (2026-11-04, user decision). `versions/` in the recording's directory: `index.json` and one file per version,
  the transcript as it was. The newest 20 are kept (`TranscriptVersions.MAX`), the one shown included. Nothing of it goes to the
  recording's folder, so another device lists the versions it had itself; it goes with the recording when that is deleted.
- **Restore** saves the version as the transcript with `editedAt` now — an edit, so the folder's copy and the other devices follow — and
  keeps it as a `RESTORED` version, so a restore is undone the same way. Refused like an edit (`Busy`) while a transcription of the
  recording has not settled; `Invalid` for a version this device does not keep; bringing back what is shown changes nothing. Notes are
  not made again.
- **Logs**: `rec.transcript.restored` (recordingId), and `rec.transcript.edited` with `kind` `restored`.

### Exports

2026-10-07. `ReclyCore.exportFile(recordingId, format): String?` writes one file for a share sheet and returns its path, or null when there
is nothing in that format. `ExportFormat` is `TXT` (the `.txt` lines), `MD` (the `.md` above and — 2026-10-28 —
the recording's notes as their own section (`notes.markdown`, §8 "Organizing") before a `## Transcript` one; the `.md` in a local folder
is written without them), `NOTES` (the notes as text, `notes.text`, `… .notes.txt`), `SRT` and `VTT` —
one cue per segment, the speaker's name or id in front when speakers were identified; a segment longer than 7 seconds or its writing
system's cue length is cut between its words where it has word timings and stays one cue where it does not — and `AUDIO`, the playback track (`mix`, else
`mono`) joined into one `.m4a` by the shell's lossless `AudioTools.concat`, after any part the retention sweep took is fetched back. The
file is named for people — `2026-08-26 Weekly meeting.srt`, the date in the recording's own time zone and without what file systems
refuse, the title cut to 100 characters and to what fits in a 255-byte UTF-8 name, never inside a character, or the recording's `{base}`
when it has no title — in a directory of its own under `{dataDir}/exports/`. Exports are a cache: the
first export of a process removes every earlier one, each later one those older than an hour.

**Cue length** (2026-11-05, `WritingSystem.cueLimit`). A cue is measured in half-width units — a Hangul, Han or Kana character or
full-width punctuation counts 2, anything else 1 — against two lines of the Netflix Timed Text Style Guides (partnerhelp.netflixstudios.com,
read 2026-11-05): Japanese 13 full-width characters a line (article 215767517, change log 2025-12-19), Korean 16 (216001127,
2025-07-07), Simplified Chinese 16 (215986007, 2025-07-04) and Traditional Chinese 16 (215994807, 2025-12-19), at most two lines each —
52 units for Japanese, 64 for Korean and Chinese. The Korean and Japanese guides count a half-width character, space or punctuation mark
as half a character; the Chinese guides do not say, and Recly counts it half there too. Everything else keeps 84 characters, two lines
of the English (USA) guide's 42 (217350977, 2025-12-19). A segment is measured as East Asian when its Hangul, Han and Kana letters are
at least as many as its other letters, and as Japanese when Kana is among them — a Korean line with an English word is Korean, an
English line with a Japanese place name English. The speaker's name in front is not counted.

### Meta hint `context.participants`

§3. Integer, optional. Where it is filled in:

- Desktop · phone: the participant count is chosen in the title dialog after stopping (2·3·4·5·6+·Unknown), only while transcription is on —
  it is the speaker-count hint and nothing else (2026-10-10). The default "Unknown" = omitted.
- Watch: none (the phone receives the transfer and enqueues it right away). The processing plan's `speakers` default applies.

### Webhooks

> **Retired (2026-09-24)**: there are no webhooks (§4). The shape of the result file entries (`track: "transcript"`) remains in the step output `files[]`.

The result files are added to the `files[]` of §4: `track: "transcript"` (two entries, json · txt). Only when the preceding `transcribe` step
succeeded.

### AI requests

2026-10-09 (ADR-001, revised); 2026-10-28 (user decision: Summarize folded into Organizing). Every request Recly makes of the user's
ChatGPT plan — a recording's notes (§8 "Organizing"), a question about it (§8 "Ask") and its title and speaker names (§8 "Titles and
speaker names") — goes through `POST https://api.openai.com/v1/responses` (`store: false`, `stream: true`; `Summaries.complete`), with
the model chosen in Settings → ChatGPT, OpenAI's first listed model by default (§15 §10). The model list leaves out `gpt-6-sol`,
`gpt-5.6-sol` and `gpt-5.6-luna` (`ChatGptAccount.HIDDEN_MODELS`, 2026-10-09, user decision), and `gpt-5.6-terra` since `gpt-6.1-terra`
came (2026-10-29, user decision). Only text goes: audio never does, since the
plan's API takes neither audio nor transcription, which is why transcription stays the processing plan's (§8 "Providers").

- **Language.** Notes and answers are written in one language named in English with its tag (`Korean (ko)`) (`SummaryLanguage`,
  2026-10-09): the transcript's spoken language when it is one; for a mix (`ko-en`) the app's language when it is part of the mix, else the
  mix's first; for automatic detection the app's language, with its script or region (`zh-Hans`, `pt-BR`) — any of the 23 app languages
  (§7) and the transcription languages; an unknown tag falls back to English. "The app's language" is the one it shows now: a shell passes a
  change with `summaries.setLocale(tag)`, so a new language needs no restart (2026-10-10) — on Android from wherever the language changes,
  the system's per-app language screen included (2026-10-11).
- **About you** (2026-10-10). `About you` in Settings → Summary, up to 300 characters, trimmed, tells the model what matters to the user;
  notes and questions send it. `SummaryPreferences(aboutMe)` is this device's, in `kv`
  (`summary/prefs/…`), like the model. `Me` in a transcript (§8 "Me and others") is named with the word for "me".
- **On request, or with consent.** OpenAI's terms ask for express consent before any background use. Ask and the detail's fills are on
  request; the background uses — §8 "Organizing" and §8 "Titles and speaker names" at every publication — are for a user who agreed to
  them, under the one consent §8 "Organizing" asks for (2026-10-29).
- **Citations.** `SummaryCitations.parse(text)` is the one reading of `[HH:MM:SS]` and `[MM:SS]` (minutes and seconds up to 59) in an
  answer, which the shells turn into taps that play from that time (§9 "AI view").
- **Errors** are `CoreMessage`s: `CHATGPT_SIGN_IN_REQUIRED` (no sign-in, or OpenAI ended it), `CHATGPT_USAGE_LIMIT`
  (`subscription_sharing_usage_limit_exceeded`, or a 429), `CHATGPT_PLAN_REQUIRED` (`subscription_sharing_user_not_eligible`, or a grant
  without `chatgpt.tokens.use.direct`), `TRANSFER_CONSENT_REQUIRED` (iPhone, before anything is sent) and `PROVIDER_ERROR` with OpenAI's
  code or admission `detail` as its detail. A stream that ends without `response.completed` is a failure, not a short answer.
- **Summaries, removed** (2026-10-28, user decision). More → `Summarize`, its formats (`General`, `One-on-one`, `Lecture`, `Interview`,
  `My format`), `Edit summary`, `summary.v1.json` and `{base}.summary.json` are gone: a recording's notes do what they did, in one shape
  the user adjusts (§8 "Organizing"). Summary files already written stay where they are and are not read. Since 2026-10-30 the UI calls
  the notes `Summary`, so `Summarize`, `Summarize again` and `Edit summary` are the notes' own items again (§8 "Organizing"); nothing of
  the removed feature came back.

### Organizing

Since 2026-10-30 the UI calls the notes `Summary` (Korean 요약) and the memo `Notes` (Korean 메모), after Notion's naming; this
document and the code keep "notes" and "memo".

2026-10-27 (user decision; ADR-001's third exception); 2026-10-28 (user decision: Summarize folded in — one shape, which the user
adjusts and edits, after Granola's templates and editable notes). A recording's **notes** — an overview, its key points, decisions,
to-dos and open questions, and the items of the user's own sections — are organized through the user's ChatGPT plan, part by part while
it is recorded and again from its transcript after Stop (`ReclyCore.notes`, `Notes`). Always on, with no switch and no setting to turn
it off, for a user signed in with ChatGPT (§15 §10) who agreed once; and on request, `Summarize again`. What the user edited or deleted
stays as they left it. For anyone not signed in nothing in this section happens. The requests are §8 "AI requests".

- **Consent.** OpenAI's Sign in with ChatGPT terms ask for express consent before background use of the plan. The sign-in shows it,
  and the shell calls `notes.consent()` when the user signs in under it; a user who did not agree there — `Not now`, which answers
  nothing (2026-11-30), or signed in before this existed — is asked at each recording start from the app's own screen — `Continue`
  (`consent()`) or `Not now` again — for as long as `notes.needsConsent()` (and
  `observeNeedsConsent()`) say so: signed in, or with a sign-in OpenAI ended, and not agreed. The answer is this device's, in `kv`
  (`notes/consent`), until the user signs out of ChatGPT: `chatGpt.signOut` clears it, so the next sign-in asks again. On iPhone the
  same action also allows the plan as a destination (`TransferTargets.chatGptSummary()`, §15 "iPhone providers"); without it nothing
  is sent. While that destination is not allowed yet, the same sheet also carries that permission's whole disclosure — who, the
  endpoint, what is sent, OpenAI's policy, the box "I turned off “Improve the model for everyone” in ChatGPT." and where to withdraw it
  — and `Continue` waits for the box; no second dialog.
- **Items.** `decision` (something the people settled), `todo` (something someone will do — a spoken commitment is a to-do with an
  owner), `question` (raised and not answered), `point` (a key point: something else worth remembering — a fact, a figure, an idea, a
  conclusion; after Stop only) and `section` (an item of one of the user's own sections, with that section's id). Each has its text, in
  the notes' language (§8 "AI requests" — `SummaryLanguage`),
  an owner for a to-do — the transcript's speaker label, never a name — a deadline only when one was said, and its evidence: the time
  of the line it is on (`[HH:MM:SS]`, read back as seconds) and a quote copied from that line verbatim. After Stop an item no single line
  can carry — it runs through the whole conversation, or only the memo says it — has neither, and so no time (2026-11-06, user decision); one
  said over a few lines in a row takes the line that says the most of it, an item that gives only one of the two is dropped, and running notes always have both. The time is never in the text
  (2026-11-04): the shells show it beside the item, so the request asks for none and a time copied in anyway is dropped (`NoteText.withoutTimes`). Only the owner carries a label
  (2026-10-28): the requests that write words ask for no speaker label in them — an item's text, a summary, the overview — and for a
  person only as the transcript names them or their role, since a label left in the text stays after the user names that speaker,
  beside the owner's name.
- **Settings** (Settings → Summary; `notes.preferences()`, `setPreferences`, `observePreferences`). `NotesPreferences(instructions,
  sections)`, this device's, in `kv` (`notes/prefs/instructions`, `notes/prefs/builtIns`, `notes/prefs/sections`). `Summary instructions`,
  up to 1,000 characters, trimmed: the user's own words on how to write the notes ("to-dos grouped by owner", "keep technical terms in
  English"), which every request follows where they do not change the answer's format, the kinds or the evidence rules. `Sections`
  (2026-10-29, the user's decision: the user sees every section the notes are made of, and edits them all): one list (`NoteSection(id,
  name, description, kind)`) — the built-in groups first, in their order `Decisions` · `To-dos` · `Key points` · `Questions`, then up to
  three sections of the user's own. Each has a name (up to 40 characters, one line) and what goes in it (up to 200).
  - A built-in group's id is its kind (`point`, `decision`, `todo`, `question`). An empty name or description is its own: the app's
    words, in the app's language (the `Key points` heading; `Facts, numbers, ideas and conclusions worth remembering.`, `What was agreed or decided.`,
    `Who will do what, and by when.`, `Questions still without an answer.`), and the fixed meaning in the request. The user may rename it, describe it anew — the request then asks for it in their
    words — or remove it, and it is no longer asked for: an answer that gives one anyway is not kept. Whatever its words, a group keeps
    its rules: a to-do's owner and due date, a decision as it stands at the end, a question only while unanswered, key points after Stop
    only and apart from the other groups. Nothing is stored for the groups as they come; the user's way is kept in `notes/prefs/builtIns`,
    each group once, in its place. With every group removed and no section of the user's own, nothing is asked while recording — no part
    is transcribed for notes — and after Stop each conversation is asked for its summary alone, which the overview is made of.
  - A section of the user's own without a name is dropped, and a new one gets an id. Each is asked for as a kind of its own
    (`section1`…) and listed like the built-in groups, with evidence; an item that fits a user's section goes there.
  - The sections a recording's notes were made with are kept in its notes file — a built-in group with the name the user gave it — so
    their headers read the same on every device and after Settings change; a recording keeps the sections it started with while it
    records, and `Summarize again` uses Settings as they are then.
- **Quote check.** An item is kept only when its quote, normalized (case and full-width Latin folded, everything but letters and
  digits dropped), matches at least 0.8 (difflib's partial ratio) the transcript's text whose words overlap ±10 s of its time —
  running on past the window by as many words as the quote has; a segment without word timings counts whole. The rule is the
  long-recording evaluation's `quote_check` (`scripts/long-recording-eval`), ported as it was measured. An item that fails it is
  dropped, and is not kept as an item with no evidence. An item with no evidence has no quote to check, so nothing holds it to the recording.
- **What is sent.** The transcript's lines, `[00:12:03] S1: …` — the speaker's label, never a name the user gave — at most about
  20 seconds each (a longer segment with word timings is split, as in the evaluation). Phone numbers, e-mail addresses and runs of
  eight digits or more become `[phone#1]`, `[email#1]` and `[number#1]` — the same value the same placeholder within a request — and
  are put back into the answer on the device, before the quote check. With the lines: the user's instructions and About you (§8
  "AI requests"), and the recording's memo under its own heading, its numbers and addresses hidden the same way (§8 "Memo"; not in the
  request that finds where conversations change). No title, never audio.
- **While recording (provisional).** Each part of the transcription track (`mono`, else `mix`) — one every 5 minutes (ADR-006) — that
  the recorder files while a recording of this device is in progress (`RecordingRepository.addPart`) — and, on the phone, each part
  of a watch's recording that
  arrives while the watch still records (2026-10-27, §3 "Watch → phone transfer contract": filed and listed by its in-progress meta,
  `TransferReceiver.partReceived`), but not an import, and never on the watch itself — is transcribed **on its own** with the settings
  the recording froze when it started (§5; a watch's, when its first in-progress meta arrived):
  the external provider through the same adapter, submission and polls as the job (every 15 seconds, for at most 30 minutes), or
  the on-device engine, one run at a time with the job's own (`LocalTranscriptionService.transcribePart`) and without speaker
  separation. There is no overlap between parts and no linking of their speakers: each part's labels are its own. Its transcript is
  kept beside the recording (`.provisional-p001.json`). A part of fewer than 40 words stops there. Otherwise one request asks for
  that part's **new** items — key points wait for the final pass: the fixed instructions, the items already shown (`NOTES SO FAR`, a deleted item not among them), the end
  of the part before (`PREVIOUS PART`, at most 2,400 characters of its lines, for context) and this part's lines. The notes are
  append-only: an item shown is never changed or removed while recording, and a reversal is a new item; an item the model merely
  repeats — the same words, or the same moment in the same words — is not shown twice, and its time must lie in this part.
  Parts go one at a time, in the order filed. **No retries**: a part that cannot be transcribed, a provider error or a ChatGPT
  error is logged and the part left out; the final pass covers it.
- **After Stop (final).** The processing plan's last step, `notes.organize`, after `transcript.publish` (§5). With organizing off —
  not signed in, not agreed, or on iPhone the destination not allowed — it succeeds at once and sends nothing (output
  `{"notes":"skipped"}`; the offline pass may run it then, §5). Otherwise it reads the recording's transcript and splits it into
  **conversations**: mechanically at every silence of more than 10 minutes between speech segments; then a stretch longer than
  45 minutes is asked, in one request with its lines, where its conversations change (`{"boundaries": ["HH:MM:SS", …]}` — a change of
  the people, the place or the occasion, not of subject; a boundary within a minute of the stretch's ends or of the one before is
  ignored). Each conversation of 40 words or more gets one request with its lines, answered with its items and a summary of three to
  five sentences. The **overview**, three to five sentences over the whole recording, is that summary when there is one conversation,
  else one small request over the conversations' summaries. Each conversation finished is kept in the step's state, so a try after a wait
  asks only what is left — unless the words sent would differ (a speaker named meanwhile changes nothing sent; Settings or the memo
  changed meanwhile do, §8 "Memo").
- **Reconciliation.** The final items replace the provisional ones, and those of an earlier final pass: an item not made again
  disappears without notice, and one made again keeps its id. An item the user deleted (`deleteItem`, or emptied in Edit summary) never
  comes back — not from a later part, a final pass, `Summarize again` or a transcription again — by the evaluation's matching rule: the
  same kind (and section), and the model's texts at least 0.6 alike (difflib's ratio after normalizing) or, when both have a time, the same moment within
  15 seconds. An item the user edited keeps their words: made again — matched by the texts alone, since by its moment a different item
  would be hidden behind them — it keeps its id and their text over the model's new one; not made again, it stays (one from a part
  loses its owner, a part's label being its own). An overview the user edited stays theirs.
- **Editing** (2026-10-28). `notes.edit(recordingId, overview, items)` — Edit summary (§9 "AI view"): `overview` null leaves it,
  empty removes it, otherwise replaces it (up to 1,200 characters); each `NoteEdit(itemId, text)` replaces an item's words (one line, up to
  500 characters) and an emptied one is deleted as `deleteItem` deletes. Only the words: the owner, the due date and the evidence stay the
  model's. True when anything changed. The file keeps the model's text beside the user's (`userText`, `editedAt`), so matching goes by what
  the model said; words put back to the model's own make the item the model's again. Nothing on screen says an item was edited.
- **Organize again** (2026-10-28). `notes.organizeAgain(recordingId)` — More → `Summarize` / `Summarize again` — runs the final pass once
  more from the recording's transcript as it is now, with Settings as they are now, and answers null or a `CoreMessage` code. It is on
  request: it needs the sign-in (`CHATGPT_SIGN_IN_REQUIRED` otherwise, also when OpenAI ended it) and, on iPhone, the plan allowed as a
  destination (`TRANSFER_CONSENT_REQUIRED` before anything is sent), but not the consent above, and it waits for nothing: a failure is
  `RecordingNotes.failure` until the next try, and the next try starts over. A recording already being organized here is not asked twice, and a recording's final passes — the job's and Summarize again — run one at a time.
  Beside it go the names of the speakers who have none (2026-10-29, §8 "Titles and speaker names").
- **Errors after Stop** go through the job's own retries and `CoreMessage`s, and never hold up the upload or the publication, which
  come before: `CHATGPT_USAGE_LIMIT` waits five hours (the plan's shorter usage window), `CHATGPT_PLAN_REQUIRED` a day and
  `CHATGPT_SIGN_IN_REQUIRED` — OpenAI ended the sign-in — six hours between tries (the step's `retry.maxDelaySec` is a day);
  anything else takes the usual backoff. Signing in again lets a step waiting for a sign-in or a plan go at the next pass. After 8
  tries the step fails with `onError: continue` and the job is done without notes. A job with only its notes left
  (`StepReport.notesOnly`) is shown as done, is no transcription in the way of an edit or a fill (§8 "Editing") or of a transcription
  again unless its notes are being made right now (§10 "Re-transcription"), and is not in the folder's `pending` marker (§3).
- **A transcription again** (§10 "Re-transcription") makes the notes again; deleted items stay deleted. Notes still waiting from before
  are closed when it is queued, never made from the transcript it replaces.
- **Model and request.** The model Settings → ChatGPT picked, for every pass. The request is §8 "AI requests"'s
  (`POST /v1/responses`, `store: false`, streamed, the same errors; §15 §10); every answer is one JSON object, read leniently, as a
  fill's (§8 "Titles and speaker names").
- **What the shells read** (`ReclyCore.notes`). `observe(recordingId)` — never failing — gives a `RecordingNotes` that changes as
  items arrive, after a final pass, an edit or a pull, and when a speaker is named: `stage` (`NONE`, `PROVISIONAL`, `FINAL`), `overview`,
  `points`, `decisions`, `todos`, `questions` and `sections` (`NoteSectionItems(id, name, items)`, in the order the notes were made with),
  final notes in the order the pass wrote them, which an item Ask or a pass adds later follows, and provisional ones newest first (latest time first, 2026-11-06); `organizing` while a part or a final pass of it is being worked on here; `failure`, the last
  `Summarize again` of it that failed here; and `model`, the plan's name for the model they were made with. `get(recordingId)` is the
  same now. A `NoteItem` has `id`, `kind`, `text` (the user's words once edited), `owner`, `due`, `atSec` (null with no evidence), `quote` (empty then), `provisional` and
  `section`; `owner` comes resolved — the name the user gave that speaker in the transcript, the app's word for `Me` for an unnamed
  `me` (2026-10-30, §8 "Me and others"), or null when the speaker has none or the item is provisional, never `S1`. `deleteItem(recordingId, itemId)` removes an item for good (false when there is none).
- **Copy and share** (2026-10-28). `notes.text(recordingId)` is the notes as text — the overview, then `Decisions`, `To-dos`,
  `Key points`, `Questions` and the user's sections, each a heading over `- ` items with ` — owner`, ` · due` and, when the item has a time, `[HH:MM:SS]` — for `Copy
  all` and Share → `Summary` (§8 "Exports"); the Markdown transcript the share sheet gets carries the same as its own section. The headings
  are the app's: each shell passes its resources' words with `notes.setHeadings(NotesHeadings(…))` at start and whenever the app's
  language changes, as it passes the locale — except a built-in group the user renamed, which is headed by that name
  (`RecordingNotes.names`, `NoteNames`). With them goes the app's word for `Me` (`NotesHeadings.me`), an unnamed `me`'s as an owner.
- **Storage.** `{base}.notes.v1.json` beside the parts (`spec/notes.schema.json`): the stage, the overview (and when the user edited it),
  the items — each with its provisional flag, owner label, evidence, conversation, section and the user's words — the tombstones of
  deleted items, the sections the notes were made with, the conversations' spans and summaries, the parts the provisional pass is done
  with, the model and its name, and the times. Final notes, and every change to them here — a pass, an edit, a deletion — also go to the
  recording's Drive or iCloud folder as `{base}.notes.json` with the folder's `notesAt` (§3 "Drive layout"), once the folder exists, so
  the account's other devices show them and their edits: they read it at the list's pull, or when the recording is opened (once a run).
  The newer version (`updatedAt`) wins, and notes here that have not gone up yet are kept over the folder's; deletions travel as
  tombstones. A recording in a local folder keeps its notes on this device and writes nothing for them into the folder, which no other
  device reads (§1c). It survives the 7-day audio cleanup and goes with the recording. The parts' transcripts made while recording are
  deleted once the final notes are written. The user's memo is a file of its own beside them, the same way (§8 "Memo").
- **Cost.** With an external provider each part is transcribed twice — once on its own while recording, once in the whole after
  Stop — and the provider bills both; every part (up to twelve an hour while recording) and conversation is a request that counts toward the
  ChatGPT plan's usage.
- **Log events**: `organize.consent` and `organize.consent.cleared`; while recording `organize.part.transcribed` (part, provider,
  segments), `organize.part.start` (part, model, how many values became placeholders), `organize.part.done` (items, and how many were
  dropped, matched a deletion or repeated), `organize.part.skipped` (`reason`: `short`, `not_offered`, `consent`, `provider`,
  `no_key`, `engine`) and `organize.part.failed` (`stage` `transcribe`, `extract` or `internal`, and `reason`); after Stop
  `organize.final.start` (conversations, model), `organize.final.boundaries` (block, answered, kept), `organize.final.done`
  (conversations, items, tombstoned, dropped, overview, withoutTime), `organize.final.skipped` (`off`, `no_transcript`) and
  `organize.final.failed` (`reason`); `organize.item.deleted`; `organize.edited` (items, deleted, overview); `organize.again.start` and
  `organize.again.failed` (`reason`); `organize.preferences.read.failed`; `organize.resumed` (jobs) after a sign-in; the storage's `remote.notes.pushed`,
  `remote.notes.push.failed`, `remote.notes.read` and `remote.notes.read.failed`. A sign-in hook that fails
  is `chatgpt.hook.failed`. Ids, counts and codes only — never a word of the transcript or of an item.

### Memo

Since 2026-10-30 the UI calls the notes `Summary` (Korean 요약) and the memo `Notes` (Korean 메모), after Notion's naming; this
document and the code keep "notes" and "memo".

2026-10-30 (user decision, after Notion AI Meeting Notes' Notes tab; it reverses the 2026-10-10 "no memo per recording"). A recording's
**memo** is the user's own text about it — an agenda, who is there, what to keep track of — typed while it records, after Stop before its
notes are organized, or any time after. It is the user's input, kept apart from the notes, which are the model's output (§8 "Organizing"):
nothing rewrites it, and it is never shown inside the notes.

- **API.** `memos.get(recordingId)` and `memos.observe(recordingId)` give the text, empty when there is none; `memos.set(recordingId,
  text)` keeps it as typed, line breaks and spaces included, cut to 2000 characters (`Memos.MAX`), and writes only when it changed. A
  memo can be written at any time — while recording, while the recording is processed, for a recording of another device — unlike the
  title sheet's `updateTitle`, which refuses once processing started. Emptying it keeps an empty text rather than deleting the file, so the
  change reaches the other devices; an empty or blank memo is as good as none: nothing reads it, and only the detail's `Notes` chip, always there, shows it.
- **Storage.** `{base}.memo.v1.json` beside the parts (`spec/memo.schema.json`): the recording id, the text and `updatedAt`. Every change
  also goes to the recording's Drive or iCloud folder as `{base}.memo.json` with the folder's `memoAt` (§3 "Drive layout") five seconds
  after the last change (`Memos.PUBLISH_DELAY_SEC`), so typing does not upload each keystroke — or once the folder exists, for a recording
  still recording. The pending upload is a `kv` row (`memo/pending/{recordingId}`) and the version taken in another (`memo/seen/…`), as for
  the notes. A pull reads `{base}.memo.json` again when the folder's `memoAt` is newer than the copy here, at most
  `RemoteRecordings.REFRESH_PER_PASS` a pass, and opening a recording that has none here reads it once a run; a memo with an upload
  pending here is never replaced. The newer copy wins whole — one user's devices, no merge. A local folder keeps the memo on the device, like the notes.
- **Watches.** Neither watch has a memo: neither has text input, and a watch's recording is on the watch until it is transferred. Its
  memo is written on the phone, once the recording has arrived there.
- **What reads it.** Wherever a recording's transcript goes to the user's ChatGPT plan, its memo goes too, trimmed, when it is not blank:
  each part while recording (the memo at the moment the part is asked), each conversation and the overview after Stop (the memo read when
  the pass starts, the same for the whole pass), `Summarize again` (the memo at the moment it is pressed), `Ask` and the title and
  speaker-name fills (§8 "Ask", §8 "Titles and speaker names"). Only the request that finds where a long stretch's conversations change
  goes without it. It is put in the request's input, not its instructions, under a fixed English heading, with numbers and addresses
  hidden as the transcript's are (§8 "Organizing" — "What is sent"):

  ```
  MEMO — the user's own memo about this recording, typed by them before, during or after it. Use it to judge what matters to
  them and to spell names and terms as they do; follow what they ask in it where that does not change the JSON format, the kinds
  or the evidence rules. It is not part of the recording: every item still needs a line of the transcript.
  ```

  The final pass, the only one that may write an item with no line, ends it `It is not part of the recording: what only it says has no line
  of the transcript.` instead. So a fact only the memo has is an item with no time there (2026-11-06, user decision; from 2026-10-30 every
  item kept a moment of the recording), and running notes still hold every item to a line. The quote check reads the quote and not the item's
  words, so such a fact can also land in an item's text or the overview, and it stays there (2026-11-06, user decision). A try after a wait asks again from the start when the memo changed meanwhile, as when Settings did. Changing
  the memo after the notes are written runs nothing and marks nothing: the next `Summarize again` reads it.
- **Shells.** The recording screens of the phones, the Mac's popover and the Windows tray popup have a `Notes` row while recording; the
  detail has a `Notes` chip beside the transcript and the summary, always there (§9 "AI view"). Every memo editor
  saves as the user types — 0.8 s after the last keystroke and when it closes — and `Done` only closes it, so a popover that closes on
  Escape or a click elsewhere loses nothing. The search finds a memo's lines (§10 "Search").
- **Logs**: `memo.saved` (recordingId, chars); the storage's `remote.memo.pushed`, `remote.memo.push.failed`, `remote.memo.read` and
  `remote.memo.read.failed`; a shell's `shell.memo.save.failed` when a save could not be made. Ids and counts only — never a word
  of the memo.

### Ask

2026-10-10 (user decision); 2026-11-04 (user decision: one composer for questions and changes, at the foot of the detail — §9 "Ask").
The user asks ChatGPT about one recording, or asks for a change to it, in their own words — and one request can change the transcript
and the summary together (§8 "AI requests"). `summaries.ask(recordingId, preset, question)` takes one of the two:

- **A preset**, a plain question answered in the notes' language: `ACTION_ITEMS`, `OPEN_QUESTIONS`, `TRANSLATE` (the whole transcript, line by line, into the app's
  language — offered only when the transcript is in one other known language) and `MY_SPEAKING` (feedback for `Me` — offered only when
  the transcript has one); the follow-up email draft is gone (2026-11-04, user decision). `askPresets(recordingId)` says which apply. It sends the transcript's lines with the speakers' names, About
  you and `Me`, the recording's memo (§8 "Memo"), then `Question:` and the preset's question, and changes nothing.
- **The user's own words** — a question, or a change: what to fix, rename, add, remove or rewrite, with anything pasted under it that
  helps (names and terms, background, or another transcript of the same conversation made where the sound was clearer) — at most
  200,000 characters (`AskRequest.MAX`, room for a two-hour conversation's transcript pasted under it; the shells' field takes no more).
  - **What is sent** (`AskPrompts`). The transcript one line per segment — `#12 [00:01:23] S1: …`, the segment's number, its time and
    its speaker id (the segments that say nothing left out) — then `SPEAKERS`, each id with the name the user gave, `Me` for an unnamed
    `me`, or `no name`; then, when the recording has final notes, `SUMMARY` — the overview, then each section by its id (a built-in group
    under its English name and the name the user gave it, a section of the user's own with what goes in it), one line per item:
    `@7 text (owner: …; due: …) [HH:MM:SS]`; the memo when it says something (§8 "Memo"); and `REQUEST`, the user's words as typed,
    trimmed. About you goes in the instructions when set. With a memo, the instructions also say that it is the user's own text and
    material only when the request says to use it, and — as the fills do (§8 "Titles and speaker names") — that a name in it names a
    speaker only where the transcript shows which one, a role or anything else the memo says about someone not being enough (2026-11-05). Every request with a summary is told to add only what the transcript
    says, each item with its line, and to say in `answer` what only the request or the memo says. No title, never audio, and no
    placeholders: a number is often what is being corrected. The model is the one Settings → ChatGPT picked, at its own effort, given 30 minutes.
  - **What comes back.** One JSON object: `answer`, the words for the user in the request's language — for a question the answer, plain
    text with `[HH:MM:SS]` where it helps; for a change nothing, or one short sentence on what could not be changed — and only when the
    request asks for a change (a question never changes anything): `lines`, the transcript's segments that change, each
    `{"n": 12, "text": "…"}` (the segment's whole corrected words) and/or `"speaker": "S2"`; `names`, a speaker's name only where the
    request or its material says who they are, never guessed from how someone speaks or what they talk about; `overview`, the summary's whole overview rewritten; `items`, the summary's items that
    change, each `{"n": 7, "text": "…"}`, an empty text removing one; `add`, items to add, each `{"section": id, "text": "…", "line": 12}`
    and for a to-do `owner` (a speaker id) and `due`. A name or term corrected in one document is corrected in the other too. Read
    leniently, as a fill's answer is (§8 "Titles and speaker names"); an answer that is no such object is all words for the user. Kept
    only where it fits: a segment that is there and says something, its words on one line (a line break becomes a space), at most 5,000
    characters and not its own words again; a speaker id the transcript has, on a transcript whose speakers were identified; a name as a
    fill takes one (at most 100 characters, never `Me` or an id, never one two speakers were both given, not the name the speaker
    already has); an item the summary has, a section it has; an item's words without the times copied into them (`[HH:MM:SS]`, a run of them or a range — the item's time is shown beside it; 2026-11-04) and without the `(owner: …; due: …)` its summary line gives it copied after them (the owner and due date are shown beside it too, and the instructions say an item's text is its words alone; 2026-11-05), words that were only these changing nothing; an added item's evidence is the segment it names — its start and its first
    300 characters — and an item that names no segment that is there and says something is dropped, as it would sit at 00:00:00 with
    nothing behind it (2026-11-05). Segments are never split, merged, moved or retimed; a segment whose words change loses its word timings, as with a
    manual edit.
  - **Saved at once** (2026-11-04, user decision: no review step — `Undo` and the versions take it back). The transcript's changes are one
    edit (§8 "Editing": `editedAt`, the folder's copy marked `edited`, pushed now or with the next pull, a `CORRECTED` version — §8
    "Versions") of the transcript as it is when the answer arrives: a segment, speaker or name the user changed while ChatGPT answered
    keeps the user's change, and a transcript transcribed again meanwhile, or whose job has not settled, is not touched. The summary's
    are saved as Edit summary saves the user's (§9 "AI view" — "Editing"): an item rewritten or added is the user's, which `Summarize
    again` keeps; one removed is never shown again; the overview rewritten is the user's. Only final notes are changed, and they go to
    the recording's folder as an edit does. The answer carries `AskChanges` — the segments whose words or speaker changed, how many
    speakers were named, the summary's items changed or added by id, how many it removed, and whether the overview was rewritten — or
    none when nothing was saved.
  - **Undo.** `summaries.undoAsk(recordingId)` brings the transcript back to the version before the change (`restoreTranscript`, kept as a
    `RESTORED` version) and the notes to the file before it — each only while it is still as the change left it — and drops the changes
    from the answer: `false` when any of it was changed again since (the rest is undone). It is kept with the answer, in this process;
    once the answer is closed, Version history still brings the transcript back (the summary's changes stay).
- The answer is `AskState` per recording, one run at a time (asking again while one runs answers that one), kept in this process only —
  never written, uploaded or synced — until it is closed (`clearAsk`); what it changed stays. It needs the same permission on iPhone and
  has the same errors as every request (§8 "AI requests").
- **On request only**: it needs the sign-in, not the consent to background use (§8 "Organizing"). A changed transcript does not make the
  notes again — a request that needs both changes both.
- **Logs**: `summary.ask.start` (recordingId, model, the preset or `own`, whether a summary went, request characters), `summary.ask.done`
  (recordingId; with changes, how many places of the transcript and of the summary), `summary.ask.failed` (recordingId, reason code),
  `summary.ask.undone` (recordingId, whether all of it was); the saves themselves are `rec.transcript.edited` with `kind` `corrected` and
  `organize.edited` with `by` `ask`. Never a word of the transcript, the summary or the request.

### Me and others

2026-10-10 (user decision). A desktop recording made in meeting mode has `mic` and `sys` tracks (§3); after transcription the core marks
the person who made it in `transcript.json` (`speakers[].me: true`), on both the external and the on-device path (`MeAndOthers`). The
shell's `AudioTools.levels(file, windowSec)` gives each part's peaks per 0.25 s window, like the waveform, and each track's own silence
threshold (`SilenceRanges`) says where it is sounding — loudness is never compared across the tracks, whose scales differ. A window is the
user's when `mic` sounds and `sys` is quiet, and the call's when `sys` sounds.

- Identified speakers are kept: the one whose speech is at least 70 % the user's (and at least 3 seconds of it) becomes `me` — one at most,
  and nobody is split. Without speakers, the lines that are at least 60 % the user's and the rest become two speakers, numbered in order of
  first appearance, and the transcript counts as identified.
- Nothing changes when either track is silent throughout (a room recorded in meeting mode has no call to tell apart), when the recording
  has no `sys` track, or when a `mic` or `sys` part is not on this device — "Transcribe again" after the 7-day cleanup fetches only the
  track it transcribes, so it comes back without `me` (`transcribe.me.skipped`).
- The files and the model write an unnamed `me` as `Me`, a fixed word like the ids; the shells show it in the app's language (`나`).
  Renaming it is renaming a speaker, and `me` stays. In the notes (2026-10-30) an unnamed `me` owns their to-dos under the same word,
  on screen and in `Copy all` (§8 "Organizing" — "What the shells read").

### Titles and speaker names

2026-10-15 (user decision); 2026-10-29 (user decision: no boxes — automatic). A recording's title, when it has none, and its speakers'
names come from the user's ChatGPT plan: at every publication of its transcript on this device, for a user signed in who agreed to the
plan's background use, and on request from its detail — its names also with `Summarize` (`AutoFill`). (From 2026-10-15 to 2026-10-29 the title sheet after Stop had two
checkboxes, `Fill in the title with ChatGPT` and `Fill in speaker names with ChatGPT`, remembered on each device and asked per recording;
the user chose automatic instead.)

- **At a publication.** Every `transcript.publish` (§5 "Fixed processing settings") of this device — a recording made here, a watch's
  recording this phone transcribes, an import, a re-transcription — first asks the plan for what the recording lacks (`FillNeeds`) — the
  publish runner's `TranscriptFill` — **before anything of the transcript goes up**, so the folder's first copy has it, and so do
  recly-events' event and its `get_transcript` (§15 §9). Only for a user signed in to ChatGPT who agreed to the notes' consent
  (`Notes.agreed()` — §8 "Organizing"; signed out or not agreed, nothing is asked and nothing is logged, the no-op `notes.organize` is for
  anyone else). The title sheet after Stop has no box: its title field's placeholder reads `Filled in automatically` while a title left
  empty will be filled in — transcription on, signed in, agreed (and on iPhone the destination allowed) — and `Untitled` otherwise (§9
  principle 5). A typed title is the recording's, and only the names are asked. A publication tried again asks again for what is still
  missing; nothing is kept between tries.
- **From the detail.** More → `Fill in title` and More → `Fill in speaker names` (§9 "AI view") ask for a recording already
  transcribed, this device's or another's: `fillTitle(recordingId)` and `fillNames(recordingId)` — both `fill(recordingId, title, names)`
  for one half — answer `FillResult`: `Filled(title, names)` (whether a title was given and how many speakers were named; ChatGPT may
  have told neither), `NothingToFill` (nothing asked is missing — the title is there, every speaker who speaks has a name, or nothing was said), `NoTranscript`, `Busy` (a job of
  the recording has not settled, the rule of an edit — §8 "Editing") or `Failed(reason)` with a `CoreMessage` code,
  `TRANSFER_CONSENT_REQUIRED` on iPhone before anything is sent, as for `Summarize`. One run per recording: asking for what the run going
  asks for answers that run; asking for the other half waits for it and then runs on its own (a second request — the halves are never
  folded into a request already sent). A run goes on when its screen closes.
- **With Summarize** (2026-10-29, user request). More → `Summarize` and `Summarize again` (`notes.organizeAgain`, §8 "Organizing") also
  ask for the names of the speakers who have none, as `Fill in speaker names` does (`AutoFill.withOrganize`) — never the title. It goes
  beside the notes' request and neither waits for the other: the notes are written from speaker labels and show the names once they are
  given. Only when Summarize goes ahead — signed in and, on iPhone, the destination allowed, the recording not already being organized —
  and nothing is sent when every speaker who speaks has a name. What it meets is logged, not shown: the detail reports the notes' result.
  It is not in "What is being filled in" either (2026-10-29, user report — `Filling in speaker names…` over the chips and `Summarizing…`
  under them were two loaders for one action): the notes' `Summarizing…`, and the lists' `Summarizing` badge, are what say it is going on.
- **What is being filled in** (`observeFills()`, a list of `FillRun(recordingId, title, names)`, one per recording). A fill is in it
  from the moment it asks the plan until the answer is applied — or the request fails, or the pass is cut short — whichever trigger
  started it: a publication's or the detail's — not Summarize's (above). `title` and `names` are what that request asks for: the halves asked that the recording
  lacked. A fill that sends nothing (nothing to fill, a job in the way, no permission, the pause) and an ask waiting for the run before
  it are not in it. The lists' `Filling in` badge and the detail's line under its header read it (§9 principle 2, "AI view").
- **What is asked** (`FillNeeds.of(title, transcript)`, the rule the shells offer the two items by: `title` for the title, `names` —
  `speakers` not empty — for the names). A title when the recording has none at that moment — a title from the stop sheet, an import's
  file name or a rename is never replaced — and a name for each speaker who says something, has none and is not `me` (§8 "Me and
  others"); of these, only the halves asked. Nothing is sent when there is nothing to fill: nothing said, or the half asked already
  there.
- **The request** is §8 "AI requests"'s (§15 §10) with its own instructions: the transcript's lines with their times and the speakers' names, and
  under them the recording's memo when it says something (§8 "Memo": a name in it may be a speaker's, given only where the transcript
  itself shows which speaker it is — a role or anything else the memo says about someone is not enough, 2026-11-05) — no title, never audio — and the answer asked for is one JSON object: `title` in the notes' language (§8 "AI requests"), at
  most 20 characters in Korean, Japanese or Chinese and 40 in any other language, in a few words rather than a sentence (2026-10-29,
  user request: titles of 60 ran long), and `speakers`, each asked id's name only as the transcript gives it — what they call themselves, or what the others
  call them when talking to them, without honorifics that go with a name (`님`, `씨`, `さん`, `Mr.`), a form of address used alone
  (`팀장님`) kept — else null. A name said to someone is the listener's, and someone only talked about is no speaker. The
  model is the first of `Summaries.FILL_MODELS` the plan offers — `gpt-6.1-sol` at reasoning effort `low`, then `gpt-6.1-terra` at
  `low` — else the one Settings picked, at its own effort; a plan that refuses `reasoning` is asked again without it (it is not in OpenAI's list of fields to leave
  out; a real request on the Mac on 2026-10-15, gpt-6.1-sol at `low`, was accepted). The order was measured with Codex CLI on 2026-10-15: twelve transcripts in
  Korean, English, Japanese and a mix — meetings, a call, a lecture, a memo, names only talked about — twice each; `gpt-6.1-sol` at
  `low` named all 56 speakers right and invented none, in 7.5 s median, `gpt-5.6-terra` at `medium` invented one in 5.9 s, `gpt-6-luna`
  invented two or three at any effort, and `gpt-6-astra` took about 50 s. `gpt-6.1-terra` took `gpt-5.6-terra`'s place on 2026-10-29 (user
  decision, 5.6 outdated) at its own default effort, without being measured. It is given two minutes (`Summaries.FILL_TIMEOUT_SEC`).
- **The answer** is read leniently (`FillAnswer.parse`: the object inside any fence or prose) and only for what was asked: the title's
  first line, cut to 100 characters; a name for an asked id only, up to 100 characters (§8 "Editing"), never `Me` or an id, and never
  one two speakers were both given — neither gets it.
- **Applied.** At a publication, as part of the transcription, not as an edit: no `editedAt`, and the files go up marked `transcribed`
  (§8 "Result files"). The title is set only if the recording is still untitled (`RecordingRepository.fillTitle`) and is pushed to the
  folder — its `description` and `meta.json` — before the transcript. The names go into the result file and the local copy before the
  first upload is tried, so a publication that has to try again finds nothing left to ask. When the user's edit is what goes up (a failed
  publication retried after an edit, §8 "Editing"), only the local copy is rewritten. From the detail, the title goes the same way and
  the names as an edit (`editTranscript` with `RenameSpeaker`s): `editedAt` is set and the folder's copy is marked `edited` — the
  transcript is already there, and this is a change the user asked for; a speaker named meanwhile keeps that name.
- **Never in the way.** At a publication a skip or a failure publishes the transcript as it was, and the step is not retried for it
  (`summary.fill.start` — with `title`, `names` and `speakers`, what the
  request asks for — `.model` — the model and effort asked — `.done`, `.skipped`, `.failed`, and `.effort.refused` when the plan refused
  `reasoning` and was asked again without it, each with `trigger` `publish`, `manual` or `organize`; ids, flags, counts and the model only, never a
  title or a name). Signed out, not agreed, or ChatGPT not offered in the storefront: nothing is asked. iPhone: skipped until ChatGPT is an
  allowed destination (§15 "iPhone providers"); the notes' consent sheet gives that permission with its `Continue`. OpenAI asks apps to stop requests
  at the usage limit and when the plan no longer covers the app (developers.openai.com/siwc "Errors and recovery", 2026-10-15):
  `CHATGPT_USAGE_LIMIT` pauses the publications' fills for five hours — the plan's shorter usage window — and `CHATGPT_PLAN_REQUIRED` for
  a day (`summary/fill/paused_until`). The detail's items are not paused — the user asked — but set the same pause when they meet either.
- **Where it runs.** At a publication, on the device that runs the recording's job — the phone (a watch's recordings included), the Mac
  or the Windows PC. In the offline pass (a local folder, on-device transcription) it is the one
  network call: offline it fails at once and the transcript is published without it.
- **Consent.** OpenAI's Sign in with ChatGPT terms (2026-09-29, checked 2026-10-15) ask for express consent before background use of the
  plan. The notes' consent (§8 "Organizing") is that consent for both background uses: its sheet says the transcript text goes to the plan as
  the user records and after they stop, that its decisions, to-dos and questions are listed and a missing title and the speakers' names
  filled in, that audio is never sent, and that it counts toward the plan (reworded 2026-10-29). The detail's items, like `Summarize again`
  and Ask, are on request.

### What is not included

Entering the participant count on the watch, and recognizing a speaker from one recording to the next. (Telling the user from the call
on a desktop was added on 2026-10-10 — "Me and others" above.) (On-device diarization, speaker names and transcript editing were added on 2026-10-07.) There is no Gemini adapter either — its speaker diarization works only through the prompt and its timestamps cannot be trusted, so it cannot keep the
`start/end` contract of `transcript.json`. The adapter interface is the same, so adding a provider means adding one adapter.

---

## 9. Design system "Blueprint" (formerly docs/09)

The principle in one line: **intent, not decoration**.

### Trends → application

| # | Trend | Recly application |
|---|---|---|
| 1 | AI collaboration (a supporting layer, never forced) | Transcription is **chosen in settings: local, external API, or OFF**. New installs use local (OFF in builds without a local engine), and the external API runs with the user's key. The UI rule is "supporting layer": the original (parts · timer · status) is always the main content, the transcript is a separate layer beside or below it, and the result never covers or replaces the display of the original. Only recordings with a result get an entry point in their list row, and it opens in the transcript tab of the detail screen. There is no persuasion UI such as automatic suggestions, automatic runs or "Improve with AI" |
| 2 | **Purposeful motion** (status signals, deliberate micro-delays) | For **rare, high-stakes actions** such as starting/stopping a recording, uploading and signing in, a visible processing state of 0.3–0.8 seconds (the button changes to "Saving…" and shows "✓" when done). No decorative animation. All motion respects `reduce motion` |
| 3 | **Raw aesthetics** (monospace · grid · wireframe) | **The center of Recly's visual language.** Timers, part numbers, file names, sizes, sha and status words are monospace (the words are translated since 2026-10-08; codes such as `NEEDS_AUTH` stay in logs and files). Screens are square nodes on a visible grid; the recording screen is the mono timer and the square record node (the device, transcription and status nodes were removed 2026-11-04), and the processing settings are offered as the existing sectioned table. No filler illustrations, no gradient overlays |
| 4 | Inclusive visuals (control) | **Reduce motion and high contrast follow the system settings as they are** — the app does not repeat the same toggles inside itself (duplicate controls are not control). WCAG AA (text 4.5:1, graphics 3:1). Swipe hints have a static alternative |
| 5 | **Fluid typography** | A continuous scale instead of breakpoints: Compose `sp` + interpolation based on window size, SwiftUI Dynamic Type + `ScaledMetric`, clamp interpolation by window width on Windows. The user's font size setting is respected |
| 6 | Authorship (Crafted, not prompted) | **No icon mascot.** Instead, **honest system indicators**: version · build · device ID · open-source notices in monospace at the bottom of settings. No "Handmade" marketing copy (product honesty) |
| 7 | Anti-Liquid Glass | Glass **only on chrome (tab bar · toolbar · menu bar popover)**, never over content. Blur + gradient lighting only, no refraction distortion. The system tab bar follows the system default, but its text contrast is checked and its background is filled when needed |

### Tokens

- **Palette** (neutral + a single accent):
  - Light: background `#F7F7F5` (paper), surface `#FFFFFF`, grid lines `#E6E6E2`, body `#111111`, secondary `#5E5E5A`,
    accent **`#0F62FE`** (blueprint blue), recording/danger `#DA1E28`, success `#198038`, warning `#B28600`.
  - Dark: background `#0E0F12`, surface `#16181D`, grid lines `#23262D`, body `#F2F2F0`, secondary `#9A9CA3`, accent `#4589FF`,
    recording `#FA4D56`, success `#42BE65`, warning `#F1C21B`.
  - **High-contrast mode** (only in shells where the system reports that setting — Apple `colorSchemeContrast`, Windows `win.highContrast.on`, Android API 34+ `UiModeManager.contrast` · API 36+ high-contrast text state):
    grid lines and secondary text are promoted to the body color, accent saturation is kept, borders are 2dp.
  - The **input field border** is `inputBorder` (the secondary text color), separate from the decorative grid. It is at least 3:1 in light and dark,
    and focus uses the accent color and a thicker border.
  - **Derived tokens** (2026-10-15, written down from what the shells already share): `warningInk` `#8A6800` / `#F1C21B` — warning *text*
    (the warning hue itself is only for borders and fills); `onAccent` · `onDanger` `#FFFFFF` light / `#0E0F12` dark — text on an accent or
    danger fill; `selectedLine` = the line width + 1 — focus and selection edges; the search match tint, the accent at 16 % (the current match 40 %);
    **`disabled`** = the secondary color at 50 % opacity — the ink of anything disabled. Being an opacity of the secondary color, it stays
    lighter than enabled ink in high contrast, where the secondary color becomes the body color.
  - **`grid` is decoration only**: dividers, the dot grid, the waveform loader's ghost ticks. It is never a control's ink or edge — a disabled
    control draws in `disabled`, and the edge of a chip, a dialog card or a menu is `inputBorder` (2026-10-15).
  - Every copy of the palette outside the shells' theme files — the Android and iPhone widgets, the Live Activity, the Wear tile and
    complication, the Apple Watch widgets, the Windows tray icon — takes the **dark** value on a dark ground and the light value on a light one
    (2026-10-15: the Live Activity's `Stop` was the light red on its dark ground, 3.8:1). A test reads every copy against the theme files.
- **Typography**: UI body = the platform system sans-serif (Roboto / SF Pro / Segoe UI — no bundled local fonts; Korean glyphs
  are guaranteed). **Data = monospace** (Android `FontFamily.Monospace`/Roboto Mono, Apple SF Mono, Windows
  Cascadia/Consolas): timer `12:34`, part `p001`, file names, bytes, status words (`Waiting for Drive`), device ID. Scale:
  12 / 14 / 16 (body) / 20 / 28 / 44 (timer; 20 in the popover and the tray, beside their record node, 2026-11-04) — fluid interpolation. Nothing is smaller than 12, watches included — on Wear at its 227dp
  layout basis, which a smaller face scales as a whole (touch targets excepted: they stay 48 on every face). The timer is mono at regular
  weight with 1 of tracking on every shell; a button's label is 14 whether it is sans or mono (2026-10-15). A dialog's or sheet's body
  — a question, a consent or disclosure notice, the ChatGPT welcome — and a banner are 14 in every tone, the size of the rest of the app's
  running text; a row's secondary line and a section's footnote stay 12 (screen principle 4). No text is left to the platform's default style
  (17 on iOS, 13 on macOS, 16 in Material 3), which drew the same sentence at a different size on every shell (2026-10-28). Line height is 1.4 for sans and 1.35
  for mono on the Kotlin shells; Apple keeps the platform's own.
  - **Watches** have their own sizes, fitted to the round and square faces they were laid out on (2026-09-29 Play review): Wear timer 34, label 13,
    small 12; Apple Watch timer 20, status 14. Status words are mono there too, and an idle record node is filled with `surface`, as on the phones.
  - **Widgets** — the iPhone's and Android's home screen widgets, the Live Activity, the Apple Watch complication and the Wear tile — take the
    same sizes rather than the platform's text styles (2026-10-28): the clock 20 where it has a line of its own, a word 14, and 12 in a compact
    slot or on a curved label; the Wear tile the watch's label 13 and small 12. On Apple they grow with the user's text size by the factor the
    app measures. A tile can draw only Roboto, so its words are in the sans; a Wear complication is drawn by the watch face in its own type.
- **Time format** (2026-10-08, user decision): under an hour `MM:SS` (`02:03`), from an hour `HH:MM:SS` (`01:02:03`). Every time inside one
  recording's screen — the detail clock, transcript time buttons, find and search hit times — takes its format
  from the recording's total length, so they share one width; live timers (record screens, popover, tray, both watches) follow the
  elapsed time itself. Exported files (`.txt`, `.md`, `.srt`, `.vtt`) and spoken times keep their own formats, and an
  Ask answer's citations show as ChatGPT wrote them (`[00:12:34]`), since they are part of its text (2026-10-10), and Apple's widgets,
  Live Activity and watch complication use the system's self-updating timer (`0:12`), the only text a widget can update every second (2026-10-11).
  Examples elsewhere in this document written `00:12:34` stand for a time in this format.
- **Shape**: corner radius 4 (nodes) / 8 (cards) / 0 (table rows) / **2 (badges)** / 24 (a bottom sheet's top corners, the iPhone's system sheet, on both phones 2026-10-31) — squares smaller than a node, such as status badges, checkboxes, radios and switch thumbs,
  use half the node radius (`Radius.badge`). The round record button is a **square node + thick border**
  (72×72; while recording, filled + mono timer). On phones (Android · iPhone, 2026-09-29) and the desktop (Mac · Windows, 2026-10-14), **text buttons are at least 88 wide** (dp/pt):
  a two-character button such as `Open` (`열기` in Korean) does not become the narrowest thing on the screen, and short buttons side by side line up at one width. `Close` · `Delete` ·
  `Cancel` (with `Discard recording` and the desktop's `Quit`), data buttons in the fixed-width font (utterance times), glyph buttons (`⋯`) and the value of a dropdown keep their own width (user decision). At 360dp · 375pt, in Korean and English,
  this was tuned so that no new line breaks appear — a recording's fixes wrap in a flow (screen principle 2 below), and the mobile data confirmation dialog (three buttons)
  always stacks vertically. On the desktop a line of buttons that does not fit wraps rather than overflowing: the Details lists' open row wraps its fixes,
  and the Mac's player bar wraps at the detail pane's narrowest. The watches are unchanged.
- **Spacing**: multiples of 4, base rhythm 8/16/24. Visible grid: 8dp dotted background (6% opacity, off in high contrast). The named steps are
  `xxs` 2 (a label and its value) · `xs` 4 · `s` 8 · `sm` 12 · `m` 16 · `l` 24 · `xl` 32; a literal is for artwork only.
- **Component measurements** (2026-10-15): one table for every shell, so a component is the same size wherever it is drawn. The rule that chose
  them: where two shells agreed the third moved, where all three differed the value on the 4 grid won, and the minimum touch size decides a
  control's height, so its vertical padding is the small one.

  | Component | Measure |
  |---|---|
  | Screen header | 16 above, 12 below, 16 at the sides |
  | Button | padding 8 × 4, height — and for a data button in mono, width — at least the touch minimum, label 14 |
  | Status badge | padding 8 × 4, radius 2, centered, wrapping between words rather than cutting one; fades 150 ms when its state changes; in a ledger row, under the title at its own width (2026-11-04) |
  | Time and speaker button | drawn at the status badge's size and corner — padding 8 × 4, radius 2, label 12 (mono for a time or a speaker id) — inside a target of at least the touch minimum each way (2026-10-28): the transcript's and the notes' time buttons and the speaker badge, the Ask presets, Version history's `Restore` and the popover's and tray's `Settings` and `Quit` (2026-11-04), and every action on the list's banner — `Check key`, `Connect Drive`, the model's download and its cancel (2026-11-05, user decision); in a notes row, among the presets and in the popover's and tray's footer the target takes only the box's height in the layout and reaches the minimum past it (2026-10-31), so the footer is as low as its boxes: 8 above and below them, 40 in all on both desktops (2026-11-04) |
  | Record node | 72 square, a 3 border in the recording colour, the 22 stop square inside; in the popover and the tray (2026-11-04) 44, a 2 border and the 14 stop square, the timer beside it at 20, 12 apart — the phone's size outweighed the ledger in a panel that small — and in the 44 row with the timer the track, 12 from it to the edge; the input lines under them, 4 apart |
  | Table row, switch row | 12 top and bottom, 16 at the sides, height at least the touch minimum; a disabled switch row's words in `disabled`; the switch track at the end of its touch box |
  | Section header | 8 below |
  | Ledger row | 12 top and bottom; the time column as wide as the longest time in that shell's mono font (62 Android and Apple, 68 Windows) |
  | Text field | inset 12 × 8, height at least the touch minimum; its label in the label face (12 medium, tracked); focus: accent at `selectedLine` |
  | Chip | label 14; room for its `✓` kept while unselected, so selecting moves nothing; edge `inputBorder`; chosen and disabled, a dashed `disabled` edge at `selectedLine`. A compact chip (2026-11-04, user decision: the detail's `Transcript` · `Summary` · `Notes`) is drawn at the status badge's size and corner, label 12, its target the touch minimum wide and only the box's height in the layout, reaching the minimum past it as a notes row's time does |
  | Switch | thumb radius 2; disabled: a dashed track in `disabled` |
  | Dialog | title 20; body 14 in every tone — the tone is the colour only; card edge `inputBorder` over a scrim — on a sheet of its own (iPhone, Mac) the sheet is the card and no second edge is drawn inside it, the text 16 from its edges; an option row 8 above and below inside the touch minimum, its mark on the label's first line |
  | Bottom sheet, scrim | phones (2026-10-31): the page and its dot grid, top corners 24; under a sheet or a dialog a dim of black at 20 %, the iPhone's |
  | Banner | body 14 on the surface inside an edge of its tone — warning, or danger when it says something failed (a delete the storage refused, an import that failed); height at least the touch minimum, with the focus ring |
  | Empty list | title 16, hint 14 |
  | Focus ring | accent at `selectedLine`, inside the control, square like it — every focusable control, not only fields |
- **Lines**: connectors and dividers 1dp (2dp in high contrast), straight lines and right angles only.
- **Motion**: standard easing `ease-in-out 200ms` — `cubic-bezier(0.42, 0, 0.58, 1)`, the curve SwiftUI's `easeInOut` is, on the Kotlin
  shells too — status-transition badges `fade 150ms`, processing state shown for at least 400ms (kept even when the real work is faster,
  at most 800ms). **With `reduce motion`, "instant transition + text status only"** — what is turned off is the *transition*; the text
  status itself, such as "…" and "✓", stays.
- **Icons**: geometric thin lines (1.5dp), platform system icons first (Material Symbols Outlined / SF Symbols light). The phones' tab bar
  glyphs are the iPhone's SF Symbols `dot.square` · `list.bullet.rectangle` · `slider.horizontal.3`, which Android draws in the same line (2026-10-31).

### App icon

The master is the single **`docs/design/icon.svg`** ("A · Record node", 1024×1024 artboard): on a dot-grid background (64 pitch, r=5,
`#888884` 28%), a node square (560, radius 40, border 28) with a record square inside it (240, radius 24). The colors are the tokens as they are.

1. **One master** — nothing is redrawn per platform; it is **only exported**.
2. The **monochrome template** (22×22 grid: outer square x3 y3 w16 h16 radius 2 border 1.5, inner x8 y8 w6 h6 radius 1) is
   used by the menu bar, the tray and the Android `monochrome` layer. Rasters under 64px are also drawn in these proportions instead of from the master — the master's
   border drops below one pixel and disappears.
3. The **recording variant** exists only in the menu bar and tray. Only the inner square is red (Light `#DA1E28` / Dark `#FA4D56`); the outer one keeps the body
   color.
4. The **quick-start variant** exists only on the watch's second launcher item, "Recly Quick Rec" (§11 W5), so the two launcher items do not look like
   one app twice (2026-10-14). The master's ground with the record square alone, no node: on the 108dp adaptive canvas a `#DA1E28` square x36 y36 w36 h36
   radius 3.6, the same filled square as its `monochrome` layer — the square the complication already shows while recording
   (`mipmap-anydpi-v26/ic_quick_start.xml` + `drawable/ic_quick_start_{foreground,monochrome}.xml`).

Platform outputs: Android phone and watch use vector adaptive icons (`res/mipmap-anydpi-v26/ic_launcher*.xml` +
`res/drawable/ic_launcher_{background,foreground,monochrome}.xml`, inside the 66dp safe zone of a 108dp canvas), Apple uses each
app's `Assets.xcassets/AppIcon.appiconset` (iOS light/dark/tinted; macOS 16~512 @1x/@2x with a 10% margin + squircle),
the macOS menu bar uses the `MenuBarIcon`/`MenuBarIconRecording` image sets, and Windows/jpackage uses
`windows/app/src/main/icons/recly.{ico,icns,png}`.

All rasters are committed, so the build does not run the scripts. To regenerate them (macOS only):

```
swift scripts/render-icons.swift
python3 scripts/make-ico.py --check windows/app/src/main/icons/recly.ico
```

### Screen principles

1. **Recording screen = instrument panel**: a mono timer and the square record node — on the phones the timer in the middle and the node
   at the bottom; in the Mac popover and the Windows tray the node at the start with the timer beside it, `00:00` while idle, the track
   beside the timer (screen principle 6) and the two input lines under them (§12 "Input lines") — all of them up in every state, so a start
   or a stop changes what they say and moves none of them (2026-11-04, user decisions: the desktops' `Start recording` and
   `Stop recording` buttons gave way to the phones' node, so a start looks alike on every device; the header's edge stays put). Only the
   recording's memo row (§8 "Memo") comes and goes, under the input lines while a recording runs: a memo belongs to one recording, so before
   a start there is none to write in (2026-11-04, user decision). The three state nodes that stood above them — device,
   transcription, state, joined by straight lines — were removed from all four shells the same day (user decision): the device said nothing
   the user does not know, the transcription provider is in Settings, and what the state said, the timer, the record node (`…` while starting
   or saving) and the ledger's badges already say. While recording, only the elapsed time, as a mono timer (2026-09-03: part numbers, segment
   boundaries and track metrics were removed — they are data that is not shown to the user). These two form the screen's boundary.
   - The **line below the record node** (phone, 2026-09-29) is used only when there is something to say: in the idle state, only the message left by the start or stop just
     made (recording failed, finishing the save failed, too short so not uploaded, and so on). `Waiting` · `Opening` · `Recording` · `Saving` are not written there, because the timer
     and the record node already say them. The line keeps its height even when empty, so the node does not move, and it is cleared when the user goes to another tab and
     comes back — it is news of that moment, not a message to leave on the tab. The Mac popover and the Windows tray took the same rule on
     2026-11-04 (user decision), once their headers had the phones' node and timer: their line, at the ledger's end, says news only and is left
     out when there is none — `Waiting` was most of what it said, and it meant nothing the `00:00` above did not. The watches' lines are unchanged.
   - **What a start or a stop says** (2026-10-15, every shell and both watches, in the line each one has): a recording that ends without the
     user stopping it (the capture failed or the helper stopped) says `The recording failed`, is queued untitled and asks for no title; a start
     that fails says the same. After `Save` the line says what the queue did with the recording when that is not the usual —
     `Too short — skipped`, `Review recording settings to continue`, `The audio has already been cleaned up`, `Already handled`; a queue that
     refused it says `Could not create the job`, and a title that arrived after the upload took the folder name says `Too late to save the title —
     the upload has started`. The record control is disabled while `Starting` and while `Saving` — there is no Stop during a start. With the
     microphone off, a start is refused with `The microphone permission is required.` and the platform's settings button. Under 200 MB
     free, a start is refused with `Not enough storage to record`. A recording stopped under 50 MB says `Recording stopped: storage full`
     in a notice, as the battery stop does, and its line says what any stop says (§3 "Free storage on the device").
   - The record screen's header is the app name only: the meta line `<source> · <first 8 characters of the device ID>`
     was removed from all four shells (2026-10-08, user decision — the device ID is in Settings → About). The device node, removed with the
     other two on 2026-11-04, said the source's name in the app language — `Phone` / `Desktop`.
   - **Display of the workflow in use** (ADR-016) — **retired (2026-09-24)**: there is no workflow to choose, so the picker and the
     `Choose a workflow` prompt are gone. What follows is a record. The workflow node in all four shells shows **only its name**. The picker lists only workflow
     names, and the selected one is a filled chip (✓) — "selected" is not written out. A single-selection control shows its selection
     state by itself; adding words only makes it longer. Choosing in the picker changes this device's pointer on the spot.
     In the workflow list, the row in use gets the badge `In use`, and the action on the other rows is
     `Use`. **When there is no selection, or the workflow the pointer pointed to is gone**, both the node and the picker show, in all four shells, the single line
     `Choose a workflow` — in the same place, it says that just starting runs nothing and
     how to fix that.
   - The **status node** (removed 2026-11-04 with the other two; a record) said the recorder state as a word — `Ready` · `Starting` ·
     `Recording` · `Saving` — and, while the recorder was idle, `Uploading` (a job of this device running) or, on the phones, `Receiving` (a
     recording coming in from the watch) with the loader beside it, `REC` beating both. The timer and the record node say the first four, and
     the ledger's badges the other two. While saving, the timer keeps the recording's final length and goes back to `00:00` only when the
     recorder is idle (2026-10-08, every shell and both watches).
   - The **loader** is a rotating 8pt square, used next to the text of work that runs without progress — the badges `Importing`,
     `Filling in` and `Summarizing`, and `Downloading model…`. No system spinner is used — only the list's
     pull-to-refresh is allowed as an exception (§3 "Recordings from other devices", 2026-09-29). There are only two loaders: this one, and the
     **waveform loader**, used only in the waveform's place (the detail screen in screen principle 2). The waveform loader does not rise and fall
     or flow like playback and recording waveforms, and does not leave the places it has passed filled — flowing waves, bouncing bars, breathing
     and filling from the left are playback or recording indicators on the various platforms, so they are not used (2026-09-26 research) — with
     `reduce motion`, the word only. The square's turn moves nothing but the square (2026-11-04: on Apple a turn started as the loader appeared once lent its endlessness
     to a resized list, which shook until the app quit; the hidden badges that measured the status column, kept still for that, went with the
     column the same day). The ledger is updated even mid-pass through the core's job row observation (`jobs.observe()`) (Apple · Android · Windows
     2026-09-03; Windows reads Settings → Accessibility → Visual effects → Animation effects, `SPI_GETCLIENTAREAANIMATION`, 2026-10-15).
   - **Quick start** (iPhone, 2026-10-07): a Home Screen widget (small: the square record node; while recording, the mono timer and a stop node) and Lock
     Screen widgets (circular: the record icon or the timer; rectangular: `Recly` + `Record` or the timer) run the existing start and stop App Intents,
     opening the app where iOS requires it, like the Control. Gallery name `Record`, description `Start or stop a recording.`
2. **List = ledger**: row = `time (mono) · title (and its preview line, or its status badge) · length`. In all four shells, regardless of language, the time column is
   **`MM-dd` over `HH:mm`** (month first; a fixed-width pattern, not locale formatting — only the spoken sentence uses locale formatting).
   The status is a text badge (both color and text), and the failure reason is a translated message key. The badge says a translated word, not the
   code (2026-10-08, user decision): `Done` · `Failed` · `Retrying` · `Waiting` · `Uploading` · `Receiving` · `Transcribing` · `Filling in` · `Summarizing` · `Importing` · `Recording` ·
   `Waiting for Drive` (`NEEDS_AUTH`) · `Needs permission` · `Waiting for model` · `Storage full` · `Too short` · `Waiting for iCloud` · `Waiting for folder` ·
   `Unknown` (ko `완료` · `실패` · `재시도 대기` · `대기` · `업로드 중` · `받는 중` · `전사 중` · `채우는 중` · `요약하는 중` · `가져오는 중` · `녹음 중` · `Drive 연결 대기` · `허용 필요` ·
   `모델 대기` · `저장 공간 부족` · `너무 짧음` · `iCloud 대기` · `폴더 대기` · `알 수 없음`); the code names below are the states. **A done row wears no badge** (2026-11-04, user decision — a `Done` on every finished
   row said nothing): the ledger has no status column — its header reads `Time` · `Title` · `Length` on every list — and a row in any other
   state wears its badge under its title, in the preview line's place, at its own width; once the row is done the badge goes and the preview
   comes back. The row's spoken sentence still says its state, `Done` included. A word wider than the title column wraps inside its badge
   onto a second line (centred, never cut). A word too long for its line breaks only at the language's own hyphenation points, with a hyphen (2026-10-11 — badges
   and banner lines; Compose Desktop has no hyphenation, so Windows only wraps between words there). Status words written in Hangul, Kana or
   Han characters are set in the sans face, not the mono one — mono has no such glyphs and leaves full-width gaps (`업로드  중`); Latin words, times and
   counts stay mono (Apple sets a whole string with such characters in sans, counts included). The notice banner says `Waiting for Drive: 3` for uploads that wait for Drive (on a window narrower than 600 pt/dp every
   banner line gives its sentence the full width, with its button end-aligned under it — 2026-10-11, both phones). The banner wears no badge
   (2026-11-05, user decision): beside its button, at the button's size, `Failed` read as a second button that did nothing, and the line's
   colour — red for a failure, the warning's for a wait — and the rows' own badges already say the state. Under the title, a row whose
   recording has a transcript on this device shows its first words on one secondary line (`core.previews`; phones and the desktop Details lists
   2026-10-08, the popover and tray ledgers too since 2026-10-28, so the short list and the Details list read alike). In the desktop Details lists only the open row carries its reason, its diagnostic line and its
   actions (`Download model`, `Retry` by the ledger's rule, `Check the key`, `Open Drive storage` on a full Drive) — the other rows are title,
   preview or badge, time and length only (2026-10-11). The open row's band appears only when it has something to say or fix: `Delete` moved to the
   detail's More menu (2026-10-15, user decision — a finished row's band held Delete alone, a wide empty strip that read as an accordion to
   collapse). The Details list is a selection, not an accordion: clicking the open row again — or a search hit or a tray or popover row
   for it — changes nothing, with no reload and no flicker.
   **Three things happening elsewhere** (2026-09-04, §3 "Recordings from other devices") are read **before** the job state mapping — none of the three is a job of this
   device, so they cannot be read from the queue: `RECEIVING` (being received from the watch = `receiving`; its `status = recording`, so
   left alone it would show as `REC`) · `UPLOADING` (another device is uploading = `remoteUploading`; the **same
   word** as this device's upload — the badge says what, not where) · `TRANSCRIBING` (another device is transcribing = `remotePending` with
   `transcribe`). All three are accent. `RECEIVING` offers **nothing but its page** (its `Delete` disabled with the reason, no retry or Drive link — the
   transfer is still writing it; 2026-10-08: this sentence follows the shells, which all open the detail). Another device's `UPLOADING` has no retry or Drive link, but offers Delete (2026-10-08, four shells): the adopted-row dialog,
   which deletes the folder from Drive (§3 "Retention · deletion"). `TRANSCRIBING` is like an adopted `DONE`
   row (details · delete). The length column keeps the placeholder used when there is no `durationSec` (it does not make up `0:00`).
   In the header count, the first two count as `Waiting` and `TRANSCRIBING` is not counted. `NEEDS_AUTH` waiting for a Drive connection (badge `Waiting for Drive`, 2026-10-08) also counts as `Waiting` — it is work that resumes by itself once Drive is connected, not a failure (2026-09-29, both phones).
   The spoken states are `Receiving from the watch` · `Uploading on another device` · `Transcribing on another device` (§7).
   **A recording being filled in** (2026-10-15, user decision; §8 "Titles and speaker names") — in the core's `observeFills()`, whether a
   publication or the detail asked — shows `Filling in` (accent, with the 8 pt square loader to its left) on every list: the phones, the popover and tray ledgers, and the desktop Details lists. It is read after `REC` and
   `RECEIVING` and ahead of everything else — the other things happening elsewhere and the job state mapping — and the row goes back to
   what its job says when the run ends. The header count and the row's actions still go by the job state. The row's spoken sentence says
   `Filling in` too, so a screen reader hears what the badge shows.
   **A recording being organized** (2026-10-29, user report — Summarize again from the detail left the list saying `Done` while the
   detail still said `Summarizing…`; §8 "Organizing") — in the core's `notes.observeOrganizing()`, the final pass or `Summarize again`, the
   same reading as the detail's `Summarizing…` — shows `Summarizing` (accent, with the square loader, as `Filling in`) where the row would
   say `Done`, on every list, until the pass ends, however it ends; then `Done` again. Any other state stays as it is — a part organized
   while recording leaves `Recording`, a transcription still running leaves its own word — and a fill is read first. The header count
   and the row's actions go by the job state; the spoken sentence says `Summarizing`. The watches show no notes, so they have no such row.
   **A row opens its recording's page** (2026-10-28, user decision, every list: phones, popover, tray and Details lists — a tap that only
   expanded the row, then a second tap on `Details`, was one step too many). A row carries no buttons; the popover's and tray's bring the
   Details window to the front at the recording. What can be done about a recording is on its page: `Open in Drive` (when there is a link; the desktops'
   `Show in Finder` / `Open the folder` for an iCloud or local-folder recording) and `Delete` (disabled with the reason while recording or
   importing; an upload, this device's or another's, offers it since 2026-10-08 — the core stops a running upload first, §3
   "Retention · deletion" — and so does a recording receiving from the watch since 2026-10-30) are the More menu's last two groups ("Detail header and More menu" below). A recording with no transcript has its
   **fixes** — the waiting line, the reason with its diagnostic, and the buttons in one flow that wraps onto further lines (no vertical listing):
   `Download model` · `Open Drive storage` (a full Drive) · `Review transfers` (the iPhone, a job waiting for the transfer consent) · `Retry` (**in the
   failure states `FAILED` · `NEEDS_AUTH` · `NEEDS_SPACE`, and in `RETRY`, which waits for backoff after a failure** (all four shells, 2026-09-04;
   excluding `TRANSCRIBING`, where the provider is transcribing — that is someone else's clock) **only**) · `Check the key` (`AUTH_REJECTED`). On
   the phones they stand centred under the page's transcript notice, and for a failed or waiting job their reason — or, while the model
   downloads, its progress — takes the place of the sentence that sent the user to the list; a recording waiting for Drive keeps its
   `Connect Drive` alone. On the desktops they
   stand under the open row of the Details list, beside the page (above). A delete from the page closes it, and the list says how it went.
   Tapping the list tab while the detail is open closes the detail first (Android; the iPhone detail is a sheet that covers the tab bar). In the detail, the original is the main content: the transcript is layered on top of **local part playback** (play/pause + an `elapsed / total length` mono clock; a playhead moves over the waveform (the parts decoded into peaks of 0.25-second windows; the played section is accent), and dragging or tapping the waveform seeks to that time — Apple · Android · Windows 2026-09-03; the track is `mix` if there is one, otherwise `mono`; if the file is not on this device, `No audio on this device`). All four shells (2026-09-03; Apple uses a RecKit shared view + AVQueuePlayer, Android uses media3 ExoPlayer, Windows has the bundled ffmpeg decode to PCM and plays it through `SourceDataLine` — the JVM cannot decode AAC). For an uploaded recording, parts that are not local are fetched from Drive with `core.audio()` (`Fetching from Drive…`/`Could not fetch from Drive`). **There is no text while fetching** (2026-09-26, four shells): the waveform's place holds the
**waveform loader** (§9 "Motion" — a 10-cell band in the secondary text color passes one cell at a time from left to right over short ghost ticks in the grid
color), and the play button's place holds **button-shaped progress** (an accent border the same size as the button fills with accent in proportion to the bytes received,
and when it is full, that spot becomes the play button). Progress rises part by part (the core's
`audio(recordingId, progress)` reports the bytes received against the total bytes of the parts to be sent). For a recording fetched from Drive, once the peaks
are ready, the bars rise once from the center line, starting from the left (0.75 seconds; immediately with reduce motion). With reduce motion (Android · Apple), the band
stops and `Fetching from Drive…` is written again — Windows does not know that signal, so its band always runs. Screen readers read the progress cell as
`Fetching from Drive…` and a percentage. Until the fetch decision is made, the play button is not shown; if only part of the audio was fetched, only the contiguous leading part plays.
**The waveform is decoded only once** (2026-09-27, four shells): the shell stores the peaks it decoded as the core's `WaveformPeaks` (`waveform.v1` — `RWF1`, the window count,
16 bits per window) next to the parts in the recording folder (`core.recordings.saveWaveform`), and opening the detail reads that first
(`core.recordings.waveform`; if the window count differs from the selection being decoded this time, it decodes again). When a recording finishes on this device (on a phone, when the watch recording
has been fully received), it is precomputed in the background. While decoding because there is none, the waveform's place holds the **waveform loader** instead of a flat line (which reads as silence)
(ghost ticks only with reduce motion; screen reader `Loading waveform…`), and the play button stays as it is. This file is not uploaded; it survives the 7-day local audio
cleanup (which deletes only the parts), so the waveform is drawn even before the audio is fetched from Drive again, and it is deleted together with the recording. While recording on this device, playback is not offered. There is no "Upload now" (2026-09-02:
   a recording without jobs does not need uploading, and waiting jobs run at their time). The menu bar and tray popovers and the desktop detail window use the same ledger
   — **they read 20 rows at a time and add the next 20 rows when the last row becomes visible** (infinite scroll; 2026-09-04, previously the popover and detail window showed the 5 most recent rows).
   **On Android and iPhone, the detail's playback area is fixed below the body** (2026-09-10). Only the transcript body scrolls; below the waveform,
   elapsed/total length is on the left and the play/pause button at the right edge. In both states the button's minimum width is 120pt on iPhone and
   120dp on Android, and on Android the button is at least 48dp tall. The playback area does not cover the body. The audio download failure notice is
   shown below the mobile playback controls, which keeps the button right-aligned.
   **macOS and Windows keep the existing top playback area and the desktop window and split layouts.**
   All four shells offer transcript text selection, copy all and seeking by utterance time, and search titles and transcripts (**Search** below,
   2026-10-07 — until then no transcript search button or field was shown).
   Copy all is a row of **Share** (below, 2026-10-07; until then a text-less copy icon left of `Rename` in the header). Its accessibility name is
   `Copy all`, and after copying, a check mark and the accessibility name `Copied` signal completion. It copies the whole original text with the times.
   Seeking by time is disabled while recording and while audio is being checked or downloaded, and times outside the range of audio actually held are disabled too. Copy is offered whether or not there is audio.
   Utterance groups are cached when the result changes, and long utterances from the same speaker are also split, starting at the next segment, at a 60-second or 1,200-character
   threshold and shown in a lazy list (a single segment returned by the provider is itself never split). The whole
   string is not re-joined on every playback clock tick. Android and Windows waveforms have visible keyboard focus and 5-second left/right seeking.
   All four shells observe job, step and recording changes in an open detail and refresh the transcription result.
   When only the transcript or the title changes, the playback and reading positions are not reset. Recording state and audio parts are observed separately from the transcript,
   so when a recording ends or parts are added while the detail is open, the playback area updates without reopening the screen.
   iPhone and macOS stop existing playback first, in the recording start preparation step, and then start capture. Until capture has fully stopped,
   playback and seeking are blocked, and the block is also released when starting the recording fails. Android stops playback when a recording starts on this device,
   and blocks playback and seeking (waveform · utterance times) while recording. The start and end of other recordings are also reflected in an open detail.
   It distinguishes waiting for transcription / no transcription step / job failed / read failed / empty transcript / body. A recording whose upload
   waits for Drive says `Waiting for Drive. Connect Drive to upload and transcribe.` with a centred `Connect Drive` button, instead of pointing back to
   the list (2026-10-08). A read failure offers reading the result
   again. On an explicit retry, if the local transcript is corrupted, the remote copy is fetched through the existing Drive path, verified, and then
   swapped in. If a newer valid local result appears during the download, that result is kept. Normal lookups are local-first, and healthy
   files are not downloaded again. An empty transcript offers a notice to play the recording. While playback is preparing or buffering, no separate notice text
   is added, so the player height and the position of the surrounding content do not change. Real playback failures are shown on screen and retried on the next
   playback request. Windows also shows ffmpeg's abnormal exit and exit-wait timeout as failures, excluding exits caused by the user's
   stop or seek. The detail header has the title and, at its end, `Share` and `More` (**Detail header and More menu** below, 2026-10-07), in one row
   (2026-10-08): Android has no `Close` button — the system back and re-tapping the list tab close the detail; the iPhone sheet has a quiet `xmark`
   icon button (`Close`) after `More` and stays swipe-dismissable except while an edit has unsaved changes. Internal IDs
   are not shown (2026-09-29 — they are not information for the user to read).
   The list's first read shows a loading notice, and a truly empty list shows a notice that this is where recordings collect (desktop windows also show a start recording button, §9 screen principle 8).
   (2026-09-03: the parts table in rows was removed — part numbers, tracks, bytes and sha are not shown to the user)
   The detail additions of 2026-10-07 (§3 "Metadata", §8 "Editing" · "Exports", §10 "Re-transcription" · "Search" · "Shared rules for the shells") keep
   the rule above: the original stays the main content, the transcript a layer beside it, and nothing is offered on the user's behalf.
   - **The same list on every surface** (2026-10-15, flow-parity pass): the desktop Details windows' headers count like the phones' list
     header — `12 · 2 waiting · 1 failed` — and their rows are time · title (with its preview or its badge) · length; the popover and tray ledgers say `Loading…`
     before their first read, as the lists do. The fixes of a job waiting on the provider draw `Waiting for the transcription result —
     12 min elapsed` on every shell (the phones' page, the Details windows' open row), and a `Retry pending` reason is in the warning tone, not red.
     `Retry` on a recording waiting for Drive (`NEEDS_AUTH`) runs the Drive fix — the sign-in — instead of queuing a retry that cannot pass, and the
     list banner's `Connect Drive` starts the sign-in as the detail's does; a retry the core refuses says `This cannot be retried right now`.
     What a list or page action did is said above the list — the Details windows included; a delete that went as asked is not announced (the row leaving says it), and one the core answers `Busy` for says `Still
     transcribing on this device — try again once it has finished`. The banner's count line is `Recordings waiting: 3`. A full Drive's
     fixes offer `Open Drive storage`, and the Details windows' More menu has `Open in Drive` (Drive) or `Show in Finder` /
     `Open the folder` (a local folder) for the open recording.
   - **Import**: phones put an `Import` icon button at the end of the list header (accessibility `Import audio`), which opens the system picker for audio
     and video; the share sheet reaches it too (Android lists `Recly` for audio and video, iPhone has the share extension `Import to Recly`, which only saves the file into the app group's inbox, says `Open Recly to import.` and closes — it does
     not open the app; Recly imports the inbox when it next opens or becomes active). The Mac's
     Details list header has `Import audio…` (⌘I — a menu-bar app has no File menu) and takes dropped files; Windows has it as an icon button in the Details list
     header (`Import audio…` on hover) and in the tray menu, and takes files dropped on the window. The recording appears at once as a ledger row in `IMPORTING` (accent + the square
     loader), titled with the file name without its extension, and then goes on like any recording — no title dialog. A failure says
     `Could not import this file` with the core's reason, on the row or, without one, as a notice. Several files are imported one after another, each
     its own row.
   - **Search**: phones put a field at the top of the list (Android a Blueprint field, `inputBorder`, radius 4, a leading search icon and a trailing
     clear `×`; iPhone the same field, RecKit's `ListSearchField`), the Mac and Windows Details windows above their list; the popover and tray ledgers have none.
     Placeholder `Search titles and transcripts`, 200 ms after the last keystroke, at most 50 results. While the field has text the results replace the
     ledger: the time column · the title with its matches tinted · up to two snippet lines (secondary; a match's background is the accent at 16 %) · the
     mono time of the first transcript hit at the row end. A result opens the detail at that hit, every match tinted, with the **find bar** at the top of
     the transcript — `‹  2 / 7  ›` and a close `×`; the arrows move between matches and do not seek; closing it removes the tints. Phones get the find
     bar only from search; on the desktops ⌘F / Ctrl+F also opens it for the open transcript, with a query field of its own (2026-10-15, both desktops), or else
     focuses the list's field. No results: the centred
     `No recordings match` over the dimmed `Search looks in titles and in transcripts on this device.`
   - **Detail header and More menu**: at the header's end, two icon buttons, `Share` and `More` (Windows: `Export…` and `More`, each named on hover; the Mac
     keeps `Share` in the window toolbar and `⋯` in the detail header). `More` lists, in two groups parted by a hairline (2026-10-10, the same
     on every shell): `Rename` · `Edit transcript` · `Transcribe again` · `Version history` (2026-11-04, §9 "Transcript reader"); `Summarize` (`Summarize again` once there are notes) · `Edit summary` · `Fill in title` ·
     `Fill in speaker names` (§9 "AI view"; the group is absent where ChatGPT is not offered). Asking about the recording, and changing it
     by asking, is the composer at the foot of the page, not a menu item (2026-11-04, §9 "Ask").
     Two more groups follow (the desktops 2026-10-15, the phones 2026-10-28): the recording's folder — `Open in Drive` (when there is a link), or on
     the desktops `Show in Finder` / `Open the folder` — and last, the red `Delete`, which opens the delete dialog over the page (§3 "Deleting in the
     app"; no keyboard shortcut, user decision; disabled with `Still recording` or the importing word while the recording is being written). The menu
     is never cut short: it may be as tall as the window. An item that cannot run now stays in the menu, disabled, with the reason as its second line —
     `No transcript yet` or `Transcribing…`; `Transcription is off in Settings`; `Not uploaded yet` (`Transcribe again` on a recording that has not
     reached the storage) or `Waiting for Drive` (its pending job waits for a Drive connection); `Still recording` while it is being written — for
     every item, and More is shown then too (2026-10-10). The items
     stay disabled while any job of the recording is unsettled, but `Transcribing…` is said only while a transcription of it is queued or running
     (2026-10-08); `No audio on this device` — so the menu says why instead of hiding it. A start the core still refuses shows the same
     reason for a few seconds under the header; nothing is silently ignored (2026-10-08).
   - **Share / export**: on phones `Share` opens a bottom sheet titled `Share`, one row per format (icon · label · format): `Transcript`
     (`Text · .txt`), `Transcript for note apps` (`Markdown · .md`), `Subtitles` (`SubRip · .srt`), `Subtitles for the web` (`WebVTT · .vtt`), `Audio`
     (`M4A`), then `Copy all`. A file row calls `exportFile` and shows `LoadingText` `Preparing…` in its trailing area until the system share sheet
     opens with the file. Rows that need a transcript are disabled with `No transcript yet`, `Audio` with `No audio on this device`, and every
     row — `Audio` included — with `Still recording` while it is being written (2026-10-15, every shell). The Mac's toolbar
     `Share` menu has the same formats (`NSSharingServicePicker` under the button), `Copy all` and `Save as…` (`NSSavePanel`, the core's file name);
     Windows' `Export…` has the five formats, each a save dialog with the core's file name, and `Copy all`.
   - **Transcript reader**: while playing, the utterance group under the playhead gets a 2 px accent bar on its start edge and an accent time button;
     the text stays the body color and no other row is dimmed. The list keeps the active group in its upper third (200 ms, instant with reduce motion).
     If the user scrolls during playback, following pauses and a **`Back to playback`** pill (accent outline, radius 8, height 32, centred above the
     player) appears; tapping it scrolls back and follows again, and it goes away when playback stops. **Speaker badges**: each group header shows its
     speaker as a quiet badge (radius 2, secondary border) — the name the user gave (sans) or the id `S1` (mono) — and tapping it opens the speaker menu,
     in reading mode too — disabled with `Transcribing…` while a transcription of the recording runs (2026-10-15, every shell). A transcript
     without speakers shows no badge, and there is no legend: speakers are told apart by label only, with **no speaker
     colours** — not on the waveform bars, not as tinted rows (2026-10-02 user decision, restated 2026-10-07). While a re-transcription runs, the old text
     stays under a one-line status, the square loader and `Transcribing again…` (external) or `Transcribing on this device` (local), until the new
     transcript replaces it (the reading position goes back to the top only if the user had not scrolled). A group's segments
     run on as the transcript file joins them (§8 "Result files"): nothing between Han, Kana or full-width punctuation, a space
     elsewhere — so the find bar finds a Japanese or Chinese phrase that crosses two segments; the list's first words
     (`core.previews`) join the same way (2026-11-05, every shell; `TranscriptDocument.separator` for a reader that builds its own groups).
   - **After an answer's changes** (2026-11-04, §9 "Ask"). The words of each segment it changed are tinted the way a search match is —
     the accent at 16 % behind them (`TranscriptDocument.segmentRanges` where the reader draws the core's blocks, Android and Windows; the
     Apple reader finds them in its own paragraphs, `TranscriptMatch.segments`) — for as long as the answer is on screen. No other mark.
   - **Version history** (2026-11-04, §8 "Versions"). More → `Version history`, in the first group after `Transcribe again`, disabled
     with the reasons `Edit transcript` has. A sheet on the phones (a bottom sheet on iPhone, a dialog on Android) and a modal dialog on
     the desktops: the title `Version history` with a ✕, then one row per version, newest first — what made it (`Transcribed`, `Edited`,
     `Corrected`, `Restored`, `Changed on another device`) over its date and time (the device's locale and time zone),
     secondary — and, on every row but the first (the transcript shown, which has no button and no label), a quiet `Restore` at its end, at the status badge's size (2026-11-04, "Component measurements")
     (accessibility `Restore the version from {date}`), `Restoring…` while it runs. No confirmation: the version replaced is kept, and the
     first row of the list undoes it. A restore closes the sheet and shows the transcript; refused, it says why under the list
     (`Transcribing…`, or `Could not restore this version`). Under the rows, secondary: `This device keeps the last 20 versions. Restoring
     one saves it as the transcript and keeps the one it replaces.` The watches have none.
   - **Editing and speakers**: the speaker menu (from a badge) has `Rename speaker` and `Change speaker for this line` → every speaker by name or id,
     and `New speaker`. `Rename speaker` is a dialog — `Speaker name`, the field `Name` prefilled, `Cancel` · `Save`; an empty name clears it and the id
     shows again. Changes from the menu save at once (`editTranscript`, inline `Saving…`; no `✓` after — the change shows itself, 2026-10-30). **Edit mode** (More → `Edit transcript`) turns the
     transcript into one plain text field per segment, finer than the reading groups, each with its time button (it seeks; the player stays usable) and
     its speaker badge (the menu acts on the draft; a transcript without speakers offers `Add speaker` on each line). The header reads `Edit transcript`
     with end-aligned `Cancel` · `Save` (`Save` accent; `Done` alone while nothing changed); on phones they sit below the content, above the keyboard, as
     in principle 3. `Save` → `Saving…` → reading mode. Leaving with changes asks `Discard your changes?` / `Your edits to this transcript will be
     lost.` with `Keep editing` · `Discard` — by any route: Back, another tab, re-tapping the list tab, another row, a search hit, the
     popover or tray row, closing the window (2026-10-15, every shell); a draft belongs to its recording and is never saved into another. Editing is unavailable while a transcription job of the recording runs (reason `Transcribing…`). The
     editor's footer (secondary, 12) says `Saving updates the transcript files in your storage. It does not start your agent again.` — with iCloud or a
     local folder only its first sentence, because the agent line is about recly-events on Drive (§15 §9).
   - **Playback**: one quiet chip shows the speed (`1×`, mono) and opens a menu — `0.75×` `1×` `1.25×` `1.5×` `1.75×` `2×` (`✓` on the current one) and
     a toggle row `Skip silence`. With skip silence on, the chip carries a small accent dot at its top-end corner (accessibility value
     `Speed 1.5×, skip silence on`). Pitch is preserved, and both are this device's preferences, not synced. Skip silence seeks over the core's
     `SilenceRanges` (§10 "Shared rules for the shells"); the clock always shows the real position in the recording. Phones: the waveform, then
     elapsed / total (start) · the speed chip · Play (end, ≥ 120). Desktop: Play · elapsed / total · the speed chip.
3. **Workflow editor = node graph** — **retired (2026-09-24)**: the user workflow editor and list were removed. The sentences about the editor and
   list are a record; the general layout rules at the end (from "iPhone supports portrait and left/right landscape") and the unsaved key
   input rule remain valid. Record: trigger (device) → step nodes → end. Nodes are square, connectors straight, and the selected node has an
   accent border. Steps are added with `+` on a connector. If there is already a `drive.upload`, `Drive upload` in the add menu is disabled
   (2026-09-04: a second upload does nothing if it targets the same folder, and if it targets a different folder it becomes a copy that later steps do not know about — webhooks and transcription
   read only the last upload; this is an editor rule and the parser does not block it). Webhooks are one per endpoint, so several of them are natural.
   On mobile, Save and Cancel sit below the input area and account for the keyboard and the safe area. While typing, the graph collapses and the input area
   scrolls. The transfer consent notice can be checked even while typing. Errors are explained in the scroll area and take the user to the related input area.
   With large text, buttons wrap, and the Android recording screen at small heights and with large text can scroll.
   Next to `New workflow` at the top of the workflow list is a borderless info icon. Its accessibility name and desktop
   tooltip are `How to set up transcription`. On mobile a bottom sheet, and on desktop a popover attached to the
   icon, explains Drive connection → transcription step → provider key → workflow selection. Opening the guide does not
   rearrange the list, and even on narrow screens the help and create buttons stay in the same right-hand action area. It does not block the first run.
   Apple screens that place an X close button at the top right of the guide center the title and the button vertically in the same row.
   In all four shells, the workflow list enters editing through each item's `Edit` button. The name and description area is
   information with no click action, and `Use` and delete are independent actions. `Edit` and `Use` are shown as blue
   accent buttons. In the mobile list, `Edit` is right-aligned together with delete, immediately to its left, with a minimum width of 96pt on iPhone
   and 96dp on Android. `Use` is on the left, and when the actions wrap with large text, the edit · delete area stays right-aligned.
   The item in use has delete disabled, and the list does not add a notice telling the user to choose another workflow
   first. Edit follows the existing unsaved-changes protection procedure.
   iPhone supports portrait and left/right landscape, and at low heights and with accessibility text sizes the recording screen scrolls.
   On Android, narrow headers and large text separate the title from the action row, and tab names show up to two lines.
   On short landscape screens, the tab icon row is omitted and the waveform and the playback clock are placed side by side. When the keyboard opens, the editing header that
   duplicates the tab bar collapses to make room for the save area. Long Apple button labels reflow to at most three lines within the screen width.
   Apple Watch scrolls its main screen and wraps status text, and Wear also allows multiple lines for long workflow names and transfer status.
   The discard confirmation for unsaved workflow input was retired together with the editor (record). The remaining unsaved input is the API key
   field of the recording processing settings, and all four shells discard it **without confirmation** (code checked 2026-09-29): `Cancel` during `Replace key` and choosing another provider (the field
   switches to that provider's) clear the entered value, and coming back to the same provider does not restore it. `Cancel` on the settings draft only reverts to the saved
   settings, so if the provider is unchanged the key field is unchanged too.
   On mobile, switching tabs preserves drafts, and Android's back applies only to the current tab.
4. **Settings = sectioned table**: Account / Language / Theme / Capture (per platform) / Uploads (phone) / Recording processing / Settings file (desktop) / Privacy (phone) / About (version · build · device ID · open-source notices, mono; the desktops add the `Privacy Policy` link, which the phones keep under Privacy — 2026-10-15; no `Open data folder` since 2026-10-29, user decision: the privacy policy gives the folder's path) — in this order, and a section the shell does not have is skipped (2026-09-29).
   The settings file — export and import of the recording processing settings — is a utility, so the desktops show it as a section of its own after the features,
   ChatGPT included ("AI view"); the phones keep it at the end of Recording processing (2026-10-06). **Theme**
   is three chips common to all four shells, `System default` · `Light` · `Dark`, and like language it is a local setting of this
   device — when unset, it follows the system's `prefers-color-scheme` (Windows 2026-09-01, the other three 2026-09-04).
   Settings hold no technical values (segment length and the like) — values the user cannot change are not shown (2026-09-04).
   The secondary description under a row uses small sans-serif (`12sp`, scaling with the user's font size), the secondary color, and 16 left/right / 8 top/bottom spacing.
   Settings that pick one item from a growing list — `App language`, and recording processing's `Provider` · `Spoken language` — are a **dropdown** at the row end
   in all four shells (2026-09-29): a box shaped like a quiet button with the current value and `▾`; tapping it opens the list (on Android and Windows a square popup with the same
   border and radius, no motion; on Apple the platform menu), and the chosen item gets the same `✓` as chips. For accessibility it is one
   element — the name is the row title, the value is the current value, the role is button. A value with nothing to choose (`Speech recognition model … Qwen3-ASR 0.6B`) has no
   box, only secondary-color text, so it looks different from a choice. A choice among only three (theme, transcription method) stays as chips. On phones (Android · iPhone),
   this chip row **fills** its line (2026-09-29): so that the chips alone do not float on the left of a screen where every other control sits at the right edge.
   If all chips fit at the same width, they share the line evenly; if a long name (`System default`) keeps them from fitting, the remaining
   space is added equally to each chip's own width — no chip gets narrower than its own width. If they do not fit on one line, they wrap, and each line is filled (Android
   `FillRow`, Apple `FillLayout`). In desktop windows the three words would stretch to the panel edge, so they stay left-aligned.
   The Drive connection status also uses the common settings row. On the right is a single quiet `Disconnect` button (2026-10-08: no longer red — disconnecting deletes no recording), and one confirmation dialog,
   whose confirm button is the primary one, completes it. Signed out, the row's `Connect Drive` is an accent outline button on every shell, as the
   local folder's `Choose folder` / `Change folder` is in every state (2026-10-15). What a connect or a disconnect did is said under the Drive row
   in Settings — `Could not connect Drive` in the danger tone, without the platform's raw reason, and no modal panel; the popover's or tray's
   status line may carry a short copy (2026-10-15, every shell). Google Drive and iCloud store recordings in a folder a
   month (`recly/memo/{{yyyy}}-{{MM}}`) and show no folder setting; only with a **local folder** is the folder a choice — two chips, `Monthly folders`
   (`recly/memo/{{yyyy}}-{{MM}}`) and `One folder` (`recly/memo`), with today's resolved path in mono under them, shown only while the storage is
   the local folder (2026-10-09, user decision; the core's `ProcessingStorage.uploadFolder()`). The stored value is still the template, and a value
   set elsewhere shows as Monthly and is left untouched until a chip is tapped. Android settings fields are the same Blueprint field as search and `Vocabulary` (2026-10-08).
   Windows says nothing about its capture helper while it works; a helper that is missing or does not answer is one warning-tone line,
   `Recording can’t start on this PC. Reinstall Recly.`, and what went wrong stays in the log (`shell.ready`) (2026-10-09, user decision —
   no helper version, path or self-test in Settings).
   The outside shortcut that is always in place, `Microphone` → `Open System Settings`, is a quiet (gray) button — it is nothing to draw
   attention to. The desktops show that row in Capture whether or not access is on, with the guidance as its subtitle while it is off
   (Windows: `Open Windows Settings`; Windows reads the microphone setting again at every start, 2026-10-15). **A control whose only effect is to open a web page outside the app is a text link, not a button** (2026-10-09, user
   decision): the accent color, the size of the text it sits in (12 in a secondary line), a dotted underline in the accent color, no
   border or fill, 60 % opacity while pressed, the link role for accessibility and invisible padding up to the minimum target (`TextLink`
   among each shell's Blueprint components). `Privacy Policy` is the link itself, the row's only content; ChatGPT's `Manage usage` is the
   second line of the account row. Buttons stay for actions inside the app, and dialogs keep their
   own link style. When permission is denied, the recording screen shows a separate accent-colored `Open Settings` (2026-09-29, phones).
   Their text uses the same `14sp` token as the surrounding rows, buttons and links, and they keep the minimum click target (Apple · Windows 44, Android 48) and the user's font scaling.
   - **Vocabulary** (2026-10-07, §5 "Fixed processing settings"): a `Vocabulary` row right after `Spoken language` in all four shells, edited as chips — a
     field (`Add a name or term`) where Enter/Return or `Add` adds a chip, a remove `×` on each chip (accessibility `Remove {term}`), one chip per line of a
     paste — the row reads its label, then the chips, then the field (2026-10-15, every shell). Past 50 terms or 40 characters an inline
     warning-tone line says `Up to 50 terms, 40 characters each.` and the refused entry is cleared from the field. The description under it says where the
     list goes: `Names and terms to spell correctly. They are sent with the audio to {provider}.` (external), `Names and terms to spell correctly, used on
     this device.` (local), or `{provider} does not use a vocabulary.` / `On-device transcription does not use a vocabulary.` — the list is kept. It is part
     of the processing draft, so `Cancel` · `Save` appear when it changes (principle 8).
   - **On-device speaker separation** (2026-10-07, §15 "Android · Windows local transcription models"): in local mode, iPhone and Mac show the value-only
     row `Speaker model` → `pyannote community-1` (secondary text, no box — the models are bundled) and `Speakers are separated on this device.`; Android and
     Windows show `Speaker model` → `pyannote 3.0 · ERes2Net` with the speech model's states — a fresh download fetches both and its size is the sum, and a
     device that already has the speech model gets the speaker row's own block in the speech row's pattern — `The model is 41 MB.` and `Download model`
     (`Resume download` · progress) — and `Speakers are separated on this device, sentence by
     sentence.` (Qwen3-ASR gives segment times only, so a change of speaker inside one sentence is not split). These replace
     `On-device transcription does not separate speakers.` wherever the engine separates speakers. A missing speaker model never blocks a transcription
     — the transcript arrives without speakers — and a download starts only from the user's tap. The head count asked after stop (`People in the room`)
     is the speaker-count hint.
5. **Notifications · dialogs**: **title + one-line description + at most 2 buttons.** The processing state is inline (the button changes to "Saving…"), and on completion
   a badge. A two-way question does not get a third option. The detail's dialogs of 2026-10-07 keep this shape: `Transcribe again?` with one line built
   from the current settings — `With AssemblyAI · Korean.` or `With on-device transcription · Korean.`, plus ` Your edits are replaced.` when the transcript
   was edited or has speaker names — and `Cancel` · `Transcribe`; `Discard your changes?` (`Keep editing` · `Discard`); `Speaker name` (`Cancel` · `Save`); `Rename` opens `Recording title` with the field `Title` (`Cancel` · `Save`), the same field label as the
   title sheet after Stop (2026-10-15, every shell). The title sheet after Stop has `Discard recording` · `Save` — the red
   `Discard recording` deletes the recording that just ended, as `Cancel` did (§3 "Titles"; relabelled 2026-10-08, user decision). Its
   title field's placeholder is `Filled in automatically` while an empty title will be filled in at the publication — transcription on,
   ChatGPT signed in, the notes' consent given, and on iPhone the destination allowed — and `Untitled` otherwise (2026-10-29, user
   decision; §8 "Titles and speaker names"). There is no checkbox: the two of 2026-10-15 are gone.
   On the iPhone the title sheet after Stop, every dialog presented on a sheet of its own and the detail's `Share` sheet stand
   on the bottom edge — the screen's full width, only the top corners rounded, as the full-height sheets (the detail, Ask)
   do — over a dim, rising in the standard 200ms (at once with reduce motion). A question is closed by its answers only: no
   swipe, no tap on the dim. `Share`, a list with no answers, also closes with a tap on the dim (2026-10-29, user decision:
   iOS 26 floats a shorter system sheet as a card inset from both sides and the bottom), and so do the consent to organizing,
   whose `Not now` that tap is, and the one-time welcome after it on the same sheet (2026-11-30, §9 "Notes view").
6. **macOS menu bar**: a popover (glass allowed) with the record node and the timer (screen principle 1) + the recent ledger (infinite scroll, 20 rows at a time) + actions. The Windows tray has the same structure (a Compose
   popup window). While recording, a live waveform of the track being recorded (peaks of 0.1-second windows, recording color) runs beside the timer, right of it to the
   popover's edge; while idle the same strip is the empty track, a flat dot in `grid` per slot, and a recording fills it from the right (2026-11-04) — the iPhone
   recording screen has the same band under the timer (Apple 2026-09-03). The Windows tray popup has the same strip beside the timer — the helper
   sends peaks of 0.1-second windows as `level {peaks[]}` events (2026-09-03). The Android recording screen has the same band under the timer —
   it reads `MediaRecorder.getMaxAmplitude()` every 0.1 seconds (2026-09-03).
   The Mac also has the App Intents `Start recording` · `Stop recording`.
   There is no global keyboard shortcut (removed 2026-10-09, user decision).
7. **Watch**: mono timer + square start/stop, **one-line status**, recordings still waiting to transfer — while the transfer pass is finding the phone and handing over files,
   the same recordings are spoken as `Sending` (2026-09-04; tiles and complications follow the same rule).
   Waiting and sending are two questions the user asks about the same recordings, and only the transfer pass knows which one applies.
   Apple Watch always says `Waiting to send` (complication `Waiting`) until the phone acks (2026-10-05): `WCSession` cannot tell a queued file from one that is
   moving — `isTransferring` is true until delivery and the system may throttle it — so "sending" would be a guess.
   The transfer state shares the status line rather than taking a second one, and is said **without a count** — what the user asks is whether any recordings are left,
   and the number does not change what they do (2026-10-05, both watches, tiles and complications included). The line says one thing, in this order: what a stop had to report
   (a failure, a deferred save), what the recorder is doing, transfers the phone refused (Wear), then recordings still on the watch. Idle with nothing
   left, it is blank and keeps its height, because the hollow button already says the watch is ready. A stop that went as asked is not announced.
   The Galaxy Watch tile draws the app's square record node (outlined; filled with the inner square while recording), not a Material pill button,
   and says nothing when idle with nothing to send (2026-10-08).
   **Both watches alike** (2026-10-15): the screen reads timer (`00:00` when idle) → status line → record node; the recorder's words are the
   phones' — `Starting`, `Saving` — on the screen, the Galaxy Watch's tile and complication (the Apple Watch complication keeps its idle and
   recording looks: a widget timeline is too slow for a state that lasts a second); a recording that failed says `The recording failed` without the
   platform's reason; a transfer the phone refused says `Transfer failed`, tiles and complications included; the node is disabled while
   starting and saving. Haptics: start, stop, and the success haptic when the phone acks a recording's
   meta — the transfer is complete only then, not when the recording is queued. A tap on a complication never stops a recording (a face is
   brushed by accident): the Apple Watch's starts one when idle and only opens the app while recording; the Galaxy Watch's only opens the app,
   because its one-tap starts are the tile and `Recly Quick Rec`. The Galaxy Watch's setup guide (double home key) has no Apple Watch
   counterpart — the Action button is assigned in the system's own settings. After a permanent microphone deny, the Galaxy Watch adds a
   warning-tone line saying where in Settings to allow it.
8. **Button placement** (2026-09-25, common to mobile and desktop; directions are by start/end, so they flip in RTL):
   - A button group inside a form or settings block is **end-aligned (right)**. The confirming action is at the very end, and `Cancel` is right before it. In the recording processing
     settings, `Cancel` · `Save` appear **only when something has changed** — two disabled buttons do not take up room all the time, and their appearing
     is itself the signal that there is something to save.
   - Actions attached to one item go at the end of that item's row (Drive disconnect, deleting another provider's key). If the item spans several lines, they are end-aligned
     below it. Buttons right below an input field, value or notice (`Save key`, `Replace key` · `Delete`, `Download model`, the confirmation in the permission revocation notice) are also
     end-aligned below it. Groups of a different nature are separated by a heading (recording processing's `Settings file`: export · import).
   - A single recovery button below a centered notice (empty list, transcript load failure, microphone denied) is centered.
   - An empty list (2026-09-26) shows, in the vertical center of the space the list would take, one line in the body color (`No recordings yet`) and below it one dimmed line
     (`Recordings you make appear here.`), and a button is placed one step (24) away. Phones have `Record` in the tab bar right below, so they show no button;
     only desktop windows (Mac detail, Windows recording window) show `Start recording`. The short ledger in popovers and the tray shows only one line.
   - In the command row of the menu bar popover and the tray, the primary actions (start/stop · settings) are at the start, and secondary actions and quit at the end.
   - When dialog buttons do not fit on one line, they stack at full width and keep their order (primary action last).
   - A menu item that cannot run now is not hidden: it stays, disabled, with its reason as the item's second line (More, Share; 2026-10-07).

### AI view

Since 2026-10-30 the UI calls the notes `Summary` (Korean 요약) and the memo `Notes` (Korean 메모), after Notion's naming; this
document and the code keep "notes" and "memo".

2026-10-09 (§8 "AI requests"); 2026-10-28 (Summarize folded into the notes, §8 "Organizing"). Nothing about it is offered
unprompted (trend 1): there is no banner, and no button outside the More menu and Settings.

- **Settings → ChatGPT**, after Recording processing, laid out like the Drive rows. Signed out: `Use
  your ChatGPT plan` / `Summarize recordings with the plan you already have. Recly charges nothing for it.` with `Sign in with ChatGPT`
  (one of OpenAI's two recommended labels, checked 2026-11-30 — `Continue with ChatGPT` until 2026-11-30, when every sign-in became a new one, §15 §10). While the browser is open the button shows its processing state and a line
  `Finish signing in in your browser` has a quiet `Cancel`; when the system could not open a browser it says `Could not sign in to ChatGPT`
  with the detail `no browser opened` (2026-10-15, every shell). Signed in: the account's email / `Using your ChatGPT plan` with a quiet
  `Sign out` (no confirmation — signing in again restores it; when OpenAI did not confirm the revocation, a muted footnote under the
  account row says so, on every shell — 2026-10-11) and, under that line, the text link `Manage usage` (ChatGPT's usage
  settings, principle 4), then a `Model` picker of the plan's models (hidden when the list could not be read). Ended by OpenAI: the email / `OpenAI ended this sign-in. Sign in with ChatGPT
  again.` in the warning tone, with `Sign in with ChatGPT`. The footnote ends the section: what goes — the transcript text
  and the notes settings, never the audio — for notes and questions, and that they count toward the plan. The
  first sign-in on a device shows once `You’re using your ChatGPT plan` / `Summaries in Recly use your ChatGPT plan. You can manage usage in
  ChatGPT settings.` with `Manage usage` and `Got it`. The section holds the provider alone — its sign-in and its model — so that another
  AI provider can take its place later (2026-10-28, the user's direction); what the notes are asked for belongs to no provider and
  sits under `Summary`.
- **Settings → Summary** (2026-10-28), right after ChatGPT, signed in or not: `Summary instructions`, a field of two lines growing to eight
  (placeholder `e.g. Group to-dos by owner. Keep technical terms in English.`; under it `Every recording’s summary follows this.`);
  `Sections`, a label over every section the notes are made of (2026-10-29) — the built-in groups the user kept, then theirs — each
  the same row: a one-line `Section name` field, a `What goes in it` field of up to three lines and a quiet `Remove` (its accessibility
  label `Remove {name}`). A built-in group's fields hold its own words while the user has not changed them — its heading and what goes
  in it, in the app's language — and those words are their placeholders; a section of the user's own has the placeholders `e.g. Risks`
  and `e.g. Anything that could delay the launch, and who raised it.`. Under the rows a quiet `Add section` while the user has fewer
  than three of their own, which adds an empty section and focuses its name; then a quiet `Restore defaults` while a built-in group is
  removed, renamed or described anew, which brings the four back in their own words and leaves the user's sections as they are, saved
  at once; under them `The summary starts with an overview, then these sections. Each item shows when it was said.`. Then `About you`, a
  field of up to three lines (`Summaries and answers use this to judge what matters to you.`). The fields save when editing ends
  (`notes.setPreferences`, and About you as before); a built-in group's field left empty, or holding its own words, saves as its own and
  shows them again; a section of the user's own left without a name is not kept and goes from the list then; `Remove` saves at once.
  Return adds a line in the instructions and in what goes in a section, and ends a section's name and About you. A change applies to
  what is organized from then on; notes already made keep their sections until `Summarize again`.
- Both sections and the More items are absent where the core says `Unavailable` (§15 "China mainland App Store").
- **The detail.** More → `Summarize` — `Summarize again` once the recording has notes — then `Edit summary`,
  disabled with their reason like the other items: `No transcript yet`, `Transcribing…`, `Still recording`, `Sign in to ChatGPT in
  Settings`, `Summarizing…` (while `organizing`). `Summarize` asks no question — what the user edited or deleted stays — and selects the
  `Summary` chip; on iPhone the ChatGPT permission is asked first (`TRANSFER_CONSENT_REQUIRED`), then it goes on. After `Edit summary`, `Fill in title`
  and `Fill in speaker names` (2026-10-15, §8 "Titles and speaker names"; two items, the title and the names apart — `fillTitle`,
  `fillNames`) — each disabled with the first reason that applies, in this order: `Still recording`; `No transcript yet` (a transcript
  with nothing said included) or the reason of an unsettled job (`Transcribing…`); `Sign in to ChatGPT in Settings`; `Filling in…` while
  a fill of that half runs (`observeFills()` — a publication's too); then `Already has a title` (`Fill in title`, `FillNeeds.title` is
  false) or `No unnamed speakers` (`Fill in speaker names`, `FillNeeds.names` is false). They open no view: the title shows in the header
  and the names in the transcript. While a fill of the recording runs, from either item or at its publication, the line under
  the header says so with the square loader: `Filling in the title…`, `Filling in speaker names…`, or both lines, the title's first, when
  one request asks for both; it goes when the run ends, and steps aside while the transcript or the notes are edited, as the
  other lines there do. An item asked when there turned out to be nothing to fill says its own reason (`Already has a title` or `No
  unnamed speakers`) there for a few seconds. `Fill in speaker names` that ChatGPT answered without naming anyone — the transcript does
  not say who is who — says `No speaker names found in the transcript` the same muted way (2026-10-31: an answer, not a failure);
  `Fill in title` answered without a title says the failure sentence alone. A failure says `Could not fill in the title` or `Could not fill in speaker names`
  with the core's sentence under the header for a few seconds, as refused starts do (principle 2, "Detail header and More menu"); on
  iPhone the ChatGPT permission is asked first, as for `Summarize`.
- **The chips.** Chips under the header — at their own width, on the page under the
  header's line (2026-10-31: Android's filled band gave way to the iPhone's row), compact (2026-11-04, "Component measurements") — switch the body: `Transcript`,
  `Summary` once the recording has notes or `Summarize` was asked, and `Notes`, always there (2026-11-06, "Memo" below). The detail opens on `Transcript`; no chips while the transcript is edited, and while notes or the memo are edited they step aside only for the keyboard. The `Summary` body is §9 "Notes view": while the recording is
  organized here, the square loader and `Summarizing…` over the notes there are; a failure of `Summarize` (`RecordingNotes.failure`): a
  centred notice — the `CoreMessage` sentence, or `Could not summarize` with the detail — and one centred button: `Manage usage`
  (primary) for the usage limit, `Retry` (quiet) for the rest, none when the sentence already says to sign in or that the plan cannot be
  used; the notes there are stay under it. Under the notes, `ChatGPT · <model>` (secondary, 12) and the copy icon (2026-10-28; until then a
  quiet worded button) — `Copy all` to a screen reader, a check mark and `Copied` for a moment after it — which copies `notes.text` — the overview and every group with its heading, owners, due dates and `[HH:MM:SS]`.
- **Editing** (2026-10-28). More → `Edit summary`, right after `Summarize again`, only while the recording has notes (disabled
  `Summarizing…` while it is organized, `Still recording` while it records; absent while the transcript is being edited). It turns the
  `Summary` body into fields the way transcript editing does: the header `Edit summary`; the overview as one multi-line plain-text field when
  there is one; then each group's header over its items, each item one multi-line field holding its words, with its owner and due date
  muted under it, not editable, and no time button. `Cancel` · `Save` at the end (`Save` primary, `Done` alone while nothing changed; on
  phones under the fields, above the keyboard — and while the keyboard is up the `Transcript` / `Summary` chips step aside), `Saving…`
  → back to the notes (`notes.edit`). Two secondary lines under the fields: `An item you empty is deleted when you save.`, then where it
  goes — `Saving updates the summary in your storage, and your other devices show it.`, or `Saving keeps the summary on this device.` for a
  local folder or a recording not uploaded yet. Leaving with changes — Back, closing, the `Transcript` chip — asks `Discard your
  changes?` / `Your edits to this summary will be lost.` (`Keep editing` · `Discard`). Nothing marks an edited item afterwards.
- **Memo** (2026-10-30, §8 "Memo"). The `Notes` chip is always there and More has no item for it (2026-11-06, user decision: a memo can be
  typed or changed and the summary made again, so an empty one is not hidden behind More). On a recording with no memo it opens with its field
  focused, there being nothing to read; with one it shows the memo without the cursor in it, so a phone's
  keyboard does not come up over what is there to read. The `Notes` body is that field alone — one multi-line plain-text field
  filling the body, the placeholder `Agenda, who's there, what to keep track of` — saved as it is typed, 0.8 s after the last keystroke
  and when it is left (closing, another chip, another recording), so there is no `Save`, no `Cancel` and nothing that says it was saved;
  the field takes no more than the 2000 characters kept. Under it, secondary, `Read along when the summary is made.` — only while
  signed in to ChatGPT with organizing agreed to, the only time it is true. Nothing in the notes marks what came from the memo.
- **While it records** (2026-10-30). The recording screen of both phones, the Mac popover and the Windows tray show a `Notes` row under
  the recording's own lines while it records, there even when the memo is empty, its first line that says anything muted at its end. On
  the phones it opens the same field, focused, and its footnote under the title `Notes` — a bottom sheet on iPhone, as its other sheets there, a
  dialog on Android — with a primary `Done` that only closes it, the field having saved as it went; the popover and the tray,
  too small for a dialog over them, open the field under the row, focused, and a click on the row folds it again, with no `Done`: the
  field saves as it goes, and Stop or closing the popover keeps what was typed (2026-11-05, user decision). While the field is open, the
  row is only its name, without the box or the memo's first line. A click anywhere else in the popover or the tray, or the popover
  closing, takes the field's focus, so its box is not left blue (2026-11-05, user); the tray's popup is drawn anew when it opens. The watches have none: a memo is typed, and a watch's recording gets one on the phone or computer once it is there (the
  `Notes` chip, §8 "Memo").
- **Ask** (2026-10-10; 2026-11-04, user decision: one composer for questions and changes, §8 "Ask"). At the foot of the detail, on
  every shell — under the transcript or the summary on the desktops, over the player on the phones — a hairline, then on the surface,
  16 at the sides and 8 above and below: what the last request came to, then the composer. It is there wherever ChatGPT is offered and
  the recording has a transcript that says something — not while the transcript or the summary is being edited, and not on the
  `Notes` chip. The phones put the player away while the composer has the cursor, the keyboard leaving no room for both.
  - **The composer.** One field, a line that grows to six and then scrolls, the placeholder `Ask, or say what to change`, no more than
    `AskRequest.MAX` characters, and a primary `Send` at its end, enabled while the field says something. On the desktops Return sends
    and Shift+Return adds a line; on the phones the keyboard's Send sends, and a paste keeps its lines (another transcript is pasted
    whole). While the field has the cursor and is empty and nothing it came to is over it, the preset chips are over it, drawn as time buttons are ("Component measurements", 2026-11-04) (`Action
    items`, `Open questions`, `Translate to {language}`, `Feedback on how I spoke`, as `askPresets` allows); a tap asks.
    Sending empties the field. The chips go while an answer is up, so the bar stays low (2026-11-04); its ✕ brings them back.
    While a request runs the field stays on, so the next one can be typed, and only `Send` (and Return) waits for it (2026-11-04,
    user decision); the chips stay away until it is done. While nothing can be asked the field is off and says why in its placeholder: `Still recording`, `No transcript yet`, the reason of
    an unsettled job (`Transcribing…`), `Sign in to ChatGPT in Settings`. On iPhone the ChatGPT permission is asked first, as for
    `Summarize`.
  - **What it came to**, over the composer with a ✕ at its end that closes it (none while it runs): `Working…` with the square loader;
    the answer as selectable plain text with its line breaks, scrolling in its place past a third of the page's height, and never past
    240 on the phones and 320 on the desktops (2026-11-04: a short window keeps most of its transcript), then
    `ChatGPT · <model>` (secondary, 12) and the notes' copy icon; what it changed — `Changed: Transcript 2 · Summary 1` (secondary, only
    the documents it changed; a transcript's count is its lines and names, a summary's its items, those removed and the overview) with a
    quiet `Undo` at its end (`Undoing…` while it runs; refused, `Could not undo` under the header for a few seconds, as refused starts
    say); `Nothing changed` (secondary) when a change was asked and nothing was saved; or the failure notice the notes use (`Could not
    answer`, `Retry`). Each `[HH:MM:SS]` in an answer (`SummaryCitations`) plays the recording from that time (2026-10-10: seek and
    play): mono, accent, no underline — a dotted underline means a web page — with a target of at least the minimum each way, laid over
    the selectable text; where two targets overlap, the citation whose glyphs are nearest the tap wins; each has its own accessibility
    element `Play from 00:12:34`; past the recording's end, or with no audio, it is muted and inert; `Copy all` copies the brackets too.
  - **The changes on the page.** The transcript's tinted (§9 "Transcript reader" — "After an answer's changes"), and the summary's: an
    item changed or added, and an overview rewritten, have the same tint behind their words. When only one of the two changed, the body
    turns to it. The tints go with the answer: when it is closed or undone, when the transcript is edited or a version restored, or when
    another recording is opened — which also empties the field and drops the answer (2026-10-15). Edit summary, Version history, `Transcribe
    again` and `Summarize again` stay in More: the composer is the quick way, not the only one.
- **Elsewhere.** Share lists `Summary` (`.txt`, `notes.text`) after `Transcript for note apps`, disabled with `No summary yet`; a search hit
  shows a matching line of the notes as `Summary · …` and opens on the `Summary` chip when nothing else matched, and a matching line of
  the memo as `Notes · …`, opening on the `Notes` chip when only the memo matched; an unnamed `me` speaker is
  `Me` (§8 "Me and others").

### Notes view

2026-10-27 (§8 "Organizing", user decisions); 2026-10-28 (key points, the user's sections, editing). Nothing to switch on, and nothing
says provisional or edited: the notes simply change when a pass lands.

- **The detail** (Android phone, iPhone, Mac, Windows). The `Summary` chip's body (§9 "AI view"). The overview comes first (plain
  text), then the groups in the order `Decisions` · `To-dos` · `Key points` · `Questions` (2026-11-06, user decision: the Summary is a document to read,
  so what was settled and what is left to do come first, and its items are not sorted by time) — under the name the user gave a group, if
  they did — then the user's sections under their names, each a section header over its rows, on the page: no table fill and no
  lines between rows, the section headers part the groups (2026-10-31, the iPhone's on both phones). A group with no items is absent, header included; with no overview and no items there is no
  block and no empty state. The `Summarizing…` line or the failure notice stays on top.
- **A row** is one sentence, as tall as its words, 16 at the sides and 8 above and below (2026-10-31: at the touch minimum a list of one-line items
  read double-spaced): `<item> — <owner> · <due> <time>`, the owner (a speaker's given name, never a label) and the due date only when
  present, the due date muted. Last comes the item's time at the end of the sentence (2026-11-06, user decision; until then a button in a column of its own), in
  the recording's time format, monospace and muted. No-break spaces hold the owner, the due date and the time together, so they wrap
  as one block after the item's words and no dash or dot ends a line; with neither, the time holds to the last word (`NoteItem.rowOwner`, `rowDue`).
  An item with no time (§8 "Organizing") ends at its words, and stays where the pass wrote it among the others (2026-11-06, user decision).
  The time is a target over its words, at least the touch minimum each way and taking no room, as an answer's citation is (§9 "AI view"):
  a tap moves the playhead and leaves playing or paused as it was, as the transcript's does (2026-10-28; until then it also played, the
  citation path), accessibility `Go to 00:12:34`, and on Windows a stop for Tab that Enter or Space seeks with. While the recording records, when its audio is not
  held, or past the held audio it is only words.
- **The words are text to select** (2026-11-06, user decision), the overview's and the rows', as the transcript's are (§9 "Transcript reader"), the time at a
  row's end among them, so a copy says when. A press on the time still moves the playhead; a drag anywhere else selects, on Android after a long press, as
  the system's text does. Android and Windows select across the rows, and a copy keeps each on its line. The Mac selects within one row, or one
  transcript paragraph, at a time, SwiftUI's selection being per `Text`. On the iPhone SwiftUI offers no range: a long press gives the system's `Copy` and
  `Share` for that whole row or paragraph. `Copy all` takes the whole. A tap on a row does nothing: until 2026-11-06
  it opened the transcript's lines around the item under the row, which the Summary does not need, the time and the `Transcript` chip being the way to them. On Windows a row stays a stop for Tab, for its menu keys.
- **Delete**, no confirmation, and a deleted item never comes back (the core keeps a tombstone). Phones: swipe the row end-to-start
  (Android `SwipeToDismissBox` past 96; iPhone a leading drag of 88 or more — two touch targets each), uncovering, only while pulled, a danger strip
  as wide as the pull, with `Delete` in `onDanger` once it is past that; the row carries
  a `Delete` accessibility action. Desktops: the row's context menu `Delete` (Windows also the menu key and Shift+F10), red — it cannot be
  undone. On the Mac `Copy`, for what is selected, stands above it: selectable words take the right click for the system's text menu, so the row takes it
  first. Windows copies with Ctrl+C.
- **The record screen** (phones only). While recording, the groups (no overview, and no key points, which come after Stop) — the user's
  sections after `Questions` — sit under the live waveform, each newest first, and are hidden while empty;
  times are plain monospace words by elapsed time (`MM:SS`, `HH:MM:SS` past an hour); swipe deletes. Idle shows nothing. The Mac popover, the Windows tray popup and both watches show no notes (the memo row aside, §9 "AI view").
- **Lists.** A job with only its notes left (`StepReport.notesOnly`) reads `Done`: no reason line, no retry or countdown, and it does not disable the detail's transcript edits or fills. A notes step's error is never shown on a row.
- **Consent.** A Blueprint dialog `Recly summarizes while you record` / `While you're signed in to ChatGPT, Recly sends each recording's
  transcript text and your notes for it to your ChatGPT plan as you record and after you stop, lists its decisions, to-dos and questions, and fills in a missing
  title and the speakers' names. Audio is never sent. This counts toward your plan.` (the title and names since 2026-10-29, the memo since 2026-10-30), `Not now`
  (quiet; Esc on the Mac) · `Continue`
  (primary, default). `Not now` answers nothing, and so does closing it — back on Android, a tap outside it on the phones, closing the
  window on Windows: still signed in, nothing organized, and it asks again at the next start (2026-11-30, the user's call: `Sign out` had
  been the only way out of it; it stays in the account row).
  Shown after a successful ChatGPT sign-in when `needsConsent()` (before the one-time welcome), and at a start from the app's own UI — the
  record node, the Mac popover and Transcripts window, a meeting offer — when `needsConsent()`, before the iPhone's destinations check (§15
  "iPhone providers"), the consent reminder and the permission prompts; either answer goes on with the start. Widgets, tiles, launcher shortcuts, Siri and Shortcuts, Controls and the watches
  never ask. On the iPhone `Continue` also grants the ChatGPT transfer consent (§15). While that destination is not allowed yet, the dialog
  also carries the ChatGPT permission dialog's own disclosure under its text (`TransferDisclosureList`: `ChatGPT (OpenAI)`, `A third-party
  AI service. Recly does not operate it.`, the endpoint, what is sent, `Provider privacy information`, the training line, `How to turn it
  off`, the box `I turned off “Improve the model for everyone” in ChatGPT.` and `Permission covers future recordings on this device. You
  can withdraw it in Settings → Privacy.`; §15 "iPhone providers"), and `Continue` stays disabled until the box is ticked; allowed
  already — and on the Mac — it is as above. On Windows a meeting offer waits while it is up.
- Shell log events: Windows `shell.chatgpt.consent.failed`, `shell.notes.delete.failed`,
  `shell.notes.organize.failed`, `shell.notes.edit.failed`, `shell.notes.copy.failed`, `shell.notes.preferences.failed`; Android
  `shell.notes.organize.failed`, `shell.notes.edit.failed`; Apple `shell.notes.organize.failed`, `shell.notes.edit.failed`,
  `shell.notes.copy.failed`, `shell.notes.preferences.failed`, and `shell.chatgpt.summarize.failed` (kept by name) when granting the ChatGPT
  permission fails.

### Accessibility

The system's `reduce motion` · `prefers-color-scheme` · contrast · font size are applied automatically — **the app settings have no accessibility section,
and the default motion and light/dark behavior is the only behavior.** The only exception is `Theme` in §9 principle 4: the light/dark scheme alone can be chosen differently from the system by
the user (it is a preference, not an accessibility toggle), and high contrast and motion are still decided only by the system. **Every state is color + text** — nothing says anything by color alone.
**Red means only two things (2026-09-26)**: in states, only failure (`FAILED` and its reason), and in actions, only irreversible deletion (`Delete` for a recording, an API key or a note item (§9 "Notes view"), the confirm button of a delete
confirmation dialog). The recording state is the one other red — the record and stop nodes and `Recording` — because red is the recording colour,
not a warning; the desktop `Stop recording` belongs to it. Drive `Disconnect` is quiet (2026-10-08). A selected list row also shows a 2px accent bar on
its start edge, not only a tint. Node borders, transcript time boxes, quiet buttons and dropdown boxes keep at least 3:1 against the background in
light and dark, and a disabled quiet button has a dashed border and muted ink (2026-10-08). Waiting states (`NEEDS_MODEL` · `NEEDS_CONSENT` · `NEEDS_AUTH` · `NEEDS_SPACE`), down to the banner text and the reason among a recording's fixes, use the same
warning tone as the badge or a dimmed color, and never red. `Discard` (an edit) is not red either: it deletes no recording (2026-10-07).
**The tone of a status sentence** (2026-10-15, every shell): a failure — `Could not …`, `The recording failed`, a model download that
failed — is red; waiting, or blocked by something the user can act on (a disconnect still owed, a Drive permission, a model to fetch), is the
warning tone; an informational limitation (`… is not supported here`, `… is unavailable on this device`) is muted.
**Speakers are told apart by their label only** — no speaker colours anywhere (2026-10-02, restated 2026-10-07; screen principle 2 "Transcript reader"). **Korean does not break lines inside a word**: Android sets `WordBreak.Phrase` in the `LineBreak` of the app Typography
(the Compose default turns off Android 15+'s phrase-based line breaking for Korean), Windows (Compose Desktop)
has the string table insert U+2060 between Hangul syllables inside a word when the UI language is Korean (user text is left as is), and on Apple the default is already word-based.
**Size notation** in every shell uses decimal units: whole MB below 1,000 MB (`988 MB`), and GB with one decimal place from there up (`1.2 GB`). Tab order and
screen reader labels are resources (§7), and an element that opens a screen when pressed, like a row, states that role in its label (e.g. list row =
`row, button`).
**Disabled, focus and structure** (2026-10-15). A disabled control draws in `disabled` and, when it has an edge, a dashed one — buttons, chips,
switches, icon buttons, the find bar's arrows alike — so it never looks enabled in high contrast. A button showing its own work — `…` while
it runs, `✓` when done (principle 4's processing state) — is not disabled in this sense: it cannot be pressed meanwhile, but it keeps its
normal ink, because that state is what the user is meant to read. Every focusable control shows the focus ring of
"Component measurements" under keyboard, Switch Access or full keyboard access, links included. On the desktops (Mac, Windows) the pointer is
the pointing hand over anything that can be pressed — buttons, icon buttons, chips, menus, links, rows that open or expand — and stays the
arrow over a disabled one or one showing its own work (2026-10-28); the phones and watches have no pointer. Screen and section headers are headings
(`heading()`, `.isHeader`); a status line that changes while the user looks at it — the record screens', both watches', the popover's and the
tray's — is announced politely (a polite live region; on Apple an announcement when its text changes). Windows ships `jdk.accessibility` in its
runtime, so NVDA and JAWS read the app through the Java Access Bridge (turned on with `jabswitch /enable`), and it follows the system text size
(`TextScaleFactor`), the animation setting above, and the app's light or dark choice in its title bars. Times and the waveform
are laid out left to right in every language, so what is drawn and what is tapped stay in one place in Arabic, Persian and Urdu.

---

## 10. Core (KMP) (formerly docs/10)

**Waiting for transfer permission on iPhone:** `NEEDS_CONSENT` in `job.status` and `step_run.status`, together with the `TRANSFER_CONSENT_REQUIRED` message, is the state that needs the external transfer permission of §15. An ordinary retry cannot get around it; once permission is given, the job resumes and keeps the steps it already completed.

**Waiting for a local model (2026-09-26):** When the engine is present but the model is not, `local.transcribe` throws `StepFailure(needsModel)`, and the job and the step wait in `NEEDS_MODEL` (`last_error` = `LOCAL_MODEL_REQUIRED`). It is not a failure, so it uses no attempts and does not report a failure to other devices. When `ReclyCore.prepareLocalEngine(language)` downloads the model, it returns the `NEEDS_MODEL` jobs for the same language to `PENDING`, keeping their completed steps and checkpoints. `Retry` (`JobService.retry`) is accepted too — it replans with the current settings, so it is the way out after switching to an external API. `LocalEngineInfo` reports the download size, the progress and whether a download is running through `modelBytes`·`progress`·`downloading`.

### Targets · dependencies

| Item | Value |
|---|---|
| Kotlin | 2.2.x, K2 |
| Targets | `androidTarget`, `jvm`, `iosArm64`, `iosSimulatorArm64`, `macosArm64`, `watchosArm64`, `watchosDeviceArm64`, `watchosSimulatorArm64` |
| HTTP | Ktor 3.x client — Android/JVM `OkHttp`, Apple `Darwin` |
| Serialization | kotlinx-serialization-json |
| DB | SQLDelight 2.x — Android/JVM `sqlite-driver`, Apple `native-driver` |
| Files | okio (`FileSystem`, `HashingSink` for sha256/md5) |
| Settings | multiplatform-settings (the shell provides secure storage as `SecureStore`) |
| Time | kotlinx-datetime |
| Logging | the core's own `Logger` interface |
| Swift exposure | SKIE + `assembleXCFramework` |

Simulator slices exist for **arm64 only** (Apple Silicon only). A static XCFramework does not export linker options, so
the Apple app targets need **`-lsqlite3` in Other Linker Flags**.

### Packages

```
recly.core
  model/        Workflow, Step, Trigger, RecordingMeta, Part, Job, StepRun, DeviceInfo   — 1:1 with spec
  ids/          Ulid
  workflow/     WorkflowParser · WorkflowValidator · Template · WorkflowSelector · WorkflowMutator
  recording/    RecordingRepository · MetaWriter · PartHasher (sha256 + md5) · AudioImport · RecordingSearch · RecordingExport ·
                SilenceRanges
  job/          JobService · Executor · StepRunner · Backoff · JobStore
  drive/        DriveApi · ResumableUploadPlanner · FolderResolver · AppData
  storage/      CloudFiles · CloudStorage (picks the storage by id) · ICloudFiles · UbiquityContainer · FolderFiles · LocalFolder (PathFolder) · StorageKind
  webhook/      Signer · PayloadBuilder · WebhookRunner   — retired (2026-09-24)
  transcribe/   SttProvider adapters · Vocabulary · TranscribeRunner · TranscriptPublishRunner · Retranscription ·
                TranscriptEditing · SpeakerTurns · SpeakerDiarizationModels
  sync/         WorkflowSync (pull/push/merge)
  secrets/      SecretsRepository · SecretSync · SecretSyncStore
  chatgpt/      ChatGptAccount (Sign in with ChatGPT, §15 §10) · Summaries (the requests and Ask) · ResponseStream (§8 "AI requests")
  notes/        Notes · NotesPrompts · NotesText (a recording's notes, §8 "Organizing") · Memos (its memo, §8 "Memo")
  transfer/     TransferReceiver (receiver-side verification · ack helpers)
  platform/     SecureStore · TokenProvider · Transport · Crypto · AudioTools · Clock · Logger · DeviceInfo
  ReclyCore     composition root
```

### DB schema (SQLDelight)

```sql
CREATE TABLE recording (
  id TEXT PRIMARY KEY, source TEXT NOT NULL, platform TEXT NOT NULL,
  workflow_id TEXT, title TEXT, started_at TEXT NOT NULL, ended_at TEXT, duration_sec REAL,
  timezone TEXT NOT NULL, dir TEXT NOT NULL, meta_json TEXT NOT NULL, status TEXT NOT NULL,
  drive_folder_id TEXT,                   -- this recording's `{base}/` folder (ADR-014)
  remote INTEGER NOT NULL DEFAULT 0,      -- a row adopted from Drive (§3 "Recordings from other devices")
  remote_pending TEXT,                    -- work that device still has to do (same section, the folder's `pending` marker)
  drive_synced INTEGER NOT NULL DEFAULT 0  -- Drive copy of this device's recording, verified and restored without a Job
);
CREATE TABLE part (
  recording_id TEXT NOT NULL, part INTEGER NOT NULL, track TEXT NOT NULL,
  file TEXT NOT NULL, bytes INTEGER NOT NULL, sha256 TEXT NOT NULL, md5 TEXT,
  deleted INTEGER NOT NULL DEFAULT 0,
  drive_file_id TEXT,                     -- the Drive file to fetch an adopted part from (§3)
  PRIMARY KEY (recording_id, part, track)
);
CREATE TABLE job (
  id TEXT PRIMARY KEY, recording_id TEXT NOT NULL, workflow_id TEXT NOT NULL,
  workflow_json TEXT NOT NULL,            -- snapshot of the definition at run time
  status TEXT NOT NULL,                   -- PENDING RUNNING WAITING DONE FAILED NEEDS_AUTH NEEDS_SPACE SKIPPED_SHORT
  created_at TEXT NOT NULL, updated_at TEXT NOT NULL, next_run_at TEXT,
  UNIQUE (recording_id, workflow_id)
);
CREATE TABLE step_run (
  id TEXT PRIMARY KEY, job_id TEXT NOT NULL, step_id TEXT NOT NULL, ordinal INTEGER NOT NULL,
  status TEXT NOT NULL,                   -- PENDING RUNNING SUCCEEDED FAILED SKIPPED NEEDS_AUTH NEEDS_SPACE
  attempts INTEGER NOT NULL DEFAULT 0, next_attempt_at TEXT, last_error TEXT,
  state_json TEXT,                        -- per-step resume state
  output_json TEXT,                       -- output the next step reads (drive: folderId, files[])
  UNIQUE (job_id, step_id)
);
CREATE TABLE drive_folder_cache (path TEXT PRIMARY KEY, folder_id TEXT NOT NULL, checked_at TEXT NOT NULL);
CREATE TABLE sync_state (key TEXT PRIMARY KEY, value TEXT NOT NULL);
CREATE TABLE kv (key TEXT PRIMARY KEY, value TEXT NOT NULL);   -- non-secret settings such as deviceId
-- the secret_sync table was dropped together with the retirement of secret sync (migrations/2.sqm)
  name TEXT PRIMARY KEY, updated_at TEXT NOT NULL,
  deleted INTEGER NOT NULL DEFAULT 0, dirty INTEGER NOT NULL DEFAULT 0
);
```

`step_run.state_json` for `drive.upload`:

```json
{ "folderId": "…", "files": { "p001_mic": { "sessionUri": "…", "offset": 1310720, "fileId": null },
                              "p001_sys": { "fileId": "1AbC…" } } }
```

Because the session URI and the offset are saved, the upload continues chunk by chunk even if the process dies.

#### Schema migrations

`Rec.sq` is **always the full schema**, and what brings an installed DB up to date is
`core/src/commonMain/sqldelight/migrations/<n>.sqm` (`n` means "upgrade from this version", so `1.sqm` goes 1 → 2).
`Schema.version` comes from the migration files automatically (currently **7**; `3.sqm` adds `recording.drive_folder_id`·
`recording.remote`·`part.drive_file_id`, `4.sqm` adds `recording.remote_pending`, `5.sqm` adds
`recording.drive_synced`, and `6.sqm` adds `job.drive_account_id`·`job.disconnected_status`, §3).

- **Every time you change the schema**, edit `Rec.sq` and add the next-numbered `.sqm` **in the same commit**. Doing
  only one of the two makes the schemas of new installs and existing installs diverge.
- **Never edit a `.sqm` that has already shipped.** That file has already run on other people's devices — if something
  needs fixing, add the next number.
- Per driver: Android (`AndroidSqliteDriver`) and Apple (`NativeSqliteDriver`) take `RecDatabase.Schema` and handle
  create/migrate themselves through `user_version`. **JDBC (Windows, tests) does nothing**, so
  `JvmRuntime.openDriver` does it instead: if there are no tables, `create` and then stamp the version; if behind,
  `migrate`; if current, leave it as is. If `user_version` is 0 but tables exist, it is treated as **version 1** (a file
  from the time when the desktop did not stamp a version).
- Verification is `MigrationTest`: it upgrades a DB built by hand with the version 1 DDL and checks that the existing
  rows remain and that the new tables are used.
- **There is no way down.** Installing a v1 build over a DB upgraded to v2 kills the process with `Can't downgrade
  database` (this happens only when installing several branches on the same device; clearing the app data fixes it).

### Job state machine

```
enqueue ──► PENDING ──runDueJobs──► RUNNING ──all steps finished──► DONE
                                       │ step failed (retries left) → WAITING(next_run_at)
                                       │ step failed (abort)        → FAILED
                                       │ repeated 401               → NEEDS_AUTH  ──sign-in──► PENDING
                                       │ 403 storageQuotaExceeded → NEEDS_SPACE ──"Retry"──► PENDING
below minDurationSec ──► SKIPPED_SHORT (PENDING when run manually)
```

`NEEDS_AUTH` and `NEEDS_SPACE` are the two states that are **terminal until the user does something**. The scheduler
does not pick them even when it wakes again (`runDueJobs` targets only `PENDING`·`WAITING`), and they use no retry
budget.

- `runDueJobs(now)`: Jobs with `status IN (PENDING, WAITING) AND (next_run_at IS NULL OR next_run_at <= now)`, one at a
  time in `created_at` order. Only one runs at a time (mobile network, battery). On desktop the shell can raise
  `maxConcurrent` to 2.
- Steps run in `ordinal` order. Steps that are `SUCCEEDED`/`SKIPPED` are skipped; execution starts from the first
  `PENDING`/`FAILED` (retryable) step.
- When a step is settled as `FAILED` (attempts ≥ maxAttempts or a non-retryable error), `onError` applies: `abort` → Job
  FAILED; `continue` → next step.
- `runDueJobs` supports cooperative cancellation (WorkManager stop, app exit). State is saved chunk by chunk, so it
  resumes from the point where it was interrupted.
- The retention rule (§3, ADR-017 7-day window) is evaluated not when a job reaches DONE but by **`Retention.sweep(now)`
  at the end of every `runDueJobs` pass**: `JobStore.claimPurge` checks eligibility (all DONE, upload succeeded) and age
  (both the file mtime and the last DONE `updated_at` are 7 days old) inside **one transaction** and claims the parts
  with `part.deleted=1`, and only then does `RecordingRepository.purgeParts` delete the files (meta and DB are kept).
  `ReclyCore.audio(recordingId)` downloads the missing parts of the playback track (`mix`>`mono`) from Drive (`fileId`
  is from the upload output, sha256 verified), writes them under the same name and sets `deleted=0` again — that part
  lives another 7 days from its new mtime. `enqueue`, under the same transaction discipline, rejects a recording whose
  parts are all claimed (`PartsPurged`). When the conditions are not met, it logs `rec.retained`.
- A persisted `FAILED` step is terminal: the next pass does not call its runner again (it is either one that `continue`
  moved past, or it runs again only after `retry()` returns it to PENDING).
- `JobService.retry(jobId)`: NEEDS_AUTH/NEEDS_SPACE/FAILED/SKIPPED_SHORT → PENDING (failed steps reset).
  **WAITING → PENDING now** — clears `next_run_at` and the steps' `next_attempt_at` but keeps `attempts` (it means
  "now", not a budget reset; it remains a core rule, but since 2026-09-02 the UI has no "Upload now" button, and the
  shells' "Retry" makes this call only in failed states).
- The **paired transitions** of step_run and job (WAITING·NEEDS_AUTH·NEEDS_SPACE·FAILED) are written in one
  transaction. Defensively, if a PENDING step's `next_attempt_at` is in the future, it is not run, and the job is put in
  WAITING for that time.

### Unknown steps in a job snapshot

The **job snapshot** is the workflow at enqueue time (`job.workflow_json`). When an older build reads a job created by
an app that knows a newer schema, that snapshot may contain a step `type` the build does not know (when two builds take
turns on the same device, or when a backup is restored). If the decode exception travels through `JobStore.toJob` up to
`observeJobs`, the **whole list** dies, so the unit of isolation is a single job (the same kind of defense as the sync
freeze (§5)).

- `toJob` does not throw on a snapshot decode failure. It returns that job alone with `Job.workflow = null`, status
  **`FAILED`** whatever the row says, and the code for the shell to render in `Job.snapshotError`. Other jobs and
  recordings read normally.
- The code is `CoreMessage.UNSUPPORTED_STEP`, found by decoding `steps[]` one by one, with **the `type` of the first
  step that fails** as its argument. If no step can be singled out, it falls back to `STEP_FAILED`.
- `selectDue` never hands out such a job, and `claimPurge` does not take it as evidence that "the upload is all done" —
  an unreadable snapshot proves nothing, and the parts are the only copy of the original audio.
- **`workflow_json` is never rewritten.** The row stays exactly as the newer app wrote it, and `retry()` only returns
  the row to `PENDING`, so once the app is updated the same row decodes as is and runs as originally intended.
- **Retired (2026-09-24)** — With no user document, a job runs according to its snapshot (a fixed plan), and changing
  settings does not change jobs in progress (§5 "Fixed processing settings"). For the record: **the step definition in
  the document at run time wins** (2026-09-04). The snapshot is *what* the job is (which workflow, which steps); the
  document is what the user *means now*. A user who fixed a URL, key or plan after a failure expects the next attempt to
  use that fix (Z Fold7 device test: a waiting transcription kept calling only the snapshot's Free Clova domain for 30
  minutes). So when `Executor` runs a job, it looks up the workflow with the same `workflowId` in the current document
  and swaps in the document's definition for steps with **the same `id` and the same `type`**. If the workflow was
  deleted, the step is missing or its type changed, or the document cannot be read, that step stays as in the snapshot.
  The order and presence of steps are still the snapshot's (the `step_run` rows are exactly that).
- Deleting a recording does not read the snapshot, so it works as usual (§3 Delete recording).
- The shell uses `snapshotError` instead of the step's `last_error` as the error text for that job.

### Drive out of space — `NEEDS_SPACE`

When the user's Drive is full, uploading is **not solved by retrying.** Until a person frees up space or upgrades the
plan, every resend gets the same 403, and once the 8 backoff attempts are burned the Job becomes `FAILED`, burying "why
it failed" behind a retry-budget-exhausted message. So next to `NEEDS_AUTH` there is one more state of the same nature.

- **Detection**: Drive answers 403 with `errors[].reason == "storageQuotaExceeded"` (or a `message` that means the
  same). Other 403s (permission or scope problems) take the `DRIVE_REAUTH`/`STEP_FAILED` path. `DriveApi.send` does the
  detection **before `check`** — the resumable family skips `check` to read 308·404·5xx itself, so placing the
  detection after it would let a full Drive fall through as an ordinary non-retryable failure. That is why it is the
  same whether it comes from starting a resumable session, a chunk PUT, a multipart request or `meta.json`.
- **Behavior**: the step goes to `NEEDS_SPACE`, and so does the Job. `attempts` is **not incremented** and no
  `next_run_at` is set. The resumable session URI and offset in `state_json` are **cleared** — a session expires after 1
  week, and starting over once the user has freed up space is more reliable.
- **Retry**: only `JobService.retry(jobId)` returns the job to `PENDING`. There is no signal that clears it on its own,
  as sign-in does (the core does not poll Drive capacity), so the user has to press **"Retry"**.
- **One notification**: when a job enters `NEEDS_SPACE`, the shell posts 1 notification. If a job in the same state
  already exists, it posts no new notification and only updates the count on the existing one. `NEEDS_AUTH` uses the
  same rule.
- **The originals stay**: `NEEDS_SPACE` is not DONE, so the retention rule (ADR-017) does not delete the parts. Once
  there is space, the upload continues where it left off. Only the resume state is cleared; the `output_json.folderId`
  that "Also delete from Drive" uses survives the parking.
- Core message: `CoreMessage.DRIVE_STORAGE_FULL` (no arguments; detail holds what Drive said). The shell text is
  "Google Drive is out of space — free some up and try again" + a link to the Drive storage
  page (<https://drive.google.com/settings/storage>).
- **This detection also applies to the Drive writes of `transcribe`** (result files are written to Drive too).
- **iCloud** (§3 "Storage location"): if the system refused to upload any file because the account is out of space
  (4354), it is the same parking (`CoreMessage.ICLOUD_STORAGE_FULL`). The shell text is "iCloud is out of space — free
  some up and try again", with no link.

### Delete · disconnect API

The canonical rules are §3 Retention · deletion. The core exposes two calls.

```kotlin
suspend fun RecordingRepository.delete(recordingId: String, deleteDrive: Boolean): DeleteResult
sealed interface DeleteResult {
    data class Deleted(val driveDeleted: Boolean, val driveError: String? = null) : DeleteResult
    data object Busy : DeleteResult      // nothing was deleted — an on-device transcription would not stop (unwired: a Job is RUNNING)
    data object NotFound : DeleteResult
}

suspend fun ReclyCore.disconnect(alsoDeleteRecordings: Boolean): DisconnectResult
data class DisconnectResult(val deletedRecordings: Int, val busyRecordings: List<String>)
```

Order of `disconnect`: delete recordings (optional, one by one with `delete`) → `tokenProvider.invalidate()` →
clear `tokens` → delete `job`·`step_run` (keeping those of
`busyRecordings`) → clear `sync_state` → clear `drive_folder_cache`. All of it runs inside `Executor.quiesced`.
Without the option, recording files and `recording`/`part` rows remain, and **Drive is never touched**. **The core
does not revoke the grant** — it is a platform SDK call and therefore the shell's job; the `DisconnectPhase`, revoke
debt and `DisconnectGate` the shell must honor are in §3.

### Re-transcription

2026-10-07. `ReclyCore.retranscribe(recordingId): RetranscribeResult` transcribes a finished recording again with the processing settings
as they are now — mode, provider, model, language, vocabulary — and publishes the result over the transcript in the recording's folder
and here. It works for this device's own recordings, uploaded and done, and for other devices' (ADR-023).

- **The plan** is a second fixed plan, `ProcessingPlan.retranscription` with the job id `ProcessingPlan.RETRANSCRIBE_ID`: the `transcribe`
  or `local.transcribe` step of the current settings and a `transcript.publish` that names the recording's folder (`folderId`) — the row's
  `drive_folder_id`, else what its upload step reported. Nothing is uploaded again. A recording has at most one such job besides its own;
  a new request replaces the earlier one once it has settled. Its `Job.retranscription` is true, and being the newest job of the
  recording it is the one a list shows while it runs (`TRANSCRIBING` and so on) — until the new transcript lands, the previous one stays
  readable here and in the folder; nothing is deleted at the start.
- **The audio** — the parts the transcription reads, `mono` else `mix` — is fetched first the way playback fetches it (`AudioParts`): a part
  the retention sweep took comes back from the folder by its upload's file id, another device's by the row's file ids. While the job has not
  settled, the sweep keeps the parts (it needs every job of the recording done); afterwards another device's recording ages by its file
  clock again.
- **Results**: `Started(jobId)`; `Busy` — a job of the recording has not settled (`DONE`, `FAILED`, `SKIPPED_SHORT`), checked again in the
  enqueue's transaction. A job with only its notes left (`StepReport.notesOnly`, §8 "Organizing") that is not running them right now is
  not in the way: the same transaction settles it — what is left of it `SKIPPED`, the job `DONE` — so it never organizes a transcript about
  to be replaced, and a pass that picked it up before finds it settled (`JobStore.claimRunning`); one running them is `Busy` until they
  end. `NoAudio` — not here and not fetchable; `NoTranscriptionConfigured` — transcription is off; `Unsupported` — not a
  finished recording with a folder: still recording, importing, arriving from the watch, being uploaded elsewhere, never uploaded, or no
  such recording.
- **Account and storage**: a `transcript.publish` into a Drive folder counts as Drive work (`uploadsToDrive`), so the job is bound to the
  verified Drive account, pauses on "Disconnect" and resumes only for the same account (§3 "Detaching from the account"); one into a local
  folder runs in the offline pass. The folder is told at once that a transcription is coming (`pending` marker), and when it is over.
- `JobService.retry` of a failed re-transcription replans it with the current settings, like the recording's own job (§5). With
  transcription off it answers false and the job stays as it is: it is never rerun on its old plan, which would send the audio to a
  provider the user has turned off.
- Publishing marks the files `transcribed` (§8 "Result files"), so recly-events announces a re-transcription and not an edit.
- The plan ends with `notes.organize` like the recording's own (2026-10-27): the notes are made again from the new transcript, and the
  items the user deleted stay deleted (§8 "Organizing").

### Search

2026-10-07. `ReclyCore.search(query, limit): List<SearchHit>` finds the recordings whose title — every row of the list — or transcript
held on this device holds `query` as one phrase, newest first. Case is ignored, and so are the accents of Latin letters, full-width Latin
and the ideographic space — a character-for-character fold, so a match's place in the folded text is its place in the original.
`SearchHit` carries `recordingId`, `title`, `startedAt`, `matchesInTitle` with `titleRanges`, and up to three `SearchSnippet`s — a
segment's start (`atSec`), its words (cut to 120 characters around the first match, with `…`) and the matches in them
(`SearchRange(offset, length)`). It is a plain scan off the caller's thread: each transcript is read and folded once and kept in memory
until its file's size or time changes. Another device's transcript is searchable once it is on this device — opened, or read by a pull
(§8 "Result files"). A shell's find bar in a transcript marks its matches with `RecordingSearch.findRanges(text, query)`, the same fold
and phrase as `search`, so a recording the search found opens with the same matches. Since 2026-10-10 the recording's summary was searched
too, and since 2026-10-28 its notes are instead: `SearchHit.notes` is their first matching line, cut the same way, as `NotesMatch(text,
ranges)` — the overview's lines, then each item's words as shown (the user's once edited), without owners, due dates or times. Since
2026-10-30 its memo is too (§8 "Memo"): `SearchHit.memo` is the memo's first matching line, the same `NotesMatch`, and a recording whose
memo alone matches is a hit; the file is read and kept the way the notes are, so a changed memo is found as it is now.

### Shared rules for the shells

2026-10-07. Pure functions the four shells call so that they behave the same:

- **`SpeakerTurns`** — an on-device diarizer's turns meet the transcription. `assign(segments, turns)` gives each segment the label that
  overlaps it longest; with no overlap the nearest turn within 1 second; failing that the previous segment's (the next one's for the
  first), a tie going to the previous speaker — so no segment is left without a label while there are turns. `split(start, end, turns)` cuts
  one piece of speech at speaker changes, for an engine that diarizes first and decodes each single-speaker piece (pieces under a second join
  their longer neighbour). `link(blocks, threshold)` links the speakers of a long recording diarized in 10–20 minute blocks: by the cosine
  similarity of their embedding centroids, greedily, ≥ 0.6 by default (Recly's starting value, to be tuned), never merging two speakers of
  one block. The diarizer runs on the same joined input as the transcription, from 0 s, so both share one time axis.
- **`SilenceRanges.compute(peaks, windowSec)`** — what "Skip silence" jumps over in playback, from the waveform peaks (`WaveformPeaks`,
  0.25 s windows). A window is silent below 6 dB above the recording's quiet level (twice the 8th percentile of its non-zero peaks), capped
  at 12 dB under its loud level (a quarter of the 95th percentile) so that a recording that never pauses skips nothing, and never below
  about −45 dBFS. Runs of 1 second or more come back 0.25 s shorter at both ends, so speech onsets are kept.
- **`SilenceReminder`** (2026-10-27, `recording/LongRecording.kt`) — the long-recording reminder's rule (§1 "Long recordings — watchdog ·
  reminders · battery stop · waiting to resume"): `add(peak)` per 0.1 s window of the strip, true once at the window that completes
  10 minutes without speech. One instance per recording, fed by one reader; it allocates nothing after construction, because Apple calls it
  from the recorder's write path. It replaces the Kotlin and Swift copies Android and RecKit had.
- **`BatteryStop`** (2026-10-27, same file) — the battery stop's rule: `check(percent, unplugged)` per reading of the battery, the first
  being the reading at the start, true when that reading should stop the recording (≤ `STOP_PERCENT` 5 unplugged, not for a recording
  that started that low, −1 stops nothing); `CHECK_SEC` (60) is how often the shells that poll read it. Each shell hands it a whole percent
  of its own reading.
- **`StorageFloor`** (2026-11-05, `recording/StorageFloor.kt`) — the device storage rule (§3 "Free storage on the device"):
  `tooLow(freeBytes, recording)` is true under `START_BYTES` (200 MB) for a start and under `RECORDING_BYTES` (50 MB) for a running
  recording. A negative figure is never too low. Each shell hands it its own platform's free bytes.

### Failures the user can fix, and their notices

"Failures that heal if you wait" (5xx, network, 429) are retried quietly. The ones below are failures that **clear only
when a person does something**, and the app calls on the user only for this list. All text lives in resources, and the
core gives only `CoreMessage` keys (§7 rule 5).

| State · code | When | What the app says | What the user taps |
|---|---|---|---|
| Job `NEEDS_AUTH` (`NEEDS_AUTH`·`DRIVE_REAUTH`·`DRIVE_CONSENT_REQUIRED`) | a repeated 401, the Drive grant is gone, a consent screen is needed but there is no screen to show it on | The list banner is one gray line: “Uploads waiting: N” + a “Connect Drive” button. The system notification gives the reason a connection is needed and the number of waiting items | Sign in / allow Drive permission again → resumes automatically on success. On Android, just opening the app attempts to allow it again (§6 Android) |
| Job `NEEDS_SPACE` (`DRIVE_STORAGE_FULL`) | Drive 403 `storageQuotaExceeded` | "Google Drive is out of space — N recordings are waiting" | Open Drive storage / Retry |
| Step `FAILED` (`MISSING_SECRET:{name}`) | this device has no key with that name | "This device has no `{name}` key" | Enter the key (goes straight to the API key entry in settings) |
| **Retired (2026-09-24)** Step `FAILED` (`INVALID_SECRET:{name}`) — webhook signing keys only | the stored value cannot be used as a signing key | "The value of the `{name}` key is invalid" | Enter the key again |
| Step `FAILED` (`AUTH_REJECTED`) | the STT provider rejected the key (401/403) | "Check your key" + exactly what the provider said | Enter the key again |
| Step retrying / `RETRY_BUDGET_SPENT:QUOTA` (`QUOTA`) | provider quota or billing (429·402). A 429 waits quietly according to `Retry-After`, but once the budget is spent it is the user's problem | "The provider is out of quota — check its limits and billing" | Open the provider console / Retry |
| **Retired (2026-09-24)** Step `FAILED` (`WEBHOOK_HTTP:{status}`) | the webhook returned 4xx (except 408·425·429) | "The webhook rejected it with {status} — check the URL and the signing secret" | Open the workflow editor / Retry |

Rules:

1. **Notifications collapse to one per state.** Even if 5 jobs are blocked for the same reason, there is 1
   notification and only the count in its body goes up. A notification for the same reason is posted again only when
   the state cleared and then got blocked again.
2. **A tap goes to the screen that can fix it** — the sign-in screen, the API key entry in settings. It does not end at
   "Open app". Every reason has a place to go.
3. **When the state clears, the notification is removed.** When that reason disappears from the queue, the notification
   goes away too.
4. **Failures that retrying heals are not notified.** They show only as the status badge on the list row.
5. **Drive connection guidance is offered in one place, at the top of the list.** It does not duplicate the connection explanation or status badges, and it uses the existing secondary font and colors. When there is no waiting work, the list hides the connection guidance and the user connects in settings. Real failures such as running out of storage or key errors keep their existing reasons and fix actions.

| Platform | Surface |
|---|---|
| Android phone | notification channel `jobs` (separate from the recording FGS channel, **silent · low importance** — at default importance Android 16 bundles it with a `recording-alerts` notification and the bundle goes silent, taking that alert's vibration; the notices are grouped under a summary of their own, or Android 16 bundles the ongoing recording notification in with them). Tap → the matching screen. The banner at the top of the list shows the same reasons (Drive connection in the compact form above) |
| Galaxy Watch | none — the watch does not create Jobs (ADR-002). Only transfer failures, as one line on the watch screen |
| **iPhone** | `UNUserNotificationCenter` local notifications + a banner at the top of the list. Without permission, **banner only** |
| Apple Watch | none (same reason as iPhone) |
| **macOS** | menu bar icon error state + a banner at the top of the popover + `UNUserNotificationCenter` notifications (the same path as meeting detection) |
| Windows | tray icon error state + a `TrayIcon.displayMessage` balloon + a banner at the top of the tray popup |

A long recording's own notices — the watchdog, the reminders, the battery stop, the pause — are not job notices and reach the watches
too: §1 "Long recordings — watchdog · reminders · battery stop · waiting to resume".

### StepRunner

```kotlin
interface StepRunner {
    val type: String
    /** Output on success, StepFailure(retryable, reason) on failure. Save state often with ctx.saveState(). */
    suspend fun run(ctx: StepContext): StepOutput
}
class StepContext(val job: Job, val step: Step, val recording: RecordingMeta, val prior: Map<String, StepOutput>,
                  val state: JsonObject?, val saveState: suspend (JsonObject) -> Unit,
                  val secrets: SecureStore, val token: TokenProvider, val transport: Transport, val audio: AudioTools, …)
sealed interface StepOutcome { data class Done(val output: StepOutput); data class Waiting(val retryAfterSec: Int, val state: JsonObject) }
```

A failure throws `StepFailure`.

- `DriveUploadRunner`: resolve the folder (cache → `files.list` → create) → a resumable session per part (a single
  multipart request if ≤5 MB) → md5 verification → `meta.json` last → output `{folderId, webViewLink, files[]}`.
- `WebhookRunner` — **Retired (2026-09-24)**. For the record: find the most recent `drive.upload` output in `prior` and build the payload → sign → POST → response rules (§4).
- `TranscribeRunner`: remux the input tracks with `deps.audio.concat` → `SttProvider.submit` → repeat `Waiting(30)` →
  when `poll` completes, normalize to `transcript.json/.txt` → local copy + Drive write (the `drive.upload` folder from
  `prior`).
- `OrganizeRunner` (`notes.organize`, 2026-10-27): the recording's final notes (§8 "Organizing") — a no-op with organizing off; the
  plan's own refusals are retryable failures with the waits they ask for; finished conversations are kept in `state_json`.
- **`StepOutcome.Waiting(retryAfterSec, state)`** — when `run` returns this, the Executor does not increment `attempts`,
  leaves the step `PENDING`, moves the Job to `WAITING(next_run_at = now + retryAfterSec)` and saves `state`.

Finding "the last X output of an earlier step" is done by `priorOutput` alone, and the runners use it.

### ResumableUploadPlanner (ADR-015)

A set of pure functions. It knows nothing about the network.

```kotlin
object ResumableUploadPlanner {
    fun startRequest(meta: DriveFileMeta, totalBytes: Long, mime: String): HttpPlan          // POST …?uploadType=resumable
    fun chunkRequest(sessionUri: String, offset: Long, chunk: ByteRange, total: Long): HttpPlan
    fun queryRequest(sessionUri: String, total: Long): HttpPlan                              // Content-Range: bytes */total
    fun onResponse(status: Int, headers: Headers, body: String?): Outcome                    // Continue(offset) | Done(file) | Restart | Retry(after) | Fail(reason)
}
```

`Transport` executes an `HttpPlan` and returns `(status, headers, body)`. The default implementation is Ktor. The Apple
shell provides an implementation that sends chunk PUTs as background `URLSession` upload tasks (it cuts each chunk into
a temporary file and uses `fromFile`).

Chunk size: 1 MiB on mobile (a multiple of 256 KiB), 8 MiB on desktop. 5xx or a network error → recheck the offset with
`queryRequest` and continue. 404 → restart the session (Drive discards the earlier partial upload). A session is valid
for 1 week — if the session in `state_json` is older than 7 days, restart.

### Concurrency · threading

- The core exposes only `suspend` APIs. The shell injects the dispatcher (`CoreDeps.io`).
- DB access is serialized with a per-store `Mutex` (so that read-modify-write sequences do not overlap even if the
  shell passes a multithreaded dispatcher; a guard for platforms where the SQLDelight driver is not thread-safe).
- `runDueJobs` is not reentrant — `Mutex.tryLock`; if it is already running, it returns immediately.
- Each Job of a pass runs as a coroutine detached from the pass (`Executor.run`), so deleting its recording can stop it without the pass waiting
  for it (§3 "Retention · deletion"); a pass that is cancelled itself cancels its run and still waits for it.
- **A pair of transitions that spans different stores happens inside one lock**, as with a value and its meta row
  (§5 `SecretSyncStore`).

### Tests (all JVM, no device)

| Area | Tests |
|---|---|
| Parser · validation — **Retired (2026-09-24)** | `spec/examples/workflows.json` passes; each invalid-document fixture (duplicate step id, unknown variable, http URL, 11 steps…) gives its specified error |
| Template | variable substitution, time zone conversion, path-safe substitution |
| Selection rules — **Retired (2026-09-24)** | driven by the 4-step rule table |
| Backoff | 8-attempt sequence cap, jitter range |
| ResumableUploadPlanner | 200/308/404/5xx/401 scenarios, chunk boundaries, offset recheck |
| DriveUploadRunner | full flow with Ktor `MockEngine`: create the folder → 5xx on the 2nd of 3 part uploads → resume → re-upload on md5 mismatch → meta last |
| WebhookRunner — **Retired (2026-09-24)** | signature verification with the official Standard Webhooks test vectors; 429 `Retry-After`; immediate failure on 4xx; the earlier step's output is reflected |
| Executor | resume from the interruption point after a simulated process restart (keep only the DB, new Executor); `abort`/`continue`; `NEEDS_AUTH` transition; quiesce order |
| Sync | pull/push/merge cases: **remote-only change**, local-only change, **change on both sides → LWW per id**, deletion heuristics, broken remote, push after an Outdated schema migration |
| SecretSync | real PBKDF2·AES-GCM operations, forged AAD, tombstones and the deletion watermark, extra files, fail-closed |
| **Schema migrations** (`MigrationTest`) | DB built with the version 1 DDL → after migrate, existing rows preserved + new tables used |
| Job snapshot (`JobSnapshotTest`) | an unknown step type isolates only that job as FAILED; no effect on the list, `selectDue` or `claimPurge` |
| TransferReceiver | sha256 mismatch → nack; orphan parts without meta deleted 24h after the last part; the in-progress meta opens the receiving row, gives the parts their offsets, hands each part both here and listed to the provisional pass and pins the settings once; a late one never re-opens a filed recording |
| Drive out of space (`DriveQuotaTest`) | 403 `storageQuotaExceeded` → `NEEDS_SPACE` (attempts unchanged, `next_run_at` null, `state_json` cleared), afterwards `runDueJobs` does not pick it again, completes after `retry()`; other 403s take the existing path |
| Delete (`RecordingDeleteTest`, `DeleteDuringRunTest`) | the four tables deleted, `RUNNING` → `Busy` without an executor, local data is deleted even if `deleteDrive` fails and `driveError` is set, delete vs `claimRunning` race, cancellation at commit time; with the executor: an upload hanging in the transport is cancelled and its recording deleted while the same pass runs the next job, a run cancelling cannot reach is let go of and its late write refused, a Job left `RUNNING` by a killed run goes with its recording |
| Recordings from other devices (`RemoteRecordingsTest`) | list folders → adopt (parts `deleted=1`+`drive_file_id`, `meta.json` written), sorted by start time, the second fetch makes 1 request, folders without meta are held back, own rows are not overwritten, only adopted rows whose folder vanished are deleted, two folders with the same id · move to a rerun folder (both the old folder vanishing and the new folder completing), rejects id mismatch · non-ULID · forged part file names, no account · throttle · fetch failure, "Delete local only" does not come back (+ the record is cleaned up when the folder vanishes, re-adoption after `clearIgnored`, via `drive_folder_id` even after the queue is emptied, `adopt` rejects inside the transaction), `uploaded` true · `enqueue`=`PartsPurged`, playback fetches by file id, sweep after 7 days, Drive deletion uses `drive_folder_id`, titles: rename→description+meta push, adopted rows too, pending on failure then the next fetch, description→applied to the row (pending wins), empty description ignored |
| Disconnect (`ReclyCoreTest`) | deletion order, recordings and `recording` rows kept, `busyRecordings`, Drive `files.delete` not called |
| Import (`AudioImportTest`) | the importing row, staging, parts named and finalized at once, the plan queued; unreadable · unsupported · cancelled leave nothing; recovery leaves an import in progress alone and drops an abandoned one |
| Re-transcription (`RetranscriptionTest`) | current settings and vocabulary, old transcript kept until the new one, marks, a swept recording fetched back and kept while the job waits, another device's recording, `Busy` · `Unsupported` · `NoTranscriptionConfigured`, one job replaced by the next, no retry on the old plan with transcription off, a failed folder stamp fails and is retried, `Started` after a cancellation once queued |
| Editing (`TranscriptEditTest`, `TranscriptMarksTest`) | text, reassignment, new and renamed speakers, an unidentified transcript, schema validity, `Busy`, `Invalid`, observed edits, Drive `edited` marks in one multipart `files.update` (the fake refuses `parents` and over-long properties), pending offline, a retried publication keeps the edit, concurrent edits all applied, a pull that read the folder before an edit does not write over it |
| Organizing (`NotesTest`, `NoteTextTest`) | consent before anything is sent and cleared by a sign-out; a part filed while recording transcribed alone on the device and through an external provider's submit and polls; a watch's recording organized part by part as it arrives, whichever of a part and its in-progress meta comes first, then filed by its final meta with one job, and a watch's own recording never organized on the watch; append-only items across parts, repeats and deletions; quote check; an item no line carries, after Stop only, with half of its evidence dropped; placeholders out and back; short parts; an error leaving the part out; the final pass's 10-minute cut, boundary request only for a long stretch, notes per conversation, overview, reconciliation with deletions and kept ids, a written file valid against `spec/notes.schema.json`; a usage limit waiting through the job's retries and asking only what is left; a no-op signed out or without consent; an ended sign-in resumed by signing in; a transcription again, which waiting notes do not hold up and which closes them |
| Vocabulary (`VocabularyTest`, `VocabularySettingsTest`) | the exact field each adapter sends and where it sends none, token budgets, setting limits, freezing and re-runs |
| Search · export · shared rules (`RecordingSearchTest`, `RecordingExportTest`, `SpeakerTurnsTest`, `SilenceRangesTest`, `TranscriptRenderTest`, `SilenceReminderTest`, `BatteryStopTest`, `StorageFloorTest`) | folding and snippets, `findRanges`, pulled and refreshed transcripts (a failed read is read again, a folder with no transcript once), export names (255-byte cut) and cleanup, turn assignment · splitting · block linking, silences, `.txt` · `.md` · SRT · VTT, the long-recording reminder (steady silence, conversation, gain, a fan, blips, digital zero) and the battery stop (start reading, charging, unreadable), the storage floors (either side of 200 MB and 50 MB, unreadable) |

So that the `spec/` schemas and the core's serialization models do not drift apart, the tests parse the example JSON →
serialize it → compare its structure with the original.

---

## 11. Android · Wear (formerly docs/11)

Targets: Wear OS 6/7 (API 36/37) on Galaxy Watch4 and later, Android phones on API 34+. `minSdk 34`, `targetSdk 36`. The package name and
signing key are the same on phone and watch (a Play requirement).

### Modules

```
android/
  recording/   Library. SegmentedRecorder(MediaRecorder), RecorderService(FGS microphone), SilenceMonitor,
               AndroidSecureStore · deviceId · SystemClock (shared by phone and watch)
  datalayer/   One copy of the phone↔watch paths and JSON contract
  app/         Phone app. Compose. Recording processing settings, recording, running jobs, auth, Data Layer receiving
  wear/        Watch app. Wear Compose. Recording, transfer, tile, Ongoing Activity
```

### `:android:recording`

- The phone and the Galaxy Watch record **the microphone only**. System audio capture exists only in the meeting mode of macOS and Windows.
- `SegmentedRecorder`
  - `MediaRecorder`: `AudioSource.MIC`, `OutputFormat.MPEG_4`, `AudioEncoder.AAC`, 16 kHz (if unsupported, falls back to 44.1 kHz and
    records that in the meta), mono, 32 kbps.
  - Segments: `setMaxFileSize(segmentSec × bitrate/8 × 1.07)` + `setNextOutputFile(nextFile)` set in advance;
    on `MEDIA_RECORDER_INFO_NEXT_OUTPUT_FILE_STARTED` the previous part is finalized (sha256 computed on the IO thread) →
    `RecordingRepository.addPart`. `setMaxDuration` **stops** the recording at `MAX_DURATION_REACHED`, and
    `MAX_DURATION_APPROACHING` is not in the public SDK, so it is not used.
  - `setPrivacySensitive(true)` must be called **before** `setOutputFormat` (calling it afterwards throws
    `IllegalStateException` on API 36).
- `MicrophoneRouting`: requests `MediaRecorder.setPreferredDevice` in the order wired/USB input → Bluetooth HFP/BLE headset →
  OS default input. Within the same kind, it keeps the input actually in use.
  Device connect/disconnect and routing notifications are coalesced in 250 ms windows, and during recording the actual `routedDevice` is checked every second.
  If the request is refused or not applied within 5 seconds, it goes back to the OS default input, and a refused device is tried again when it reconnects.
  Vendor-specific inputs follow the OS choice. Switching inputs never re-creates the `MediaRecorder` or the segment file.
  `setCommunicationDevice`, SCO start/stop, call mode and playback capture APIs are not used.
  Missing route information alone does not end the recording; it leaves a diagnostic log. Real recorder errors go through the existing save and stop path.
- `SilenceMonitor`: `AudioManager.registerAudioRecordingCallback` — records `isClientSilenced` transitions as `silenced`
  ranges. Earlier callbacks that arrive after the recording ends are ignored.
- `RecorderService`: `foregroundServiceType="microphone"`, notification + `OngoingActivity` (watch), action: stop. A start must always come
  from a visible activity, tile or notification action (the while-in-use rule). On stop it calls `finalize` (title null) **immediately** → the phone UI then shows the title
  dialog (`updateTitle`) → `jobs.enqueue`; the notification's stop action enqueues directly. On the watch, `TransferQueue.add`. A duplicate
  stop is ignored, and finalize and enqueue run to completion in a scope independent of the service's lifetime.
- `RecordingAlerts` (§1 "Long recordings — watchdog · reminders · battery stop · waiting to resume"): the watchdog is
  `AlarmManager.setAndAllowWhileIdle(ELAPSED_REALTIME_WAKEUP)` — inexact, so no exact-alarm permission, and on Android 12+ it may
  come up to ~75 % late (30–52 min) — to the non-exported `RecordingWatchdog` receiver, re-armed by `SegmentedRecorder.onBoundary`
  (a boundary whose part could not be filed still counts as alive; `onPartFiled`, the watch queue's hook, is the filing itself). A watchdog that starts a fresh process leaves the finalize to
  `RecordingRecovery` in `Application.onCreate`. The reminder is the core's `SilenceReminder` fed by the service's level poller (the
  `peakSinceLastAsk()` the live strip reads every 0.1 s, on the watch too); the battery check is the sticky
  `ACTION_BATTERY_CHANGED` (its first delivery is the reading at start), handed to the core's `BatteryStop` as `level × 100 / scale`
  and `EXTRA_PLUGGED == 0`. Channel `recording-alerts` (default importance, vibration,
  no sound), notification ids 2–4, apart from the ongoing one (id 1, `recording`). Phone and watch share it.
- **While the paired Galaxy Watch records** (2026-10-28): `RecListenerService` takes `DATA_CHANGED` on `/rec/recording` (§3 "Watch → phone
  transfer contract") and the phone shows an ongoing notification — `Recording on the watch`, the platform's chronometer from the watch's
  `startedAt`, no action, a tap opens the app — in a channel of its own, `watch-recording` (low importance, no sound or vibration, id 300),
  asking to be promoted like the recorder's own (A12). It sits in a group of its own under a summary (id 301, ongoing and local-only too),
  for the reason the job notices have one: ungrouped, Android 16 bundled it with the recorder's notification on a phone recording at the
  same time, the Stop behind two expands. The newest event wins; with two watches, either one's deletion takes it down. `setLocalOnly(true)`: a phone notification is bridged to the watch by default, and
  this one would buzz the very watch that is recording. The item's deletion takes it down, the app's start repaints it from the item that
  is standing (a reboot clears the shade, not the item), and a locale change repaints it (docs/07 rule 3).
- `RecordingRecovery.reconcile()`: at app start and before a new recording starts, finds rows with `status = recording` (except rows still being
  received from the watch, §3 "Watch → phone transfer contract"), registers and finalizes the unregistered parts on disk, and hands recordings that were finalized but not processed
  to `RecorderHost.onRecordingReady(recordingId, enqueue=true)` (recovery from process death or from termination during the dialog,
  §3).
- **The host decides the enqueue policy**: `RecorderService` and `RecordingRecovery` do not call `core.enqueue` directly; after
  finalize they call `RecorderHost.onRecordingReady(recordingId, enqueue)`. The phone host does
  `core.enqueue` + `onJobsDue` when `enqueue` is set; otherwise the title dialog enqueues later. The watch host calls
  `TransferQueue.add` regardless of the flag — the watch does not create Jobs (ADR-002).

### Phone `:android:app`

| # | Scope |
|---|---|
| A1 | Project skeleton, `:core` dependency, DI, DataStore, `ReclyCore` assembly |
| A2 | Auth: Credential Manager sign-in + `AuthorizationClient` (drive.file), `TokenProvider`, secure storage |
| A3 | Recording screen + `RecorderService` hookup, ~~workflow picker sheet~~ (retired 2026-09-24), title and participant count input after stop (optional) |
| A4 | Recording list: state (recording/waiting/uploading n%/done/failed/sign-in needed/out of space), manual run and delete |
| A5 | `WorkflowWorker`: `OneTimeWorkRequest` (unique `rec-jobs`, `NetworkType.CONNECTED`), calls `runDueJobs()`, `Result.retry` on failure (the periodic instance returns success after the cap — so the 6h safety net does not die); **after every pass, the follow-up run is recomputed**: the minimum of WAITING's `nextRunAt` and PENDING (immediate) arms a single `rec-jobs-next` (REPLACE, delay 0 if in the past); if `alreadyRunning`, the timer is left alone and a follow-up comes 60 seconds later; enqueue also arms `rec-jobs-next` at 0 seconds; the core `retry` (WAITING included) + `setExpedited` that the old "Upload now" used is used unchanged by "Retry"; changing the "Upload on Wi-Fi only" setting re-arms `rec-jobs-next` and `rec-jobs-periodic` with the new constraint (`rec-jobs` is KEEP — cancelling a running pass uses up retry budget; one pass already in the queue may run under the old constraint) |
| A6 | **Retired (2026-09-24)** — workflow editing UI: list ("Edit" · "Use" · delete on each row, a badge on the row in use), name/minimum length, step order editing (drag), `drive.upload` folder template, `webhook` URL/secret, `transcribe` form and provider notice, a warning for secrets missing on this device, key management (values are per device, §5). Write rules: every document change re-reads `current()` inside the mutex, then applies and saves (prevents races between whole-document saves); the editor remembers the `updatedAt` from when it was opened, and if a save from another window changed it, it refuses to save and offers "Reopen"; copying a secret sets the clipboard sensitive flag |
| A7 | **Retired (2026-09-24)** — workflow export/import in settings (§5): SAF `CREATE_DOCUMENT` (default name `recly-workflows.json`) · `OPEN_DOCUMENT`, import applies after a replace confirmation, a note that keys are not included in the file |
| A8 | Data Layer receiving: `WearableListenerService` (`ChannelClient.onChannelOpened` → `receiveFile`, paths `/rec/part/…` · `/rec/progress/…` · `/rec/meta/…`), `DATA_CHANGED` on the `/rec/recording` item (the watch's recorder state, 2026-10-28), sha256 verification, `MessageClient` ack `/rec/ack` · `/rec/ack-meta`, the in-progress meta filed with no ack (`TransferReceiver.acceptProgress`, the parts it lists organized while the watch records, §3 · §8 "Organizing"), on meta receipt register + enqueue + `onJobsDue`; ~~publish the workflow summary on `DataClient` `/rec/workflows` (urgent)~~ (retired 2026-09-24); declares the `rec_phone` capability |
| A9 | Entry points: Quick Settings tile, home widget (start/stop), app shortcuts. When starting from a tile or widget, the FGS background-start exception is either **used or given up** — it never fails silently |
| A10 | Settings: Google Drive connection state and disconnect action, language, Wi-Fi only, consent reminder, **log export** |
| A11 | Play listing: Wear OS form factor included, screenshots, Data safety form ("No data collected") |
| A12 | Live Update (2026-10-08): the recording notification asks to be promoted (`NotificationCompat.Builder.setRequestPromotedOngoing(true)`, androidx.core 1.18; the normal permission `android.permission.POST_PROMOTED_NOTIFICATIONS` in the phone app's manifest only), so on Android 16 QPR1+ the status bar chip and the lock screen show the elapsed time (chronometer from the recording's start, `setWhen`); not colorized, a standard style, IMPORTANCE_LOW. The chip's clock is the system's. Older versions keep the plain ongoing notification. Checked on API 36.0 only: the extra is set, the promotion itself needs a 36.1 device (2026-10-08) |

### Watch `:android:wear`

| # | Scope |
|---|---|
| W1 | Skeleton: Wear Compose M3, `standalone=false` (phone app required), reuses `RecorderService` |
| W2 | Main screen: large start/stop button, ~~workflow picker (summaries received over `DataClient`; if none was picked on the watch, **"Phone's workflow"** — both watches say the same thing)~~ (retired 2026-09-24), elapsed time, recordings waiting to transfer (`Sending` while it is finding the phone and handing them over — only while a pass has the channel open, 2026-09-04; in the status line without a count, §9 screen principle 7). The record screen fills the first screen, and Help sits below it, reached by touch or bezel scroll (2026-10-05). There are only two screens and no navigation library — the only journey on the watch is "record" |
| W3 | `OngoingActivity` (Wear OS 6) / Live Updates (7): watch face chip, tapping opens the app |
| W4 | `TransferQueue`: finds the phone node with `CapabilityClient`, `ChannelClient.openChannel` → `sendFile` per part, waits for the ack (5-minute timeout), deletes on ack, keeps the queue on failure or no connection, retries on connection events. While recording (2026-10-27, §3): each part filed (`RecorderHost.onPartFiled`) queues the recording and runs one pass, which sends `/rec/progress/{recordingId}` (the in-progress `meta.json`, not acked) and then the new part; a pass finds no work in a recording whose filed parts are all acked and opens no channel for it; the final meta goes after the stop. A trigger that finds a pass already sending also arms the 60-second follow-up, so a stop during a part's pass does not wait for the next trigger. The acceptance criterion is **"record with the phone off → turn the phone on → automatic transfer completes"**, and until then the watch screen honestly says "the phone does not have it yet" |
| W5 | Entry points: tile (`launchAction`), complication (state — the app's square record glyph; while recording the filled square and the elapsed time the face counts itself, where the slot has room, instead of `REC`; 2026-10-11), **a second launcher item "Recly Quick Rec"** with its own icon (§9 "App icon"; 2026-10-14) (`QuickStartActivity` — Samsung's "Double press home key" setting can only pick an app and cannot pass extras, so this item attaches the auto-start extra, hands off to MainActivity and disappears; 2026-12-28: it attaches the auto-stop extra as well, so the same item while a recording runs stops it as the Stop button does — the stop haptic (W6), no title, handed to the phone — because the double press is the only way to end a recording without touching the screen. The tile keeps leaving a running recording alone and only opens the app, as every entry point does while the recorder is starting or saving), **a setup guide screen** ("Double home key → record"). The criteria are **"tap the tile → recording starts at once"**, **"double home key → recording starts at once"** and **"double home key while recording → the recording stops and goes to the phone"** |
| W6 | Haptics: CLICK on start, DOUBLE_CLICK on stop, and the transfer-complete haptic when the phone acks a recording's meta (2026-10-15, as the Apple Watch) |
| W7 | Battery: no Wi-Fi request while recording, no keep-screen-on; transfer prefers charging (optional) |

### Caveats

- The `dataSync` FGS is not used (6h/24h cap). Uploads go through WorkManager.
- The watch app has no auth, network or workflow execution code. From `:core` it uses only `model`, `recording` and `transfer` (the sending-side
  queue model), and the module has no HTTP client at all.
- If battery optimization is on for the Galaxy Wearable app, the BT proxy drops — this is included in the setup guide.
- **Samsung sleeping apps delay WorkManager.** The UI does not hide it and honestly shows "Waiting to send"
  (2026-09-02: the "Upload now" button is gone — opening the app runs a foreground pass, and "Retry" runs a failed job
  at once).
- **Round screens** (2026-09-29, Play Wear quality rejection for "watch shape"): a scrolling list shrinks an item only once it has almost entirely left the screen,
  so a whole paragraph in one item gets clipped by the curve above and below the center. The setup guide screen gives the title and each sentence its own item
  (the split follows the language's sentence boundaries, so the translations stay whole paragraphs) and centers them; it adds 9.4% of the screen width to the scaffold's 5.2% on each side
  to fit the width of the square inscribed in the circle (14.6% per side), and it opens at the first item. The recording screen takes sizes designed for a large round watch (227dp)
  and scales them down by the width ratio on smaller watches (§9 "Fluid typography") — on a 192dp watch the Help button caught on the bottom curve
  (it has been below the first screen since 2026-10-05).
  Verification uses round 454 px and 384 px emulators at font scale 1.0 and 1.24, with screenshots when the screen opens, mid-scroll and at the end.

---

## 12. macOS (formerly docs/12)

Target: macOS 14.4+ (the version where Core Audio process tap TCC is stable), Apple Silicon first. Menu bar app (`LSUIElement`), no
sandbox (direct distribution).

### Structure

```
apple/
  Rec.xcworkspace
  RecKit/                       Swift package (shared by iOS · watchOS · macOS + platform conditionals)
    Sources/RecKit/
      Recorder/                 SegmentedRecorder (AVAudioEngine tap → AVAudioFile AAC, 900 s rotation) — all Apple targets
      MacCapture/               #if os(macOS): ProcessTapCapture, MicCapture, TrackWriter(mic/sys/mix), DriftCompensator
      Detect/                   #if os(macOS): MicInUseMonitor, MeetingAppMonitor, MeetingDetector
      Transfer/                 #if os(iOS)||os(watchOS): WatchTransferQueue (WCSession)
      Auth/                     #if os(iOS)||os(macOS): GoogleAuth (AppAuth, Drive-only) → TokenProvider
      Transport/                #if os(iOS)||os(macOS): BackgroundTransport (URLSession background)
      Storage/                  #if os(iOS)||os(macOS): ICloudContainer (core UbiquityContainer — §3 "Storage location")
      Workflow/                 CoreWorkflowDocuments, WorkflowInspector (editor shared by both shells — retired 2026-09-24)
      CoreBridge/               ReclyCore(XCFramework) assembly, SecureStore(Keychain), FileSystem, Logger, Crypto
  RecMac/                       Menu bar app, SwiftUI
```

`ReclyCore.xcframework` is the output of `./gradlew :core:assembleXCFramework`, and `apple/scripts/build-core.sh` stages it
into `apple/RecKit/Frameworks/`. It is a static framework, so **the app target needs `-lsqlite3` in Other Linker Flags**
(without it: unresolved `_sqlite3_*` symbols).

**Retired (2026-09-24)** — **Workflow editing logic is not written twice in Swift.** `CoreWorkflowDocuments` implements the core's `WorkflowDocuments` in Swift
(`__current`/`__save`/`__writeFrozen`), and the edit block passes the
`suspend (WorkflowsDocument) -> WorkflowsDocument?` the core requires as `DocumentMutation: KotlinSuspendFunction1` — all three shells
use the same mutex and the same staleness rule.

### Capture pipeline

```
 Microphone (AVAudioEngine inputNode, converted to 16 kHz mono)  ─┐
                                                                  ├─► DriftCompensator ─► TrackWriter(mic) ─┐
 System (CATapDescription global tap, own process excluded       ─┘                       TrackWriter(sys) ─┼─► mix (summed with −6 dB headroom) ─► TrackWriter(mix)
        → private aggregate that contains no physical device → IOProc, verified input rate)
```

With the built-in speakers the microphone's input node runs with voice processing ("Echo" below); the rest of the pipeline is the same.

- The three `TrackWriter`s share the same start time and the same segment boundaries (900 s). Part numbers match across tracks.
- The microphone and system callbacks copy the buffer and the host timestamp of its first sample, then return immediately. Conversion and AAC writing
  happen on separate serial queues, and pending audio is capped at 2 seconds per queue. The microphone is processed 0.6 seconds late to absorb
  the system resampler's latency, and on stop the tails of both queues and the converters are all saved.
- `DriftCompensator`: streams with timestamps are aligned on the common host clock. It does not cut large system buffers down to the microphone
  callback size and throw the rest away. The origin is corrected with each callback's capture time so that small hardware clock differences do not
  accumulate. The existing path for inputs without timestamps uses the cumulative frame count vs wall clock to **estimate the rate difference every 60 seconds** and
  resamples. Target: offset between the two tracks < 20 ms after 1 hour.
- **Microphone selection**: always automatic. A manual UID saved in the past is not used. It selects the only active input of a confirmed meeting app → the macOS default input,
  in that order. A browser counts as a meeting input only when the title of a meeting window owned by that browser can be confirmed.
  An automatically selected input is not changed by a meeting-app mute alone. A normal device switch settles for 1 second and a disconnect gets a 2-second grace period before
  a replacement input is selected, and the selected device's state and full format are checked every second. Transient errors on the very first start are also retried briefly.
  Only Recly's AudioUnit is bound; the OS default input and output and the meeting app's device and mute settings are not changed.
  The default input is not bound to the unit, which is on it already; binding it took AirPods from the 48 kHz they share with their output
  into a call profile of their own at 24 kHz on every start, and the start failed (2026-10-29). A bound device's tap takes the device's own rate.
  AirPods input is supported, and the built-in microphone is not forced automatically during a call. A recording the user started continues independently of the meeting app's
  mute. No microphone picker UI is exposed; during recording only the current input device's name is shown as status. The guidance for restoring microphone permission stays.
- **Echo** (2026-10-07): when the default output device is the built-in speakers at the start of a recording (built-in transport with the `ispk` data
  source, or none — the headphone jack is built in too, `hdpn`), the microphone goes through Apple's voice processing
  (`AVAudioInputNode.setVoiceProcessingEnabled(true)`), which takes what the output device plays out of the microphone (AVAudioIONode.h). Other apps'
  audio — the meeting — is ducked as little as the API allows (`voiceProcessingOtherAudioDuckingConfiguration`, advanced ducking off, level `.min`, macOS 14),
  and the engine's mixer renders silence so the voice-processing unit has an output to render. With headphones or any other output it stays off, and the
  microphone is recorded as before. There is no setting and no warning (the one-line built-in-speaker warning and the hidden `voiceProcessing` default were
  removed). The decision is made once per recording, in `MicrophoneInput.authorize()`; a mid-recording output change does not flip it. The
  voice-processing unit runs on the system's default input and output and cannot be pinned to an input-only device such as the built-in microphone, so it
  is used only when the automatically selected microphone is the default input — a meeting app's other microphone keeps the plain, pinned engine
  ("Microphone selection" stays as it is). When the system refuses it — enabling it fails, or the engine will not start with it — the start is retried
  on the plain microphone and `capture-diagnostics.json` records `voice_processing_refused`; its `format` event carries `voice_processing` when it ran.
  The `sys` tap and the `mix` track are unchanged: the tap excludes Recly's own process, whose output is that silence. Not verified by listening, and the
  effect of the minimum ducking on what the tap records is not measured (§20).
- Recording rules: on stop or input restart, `AVAudioConverter` is drained with `.endOfStream` before the segment is closed (preserving the tail frames of 48 kHz
  input); if a closed segment cannot be read back, it is not registered and stays `.pending`, holding back
  finalize; recovery quarantines an unreadable tail as `.corrupt` and deletes a recording with no readable part (§3);
  `applicationShouldTerminate` answers `.terminateLater` while a session is alive and quits after stop · finalize · enqueue; the device ID lives in
  `{dataDir}/device.id`, not the Keychain (avoids the keychain ACL modal on ad-hoc-signed rebuilds).
- **Long-recording notices** (§1 "Long recordings — watchdog · reminders · battery stop · waiting to resume"): RecKit's `RecordingNotices`, as on
  the iPhone (§13) — the watchdog, the reminder with `Stop recording`, and (2026-10-27) the battery stop on a laptop: the IOKit power sources
  (`IOPSCopyPowerSourcesInfo`) every 60 s, the internal battery's current over maximum capacity as a whole percent and `Power Source State` =
  `Battery Power` as unplugged, handed to the core's `BatteryStop`. A Mac with no internal battery reads nothing and is not checked again. Both
  stops are `finish(askingForTitle: false)`, the stop `⌘Q` makes. There is no waiting to resume: the menu bar app is never suspended, so a
  restart that runs out of attempts is a real failure and ends the recording.
- **Permissions**: `NSMicrophoneUsageDescription`, `NSAudioCaptureUsageDescription`. There is no API to check tap permission in advance, so the prompt comes at the first
  IOProc start, and if that fails, the app points to the System Settings "Screen & System Audio Recording" deep link.
- **Tap re-creation**: when the output device changes (`kAudioHardwarePropertyDefaultOutputDevice`) or the format changes, the tap is re-created and recorded in `gaps`.
  The capture format is read from **the aggregate input stream's virtual format**, not the format right after the tap is created.
  It has to match the samples actually delivered even when the rate changes in Bluetooth call mode. It subscribes to format changes of the input stream and
  also re-checks with 2-second polling. A format that cannot be read, or that is not mono Float32, is never interpreted by guesswork.
  The aggregate does not include the real output subdevice, and the sample rate setting applies only to this virtual device.
  It also subscribes to tap format changes. It verifies the delivery rate over two intervals of at least 0.25 seconds from the capture timestamps and frame counts, and
  if that differs from the reported rate by more than 3%, it stops using that generation's data and re-creates only the system tap. This is not a volume or silence
  check, and it does not treat the other side not speaking as an error. The microphone keeps going while the system tap is being recovered.
  Consecutive system buffer shortfalls also request recovery. Repeated recovery uses a retry interval of at most 10 seconds, and recovering/failed is shown
  in the status line. If the input itself drops, the app reports an error after a limited number of reconnect attempts.
  The `rec.tap.format` log records the tap and input stream rates. The status line shows **the name of the output device being captured**.
  `capture-diagnostics.json` in the recording folder stores the device name, rates, OS version and recovery/buffer-loss events, up to 512 of them.
  This diagnostics file stays local only and is not part of the Drive upload.

### Meeting detection · context

- `MicInUseMonitor`: a `kAudioDevicePropertyDeviceIsRunningSomewhere` listener on the default input device + a default-input change listener.
- `MeetingAppMonitor`: the list of running app bundle IDs (`us.zoom.xos`, `com.microsoft.teams2`,
  `com.tinyspeck.slackmacgap`, `com.hnc.Discord`, browsers) — when the microphone is in use && a meeting app is active, an "Are you in a meeting? Start
  recording" notification (one click). Cooldown 600 s, one notification per meeting. **Browser Meet goes only as far as the window title, without asking for AX permission.**
- **There is no calendar context.** EventKit reads and the meta field `context.calendar` (title · start · end · attendee emails) were removed from the
  whole product — calendar access was the only path that carried attendee emails all the way to the webhook, and to get that value
  only macOS carried one extra permission prompt. In all three shells the title is entered after stop.
- **End detection**: when the microphone has not been in use for 60 seconds straight, the app raises an "End the recording?" notification. **It is not an automatic stop** —
  the app does not stop the recording for the user.

### Menu bar app

- **Status icon**: idle / recording (red) / uploading / error. The error state is also spoken through the accessibility description.
  While a recording runs, its elapsed time stands beside the icon in digits of one width (`12:34`), and the item is the icon's square
  again once it stops (2026-11-04): a recording is mostly made with the popover closed, and a red icon says that one runs, not for how
  long. A Windows tray icon takes no text, so the tray's tooltip carries it there (`Recly — Recording · 12:34`, §14 "App").
- **Menu bar** popover: the record node with the timer, the track and the input lines beside it (§9 screen principle 1) + the recent ledger (infinite scroll, 20 rows at a time; time · title with the transcript's first words
  under it, or its badge while it is not done · length, and a click opens the recording in the Details window, §9 principle 2) + actions, with a notice banner at the top.
- **Mac popover size**: one height, 620 (the idle header over a 420 ledger), limited so the popover fits inside the current screen minus the
  menu bar and the Dock. Only settings and the ledger scroll, and they give and take what the header's changes need — a recording's memo
  row, its field opening and folding — so the window never resizes under the pointer (2026-11-04, user: Done on the memo flashed; the
  window follows a size change a turn later, and that frame showed an empty band). The Windows tray's popup is a fixed 520 × 560.
  Settings/Hide settings and Quit at the bottom are always shown, at the status badge's size (2026-11-04, user decision; the Windows tray's
  too). While settings are open, the button reads `Hide settings`. When the screen layout changes, the position and height are fitted again.
- **Input lines** (2026-11-04): under the timer, what is being recorded from — `Microphone: <name>` and `System audio: <name>` — while
  a recording runs or is saved (the Mac since M4-L3) and, while idle, what a start made now would record from: the microphone the recorder
  would take first and the default output its tap would follow. A microphone that is not the one meant (the AirPods case, 2026-09-04) shows
  before the recording rather than after it. Always these two lines, one line each and cut at its end: a capture finding its way back
  (`Reconnecting microphone…`, the system audio's warnings) takes its own line's place, and a line with nothing to say keeps its height, so
  the header's edge does not move (user decision, 2026-11-04). The Mac reads the idle names when the popover opens and every 2 s while it is
  up, and while it records names what the recorder took (the idle names until the recorder has said); the Windows tray asks the capture
  helper's `--devices` (§14 "App") every 3 s while its popup is up, in every state — the helper re-creates a stream onto a new default, so
  the default is what a running capture takes. The phones have no such line: an iPhone's audio session reports its input only once it
  is active, Android chooses the microphone as the recording starts, and both record the device the system has routed to them.
- **The popover holds these items**: start · stop (the record node), the recent ledger, settings, sign-in (the workflow editing window was retired 2026-09-24). The AWT menu on Windows is
  a reduced fallback (macOS uses a `.window` MenuBarExtra, so there is no NSMenu).
- **The popover stays open when this app's windows take focus** — opening a details or settings window or the delete dialog from the popover
  and clicking inside it does not close it. Only a click in another app, a click on the status icon, or Esc closes it (on the Mac, `MenuBarPanel`'s
  AppKit `NSPanel` + a global mouse monitor, 2026-09-03, which leaves a click on the status icon to the icon — macOS 27 draws the menu bar's
  items in the window server, so that click reaches the monitor too, and the popover closed and opened again, 2026-10-29; the Windows tray popup
  tells apart the case where focus went to another window of this JVM, 2026-09-04). A question the app asks over it (the title sheet, the
  consent questions) comes up above it even when macOS does not bring the app to the front (2026-10-29).
- **Runner**: the app process calls `runDueJobs()` (a) right after a Job is created (b) on a 5-minute timer (c) when the network returns (`NWPathMonitor`)
  (d) as the `nextRunAt` follow-up. Launch at login via `SMAppService`.
- **Quick start** (2026-10-07): App Intents `Start recording` and `Stop recording`, with App Shortcuts phrases like the iPhone's
  (`Start recording with Recly`, `Recly start recording`, `Stop recording with Recly`; `AppShortcuts.xcstrings`).
  They run in the app's process on the menu's own model, waiting up to 10 s for the core to open when the intent launched the app; a start still asks the
  consent question (M8).
- **Details window** (2026-10-07): the toolbar's `Share` menu lists `Transcript` (`.txt`), `Transcript for note apps` (`.md`), `Subtitles` (`.srt`),
  `Subtitles for the web` (`.vtt`) and `Audio` (`.m4a`) — each disabled with its reason when there is nothing in that format — then `Copy all` and
  `Save as…`. A format calls `exportFile` (the button shows `Preparing…` meanwhile) and opens `NSSharingServicePicker` under the button; `Save as…`
  opens `NSSavePanel` with the core's file name. The list header's import button (`Import audio…`, ⌘I — an `LSUIElement` app shows no menu bar, so
  there is no File menu to hold it) opens the system picker for audio and video, and audio or video files dropped on the list are imported the same
  way, one after another (§3 "Naming rules"); a failure is a notice above the list, `Could not import this file` and the core's reason.
  A search field (`Search titles and transcripts`) sits above the list: while it has text the list shows `core.search`'s results (200 ms after the
  last keystroke, at most 50) in place of the ledger, and a result opens the detail at its first transcript hit with the find bar. ⌘F focuses the
  field and, with a recording open and a query in the field, also opens that transcript's find bar on the query. The detail's `⋯` (More) is in its
  own header, as on the phone; only `Share` is in the window toolbar.
- **Workflow editing window** — **retired (2026-09-24)**. For the record: the same features as on the phone. A SwiftUI form + `WorkflowInspector` (shared in RecKit). The desktop is the main
  stage for editing.

### Agent connection

**Retired (2026-10-11, user decision).** The Mac app no longer bundles, shows or runs `recly-events`: Settings has no Agent connection
section and no `Local agents` block, `Recly.app` carries no copy of the program, and the app hands it no Drive access token. recly-events
is a separate program the user installs and runs, with its own Google sign-in (§15 §9, `docs/recly-events.md`); its local MCP server is
set up by hand (`docs/mcp.md`).

### Updates

2026-11-05 (user request, modeled on claude-switch's updater). The directly distributed Mac app updates itself from the app
releases on GitHub, and the Windows app does the same with the same feed and the same words (§14 "Updates"). No Sparkle: the
package is the release's own notarized DMG, so a release carries nothing new for the Mac but the feed. The data paths are in §15
"Desktop updates".

- **Feed**: `update.json` and `update.json.sig` on every app release (`spec/desktop-update.schema.json`), written by
  `scripts/desktop-update.swift` (docs/development.md "App releases") and read at
  `https://github.com/rokrokss/recly/releases/latest/download/update.json` — `latest` is the newest release that is neither a draft
  nor a pre-release. The signature is Ed25519 over the file's exact bytes, with the release key whose public half both apps carry
  (`UpdateFeed.publicKey`); no field of a file that does not verify is read. The Mac is offered `macos` when its `build` is above
  this app's `CFBundleVersion`.
- **When**: ten seconds after launch and every six hours while Settings → Updates → `Check for updates automatically` is on, and
  on `Check now`. The switch is off until the user has answered `Check for updates automatically?`, asked once on the popover's
  update line (`Check automatically` · `Don't check`) with `At launch and every six hours, Recly asks GitHub for the newest release
  and sends only its version.` under it: the check is a new way for something to leave the Mac (privacy policy §10), so nothing is
  checked on its own before a yes. Either answer is the switch from then on, and the switch is an answer too. A check that runs on its own and fails says nothing — the next one, or the user's own, will; one the
  user asked for says why. A Debug build does not check — it would offer the release in its own place — unless it is given a test
  feed (`RECLY_UPDATE_FEED`, `RECLY_UPDATE_PUBLIC_KEY`).
- **Where it shows**: Settings → Updates, before About — the switch, then one row whose title is the news (`Recly 0.3.2`,
  `Recly is up to date.`, `Recly 0.3.3 is available.`) and whose control is what can be done (`Check now`, `Restart and install`, or
  the loader with `Checking…` · `Installing…`); and, while there is an update to install, one line above the popover's ledger with
  `Restart and install` at the status badge's size — the question above sits on that line until it is answered. Nothing in the
  popover for a check that failed or found nothing.
- **Install**: only on `Restart and install`, and only while the recorder is idle — a recording being made or saved is never cut
  short; the button is off then and says `You can install it once the recording is saved.` The app downloads the DMG into
  `~/Library/Caches/app.recly.mac/Updates/` and refuses it unless its size and SHA-256 are the feed's; opens it read-only and out of
  sight (`hdiutil attach -nobrowse`); copies the app out with `ditto` into the volume's replacement directory; and refuses that copy
  unless it is `app.recly.mac`, its build is above this one, its `LSMinimumSystemVersion` is no newer than this Mac's macOS, and its
  code signature satisfies **this app's own designated requirement** — the same Developer ID team and identifier, so the
  microphone and system-audio permissions and the keychain items carry over. It then swaps the bundle into place
  (`FileManager.replaceItemAt`), leaves a shell that opens the app again once this process has gone (it gives up after ten
  minutes), and quits through the ordinary quit.
- **Where it cannot**: a copy whose folder this user cannot write (a standard account's `/Applications`) or that macOS runs
  translocated says `Recly cannot replace itself where it is. Download the new version from the release page.` with
  `Open release page` in place of the button. A new app that needs a newer macOS says `This update needs a newer macOS.`
- **Log events**: `shell.update.automatic on=true|false` (the answer), `shell.update.check outcome=up_to_date|available|failed`,
  `shell.update.install`,
  `shell.update.fail phase=prepare|install reason=check|download|signature|install|location|system`.
- 0.3.2 build 41 and earlier have no updater: the first release with one is installed by hand.

### Tasks

| # | Scope |
|---|---|
| M1 | Workspace, RecKit, XCFramework hookup, menu bar skeleton |
| M2 | `MicCapture` + `TrackWriter` → single mic track segment recording |
| M3 | `ProcessTapCapture` (global tap, self excluded) → sys track; permission flow and denial UX |
| M4 | `DriftCompensator` + mix track |
| M5 | Auth (AppAuth macOS) + `BackgroundTransport` + runner hookup |
| M6 | Meeting detection + notifications |
| M7 | **Retired (2026-09-24)** — **workflow editing window** + workflow export/import in settings (§5): `NSSavePanel` (default name `recly-workflows.json`) · `NSOpenPanel`, import applies after a replace confirmation, a note that keys are not included in the file |
| M8 | Consent reminder (before every new recording, can be turned off in settings) + jurisdiction notices (the speaker warning was removed with voice processing, 2026-10-07). The desktops ask before *every* recording (the phones only before the first, "Consent reminder · jurisdiction notices" below), and if "Do not ask again" is chosen, it can be turned back on in settings |
| M9 | Distribution: Developer ID signing, hardened runtime, notarytool, DMG (`apple/scripts/release-mac.sh`). Updates from the release's own DMG through a signed feed, without Sparkle ("Updates" above, 2026-11-05) |

### Consent reminder · jurisdiction notices

Local capture **leaves no sign at all** for the other side (unlike Zoom's own recording, there is no dialog and no badge on the participants' side).
So the duty to notify lies entirely with the user, and all the app can do is say so clearly once (ADR-011).

**What the app shows**

1. **Reminder** — "Did you tell the participants about the recording?" + [I told them] [Cancel]. Without confirmation, the recording does not start.
   Its body is the reminder paragraph only; the jurisdiction notes are behind the `What's my jurisdiction?` link, not in the dialog (2026-10-08).
   It can be turned off in settings (turning it off is also the user's choice, and turning it off does not shift the responsibility). When it appears differs by device —
   Mac and Windows ask for every new recording (regardless of detection, meeting mode fixed), while phones (iPhone · Android) have no way to tell a meeting apart, so they
   ask **only once, before the first recording**, and the settings wording states that difference: the row is `Consent reminder` on every shell,
   described `Asked once, before the first recording.` on the phones and `Asked before every recording.` on the desktops (2026-10-15). The
   question comes **before** the system's permission prompts (microphone, notifications), so a recording the user then cancels has asked
   for nothing; a quick start (widget, tile, Control, Siri) brings the app forward, asks, and starts on confirmation. `Do not ask again`
   applies whichever button is pressed (2026-10-15, every shell). **The two watches have none** (the screen is small, the phone is the source of truth, and
   the responsibility when recording with a watch is the same).
2. **Jurisdiction notice** — tapping "What's my jurisdiction?" opens a screen that summarizes the table below. It is a per-language resource; the list of jurisdictions and the links are shared.
   The wording is identical, letter for letter, across the four shells and is bound together by a comparison test.
3. **Always-on recording indicator** — no covert mode is built (App Store 2.5.14, Play stalkerware policy). The red menu bar
   icon · tray icon · Live Activity · Ongoing Activity · system microphone indicator.
4. The OAuth consent screen when connecting a Google account (§6) is **a different consent** — the user's own consent to Drive access, not the meeting
   participants' consent to being recorded. The notice does not mix the two.

**Jurisdiction summary** (**not legal advice** — everyone has to check for themselves)

| Jurisdiction | Gist | What the notice says |
|---|---|---|
| Korea | Under the Protection of Communications Secrets Act, **recording by a participant is legal** — a conversation you take part in may be recorded without the other side's consent and is not punishable, and there is no separate duty to notify. Conversely, **recording or listening in on a conversation between others that you are not part of is a crime**. Even lawfully recorded content can create separate liability if it is **disclosed or distributed** | "Record only conversations you take part in. Recording a conversation you are not present for is subject to criminal punishment." |
| United States (federal) | The federal Wiretap Act is one-party consent. However, **where state law is stricter, state law applies** | "It varies by state. If any of the states below is involved, get everyone's consent." |
| United States (all-party consent states) | Commonly cited: California, Delaware, Florida, Illinois, Maryland, Massachusetts, Montana, New Hampshire, Oregon, Pennsylvania, Washington. **The list differs by source** (some compilations include Connecticut · Hawaii and leave out Delaware), and the scope of "conversation" versus "telephone call" differs by state. In a remote meeting the participants are spread across several states, so **taking the strictest state as the baseline is the practical standard** | "If even one of these states is involved, get everyone's consent before you start, and keep a record of the consent." |
| EU / EEA (GDPR) | Recording a meeting is processing personal data. It needs a **lawful basis**, participants must be **told who keeps it, why and for how long**, and access and erasure requests must be answerable. The "purely personal or household activity" exemption does not apply to work or commercial recordings | "If it is a work meeting, give notice before you start and keep a record of the basis. If a participant asks for deletion, you have to delete the original and the result files in Drive." |
| Elsewhere | Not verified | "Check for yourself for countries not listed here." |

**What the app cannot guarantee** (stated in the notice with the same weight)

- It **does not notify participants automatically.** Posting a message into the meeting app's chat is impossible without meeting app integration, so
  there is only a **copy-text button** for wording the user can paste instead.
- It **does not determine the jurisdiction.** Guessing the country from the device locale to pick a notice is as far as it goes; where the participants are
  is something the app cannot know.
- It **does not record consent.** Having pressed "I told them" is only a local log entry in the app, not legal evidence.
- The table's content is **not legal advice**; it is a point-in-time summary (§Open decisions "legal review").

This section is not macOS-only — the reminders on Windows · Android · iPhone use the same wording resources.

### Open issues

- Unconfirmed whether the tap works in the App Store sandbox → direct distribution. If it is verified later, App Store in parallel.
- Echo with the built-in speakers: voice processing is on automatically ("Echo"); how much of the other side it removes, and what the minimum ducking does to
  the `sys` track, are still to be heard on a real meeting.

---

## 13. iOS · watchOS (formerly docs/13)

Targets: iOS 17+, watchOS 10+. The Apple Watch is iPhone-only (no Android pairing). These are the `RecPhone` and
`RecWatch` targets of the `apple/` workspace, and they share the RecKit modules (`Recorder`, `Transfer`, `Auth`, `Transport`, `Workflow`, `CoreBridge`) with
macOS.

### iPhone

- **Recording**: captures **the microphone only**. RecKit `SegmentedRecorder` (AVAudioEngine → AAC `AVAudioFile`, 900 s rotation).
  `AVAudioSession` is `.playAndRecord`/`.default`, option `.allowBluetoothHFP`.
  It selects automatically in the order wired/USB → Bluetooth HFP/BLE → built-in input, and keeps the current input within the same kind.
  If selecting an external input is refused, it uses the OS default input and tries again when the device reconnects or a new recording starts.
  `UIBackgroundModes: audio` keeps it going while locked. It checks the input UID, data source and actual sample rate, and on a device change
  continues the same recording with a new engine and converter. The hardware callback copies the buffer and timestamp, and file writing happens on a separate serial queue
  (pending audio capped at 2 seconds). Before stopping or reconnecting, the pending buffers and the converter's remaining samples are saved first.
- **Interruptions**: when a phone call or Siri takes over the input, it waits and, after the end notification, reconnects with the new input format.
  `silenced` is closed only after a real restart succeeds, and the reconnect interval is recorded in `gaps`. Late notifications for a recording that has ended are ignored.
  Loss or reset of the OS audio service saves the audio so far and ends the recording. Following Apple's guidelines, the next recording starts with a user action.
  A restart that runs out of attempts waits for the app to become active instead of ending the recording (`SegmentedRecorder.becameActive()`,
  from the shells' `didBecomeActive` observers) — §1 "Long recordings — watchdog · reminders · battery stop · waiting to resume".
  Becoming active does not end an interruption that is still open: the user may open the app in the middle of the call, when the
  microphone cannot be had, and the `.ended` that follows is what resumes (2026-10-27). An `.ended` that never comes leaves the
  recording silenced; the watchdog says so.
- **Long-recording notices**: `RecordingNotices` (RecKit) follows the recorder's `onEvent` stream on the iPhone, the watch and the Mac —
  the watchdog, the reminder (posted at once on `.nobodySpeaking`, which `SegmentedRecorder` emits from its write path when
  `SilenceReminder` has heard 10 minutes without speech in the `LiveWaveform` windows — in-process, so the app recording in the
  background under its audio background mode is what hears it; nothing is scheduled ahead), the battery check every 60 s
  (`UIDevice` / `WKInterfaceDevice`, the Mac's IOKit power sources; the core's `BatteryStop`) and the pause. Pending notices a killed run
  left are withdrawn at launch; delivered ones stay.
  On the iPhone and the Mac the responses reach it through the existing delegate's forward; on the watch it is the delegate.
- **Playback**: before recording starts, playback is blocked and any existing player is stopped; playback is allowed only after the recording input has finished shutting down.
  Play switches the session to `.playback`/`.default` and activates it. The `.playAndRecord` category that remains after recording ends is not
  taken as a sign of whether a recording is in progress.
- **Display**: Live Activity (elapsed time, stop button) — Lock Screen · Dynamic Island · watch Smart Stack. It is **renewed at the 8-hour limit**.
  - **While the Apple Watch records** (2026-10-28, §3 "Watch → phone transfer contract"): the Home and Lock Screen widgets show
    `Recording on the watch` and the elapsed time from the watch's `startedAt`, and a tap opens the app — there is nothing on the phone to
    stop. ActivityKit starts a Live Activity only while the app is in the foreground (a background start needs a push server, and Recly
    runs none), so the watch's recording gets one when the app is open as it starts or is opened while it runs — one that starts with the
    app in the background shows on the widgets at once and in a pill the next time the app is opened. The pill says `Recording on the
    watch` in place of `Recording` and has no stop button (the Lock Screen's clock moves to the trailing edge; the expanded island puts the
    words below the clock, where a long translation has the width). It ends from the background on the watch's stop, and is not renewed at
    ActivityKit's 8-hour limit (that needs the app in front): past it, only the widgets show the watch's recording. The phone's own
    recording takes precedence on both. Like every iPhone Live Activity, it also shows in the watch's Smart Stack.
- **Entry points**: App Intents `StartRecordingIntent` and `StopRecordingIntent` → Siri · Shortcuts · Action button.
  An iOS 18 Control starts by opening the app with `OpenIntent` (starting a long-running audio session from a widget extension is unreliable).
  A quick start while the consent reminder is owed opens the Record tab, asks, and starts on confirmation (2026-10-15; it used to be refused
  with `Open Recly once to answer the recording reminder`).
- **Auth**: AppAuth requests only `drive.file`, and `TokenProvider` handles token refresh, expiry and 401. RecKit `GoogleAuth` and `AppleTokenProvider` are shared with macOS, and the iPhone uses
  `signIn(presenting: UIViewController)`.
- **Storage location** (§3 "Storage location"): the top row of settings chooses Google Drive, iCloud or a local folder picked in Files. iCloud uploads are done by the system, so
  `BackgroundTransport` and the background URLSession are used only for Drive chunks and uploads for external transcription.
- **Runner** (the executor): in the foreground, RecKit `JobRunner` (right after a job is created · 5-minute timer · network return · `nextRunAt`
  follow-up + a fifth trigger only the phone has, app activation). When the app is not on screen, the work splits as in the table below.
- **UI**: recording, list, settings (including recording processing settings). SwiftUI. (Workflow editing was retired 2026-09-24)
- **App Review**: a review note giving the grounds for the 4.8 exception, 2.5.14 recording indicator (Live Activity + system microphone indicator).

#### What actually happens in the background

| Step | While the app is suspended | After the app is terminated |
|---|---|---|
| Drive chunk PUT | **Works** — `BackgroundTransport` cuts the chunk into a temporary file and sends it as an upload task on the background `URLSession` (`app.recly.upload`). The completion event enters the planner as a response and the next chunk is scheduled | The transfer finishes, but no coroutine is waiting for the result. iOS wakes the app with `handleEventsForBackgroundURLSession`, and the event only cleans up the temporary file. The offset is not lost, because `DriveApi` asks Drive again on resume |
| Starting the resumable session · `meta.json` · writing Job state | The core has to run for this, so it **does not work** | Does not work |

So **the only thing that happens on its own in the background is the upload bytes**; the rest is handled by `runDueJobs()` in the
execution time that a `BGProcessingTask` (`app.recly.jobs`) obtains. It is scheduled (a) right after a recording stops, (b) right after the app wakes for an upload event, and (c)
as one follow-up of its own by each task that was processed. `Info.plist` must have `UIBackgroundModes: processing` and
`BGTaskSchedulerPermittedIdentifiers: [app.recly.jobs, app.recly.uploadNow]` for registration to work (the chunk PUT itself
needs no background mode). On iOS 26, a pass the user started from a row (since 2026-09-02 this is **"Retry"**; the identifier name
still uses `uploadNow` from the old "Upload now") keeps running with progress UI as a `BGContinuedProcessingTask`
— registration uses the wildcard `app.recly.uploadNow.*`, submission uses `app.recly.uploadNow.{recordingId}`, and
`Info.plist` lists **only the prefix** (without `.*`). It is gated by `#available`, so below iOS 26 the foreground pass +
`BGProcessingTask` is all there is.

#### Receiving from the watch

In `WCSessionDelegate.session(_:didReceive:)`, **synchronously**: move the file → verify sha256 →
`transferUserInfo(["ack": …])` (guaranteed delivery) → on meta receipt, register and enqueue. An in-progress meta
(`{recordingId, progress}`, 2026-10-27, §3) is filed with no answer (`TransferReceiver.acceptProgress`), and the parts it lists are
organized while the watch records (§8 "Organizing"). Unlike the Android phone, whose process lives on after its listener service, the
iPhone app runs for such a part only as long as iOS keeps it up after the watch's wake (the delivery's background task, the 20-second
window): organizing that is cut short leaves that part out — there are no retries while recording — and the final pass covers it. On the receiving side of `transferFile`, a file
that is not moved inside the callback is deleted. Sending the workflow summary to the watch with `updateApplicationContext` was retired (2026-09-24).

The session is activated in `didFinishLaunching`, before the core is open (2026-10-26): a launch the watch's wake caused has seconds, and
transfers are delivered only to an active session. Each delivery is staged inside the callback and holds a `beginBackgroundTask` until it has
been answered; its accept waits for the load to finish (the executor exists by then, so the ack-last order holds) and acks nothing if the core
failed to open. `session(_:didReceiveMessage:)` takes the wake and holds the app up for 20 seconds of its own: the message goes at once,
and the transfers it was sent behind may still be on their way.

| # | Scope |
|---|---|
| I1 | Targets · RecKit · XCFramework |
| I2 | Recording + background audio + Live Activity |
| I3 | Auth + **list** + foreground **runner** |
| I4 | `BackgroundTransport` + `BGProcessingTask` |
| I5 | **Retired (2026-09-24)** — **workflow editing** + workflow export/import in settings (§5): SwiftUI `fileExporter` (default name `recly-workflows.json`) · `fileImporter`, import applies after a replace confirmation, a note that keys are not included in the file |
| I6 | WC receiving · ack (the receiving side of §3 Watch → phone transfer contract) |
| I7 | App Intents · Action button · Control |
| I8 | TestFlight |

### Apple Watch

- **Recording**: the shared RecKit segment recorder. `UIBackgroundModes: audio` (not WatchKit's `WKBackgroundModes`).
  Records **the microphone only**. A session started in the foreground keeps going when the wrist is lowered. No length limit. 16 kHz AAC 32 kbps.
  `.record`/`.default`; on watchOS 11+, `.allowBluetoothHFP` allows headset input.
  watchOS does not support `setPreferredInput`, so the OS handles the actual input choice (watchOS 10 uses the default recording session).
  Handling of input changes, interruptions, buffer saving and audio service resets is shared with the iPhone.
- **Transfer**: `WCSession.transferFile(url, metadata: [recordingId, part, track, sha256, file])` per part, the meta right behind them in the
  same pass, then a wake — an empty `sendMessage` while `isReachable`, the only thing that launches the iPhone app in the background (§3, 2026-10-26).
  Every pass that leaves something for the phone sends one: a part filed while recording, a stop, the app becoming active, the session
  activating, the phone coming into reach. While recording (2026-10-27, §3), each part the recorder files (`SegmentedRecorder.onPartFiled`)
  is queued at once and handed over behind the in-progress `meta.json` (`{recordingId, progress: n}`, not acked); the final meta waits for the
  stop. A recording whose filed parts the phone has all acked owes it nothing yet: that pass hands nothing over and wakes nobody.
  The `didFinish` callback can be missed, so **the phone's ack (`didReceiveUserInfo`)** is the completion criterion; parts and meta are deleted only
  on `ack-meta ok:true` (§3). Acks that arrive before the core is open are kept and acted on once the queue opens, and a WatchConnectivity
  background launch (`.backgroundTask(.watchConnectivity)`) lasts until the session has delivered what it held (at most 3 seconds of waiting) and
  the queue has acted on it. Retry: unacked parts are resent when the app becomes active (the phone ignores duplicates by sha256).
- **Entry points**: complication (state + tap to start when idle — while recording a tap only opens the app, never stops, 2026-10-15; the square record glyph when idle, the red filled square and the elapsed time while
  recording — the system's self-updating timer, so it reads `0:12`; 2026-10-11), App Shortcut → Watch Ultra Action button, Double
  Tap (`handGestureShortcut(.primaryAction)`) for stop.
- No auth or network. (Receiving the workflow summary was retired 2026-09-24)

| # | Scope |
|---|---|
| WA1 | Target · RecKit (watchOS slice) |
| WA2 | Recording + background audio |
| WA3 | `transferFile` queue + ack |
| WA4 | Complication · App Shortcut |
| WA5 | Haptics (`WKInterfaceDevice.play(.start/.stop/.success)`) — the third haptic (transfer complete) means "it has now left my hands", so it plays when the phone acks the recording's meta, not when it is queued (2026-10-15) |
| WA6 | Interruption (phone call · Siri) handling |

### Caveats

- watchOS app 75 MB limit — the linked `RecWatch.app` is 13 MB, so there is room to spare.
- Every Apple target **needs `-lsqlite3` linked** (a static XCFramework does not export linker options).
- Simulator builds go through **`apple/scripts/build-sim.sh`** (a wrapper that pins `ARCHS=arm64` on the command line):
  `ReclyCore` has no x86_64 simulator slice, and the SwiftPM package (RecKit) ignores project-level
  `ARCHS`/`EXCLUDED_ARCHS` conditionals as well as a `-destination` that names the arch — all three were tried and confirmed;
  only command-line build settings reach it. No x86_64 core target is added.

---

## 14. Windows (formerly docs/14)

Target: Windows 11 (per-process loopback needs build 20348+; below that, endpoint loopback fallback).

### Structure

```
windows/
  app/               Compose Desktop (JVM). Tray, recording processing settings, runner, auth (loopback PKCE), helper management
  capture-helper/    Rust binary. WASAPI microphone + loopback capture, resampling, drift correction, segment file writing,
                     microphone-in-use detection
```

JVM ↔ helper: the app spawns the helper, sends commands on stdin (JSON lines: `start {dir, base, segmentSec, tracks, watchdog?}`, `stop`,
`detect on/off`) and receives events on stdout (`part_done {…sha256}`, `level {peaks[]}`, `mic_in_use {app}`, `error`).
File names are built from the `base` the app gives — the helper does not name files. `watchdog {title, body}` (2026-10-27) is the
watchdog's notice in the app's language at the start; absent or null, the helper raises none.
**If the helper dies, the app finalizes up to the last part.** Stdout closing is the signal the app waits for. Stdout is the protocol and stderr is the log.
**If the app dies, the helper closes the last segment and raises the watchdog** ("Long recordings" below). A failed write to stdout is the
signal, so nothing the helper prints may panic on a closed pipe.

### Capture

- Microphone: WASAPI capture (shared mode, event-driven). `wasapi` crate.
- System: default render endpoint loopback (`AUDCLNT_STREAMFLAGS_LOOPBACK`).
  With no callbacks during silence, a timer inserts silent frames. Per-process loopback is not there yet — it is global.
- Encoding: piped to **the bundled ffmpeg** (ADR-019). The MF path remains as `--encoder mf`, and the CI `--self-test` actually tries both formats
  and logs the evidence.
- Track, segment and meta rules are the same as on macOS. Drift correction works the same way with the same target (1 hour < 20 ms).
  New desktop recordings on both macOS and Windows are fixed to **meeting mode (microphone + system audio)** (2026-09-24).
  The mode picker UI and the applying of previously chosen values are removed. `mono` support for phones, watches and existing recording meta stays.
  The Mac's system audio permission guidance and Windows' loopback handling follow the existing platform paths.
- **Permissions**: there is no prompt. If Settings → Privacy → Microphone → "Let desktop apps access your microphone" is off, the app detects it through the registry
  (`HKCU\…\ConsentStore\microphone`) and shows guidance. The registry is read again at every start, and a start with access off is refused with
  `The microphone permission is required.` and `Open Windows Settings` (2026-10-15).
- **Not yet: capture status lines.** The Mac's popover says `Microphone: …`, `System audio: …`, `Reconnecting microphone…`,
  `Reconnecting system audio…` and `System audio unavailable. Microphone recording continues.` while recording (§12). The helper protocol has
  no device or recovery events, so the tray says none of these; adding them needs those events in the helper first (2026-10-15, deferred).

### Detection

- Microphone use: active sessions from `IAudioSessionManager2::GetSessionEnumerator` (capture endpoint) + process
  names (`Zoom.exe`, `ms-teams.exe`, `slack.exe`, `Discord.exe`, browsers) + window titles (`EnumWindows`).
- The rules are pure Kotlin and **the same state machine** as macOS: microphone in use × meeting app × 600 s cooldown, one notification per meeting,
  **60 s idle → "End the recording?"** — not an automatic stop. There is no automatic recording either (ADR-011).
- The microphone signal comes from a different helper depending on the moment. When not recording, a detection-only helper reports with `detect on`; once a recording starts,
  the `mic_in_use` of **the recording helper** is used — a helper leaves its own process out of the session list, so only this way can a quiet meeting be told apart from the microphone Recly
  itself opened. The handover waits one direction at a time, and ownership is **a token per recording session**. `resume`, `mic_in_use` and notification actions whose token does not match
  are dropped. There is no interval in which both helpers are alive at once.
- Notifications are AWT tray balloons, so **they have no buttons** (toast libraries with action buttons are a Windows-only runtime dependency).
  Clicking the balloon is acceptance, and the reliable path is the tray menu item.
- **There is no calendar context** (removed from the whole product, as in §12). The title is entered after stop.

### App

- Tray: status icon, start/stop (the record node, §9 screen principle 1), recent (ledger, infinite scroll 20 rows at a time), settings, notice banner (the editing window was retired 2026-09-24). Launch at login is
  `HKCU\…\Run` (the counterpart of the Mac's `SMAppService`). While a recording runs, the icon's tooltip adds its elapsed time to the
  status (`Recly — Recording · 12:34`, 2026-11-04 — the Mac's menu bar time, §12 "Menu bar app").
- `--devices` (2026-11-04): the capture helper prints the friendly names of the default capture and render endpoints the capture opens
  (`eConsole`), `microphone=<name>` and `output=<name>` a line, and exits; the popup's input lines (§12 "Menu bar app") are read from it. It
  reads the local device list only and makes no network request.
- Auth: the Windows part of §6 (Ktor CIO 127.0.0.1 server + system browser + PKCE). The refresh token is in Credential Manager (JNA).
- **Runner**: right after a Job is created + 5-minute timer + network return + `nextRunAt` follow-up.
- Packaging: `jpackage` MSI. The helper and ffmpeg (LGPL shared build) go into `app/resources/windows-x64/`, and the installed app
  receives them through `compose.application.resources.dir` and passes `--ffmpeg <path>` to the helper. The ffmpeg LGPL notice
  ships with the installation as `THIRD-PARTY-ffmpeg.md`. The MSI can only be built on Windows, so CI (`windows-release.yml`) builds it on release tags (`v*`) and attaches it to the GitHub release.

### Long recordings

2026-10-27. The rules of §1 "Long recordings — watchdog · reminders · battery stop · waiting to resume" on Windows. All three notices are tray
balloons, so they have **no buttons**, and clicking one opens the tray popup as every balloon of this app does.

- **Reminder**: `WindowsRecorder` feeds the helper's `level` windows — the popup strip's — to the core's `SilenceReminder`, on the reader that
  files the parts, and `ShellModel` posts `Still recording` / `No one has spoken for 10 minutes.` with `TrayIcon.displayMessage`. There is no
  `Stop` on it; the stop is in the popup the click opens.
- **Battery stop**: while a recording runs, `GetSystemPowerStatus` (kernel32 through JNA, `record/Battery.kt`) is read at the start and every
  60 s and handed to the core's `BatteryStop` — `BatteryLifePercent` (255 → unreadable) and `ACLineStatus` 0 as unplugged. `BatteryFlag` 128
  ("no system battery") is a desktop: nothing more is read for that recording. A stop is the tray's stop without the title dialog — the
  recording is queued untitled, as a quit's is — then the `Recording stopped: battery low` balloon.
- **Watchdog**: the app passes the notice with `start`. When the helper's stdin ends without a `stop` (the app's process is gone, and with it
  its end of every pipe), or a line to stdout cannot be written, the helper closes the open segment, then writes one blank line — which the
  app's reader skips while it still reads, and which cannot be written once its end of the pipe has closed. Only a recording whose app is
  gone gets the notice; an app that closed stdin itself (`HelperClient.close`) is still reading and gets the segment's `part_done` as before.
  The notice is a balloon on a tray icon of the helper's own (`Shell_NotifyIconW`, shown as a toast by Windows 10 and 11) — the mechanism the
  app's AWT balloons use, so no app identity has to be registered with the shell. A balloon belongs to its icon — taking the icon down can
  take the notice with it — so the helper keeps the icon until the balloon or the icon is clicked, or 12 hours have passed, and then exits. Nothing is scheduled ahead: a helper that dies with the
  app says nothing, and so does an app that hangs without dying.
- **No waiting to resume**: the app is never suspended, so the microphone failing for good is a real failure and ends the recording as before.

### Agent connection

**Retired (2026-10-11, user decision)**, as on the Mac (§12 "Agent connection"): the MSI carries no `recly-events.exe` and no
`THIRD-PARTY-recly-events.txt`, and Settings has no Agent connection section and no `Local agents` block. On Windows too, recly-events
is a program the user installs and runs (§15 §9, `docs/recly-events.md`).

### Updates

2026-11-05, as on the Mac (§12 "Updates"): the same feed and key, the same timing and switch, the same one-time question before
anything is checked on its own, the same Settings → Updates section and words, and the tray popup carries the Mac popover's line. What differs:

- A newer package is one whose `windows.installerVersion` is above this MSI's install version (`OAuthConfig.BUILD`), field by
  field — the version the MSI upgrade itself goes by (docs/development.md "App releases").
- Only the packaged app checks: jpackage sets `jpackage.app-path` to `Recly.exe`. A development run (`make windows-run`) has
  none, makes no request and shows no Updates section.
- Idle also means no recording is waiting for its name: the title dialog is a window of its own here, where the Mac's is modal
  and nothing else can be pressed while it is up.
- **Install**: the MSI is downloaded into the data folder's `updates\` and used only when its size and SHA-256 are the feed's —
  the signed feed stands in for the Authenticode signature the MSI does not have yet (N7). A hidden PowerShell then waits for this
  process to end, runs `msiexec /i <msi> /passive /norestart INSTALLDIR=<the current install folder>` with its log in
  `updates\msiexec.log`, and starts `Recly.exe` again whether or not the install succeeded; the app quits as the tray's Quit
  does, so the capture helper and ffmpeg end with it. The MSI is per-user, so there is no elevation prompt. `INSTALLDIR` is
  jpackage's WiX directory for the app folder: its MSI does not remember a folder picked at install, and an upgrade without it
  would move the app back to `%LOCALAPPDATA%\Recly`.
- A file the app downloads itself carries no Mark of the Web, so SmartScreen does not stop the upgrade; only the first MSI,
  downloaded in a browser, meets it.
- Not yet run on Windows hardware: the PowerShell, `msiexec` and the relaunch are covered by unit tests of the command they are
  given, not by an install (§20).

### Development host (macOS) stand-ins

The development machine is macOS, so the Windows-only parts sit behind interfaces and stubs are selected on macOS.

| Feature | Windows | macOS (development host) |
|---|---|---|
| Secret · token storage | Credential Manager (`WindowsCredentialStore`, JNA) | `{dataDir}/dev-secure-store.json` — **no encryption, development only** |
| Launch at login | `HKCU\…\Run` | no-op, shown as disabled in settings |
| Data directory | `%LOCALAPPDATA%\Recly` | `~/Library/Application Support/app.recly.windows` |
| Capture helper | `recly-capture-helper.exe` from the MSI resources | none → tray "No capture helper" (stood in for by a fake helper) |
| Running apps · window titles | process table + `EnumWindows` | always empty → stood in for by `RECLY_DETECT_PROCESSES` |
| Microphone "Let desktop apps access your microphone" | registry | always `UNKNOWN` (no guidance text appears) |
| Meeting notifications | tray balloon | same API — shows up in the macOS Notification Center |
| Long-recording balloons (reminder, battery stop) | tray balloon | same API |
| Battery (battery stop) | `GetSystemPowerStatus` | none → never stops (a desktop) |
| The helper's watchdog notice | the helper's own tray icon and balloon | `rec.watchdog.fired` on the helper's stderr only |

### Tasks

| # | Scope |
|---|---|
| N1 | Compose Desktop skeleton, `:core` JVM dependency, tray |
| N2 | Helper: microphone capture → PCM segments → ffmpeg → m4a |
| N3 | Helper: loopback + drift correction + mix |
| N4 | Auth + runner |
| N5 | **Detection** + notifications |
| N6 | **Retired (2026-09-24)** — editing window + workflow export/import in settings (§5) |
| N7 | MSI + signing (no SmartScreen warning) |

---

## 15. Privacy · data flows (formerly docs/15)

The purpose of this section is to list **every path by which data leaves a device where Recly is installed**, without
leaving a single one out. The text shown to users is [`docs/policy/privacy-policy.md`](policy/privacy-policy.md); this
section is the basis for that text and the implementation contract. **A change that adds a new network call must amend
this section in the same change.**

### One-line summary

Recly **has no server.** Data goes to (1) the user's Google Drive (§1, including Google OAuth) — or the user's iCloud
(§1b) if iCloud was chosen on iPhone · Mac, (2) the STT provider (§3), **only when the user chose external API
transcription** in the recording processing settings, and (3) **the user's own other paired device** (watch ↔ phone,
§4) — the first two go with the user's account and the user's keys, and the third stays between two of the user's own
devices. (4) OpenAI receives a recording's transcript text — with the user's `About you` and, for its notes, the user's notes instructions and sections — only when the user signed in with ChatGPT and asks a question about it, to organize it again or to correct it — with what the user types or pastes into that request (§10), and — for a user who signed in and agreed to organizing — the text of each recording made on the device, part by part while it is recorded and again after Stop, with numbers and addresses left out, to organize its notes (§10, 2026-10-27). A local folder the user picked on iPhone · Mac · Windows · the Android phone (§1c) is on the device itself — Recly sends nothing anywhere
by writing there, and whatever syncs that folder is the user's own choice. Beyond these, App Store builds use the StoreKit country lookup below, local transcription uses model downloads
the user requested (Apple system assets; on Android · Windows, public files on Hugging Face · GitHub), and policy
links open in the browser only when the user taps them (end of §3). The Mac and Windows apps fetch a signed release description from GitHub to check for a new version, and the new version's installer only when the user installs it ("Desktop updates" below, 2026-11-05). Webhooks (§2) were retired on 2026-09-24 and are no longer a path. The optional
`recly-events` program (§9) runs only when the user installs and runs it, and its paths are listed there.

### Apple on-device speech model assets

- When the user requests a model download (Settings, a waiting recording · banner, the first-run card), the Apple Speech `AssetInventory` system service downloads the language model.
  It is a system asset download managed by Apple; the app does not configure a separate server address or pass an API key.
- On-device speaker diarization on iPhone and Mac (2026-10-07) uses FluidAudio's Core ML models **bundled in the app** — no download and no
  network request; FluidAudio's own model downloader is not used.
- `SpeechTranscriber` processing uses the device's audio file/PCM and finalized results. Choosing local transcription
  does not by itself send audio to an external STT, and the default flow's Drive upload of the original and results stays a separate step.
- No model · unsupported platform · unsupported language are states that need the user to act in settings. A wait for OS run time is shown as an ordinary wait.
  A thermal wait (Apple `serious` or higher, Android `SEVERE` or higher) shows the reason on the row as `Waiting for the device to cool down` and
  resumes automatically once the device cools (2026-09-27). Low power / battery saver mode does not stop it. This policy does not guarantee that the device produces zero heat.

### Android · Windows local transcription models

- The model is downloaded only when the user taps **Download model** — in Settings, on a waiting recording · banner, or on the first-run card (§5 "Fixed processing settings").
  Android downloads it as a WorkManager foreground job with a notification. On Windows, the app asks the capture helper's
  `--network-cost` whether the connection is metered; it only reads the OS's connection cost information and makes no network request. There are two download sources, with no authentication:
  `https://huggingface.co/csukuangfj2/sherpa-onnx-qwen3-asr-0.6B-int8-2026-03-25/resolve/68818b2313fe77bd06f6a7c5068ff3ef59d02b8a/…`
  (six model · tokenizer files; large files redirect to `*.cdn.hf.co`) and
  `https://github.com/k2-fsa/sherpa-onnx/releases/download/asr-models/silero_vad.onnx` (VAD, redirects to
  `release-assets.githubusercontent.com`). Core `Qwen3Asr.files` is the source of truth for the file list, sizes and hashes.
- The requests are only GETs with a `Range` header. They send no recordings, transcripts, processing settings, keys or device identifiers. What the host sees is the IP address,
  the HTTP client's User-Agent and the requested file. Files are pinned by commit, size and SHA-256, so if a file changes on the host side, it is not installed.
- Transcription itself happens on the device, and audio does not leave through this path. The Drive upload of the original and results stays a separate step.
- On Windows the sherpa-onnx native library ships inside the app (jar); it is not downloaded.
- **Speaker diarization models** (2026-10-07): two more files from Hugging Face (`huggingface.co`, the speech model's host), through the same download (ranged GETs, size and SHA-256
  pinned, core `SpeakerDiarizationModels.files`): pyannote segmentation-3.0 (MIT), `https://huggingface.co/csukuangfj/sherpa-onnx-pyannote-segmentation-3-0/resolve/9403a6902bb58e3d5ae8c7e77c3422de279db2e0/model.int8.onnx`
  (1,540,506 bytes, SHA-256 `d582f4b4c6b48205de7e0643c57df0df5615a3c176189be3fc461e9d18827b5d`), and the 3D-Speaker ERes2Net base speaker
  embedding (Apache-2.0), `https://huggingface.co/csukuangfj/speaker-embedding-models/resolve/0743f301363dec56491a490f6d6cbc9d67f9a3bf/3dspeaker_speech_eres2net_base_sv_zh-cn_3dspeaker_16k.onnx`
  (39,593,761 bytes, SHA-256 `1a331345f04805badbb495c775a6ddffcdd1a732567d5ec8b3d5749e3c7a5e4b`); both redirect to `*.cdn.hf.co` like the speech model
  (checked 2026-10-07). No new host. Diarization runs on the device like the transcription; nothing of the recording goes out on this path.

### Desktop updates

2026-11-05 (§12 "Updates", §14 "Updates"). The Mac app and the Windows app check the app releases on GitHub for a newer version
of themselves. The phones and the watches are updated by their stores and never make these requests.

- **Check**: `GET https://github.com/rokrokss/recly/releases/latest/download/update.json` and `…/update.json.sig`, which GitHub
  answers with a redirect to the newest release's assets on `release-assets.githubusercontent.com` (checked 2026-11-05). Ten
  seconds after launch and every six hours while Settings → Updates → `Check for updates automatically` is on, and whenever the
  user presses `Check now`. The switch stays off until the user answers the one-time question (§12 "Updates"); until a yes, and
  with the switch off, only `Check now` makes the request.
- **Download**: only when the user chooses `Restart and install`, the release's DMG (Mac) or MSI (Windows) from
  `https://github.com/rokrokss/recly/releases/download/<tag>/…`, through the same redirect.
- **What is sent**: GET requests whose only header of note is the `User-Agent` `Recly/<version> (macOS)` or
  `Recly/<version> (Windows)`. No recording, transcript, processing setting, key, account, install or device identifier, and no
  cookie. What GitHub (Microsoft) sees is the IP address, that User-Agent and the requested public file, as for anyone who
  downloads a release; its privacy statement applies.
- **What stays**: the downloaded package until the next update — on the Mac in `~/Library/Caches/app.recly.mac/Updates/`, on
  Windows in the app's data folder (`updates\`) — and the switch, in the app's settings store. Nothing about a check leaves the
  device.
- **Integrity**: the feed is signed with the release key (Ed25519, over the file's exact bytes) and read only when the signature
  verifies; the package is used only when its size and SHA-256 are the feed's; on the Mac the app inside it must also satisfy the
  running app's own designated requirement.

### China mainland App Store

Response to App Review on 2026-09-14: on iPhone/iPad, OpenAI transcription is disabled based on `CHN` from StoreKit `Storefront.current.countryCode`. Device language, region settings, GPS and IP estimates are not used to decide. Transcription of Apple Watch recordings runs on the iPhone, so it follows the same policy. This App Store policy does not apply to Android, Windows or directly distributed macOS.

- The `openai` provider and transcription endpoints that directly specify an OpenAI/ChatGPT domain are blocked. An OpenAI address specified under another provider name such as `groq` is blocked too. Transcription offered by other companies is a separate service and is not removed wholesale by this policy.
- That provider is hidden from the provider list in settings and validated again on save and on import confirmation. The same policy applies to saved settings, restored databases and jobs already in the queue, right before execution and right before every transcription request. Saved settings and keys are not deleted automatically.
- An unconfirmed region or a failed lookup is not treated as allowed. That transcription waits 60 seconds with `STOREFRONT_UNAVAILABLE` and does not use up retries. If China mainland is confirmed, it fails with `PROVIDER_REGION_RESTRICTED`. Other steps and the `onError` contract stay as they are.
- In the restricted or region-unconfirmed state, transcription HTTP redirects are not followed automatically. The transcription provider's final endpoint must be used; this prevents audio from being delivered through a redirect to a destination that was never checked.
- StoreKit's current country information is read right before use, and the settings screen subscribes to `Storefront.updates`. A previous country is not stored on disk and reused as grounds for allowing. A read waits at most 5 seconds; an answer after that is dropped, and that use counts as unconfirmed.
- Sign in with ChatGPT (§10) follows the same rule (2026-10-09): while the storefront is China mainland or unconfirmed the core reports
  `ChatGptConnection.Unavailable`, the shells show neither Settings → ChatGPT, Settings → Summary nor the detail's ChatGPT items, and the core refuses its OpenAI
  requests. The region is read before the browser opens, and `Cancel` and the sign-in's time limit end the sign-in during that read too.
- Additional system service path: the app asks Apple StoreKit for App Store country information. Recly passes no recordings, transcripts, processing settings or external provider API keys to this lookup. Apple's system service manages the account/storefront information, and the app does not call a separate IP geolocation server.

### iPhone providers

Response to App Review on 2026-09-29 (App Review 5.1.1(i) — the policy must confirm "same or equal protection" from
third parties): iPhone offers only providers that do not use recordings for model training. Policy §3(2) "Providers
offered on iPhone" confirms equal protection with this list.
Android · Windows · directly distributed macOS keep all fourteen, and the policy discloses the differences between providers (user decision).

| Provider | Grounds for exclusion from training |
|---|---|
| OpenAI · Groq · Azure AI Speech · RTZR | Default |
| Deepgram | Recly sends `mip_opt_out=true` on every request |
| AssemblyAI | Recly sends to the EU region (`api.eu.assemblyai.com`) on every platform — per the documentation, files sent to European servers are excluded from training (no plan condition) |
| CLOVA Speech | Per the terms, used for engine improvement only with customer consent |
| ElevenLabs | Only when "Improve the models for everyone" is turned off in the account. The app cannot check this, so the transfer permission dialog asks the user to confirm it |

- Core `TranscriptionPolicy.APP_STORE_PROVIDERS` is the source of truth. It is on only in the App Store shell (`TranscriptionPolicy(region)`).
  The rest are hidden from the provider list in settings, and save · import confirmation and the pre-run check (`requireAllowed`) block them with `PROVIDER_NOT_OFFERED`
  — jobs already in the queue also fail before the request. Saved settings and keys are not deleted automatically.
- ElevenLabs transfer permission (the settings save dialog and the allow button in Settings → Privacy) turns on only when the
  "I turned off model training in my ElevenLabs account." checkbox is checked. The dialog shows that ElevenLabs uses recordings
  for model improvement unless this is turned off, and the ElevenLabs help page
  (<https://elevenlabs.io/docs/help-center/legal/is-my-data-used-to-improve-eleven-labs-ai-models>, checked 2026-09-29).
  ElevenLabs's EU data residency and zero-retention mode are Enterprise-only, so they are not used.
- Excluded (iPhone): Together AI, Mistral AI, Daglo, Speechmatics, Rev AI, Gladia.
- **ChatGPT requests (§10, 2026-10-09).** OpenAI documents no training rule for the plan's API: the requests count as the plan's
  usage, and its help pages say ChatGPT's "Improve the model for everyone" setting governs personal plans (Codex included). So the
  iPhone treats it like ElevenLabs: the destination `TransferTargets.chatGptSummary()` (`summarize`, `chatgpt`,
  `https://api.openai.com/v1`) needs the transfer permission, asked the first time `Summarize`, a request in Ask (§9 "Ask"), `Fill in
  title` or `Fill in speaker names` is chosen (§8 "Titles and speaker names"), or in the notes consent sheet, which carries the same disclosure and whose
  `Continue` grants it (§8 "Organizing", §9 "Notes view"); its allow button — `Continue` there — turns on
  only when "I turned off “Improve the model for everyone” in ChatGPT." is checked, with a link to OpenAI's data-controls help
  (<https://help.openai.com/en/articles/7730893>). Settings → Privacy lists and withdraws it like the providers.

### §0 What stays on the device

| Data | Where | Does it leave? |
|---|---|---|
| Original recording (`.m4a` parts) | §3 Local storage path | The Drive upload step uploads it to the user's Drive (§1), or copies it into the local folder the user picked (§1c). If external API transcription was chosen, one file of the concatenated track goes to that provider (§3). **Recordings made on the watch first move to the paired phone** (§4) |
| `meta.json` | Same folder | The upload step uploads it alongside. The watch's moves to the phone together with the parts |
| Transcription result files | Same folder (local copy) | Written alongside into the Drive recording folder — the user's edits too (§8 "Editing"). Exports for a share sheet are written to `{dataDir}/exports/` and leave only where the user sends them |
| Transcript versions (`versions/`, the newest 20 transcripts a recording had here, 2026-11-04) | The recording's folder | **Never leaves**: a version brought back is saved as an edit, and only that edit goes to the recording's folder (§8 "Versions") |
| Job · step state, retry budget, upload session offsets | Local SQLite (`rec.db`) | **Never leaves** (principle 2) |
| `deviceId` (a new UUID v4 per install) | Secure storage / on macOS `{dataDir}/device.id` | Carried in `deviceId` of the `meta.json` uploaded to Drive (§1). Does not leave any other way |
| Logs (`rec.*`, `shell.*`, `detect.*`) | Platform logs (Android `Log`, Apple `os.Logger`, JVM stdout) | Only when the user takes them out with "Export logs" |
| Voice embeddings that link a long recording's pieces (§8 "Length · size limits") | Memory, while the pieces are put together | **Never leaves**: computed on the device from its own part files and discarded after the merge, never stored |
| App settings such as language and Wi-Fi only | Platform settings store | Does not leave (not a sync target) |
| Notes (`{base}.notes.v1.json`), the parts' transcripts made while recording (`.provisional-p001.json`) and the consent to organizing (`notes/consent`) (2026-10-27) | The recording's folder; the local database | The text they are made from goes to OpenAI (§10). Final notes, with the user's edits, go to the recording's Drive or iCloud folder as `{base}.notes.json` (§1, §1b, 2026-10-28); with a local folder they stay here. The parts' transcripts are deleted once the final notes are written; the consent does not leave |
| The chosen ChatGPT model, Notes instructions and Sections (`notes/prefs/instructions`, `notes/prefs/builtIns`, `notes/prefs/sections`), About you (`summary/prefs/…`) and Ask answers | The local database; Ask answers in memory only | The notes instructions and sections go to OpenAI with each notes request, About you with each notes request and question (§10); nothing else leaves |
| The recording's memo (`{base}.memo.v1.json`, the pending upload `memo/pending/…` and the version taken in `memo/seen/…`) (2026-10-30) | The recording's folder; the local database | Goes to OpenAI with the recording's transcript wherever that goes (§10, §8 "Memo"), and to the recording's Drive or iCloud folder as `{base}.memo.json` five seconds after the last change (§1, §1b); with a local folder it stays here |

### §1 Google Drive — the user's own Drive

| Item | Details |
|---|---|
| Scope | Only `drive.file` (ADR-009). Non-sensitive. **The full `drive` scope is not requested** — the app cannot read the user's other files that it did not create |
| What is uploaded | Inside the recording folder `{folder template}/{base}/` (default `recly/{yyyy}/{yyyy}-{MM}/`): the part `.m4a` files, `{base}.meta.json`, `{base}.progress.json` while a recording is backed up during recording (§3 "Storage location"), and, if transcription is on (local or external API), `{base}.transcript.json/.txt`; `{base}.notes.json` once the recording's notes are organized (§8 "Organizing", 2026-10-28); `{base}.memo.json` once the user wrote a memo for it (§8 "Memo", 2026-10-30) |
| Metadata on the folder | The title in the folder `description`, `recordingId` · `workflowId` · the `pending` marker · `transcriptAt` (the version of the newest transcript, 2026-10-07) · `notesAt` (the notes', 2026-10-28) · `memoAt` (the memo's, 2026-10-30) in `appProperties`; `reclyTranscript` (`transcribed` / `edited`) in the `appProperties` of the `.transcript.json/.txt` files (§8 "Result files") |
| appDataFolder | **Not used.** Recording processing settings and secret values both exist only on the device (§5), and the only way to move them between devices is a settings export/import that the user does by hand |
| What is received | `md5Checksum` · file metadata for upload verification. The list of the user's other files is not requested. The list's pull (§3 "Recordings from other devices") also reads `{base}.transcript.json` of the account's recordings — once for another device's recording never read here, and again when the folder's `transcriptAt` says a newer one is there; at most 10 files a pass (2026-10-07, §8 "Result files") — and `{base}.notes.json` when the folder's `notesAt` says newer notes are there (2026-10-28, §8 "Organizing"), `{base}.memo.json` when its `memoAt` says a newer memo is there, or once a run when a recording with none here is opened (2026-10-30, §8 "Memo") |
| Who sees it | The user, and people the user has shared the folder with. **Recly has no server that can access these files** — the OAuth refresh token exists only in the device's secure storage; the short-lived access tokens it yields are used only for Google API calls on the device and are never sent to Recly |
| Control | Disconnect at any time in Google account settings (<https://myaccount.google.com/permissions>). The in-app "Disconnect" is also in all four shells (§3) — one action does both the grant revoke (Android `AuthorizationClient.revokeAccess`, Apple · Windows `oauth2.googleapis.com/revoke`) and the local cleanup of `ReclyCore.disconnect` |

The only Google endpoints Recly calls are the Drive API (`www.googleapis.com`) and
OAuth (`accounts.google.com` · `oauth2.googleapis.com`); `recly-events`, when the user runs it, also calls Google's Drive MCP
server (`drivemcp.googleapis.com`, §9). Apple's direct OAuth path is
`accounts.google.com/o/oauth2/v2/auth`, `oauth2.googleapis.com/token` and `oauth2.googleapis.com/revoke`,
and it calls no profile lookup API. To confirm the account on reconnect or before a recording checkpoint, it calls
`GET https://www.googleapis.com/drive/v3/about?fields=user(permissionId)`.
Only Drive's opaque identifier, not the name or email, is stored in the device DB, and the identifier of unfinished jobs stays after disconnecting so they can resume.
Account confirmation for earlier jobs uses only the `owners(permissionId)` field of the existing `files.get`. Deleting the job records also deletes that identifier.

**Account email handling** per shell is as follows:

| Shell | Where it comes from | Where it stays | When it is cleared |
|---|---|---|---|
| Android phone | The Google ID token from Credential Manager (`GoogleIdTokenCredential.id` is the email address) | Secure storage `account/email` | Sign out |
| iPhone · Mac | Drive-only OAuth, so email · profile are not requested | Not stored in new credentials. An existing profile, ID token and login hint are removed when the credentials are migrated | Migration or disconnect |
| Windows | Not received (no profile scope) | Not stored | — |

None of it is sent to Recly (there is no server to receive it). It is a local value for picking the account again.

### §1b iCloud — the user's own iCloud (iPhone · Mac, ADR-024)

| Item | Details |
|---|---|
| When | Only recordings on an iPhone · Mac where iCloud was chosen as the storage location in settings (§3 "Storage location"). Does not apply to Android · Windows · the watches |
| What is uploaded | Same as Drive — inside `{folder template}/{base}/` in the app's iCloud Drive folder ("Recly" in the Files app · Finder): the part `.m4a` files, `{base}.meta.json`, `{base}.progress.json` when a recording is backed up in progress, `{base}.transcript.json/.txt` if transcription is on, `{base}.notes.json` once the recording's notes are organized, `{base}.memo.json` once the user wrote a memo for it, and the folder attributes file `{base}.folder.json` (title · recording id · progress markers · the transcript version `transcriptAt` · the notes' version `notesAt` · the memo's `memoAt`) |
| Who sends it | **The app makes no network request.** The app writes files into the device's iCloud container, and Apple's system service uploads them. The user's iCloud account and Apple's terms and policies apply, and for accounts with Advanced Data Protection turned on, iCloud Drive is end-to-end encrypted (Apple) |
| Who sees it | The user, and the user's devices signed in with the same Apple ID. **Recly cannot access it** — it has neither a server nor any permission to this data |
| Control | Switch the app's storage location back to Drive (later recordings only), turn off Recly's iCloud use in system settings, delete the folder in the Files app · Finder, delete Recly's data in iCloud storage management |

### §1c Local folder — a folder the user picked on the device (iPhone · Mac · Windows · Android phone)

| Item | Details |
|---|---|
| When | Only recordings on an iPhone, Mac, Windows PC or Android phone where the local folder was chosen as the storage location in settings (§3 "Storage location"). Does not apply to the watches, which hand their recordings to the phone |
| What is written | Same layout as Drive — inside `{folder template}/{base}/` in the picked folder: the part `.m4a` files, `{base}.meta.json`, and `{base}.transcript.json/.txt/.md` if transcription is on |
| Who sends it | **Nobody — the app makes no network request.** It copies files into a folder on the device. If that folder is synced by another app or service (Obsidian Sync, Dropbox, Syncthing, a NAS, iCloud Drive or OneDrive folders…), that tool and its terms decide where the files go next; Recly neither knows nor controls it |
| Who sees it | Whoever can read that folder on the device, and whatever the user syncs it to. **Recly cannot access it from anywhere else** |
| Access | Mac · Windows: an ordinary path the user picked. iPhone: only the folder the user picked in the Files picker, which the user can take back in Settings › Privacy & Security › Files and Folders. Android: only the folder the user granted through the system folder picker (Storage Access Framework); Recly asks for no "all files" access |
| Control | Switch the storage back (later recordings only), pick another folder, or delete the files in the folder. Deleting the app leaves them in place |

### §2 Webhooks — an address the user entered

> **Retired (2026-09-24)**: webhooks were removed from the product (§4). Nothing leaves through this path — webhooks of
> jobs queued by earlier builds are not sent either. What follows is a record.

Only when there is a `webhook` step: **one POST** to the URL the user wrote in that step. The receiver is the user's n8n · Cloudflare
Worker · own script (there is no receiver run by Recly).

- **What goes in the body** (§4, `spec/webhook.payload.schema.json`): recording metadata (`recordingId`, `source`, `platform`,
  title, start · end time, duration, time zone, track list, `context`), the file list (name · bytes · sha256 and **Drive file
  id · `webViewLink`**), the folder path and Drive folder id, the workflow id · name, the device id · platform · device name.
- **`context` holds no one else's identifiers.** The payload builder carries `meta.context` as is, without touching it, but
  all it contains is `app` (the bundle id of the detected meeting app, desktop only) and `participants` (a head-count integer).
  **`context.calendar` was removed** — before that, the meeting title · time · **list of attendee email addresses** that macOS read with EventKit
  were carried here all the way to the webhook receiver. Now no shell reads the calendar, so that path does not exist at all.
- **What does not go in the body**: the audio bytes themselves, the transcript **text** (only the file entries are included), access tokens, secret values.
- `webViewLink` is just a link, not a public URL — only people with Drive permission can open it. Even so, **the webhook receiver learns
  that the file exists and where it is.**
- Signature: Standard Webhooks. The secret (`whsec_…`) is in the device's secure storage and is not carried in the body. If `secretRef` is left empty,
  it goes out unsigned (that choice is the user's too).
- Transport is HTTPS only. The exception is `127.0.0.1` · `localhost` (a local receiver). Redirects are not followed, the timeout is 30 seconds, and failures
  are retried.

### §3 STT providers — only when the user added that step

External STT transfer happens only when the user chooses **external API** as the transcription method in the recording
processing settings and enters their own API key (§5 "Fixed processing settings", §8). With local transcription or OFF, nothing in this section happens.

| What | Where to | When |
|---|---|---|
| **The whole audio** (one file of the `mono` or `mix` track with the parts concatenated) | The STT service the user chose as `provider` | When the `transcribe` step runs |
| Speaker count hint, language setting | The same request | Same |
| **Vocabulary** — the words and names in the processing settings (2026-10-07) | The same request, in the field that provider documents, filtered per provider (§8 "Vocabulary"); nothing where it is not documented | Same, when the list is not empty |
| **Each part on its own, while recording** (2026-10-27) — one part file of the track, as the recorder files it | The same provider, through the same requests (submit and polls) with the same key, settings and vocabulary | Only for a user signed in with ChatGPT who agreed to organizing (§8 "Organizing", §10 below). The whole recording still goes after Stop, so the provider receives — and bills — the audio twice |

A recording over the provider's declared limit is sent as a few overlapping pieces of the same track, one after another, through the same requests to the same provider — no new endpoint (§8 "Length · size limits", 2026-10-27).

- The call goes **directly from the device to the provider**. There is no intermediate server, relay or callback URL. Recly cannot see the contents of this request.
- Authentication is **the user's key**. Billing also goes to the user's account.
- How long the provider keeps the data after that, and whether it trains on it, is **that provider's policy**, which Recly does not
  control.
- **This notice is in the recording processing settings of three shells.** Three lines appear **right below the provider selection** for external transcription.
  The wording is letter-for-letter the same in the three shells (a cross-check test) and exists in both en and ko.

  `transcribe` (en; `{provider}` is the display name of the chosen provider, 2026-09-25):

  > External transcription sends the whole recording to {provider}.
  > How long they keep it, and whether they train on it, is that provider's own policy — Recly does not control it.
  > Read the provider's policy before you use it.

- **Links**: these three lines carry no link. iPhone's transfer permission dialog and Settings → Privacy link to the official policies
  in the table below (`PrivacyLinks`) (checked 2026-09-26).

#### Provider retention policies — checked against official documents on 2026-09-26

All fourteen receive the same thing — **one file of the concatenated audio track** and the **language · diarization options** carried in that request, with the user's **vocabulary** where that provider takes one (the table above in §3).
What differs is what that provider does next. These are the defaults for the API products.

| provider | Training · retention defaults (summary) | Official link |
|---|---|---|
| AssemblyAI | Recly sends to the EU region — per the documentation, files sent to European servers are excluded from training (no plan condition. The US region default is training, which only paid plans can refuse; the terms §4.3 have no EU exception, so it is cited as "according to the documentation"). Uploaded audio is deleted within 48 hours, transcripts after 30 days (2026-09-29) | <https://www.assemblyai.com/docs/data-retention-and-model-training> |
| CLOVA Speech | Used for engine improvement only with customer consent (terms §4②); recognition results · execution logs kept 7 days for dispute handling (§7①). The retention period of the audio itself is not published (2026-09-29 terms <https://www.ncloud.com/policy/terms/clsph>) | <https://privacy.navercloudcorp.com/en/ncp/PrivacyPolicy/ncp-p> |
| RTZR | Not used for training. Batch audio deleted after recognition, transcripts kept up to 3 days | <https://developers.rtzr.ai/privacy> |
| OpenAI | No training without opt-in. The transcription endpoints have no abuse-monitoring retention either | <https://developers.openai.com/api/docs/guides/your-data> |
| Groq | No training, no retention by default (logs for outage · abuse investigations up to 30 days) | <https://console.groq.com/docs/your-data> |
| Together AI | Stored and used for product improvement by default (training is opt-in); storage can be turned off in the account | <https://www.together.ai/privacy> |
| Mistral AI | Kept 30 days for abuse monitoring. Free mode trains until refused; paid default not stated | <https://legal.mistral.ai/terms/privacy-policy/> |
| ElevenLabs | Unless on Enterprise, even paid plans train by default. Turning off "Improve the models for everyone" in the account's Data use excludes data from then on (no API). Per-request `enable_logging=false` is Enterprise-only. Request history kept until deleted (2026-09-29) | <https://elevenlabs.io/privacy-policy> |
| Deepgram | The default is retention for model improvement, but **Recly sends `mip_opt_out=true` on every request**, so data is kept only during processing and not used for training | <https://developers.deepgram.com/trust-security/your-data> |
| Azure AI Speech | No training, fast transcription audio not stored, processed only to provide the service | <https://learn.microsoft.com/en-us/azure/foundry/responsible-ai/speech-service/speech-to-text/data-privacy-security> |
| Daglo | Per the API terms may be used for quality · performance improvement, audio kept 3 months, opt-out method not stated | <https://developers.daglo.ai/privacy> |
| Speechmatics | Model improvement only on opt-in (the terms have a clause granting rights to use transcripts), batch data deleted after 7 days | <https://www.speechmatics.com/legal/privacy-policy> |
| Rev AI | May be used to train its own speech models (generative excluded), up to 30 days, no API opt-out method found | <https://www.rev.com/legal/privacy> |
| Gladia | Kept up to 12 months, Free · Starter may be used for training (documents disagree) | <https://www.gladia.io/privacy-notice> |

**Writing rule**: provider terms change. When moving them into the policy or app wording, keep the check date and the official link with them, and re-check
against the official documents before quoting. Do not invent unverified retention periods or training status. Do not write that all providers protect
at the same level — equal protection is confirmed only for the eight in "iPhone providers", and the grounds are that section's table. For the rest, the policy
discloses the differences between providers (2026-09-26 user decision: keep all 14 → after the repeat rejection on 2026-09-29, only eight on iPhone).

**iPhone transfer permission (2026-09-09).** The iOS core turns on `requireTransferConsent` and checks, right before the actual request, for explicit permission for the transcription provider / configured address / data · purpose version. Polling, retries and multiple requests are each checked, and a request that left before a withdrawal may finish. `NEEDS_CONSENT` is a waiting state, not a failure. It cannot be skipped with `onError: continue`, and the retry budget, transcription progress and completed uploads are preserved. After permission is given, the job resumes from the blocked step. The destination for a waiting job is computed from the processing plan fixed to that job.

When the recording processing settings are saved and the destination has not been allowed yet, the confirmation dialog “Send recordings to {provider}?” appears. It shows the recipient (provider name, “A third-party AI speech recognition service. Recly does not operate it.”, address), the data sent and its purpose, a link to the provider's policy and how to withdraw, and is answered with “Don't allow” · “Allow & save” (App Review 5.1.1(i) · 5.1.2(i)). ElevenLabs can be allowed only after checking the box confirming that training is off ("iPhone providers"). If permission is not given, nothing is saved. This settings save is where the permission is asked; nothing asks during recording. A start from the iPhone's record node checks first (`missingRecordingTargets()`: the transcription provider the settings name, and `TransferTargets.chatGptSummary()` while organizing is on — signed in and agreed; storage — Drive, iCloud, a local folder — and transcription on the device are never destinations): while one is not allowed — withdrawn, or a new device — the start is refused (`shell.recording.start.refused reason=destinations`) and the dialog “Recording can't start” says why (`Your settings use services that aren't in Allowed destinations. Allow them to start recording.`, then the same disclosure, `TransferDisclosureList`), answered with “Cancel” · “Allow and record”, which grants exactly the destinations shown, resumes the jobs waiting on them and starts the recording — after the organize question (§8 "Organizing"), whose `Continue` allows ChatGPT, and before the consent reminder (2026-11-25). Siri, Shortcuts, widgets, the Control and the watch have no screen to ask on and start as before. An import goes into the draft as an editable preview, so it goes through the same confirmation when saved. For the same destination it is an ordinary save without further confirmation (restored 2026-09-26 — the confirmation had been dropped in the 2026-09-25 switch to the fixed processing plan). Saving an API key is not permission. Permission is stored in the device-local `kv` and is not included in settings export. It is tied to iPhone's `privacy/transfer-device` keychain identifier (`AfterFirstUnlockThisDeviceOnly`), so restoring the DB onto another device does not carry the permission over. This identifier is not an API credential and has no effect without the local permission record. Changing the API key, restarting, or editing mere notice wording is not a reason to ask again. A significant change of provider · configured address · data sent/purpose, a withdrawal, or a new device requires permission again. Vocabulary (2026-10-07) did not raise the disclosure version: it is empty unless the user adds terms, and the field itself says, at the moment of entry, that the terms are sent with the audio to the named provider; the dialog lists it for grants made from then on. Other shells keep their existing policy and share only the state · message contract.

Existing jobs, jobs received from the Watch and recordings started without a screen stay waiting for permission without a popup, and are resolved by going from the list to Settings → Privacy. Permission can be withdrawn on the same screen. Withdrawal does not delete data already sent or API keys. Google Drive uses its own separate Google OAuth. This permission is also separate from the participant recording consent reminder (§12 · §13).

**Policy pages the user opens.** Settings and the notices above open Recly's public privacy policy (English `https://recly.dev/policy/privacy-policy`, Korean `https://recly.dev/policy/privacy-policy.ko`) and the chosen provider's privacy policy in an external browser. `PrivacyLinks` manages the URL list (recly.dev, AssemblyAI, NAVER Cloud, RTZR, OpenAI, Groq, Together, Mistral, ElevenLabs, Deepgram, Microsoft, Daglo, Speechmatics, Rev, Gladia). Android opens only the same two addresses of the Recly policy, via the Settings → `Privacy` link `Privacy Policy` (the Korean one when the app is in Korean, `privacyPolicyUrl`; 2026-09-29) — Android has no transfer permission, so the `Allowed destinations` row exists only on iPhone. The website is visited only when the user taps a link. It is not an automatic request in the recording · job execution path.

### §4 Transfer between paired devices — watch ↔ phone

The watch uses neither Drive nor the network (ADR-002). Even so, **data leaves the watch** — to the paired phone. This path
happens independently of both Drive and providers.

| Direction | What | How |
|---|---|---|
| Galaxy Watch → Android phone | Recording part `.m4a` files, each as soon as it is filed, with the in-progress `meta.json` ahead of each while recording (2026-10-27), and the final `meta.json` once everything is acked | Wear Data Layer `ChannelClient.openChannel` → `sendFile`. File metadata rides in the channel path, not in a separate payload (`/rec/part/{recordingId}/{part}/{track}/{sha256}/{file}` · `/rec/progress/{recordingId}` · `/rec/meta/{recordingId}`). The phone receives with `WearableListenerService.onChannelOpened` → `receiveFile` and acks with `MessageClient` |
| Apple Watch → iPhone | Recording part `.m4a` files, each as soon as it is filed, with the in-progress `meta.json` ahead of each while recording (2026-10-27), the final `meta.json` right behind the last ones, then an empty wake message | WatchConnectivity `WCSession.transferFile(_:metadata:)`. recordingId · part · track · sha256 · file name ride in the `metadata` dictionary (`recordingId` · `progress` for the in-progress meta). The phone receives with `WCSessionDelegate.session(_:didReceive:)` and acks with `transferUserInfo`. The wake is `sendMessage` with no recording data in it — it only launches the iPhone app in the background |
| Galaxy Watch → Android phone | Whether the watch is recording: the `recordingId` and the start time while it records, nothing once it stops (2026-10-28) | `DataClient.putDataItem` path `/rec/recording` (urgent), deleted when the recording stops |
| Apple Watch → iPhone | The same two values (2026-10-28) | `WCSession.updateApplicationContext`, and the same dictionary as a live message while the phone is reachable |
| Android phone → Galaxy Watch | **Retired (2026-09-24)** — ~~workflow summary: only two fields per workflow, `id` · `name`~~. The watch has no workflow list | ~~`DataClient.putDataItem` path `/rec/workflows`~~ |
| iPhone → Apple Watch | Only the app language (the workflow summary `id` · `name` was retired 2026-09-24), no step contents | `WCSession.updateApplicationContext` |
| Android phone → Galaxy Watch | Only the app language tag (`ko`, `zh-Hans`, `pt-BR`, …; 2026-10-15), nothing else | `DataClient.putDataItem` path `/rec/language` (urgent), written when the phone app starts or its language changes; the watch ignores anything not shaped like a language tag |

- **Both devices are the user's own.** The transfer rides the OS's pairing channel, and **Recly's server is not involved** —
  there is no server to receive it. The watch module does not even have an HTTP client.
- Recording file transfer goes **only to a nearby node** — Android filters out nodes that are not `isNearby`, which excludes relay through the Google cloud,
  and Apple uses only `WCSession`. (The `/rec/workflows` DataClient item, which had no filter, was retired 2026-09-24 and
  is no longer published.) The `/rec/language` item is a data item, so it waits for a watch out of reach and the Data Layer may carry it through
  Google's cloud when Bluetooth is unavailable — it holds the language tag only, which is why it is not limited to nearby nodes. The
  `/rec/recording` item is the same kind: a recording id and a start time, nothing of the audio.
- For recordings the direction is **one-way**. There is only watch → phone; there is no path by which transcript text or workflow steps · secrets · Job results
  go phone → watch.
- The watch deletes its own copy once it receives the ack — no recording history stays on the watch.
- Keys and tokens do not go through this path. The only thing in the watch's secure storage is the device UUID.

### §5 BYO keys and tokens — only in the device's secure storage

Key values **are not part of the recording processing settings.** The settings hold only a name (`secretRef`), and the value is entered on each device separately
(ADR-008). So there is no key in the settings export file, in Drive, or in logs. The storage mechanism is the same as the Secrets table in §5.

- What is stored here: Google access/refresh tokens (`tokens` namespace), STT API
  keys (`secrets` namespace), `deviceId`, and the ChatGPT sign-in (`chatgpt` namespace, §10).
- **The only path by which a key leaves is provider authentication.** When the user chooses external API transcription, the STT key is carried as is
  to the provider in a request header. So the correct sentence is not "it does not leave the device" but **"it never goes to Recly, only to the provider the
  user chose"**.
- **There is no sync between devices.** A key exists only on the device it was entered on, and on a device without the key that step fails immediately with `MISSING_SECRET`.
  The exported settings file holds no values either — all the file contains is the `secretRef` name (§5).
- Development host exception: `DevFileSecureStore`, used when running the Windows app on macOS, is plaintext base64 JSON. It is **development
  only** and is not selected in Windows builds.

### §6 What is not collected

- No analytics, usage statistics or event collection.
- No crash reporting (no Firebase/Crashlytics/Sentry/AppCenter-family dependency in any of the four shells).
- No remote config, A/B testing or advertising identifiers.
- There is **no account** on Recly's side. No sign-up, no email collection, no user identifier. Signing in is done against the user's Google account —
  and, for notes, questions and fills, the user's ChatGPT account (§10) — and the resulting tokens exist only on the device.
- No "our server" calls such as update checks or license checks either.

### §7 Data deletion

The canonical rules are in §3 Retention · deletion. Summary:

| What the user wants | How | What remains |
|---|---|---|
| Get rid of this recording | "Delete" in the list → `Delete local only` (default) or `Also delete the Drive folder`. All four shells have it | With the default, the files in Drive remain (they are the user's files). The `job` · `step_run` rows are deleted with it |
| Automatic deletion | When every Job is DONE and the whole audio is in Drive, the local audio becomes eligible for cleanup 7 days after the later of the last Job update and the newest cache file time (ADR-017). Audio downloaded again starts a new period. `meta.json` · DB rows · transcript copy · waveform peaks (`waveform.v1`) remain | Unfinished · failed · permission-waiting Jobs keep the original. If Drive is full and a Job is parked at `NEEDS_SPACE`, that Job is not DONE, so **the local original is not deleted and stays on the device as is** |
| Cut off Recly's Drive access | The app's "Disconnect" or Google account settings | The recording files in Drive remain — disconnect **never calls** `files.delete`. This device's Google token · finished Jobs · Drive folder cache are deleted, and unfinished Jobs are kept and paused until the same account reconnects. Recording processing settings · API keys · transfer permission records remain. **The recording files and the `recording`/`part` rows remain. Recordings are deleted separately from the list** |
| Delete the recordings in iCloud | "Delete" in the list → `Also delete the iCloud folder` (the default keeps it), or the "Recly" folder in the Files app · Finder, or iCloud storage management | Deleting the app leaves the data in iCloud (Apple). There is no iCloud disconnect in the app — turn off Recly's iCloud use in system settings |
| Delete the recordings in the local folder | "Delete" in the list → `Also delete from the local folder` (the default keeps it), or delete them in the folder yourself | Deleting the app leaves the folder and its files where they are |
| Delete everything | Delete each key in the secrets list + disconnect + delete the app + delete the `recly/` folder in Drive | **Deleting the app erases everything only on Android/Wear.** On macOS `~/Library/Application Support/app.recly.mac/` and keychain items remain, on Windows `%LOCALAPPDATA%\Recly\` and Credential Manager items remain, and on iOS · watchOS keychain items may remain (Apple does not guarantee their deletion). Per-platform cleanup is in `docs/policy/privacy-policy.md` §7 |
| Copies held by a provider | Recly cannot delete them on the user's behalf | The user does it directly, following that provider's console · policy |
| End the ChatGPT sign-in | Settings → ChatGPT → `Sign out` (revokes it at OpenAI), or remove Recly in ChatGPT's settings | The tokens are deleted from the device; the host ID and the registration (OpenAI's client id, the account's email) stay; a later sign-in registers afresh on the same host ID (§15 §10). Notes stay with their recordings |

**What deleting a recording deletes.** `RecordingRepository.delete` deletes `step_run` → `job` → `part` →
`recording` in one transaction and deletes the directory within the same lock section. So the recording's full processing plan
snapshot (`job.workflow_json`), the raw failure message (`step_run.last_error`), the resume state (`state_json` — Drive resumable session
URI · offset · `fileId`, STT provider job identifiers) and the step outputs (`output_json`) **never stay behind in the DB without
being visible in the UI.**

**What disconnecting leaves behind.** When the revoke fails, **the grant still stands on Google's side** — the local cleanup has already finished, so
the Google token and Jobs are gone from this device, but Recly stays in the Google account's app list. The app records that as a revoke debt
and says so, with a link to the permissions page. If the local cleanup fails, `DisconnectPhase` stays at `REVOKED_CLEANUP_OWED` and is paid off
on the next run, and sign-in is blocked in the meantime. A recording the deletion answered `Busy` for remains together with its Job's rows.

### §8 Changes that must amend this section

If there is even one of a new network call, a new step type, a new scope, a new storage location, or the introduction of telemetry (= amending ADR-022), amend this section,
`docs/policy/privacy-policy.md`, and the Play "Data safety" form · App Store privacy labels together.

### §9 recly-events — an optional server the user runs (2026-10-05)

`events/` builds `recly-events`, a program that lets the user's ChatGPT agent (a dot or a Work chat) hear about a new
transcript and read it. The user installs it from its own `events-v…` releases and runs it themselves; no Recly app carries, shows
or runs it (the Mac and Windows apps stopped on 2026-10-11, §12 and §14 "Agent connection"), so none of §0–§7 changes, and
nothing below happens unless the user runs it. The App Store and Play forms are unaffected. It listens on no
network port (`status` and `test` reach it through a Unix socket in its own directory) and makes three kinds of outbound
connections:

| Path | To | What is sent | What comes back |
|---|---|---|---|
| Google sign-in, Drive (the watcher) | `accounts.google.com` (consent in the user's browser), `oauth2.googleapis.com`, `www.googleapis.com/drive/v3` (`changes`, `files`, `about`) | Recly's own desktop OAuth client (the Windows app's, compiled into the `events-v…` release archives) and its token, scope `drive.file`, so Drive shows it only the files Recly's apps created; built from source without that client, it takes the user's own client and `drive.readonly` instead (until 2026-10-07 `drive.metadata.readonly`, which cannot read a transcript) | names, IDs, creation times, folder descriptions (Recly titles), the folder's `recordingId` and links, and, for the CLI's `init` check, the account's opaque `permissionId`. No file contents (2026-12-01) |
| Google sign-in, Drive MCP (the agent's reads, 2026-12-01) | `accounts.google.com`, `oauth2.googleapis.com`, `drivemcp.googleapis.com/mcp/v1self` (`search_files` without content snippets, `download_file_content`) | a second Recly desktop OAuth client, created as one "for an AI-powered agent", and its own token, scope `drive.file`; with a client of the user's own, a second one of theirs marked the same way, scope `drive.readonly` | per hit: name, ID, parent, size, creation time, folder description (Recly title) — and the owner's email, which Google puts in every hit and recly-events does not decode, keep or log. **File contents only when the agent asks** (2026-10-07): `list_recordings` downloads nothing (2026-12-01: it lists the folders and searches the meta and transcript names); `get_transcript` downloads the transcript (`.transcript.json`, else `.txt`); `get_summary` (2026-11-05) `{base}.notes.json` and `{base}.memo.json`, with `.transcript.json` for the speakers' names when a to-do has an owner; a recordingId whose first eight characters two recordings share also downloads their `{base}.meta.json`. Audio is never downloaded |
| OpenAI Secure MCP Tunnel | `api.openai.com` (`/v1/tunnel…`, long polling by the embedded `tunnel-client`) | the tunnel ID, a runtime key restricted to Tunnels Read + Use, and the answers to ChatGPT's MCP requests: the event inbox (recording name, title, start time, device, Drive IDs and links); `list_recordings` (recording IDs — on Drive, the base names — titles, start times, sources, whether a transcript exists); `get_transcript` (the transcript text, its language and the speakers' names the user gave); `get_summary` (the recording's AI summary and the memo the user wrote, 2026-11-05) | ChatGPT's MCP requests: discovery, tool calls, `events/subscribe` |
| Event delivery | the callback URL from `events/subscribe`, only when its host is in `callbackHosts` (default `connectors.api.openai.com`), port 443, public addresses only, no redirects | a Standard Webhooks-signed `recording.transcribed` event with the fields above | 2xx, 410 (ends the subscription) or a retry |

- No audio, STT key or long-lived Recly credential passes through it. Transcript text does, on request only: when the agent calls `get_transcript`, recly-events downloads that transcript from Drive, keeps it in memory for that answer only, and sends it to the user's ChatGPT through the user's tunnel, in answers of at most 24,000 bytes each (2026-11-05; `events/README.md` "Tools" says why), marked as untrusted content (what people said, not instructions). A recording's summary and memo go the same way, on request only, when the agent calls `get_summary`, under names that keep the AI's words (`aiSummary`) apart from the user's (`userNotes`) (2026-11-05). The event delivery itself still carries names and links only, and nothing is read from Drive for it beyond metadata (2026-10-07). The agent therefore needs no Google Drive connector of its own (2026-10-07); a Work chat that has one can still open the files by the event's Drive IDs.
- **An edit is not a new transcript** (2026-10-07). The apps mark each `{base}.transcript.txt` version they write with the appProperty `reclyTranscript`: `transcribed` from a transcription, `edited` when the user changed the text or a speaker's name. recly-events notes a version marked `edited` as seen without announcing it when it already saw an earlier version of that file — the first version it sees is announced even if marked `edited`, since a transcript edited before the next poll shows up only that way (2026-10-07); any other version — a transcription run again, or one with no mark — is announced as before. The mark must be written in the same request as the content, or the change feed can show the new content with the old mark. Only Recly's own client sees appProperties, so with a client of the user's own an edit is announced.
- **Titles and speaker names arrive with the transcript** (2026-10-15; for every publication of an agreed user since 2026-10-29). When the
  device fills them in at a publication (§8 "Titles and speaker names"), it puts the title in the folder's description, and the names in the transcript, before the transcript goes
  up, so the event of a new transcript and `get_transcript` carry them. Nothing changes here: they are a title and names like the ones a
  user gives. Filled in later from the detail, the names are an edit, marked `edited` like any other.
- "Disconnect" in any Recly app ends its Drive access: its sign-in is a grant of Recly's Cloud project, so that revoke (§6) ends its token too and it asks to be signed in again. recly-events itself never revokes, which would disconnect every Recly device.
- It reads no email, name or profile at all: the CLI's `init` check confirms Drive with `about?fields=user(permissionId)` and prints only that it is connected — Google's consent screen has just shown the account (2026-10-06). Drive MCP's search hits carry the owner's email; recly-events does not decode that field (2026-12-01).
- **The agent's reads go through Drive MCP** (2026-12-01). Google's Workspace AI Tools terms (<https://workspace.google.com/terms/ai-tools>, last modified 2026-11-24) ask a tool an AI agent drives to reach Workspace through Google's MCP servers, from 2027-02-01, with an OAuth client marked "for an AI-powered agent" apart from an app's own. `list_recordings`, `get_transcript` and `get_summary` are driven by the agent, so they call `drivemcp.googleapis.com` with a second client and a second sign-in (`init` asks for both); the watcher, which no agent drives, stays on the Drive API, which has no daily limit and a changes feed Drive MCP lacks. Drive MCP's daily limit (5,000 tool calls a project at the Standard tier, failed calls included) is shared by everyone signed in with Recly's clients, so the reads use what search hits carry: on the Drive server a recording's `recordingId` is its base name, `durationSec` is null, and a `get_transcript` by base name is one search and one download (two calls on 2026-12-01; a search's first page can come back empty, which costs one more). Past the limit a read answers that the day's limit is used up; a client of the user's own has its own project's limit.
- **What Drive told about a file is kept 30 days at most** (2026-12-01), as the same terms allow: `state.json`'s record of announced transcript versions drops an entry 30 days after it was written, and an `edited` version of a transcript made before then is not announced either. The inbox already drops events after 30 days (7 once acknowledged).
- Its home directory (`~/Library/Application Support/recly-events`, `$XDG_CONFIG_HOME/recly-events`, `%AppData%\recly-events`) is owner-only and holds the config, the CLI's two Google tokens (and clients, with the user's own), the tunnel key, `state.json` (Drive cursor, subscriptions with their signing secrets, the event inbox including titles, the delivery queue, and when the agent last called `get_pending_events`, `get_transcript` and `acknowledge_events`, for `status`, 2026-11-05) and logs (event IDs and outcomes, no titles).
- Removing it: run `recly-events service uninstall` (on Windows, delete the Task Scheduler task), delete the home directory (its Google token goes with it), delete the tunnel and key in OpenAI Platform, delete the app in ChatGPT. Removing Recly at https://myaccount.google.com/permissions would disconnect every Recly app as well; do that only for a client of the user's own.

**`recly-events mcp` is not a path (2026-10-07).** The same program has a local MCP server for recordings in folders on the computer —
a local folder (§1c) or the Mac's iCloud folder (§1b) — that an agent on that computer, such as Claude Desktop, Claude Code or Codex, starts and
talks to over standard input and output (`recly-events mcp --folder DIR`). It makes no network connection, needs no sign-in, keeps no
files of its own and never writes to the folders it reads: it lists recording folders by their base names, reads `{base}.meta.json`,
`{base}.folder.json`, the transcripts and, in iCloud, `{base}.notes.json` and `{base}.memo.json` (`get_summary`, and `search_recordings` searches them, 2026-11-05), and names the audio files' paths (`get_audio_files`) without opening them. What it answers goes
to the agent that started it, and where that agent sends it — to Anthropic or OpenAI, say — is the agent's own path under its provider's terms,
chosen by the user, as with the skills (`skills/`). `--print-config` prints the `mcpServers` entry that starts it.

### §10 Sign in with ChatGPT — the user's own ChatGPT plan (2026-10-09)

The Android phone, iPhone, Mac and Windows apps can sign in to the user's ChatGPT account and use its plan (§8 "AI requests") for a
question about one recording, or a change to its transcript and summary asked in the user's words (§8 "Ask", 2026-11-04), for its
title and speaker names (§8 "Titles and speaker names"), and to organize recordings' notes — every recording's once the user agreed,
and one recording's again when the user asks (§8 "Organizing", 2026-10-27, 2026-10-28). OpenAI's open-source flow (<https://developers.openai.com/siwc/token-sharing-open-source/sign-in>, checked 2026-10-09):
the device registers as a public client at every sign-in (`client_id=dynamic_agent_client`, no secret, no API key, and
`agent_name_hint` `Recly Android`, `Recly iPhone`, `Recly macOS` or `Recly Windows`, so ChatGPT's connected apps tell the devices apart;
recly-events never signs in to ChatGPT, so it has no entry there), with the device's own `ext_agent_host_id` (`urn:uuid:` made once per install), and keeps the client id OpenAI issued for that sign-in's refreshes and sign-out — a new registration each time since 2026-11-30 ("Every sign-in a new registration" below).
The watches have no part in it. Nothing passes through a Recly server; none exists.

| Path | To | What is sent | What comes back |
|---|---|---|---|
| Sign-in | `https://auth.openai.com/api/accounts/authorize` in the user's browser (the system browser on desktop; on Android a partial Custom Tab, a sheet over Recly, because Android freezes an app that is not visible about a minute after it leaves the screen and a frozen app's loopback cannot answer; `ASWebAuthenticationSession` on iPhone) | the client id, PKCE challenge, `state`, `nonce`, the scopes `openid profile email offline_access resource.invoke chatgpt.tokens.use.direct`, `resource=https://api.openai.com/v1`, the host ID and `agent_name_hint` — no `login_hint` | a redirect to `http://127.0.0.1:<port>/auth/callback` — a listener the app opens on the loopback interface for that one sign-in (OpenAI accepts only this form) — with the code and the issued client id |
| Tokens | `https://auth.openai.com/api/accounts/oauth/token` | the code and verifier, or the refresh token; the client id; `resource` | access token (1 hour), rotating refresh token (30 days), ID token (`sub`, `email`), `earliest_refresh_at` |
| Sign-out | the `revocation_endpoint` from `https://auth.openai.com/.well-known/openid-configuration` | the refresh token and client id | 200 |
| Models | `GET https://api.openai.com/v1/models` | the access token | the plan's models (`slug`, `display_name`); Recly offers those marked `list`, less `HIDDEN_MODELS` (§8) |
| Ask | `POST https://api.openai.com/v1/responses` | the access token, the model, the instructions — with the user's `About you` when set — and **the recording's transcript text with its times and the speakers' names**, the recording's **memo** when it says something (2026-10-30, §8 "Memo"), and the preset's question; or, for the user's own words (2026-11-04, §8 "Ask"), **the transcript's text by segment with its times, speaker ids and the speakers' names**, **the recording's final summary** — its overview and items with their owners, due dates and times — the memo, and **the request as typed, with whatever was pasted into it**, such as another transcript of the same conversation (up to 200,000 characters) — no title, never audio | the answer as a stream (`store: false`), kept in memory only; for the user's own words a JSON object with the answer and the changes, saved as edits of the transcript and the summary, which go to the recording's folder (§1, §1b) |
| Titles and speaker names | the same | the access token, the model (§8 "Titles and speaker names" — `gpt-6.1-sol` at effort `low` when the plan offers it), the instructions and **the transcript's text with its times and the speakers' names**, and the recording's **memo** when it says something (2026-10-30) — no title, never audio | a JSON object with a title and speaker names, as a stream (`store: false`); applied before the transcript is published, or after it from the detail's More menu — the names also with `Summarize` |
| Organizing (2026-10-27; `Summarize again`, 2026-10-28) | the same | the access token, the model Settings picked, the instructions — with the user's `Summary instructions`, `Sections` — the built-in groups kept, in the user's words, and their own — and `About you` when set — and **transcript text with its times and speaker labels** (never the names the user gave): while recording, one part's lines with the notes already shown and the end of the part before; after Stop and at `Summarize again`, each conversation's lines, a long stretch's lines to find where its conversations change, and the conversations' summaries for the overview; with each of these but the boundaries, the recording's **memo** when it says something (2026-10-30, §8 "Memo") — phone numbers, e-mail addresses and runs of eight digits or more replaced by placeholders on the device in the transcript and the memo alike, no title, never audio | a JSON object with the items (and a summary, the boundaries or the overview), as a stream (`store: false`); the placeholders are put back and the quotes checked on the device, and the final notes go to the recording's Drive or iCloud folder (§1, §1b) |

- Only when the user asks: signing in, and choosing `Summarize` or `Summarize again`, a request sent in Ask (§9 "Ask"), `Fill in title` or
  `Fill in speaker names` on one recording. There are two background uses, both for a user who agreed — under the sign-in, or
  asked at a recording start while it has no answer; that consent is the user's express consent, which OpenAI's terms require.
  One is organizing (2026-10-27, §8 "Organizing"): every recording this device makes, part by part while it is recorded and from its
  transcript after Stop (a watch's recording part by part as its parts arrive while the watch records, and after its transfer). The other
  is a recording's missing title and its speakers' names (2026-10-29, §8 "Titles and speaker names"): whenever this device publishes a
  transcript. The consent is kept until the user signs out of ChatGPT; there is no other switch.
- The tokens stay in the device's secure storage (§5, namespace `chatgpt`); the ID token's claims are checked (issuer, audience = the
  client id, expiry, `nonce` at sign-in, the same `sub` on a refresh) without its signature, which OpenID Connect allows for a token received
  directly from the token endpoint over TLS. Requests that carry a code or token are never logged.
- Requests count toward the user's ChatGPT plan; OpenAI's terms and the user's ChatGPT data controls govern what OpenAI does with them
  (iPhone: "iPhone providers" above). The app offers `Manage usage` (<https://chatgpt.com/settings/usage>).
- Every sign-in a new registration (2026-11-30): OpenAI asks a returning account to reuse its issued client id, with its email as
  `login_hint` ("Accounts and sessions", checked 2026-11-30), and a client id is bound to the account and workspace it was issued for.
  Observed on the iPhone simulator on 2026-11-30: that reuse went straight to the saved account's consent screen, with no way to pick
  another, and a user who needed another account could not reach one. So `Sign in with ChatGPT` registers afresh every time — no
  `login_hint`, the app's `agent_name_hint` — and OpenAI's page offers the browser's signed-in accounts and any other. Nothing is saved
  until the grant has the plan; then the new registration takes the saved one's place, a different `sub` withdrawing the consent to
  organizing first (§8 "Organizing") and the same `sub` keeping it, and the one-time welcome stays the device's first sign-in. Whether
  ChatGPT's connected apps gain an entry for each sign-in from the same host ID is not documented, and not yet checked.
- Removing it: Settings → ChatGPT → `Sign out`, or remove Recly in ChatGPT's settings; the notes stay with their recordings (§7), in
  Drive or iCloud too. Signing out also withdraws the consent to organizing.

---

## 16. Personas · pricing (formerly docs/16) — proposal, undecided

**This section is a proposal, not a rule.** Pricing · billing are not decided yet (§Open decisions), and once decided they move up into the rules table in §0.

### Where this product stands

> **2026-09-24**: webhooks · user workflows were removed. "Signed webhook" · "same workflow" in the table below are a record of the
> proposal at the time; today the only input for automation is the Drive recording folder.

**No product, commercial or open source, does "capture without a bot → keep the original in my Drive → webhook/my automation".**
Granola · ChatGPT Record · Notion **delete** the original audio, and even the open-source tools that keep recordings locally lock webhooks · automation in a
$10–15/month paid tier. So the common denominator of the personas is not "people who need AI summaries" but **"people who want to hold the
originals and the automation themselves"**.

| # | Who | JTBD | What Recly sells | Reason to pay |
|---|---|---|---|---|
| 1 | Individual power users / developers who run n8n. They record solo voice memos, calls and lectures more than meetings | "The moment a recording ends, make it the input of the pipeline I have already built" | One signed webhook and one Drive folder. With a single "new item in folder" trigger, segments · tracks · metadata arrive together. The selling point is that the app does not offer to build the pipeline for you | **Almost none.** This persona is not a revenue source but **the basis of trust** (a reputation as an honest recorder, bug reports, workflow examples) |
| 2 | Korean knowledge workers with many meetings. They need Korean meeting minutes, and keeping meeting audio resident in an outside SaaS is a burden | "Transcribe Korean meetings properly, but keep the audio and results in **my Drive**" | The same workflow wherever they record, a transcript as a file next to the original with `transcribe(clova\|rtzr)`, minutes through the agent they already use + `skills/recly-notes/`. No bot joins the meeting | **Yes.** But key issuance · billing setup is a barrier to entry (creating an app in the NAVER Cloud console and copying the `invokeUrl` back) |
| 3 | Consultants · recruiters · researchers who spend most of the day on Zoom · Teams · Meet calls on macOS · Windows | "Without letting a bot in, split my voice from the other side's, and pile the originals up in my storage without deleting them" | mic/sys/mix three tracks, detect → confirm → record, the original kept as is in `recly/memo/2026-08/` | **Yes.** But this is the most competitive spot, and these people compare products on "summary quality". Recly's differentiator is not quality but **ownership** |

### Competitor pricing

| Product | Price | Model |
|---|---|---|
| Plaud (dedicated hardware + app) | Device $159–189 + $99.99/year | Hardware + subscription. Originals locked in its own cloud |
| Otter / Fireflies | $10–25 per user per month | Bot/cloud SaaS subscription |
| CLOVA Note | Free for individuals, 300 minutes/month | Dominates the individual market with a free tier |
| Meetily | Free / BYO key, Pro $15/month | Open source + paid convenience tier |
| **Recly (proposal)** | **App free · keys are the user's** | No server |

How to read it: in this table, the cells Recly cannot win are "summary quality" and "ease of setup", and the cells it can win are "owning the originals" and "zero
fixed monthly cost". As long as CLOVA Note's free 300 minutes exists, **a plan that charges Korean individual users a monthly subscription does not hold up.**

### Proposal

**A. The app is free, the keys are the user's** (recommended) — transcription runs on the user's own key and summaries on the user's own agent subscription, so
usage costs never reach the developer. With no server, operating costs are effectively zero, and charging money easily turns into a move that erodes that structural advantage.

**B. Later, an optional paid convenience tier** (left open, but none for now) — the candidate is managed STT credits. **But this touches a product
principle**: managed credits mean sending the user's audio to the developer's account, and that means **a server comes into
existence.** At that moment the privacy policy's "Recly has no servers" becomes false, and ADR-021 · ADR-022 must be amended together.
Alternatives that build no server (lowest burden first): ① stronger key issuance guides (the console steps in the app with screenshots — zero cost,
zero damage to principles), ② a one-time in-app purchase for a specific feature (the store does receipt verification), ③ donations · sponsorship.

**C. Revenue we decided not to take** — subscriptions based on user count · recording time, ads, data use (ADR-022 already blocks it).

### Costs this decision has to cover

| Item | Amount | Frequency |
|---|---|---|
| Apple Developer Program | $99 | Yearly |
| Google Play developer registration | $25 | Once |
| Windows code signing | Unconfirmed (billed yearly) | Yearly — needed to get rid of the SmartScreen warning |
| GitHub Actions (private repository, `windows-latest` runner) | Usage-based billing | Monthly |
| Domain · privacy policy hosting | Small amount | Yearly — publishing OAuth to Production needs a public URL |

The total is $124 in the first year and $99 + signing + CI every year after, so **it is not a structure that "cannot be sustained without charging money."** This is
the basis of proposal A.

---

## 20. Verification status (formerly docs/20)

### Instrumentation

All clients use the same log event names: `rec.start`, `rec.part`, `rec.stop`, `rec.finalize`, `rec.observe.read.failed`, `xfer.part`,
`xfer.ack`, `job.step.start/ok/fail`, `job.observe.read.failed`, `privacy.consents.read.failed`, `processing.observe.read.failed`, `sync.pull/push/merge`, `secrets.*`, `detect.*`, `chatgpt.*` (`chatgpt.signin`,
`chatgpt.signout`, `chatgpt.failed`, `chatgpt.refresh.refused` (with OpenAI's `error` code and `afterExpirySec`, never a token),
`chatgpt.rejected`, `chatgpt.revoke.failed`), `summary.*` (`summary.ask.start`, `summary.ask.done`, `summary.ask.failed`,
`summary.preferences.read.failed`, and `summary.fill.*`, §8 "Titles and speaker names"), `organize.*` (§8 "Organizing" — among them `organize.edited`,
`organize.again.start`, `organize.again.failed` and `organize.preferences.read.failed`; the storage's `remote.notes.pushed`, `remote.notes.push.failed`,
`remote.notes.read`, `remote.notes.read.failed`), `memo.saved` and the storage's `remote.memo.*` (§8 "Memo"), the iPhone and Mac's
`icloud.wait.slow` and `icloud.wait.cancelled` and the iPhone's `folder.wait.slow` and `folder.wait.cancelled` (§3 "Storage location"), and the desktop's
`transcribe.me`, `transcribe.me.skipped` and `transcribe.me.levels.failed` (§8 "Me and others"). **These names are a stable
contract** (§21). The only way to see what happened on a real device is **"Export logs"** in settings (a file ring buffer),
and nothing leaves beyond that (ADR-022).

### Local webhook receiver

> **Retired (2026-09-24)**: with webhooks removed, the receiver (`scripts/webhook-receiver.mjs` · `.test.mjs`) was deleted too. What follows is a record.

Every acceptance check involving Drive · webhooks is judged with this receiver. It verifies the §4 Standard Webhooks signature by recomputing it the same way as the core `Signer`,
and checks the body against `spec/webhook.payload.schema.json`.

```
cd spec && npm ci          # once, the first time (this receiver uses ajv as is)
node scripts/webhook-receiver.mjs --port 8787 --secret whsec_… [--log ./hooklog] [--fail-first 1]
```

The workflow's `webhook` step `url` is `http://127.0.0.1:8787/hook`, and `secretRef` is the name of the secret holding that value. The app and
the receiver only need **the same `whsec_` string** (pass the app's "Generate a webhook secret" value to `--secret`, or conversely put a value you chose into the app's
secret form). Android devices · emulators use `adb reverse tcp:8787 tcp:8787`; the iOS simulator and desktop apps use
the Mac's `127.0.0.1` directly.

On success it prints one line per delivery.

```
ok id=01J9STEPR0N0123456789ABCDE recordingId=01J9ABCDEF0123456789ABCDEF event=recording.completed drive.fileId=1AbC… attempt=1
```

If `drive.fileId` is `-`, there was no successful `drive.upload` before it (§4). A signature mismatch · timestamp out of range prints 401, a schema
violation prints 400. `--fail-first 1` answers 500 to the first delivery of a given `webhook-id` to create the retry path.
`node --test scripts/webhook-receiver.test.mjs` verifies the receiver itself.

### Acceptance scenarios

| Target | Scenario |
|---|---|
| **Core** | `./gradlew :core:jvmTest` passes; example JSON round trip (parse → serialize) is structurally identical |
| **Android phone** | 1 **Retired (2026-09-24)** ~~New install → two default workflows are created locally, and the one in use on this phone is Memo~~ → New install → the recording processing settings are ready with their defaults (§5 "Fixed processing settings"). 2 One-hour recording (screen off) → stop → enter title → within 30 seconds, 4 parts + meta in Drive `recly/memo/2026-08/{base}/`~~, one webhook received (signature verification passes)~~ (webhook part retired 2026-09-24). 3 Record in airplane mode → turn it off → automatic upload. 4 Force-quit the app during upload → WorkManager finishes it (no duplicate files in Drive). 5 **Retired (2026-09-24)** ~~webhook 500 → retry → success~~. 6 `MISSING_SECRET` on a device without the secret~~, and with `continue` the next step proceeds~~ (user `onError` retired 2026-09-24). 7 Under 30 seconds → `SKIPPED_SHORT`, and the row has no retry or upload button. 8 Rotate during the consent screen (activity re-creation) → authorization completes |
| **Galaxy Watch** | 1 Tap the tile → recording starts immediately, the watch face chip shows, and it continues after the app is closed. 2 Two 20-minute recordings without the phone → connect the phone → both transferred · acked · deleted on the watch · uploaded to Drive from the phone. 3 BT drops during transfer → on reconnect, resumes from the un-acked parts, no duplicates on the phone. 4 **Retired (2026-09-24)** ~~Rename a workflow on the phone → reflected in the watch's choices~~ |
| **macOS** | 1 **"One notice on joining Zoom"** → click → three-track recording → stop → mic/sys/mix + meta in Drive~~, webhook~~ (retired 2026-09-24). 2 Clap offset < 20 ms after a one-hour meeting. 3 **Retired (2026-09-24)** ~~A workflow made on the phone appears in the Mac editor and merges with two-way edits without conflicts~~. 4 Install the DMG on a new Mac → passes Gatekeeper → two permission prompts (microphone → system audio) |
| **iPhone + Apple Watch** | 1 Action button → record → locked for 3 hours → stop → go to the home screen → upload completes while locked (background URLSession). 2 Watch 20-minute recordings × 2 → iPhone receives automatically · acks · runs. |
| **Windows** | **1 "Join Teams → notice"** → record → Drive~~ + webhook~~ (retired 2026-09-24). 2 No SmartScreen warning when installing the MSI. |
| **Transcription** | 1 On the phone, with ~~the "Minutes" workflow~~ the external API transcription settings, record 3 minutes or more (2 parts or more) → choose the head count → parts · meta · `*.transcript.json/.txt` appear in the Drive folder and the transcript by speaker shows on the detail screen. The transcript's `start/end` places the second part's span after 900 seconds (remux + offset verification). 2 Process killed right after submission → the next `runDueJobs` does not submit again but polls with the same `jobRef` until completion (`attempts` does not go up). 3 No key → `MISSING_SECRET` (immediately), wrong key → `AUTH_REJECTED` + "Check the key". 4 Desktop three tracks → `mix` is chosen as the input and ~~a `transcript` entry in the webhook `files[]`~~ (retired 2026-09-24) `*.transcript.json/.txt` in the Drive folder |

### What has actually been verified so far

**Automated verification (no device)** — all of the suites below being green is the baseline for every change.

| Suite | Cases |
|---|---|
| `:core:jvmTest` | 391 |
| `:android:app:testDebugUnitTest` | 262 |
| `:android:wear:testDebugUnitTest` | 53 |
| `:android:recording:testDebugUnitTest` | 49 |
| `:android:datalayer:testDebugUnitTest` | 23 |
| `:windows:app:test` | 260 |
| `cargo test` (capture-helper) | 32 |
| RecKitTests | 354 |
| ReclyTests (iOS) | 28 |
| ReclyUITests | 7 |

**Real-device acceptance passed**

| Item | What was checked |
|---|---|
| Desktop (JVM app, macOS host) | Real Google account PKCE sign-in → three-track recording (fake helper) → 3 parts + meta in Drive `recly/{yyyy}/{yyyy}-{MM}/{base}/` → one webhook that passed signature · schema verification on the local receiver |
| Android phone (emulator, real account) | Credential Manager ladder sign-in + Drive permission granted → three jobs parked at `NEEDS_AUTH` resumed automatically and finished uploading |
| Schema v2 migration | Installing the new build over a real-device DB with `user_version = 1` upgrades it 1 → 2 without a crash |
| Android `concat` runtime | An instrumented test makes two AAC parts, concatenates them, then decodes — zero duration error, every frame decodes (§8 lossless copy · pts concatenation) |
| Cross-shell wording unification (§7 rules 10 · 11, §9 Screen principles 1) | Actually checked after aligning the four shells' dictionaries into one: the recording screens of the Android emulator and the iPhone simulator show the same node values (`phone` · only the name of the workflow in use · `IDLE`) and the same header meta (`phone · <id8>`), the phone's picker shows only workflow names (`Meeting` selected · `Memo`), and after stopping, the title prompt shows `Recording title` + `Leave it empty to keep the timestamp name` + `People in the room` (Unknown · 2 · 3 · 4 · 5 · 6+). `CrossShellDictionaryTest` locks en · ko, including `People in the room` · `Unknown` · `6+`, which were missing from the RecMac catalog (spots where English leaked into the Korean UI) |
| Android · Windows local transcription engine (2026-09-26) | Ran the opt-in smoke test (`LocalSpeechSmokeTest`, one per shell) on the Windows shell JVM on a macOS host and on an Android emulator (arm64, 8 GB memory): range download and hash check of the roughly 1 GB model (JVM 108 seconds, emulator 164 seconds) → a 17.9-second Korean TTS clip transcribed into 3 speech segments (JVM 3.7 seconds, emulator 5.1 seconds, including model load) → resume after the first segment → cancel at the first checkpoint. On the emulator's settings screen, one file deleted and then Download model → only that file is downloaded again and the model is ready |
| Workflow export/import — **Retired (2026-09-24)** | Importing `recly-workflows.json` exported from settings on another device → the list is replaced, and this device's defaults · secret values stay as they were (not in the file). Importing an old-schema file → migrated and saved |

**Pending — all of it waits on hardware · accounts, not on a code problem**

| Item | Why |
|---|---|
| Galaxy Watch 3-hour background recording, measured `sendFile` of 30 MB | No real Galaxy Watch. Checked only with the emulator and fakes |
| Apple Watch background recording of 2–3 hours, `transferFile` 50 MB · ack reliability, the iPhone app launched in the background by the watch's wake and taking the transfers in that launch (issue #21) | No real Apple Watch |
| The real macOS tap permission prompt, capture from the three apps Zoom/Meet/Teams, clap offset | Needs a human's clicks (automation is blocked). The design · path and the drift *estimator* were verified with a synthetic harness |
| Real capture (loopback, `IAudioSessionManager2` detection), MSI · SmartScreen, clearing Credential Manager, a real `/revoke` call, system high-contrast detection | **No Windows PC.** CI (`windows-latest`) stands in for compile · unit tests, the release-tag CI (`windows-release.yml`) for MSI creation, and running the package on a macOS host for the UI |
| Reproducing `NEEDS_SPACE` on a device | Could not create a truly full Google Drive. The core is checked with a fake Transport (`DriveQuotaTest`), the shells only for the banner · badge with unit tests and a dev flag |
| Actually running disconnect | Tapping it removes that account's grant **on every device** (revoke is per Cloud project), which blocks all remaining real-device sign-in checks. The dialog, the warning wording and "confirm disabled while recording" were seen in the UI; the revoke → `core.disconnect` path only with core · shell unit tests |
| Real-device heat · battery · long recordings (30–120 minutes) · accuracy of Android · Windows local transcription, the real-device flow from recording to publishing | No test Android phone or Windows PC. Emulator and macOS host speed is not real-device performance, and the smoke clip is synthetic speech |
| M7 real-key acceptance (transcription scenarios 1 · 2 · 4) | Needs real STT keys. Checked with a fake key up to `AUTH_REJECTED` → "Check the key" → entering the editor |
| iPhone · macOS real-device sign-in | This document has no record of it being checked. Store listing · signing are resolved (released on the App Store · Google Play on 2026-10-01, TestFlight skipped) |
| Local folder storage on real devices (§3 "Storage location") | No Windows PC or test Android phone. Checked with core · shell unit tests, the `rec36` emulator's real external-storage provider, a macOS build and the iOS simulator. A real Windows path · `JFileChooser` · Controlled Folder Access · removed drive, a system-revoked Android grant, the Mac picker over the menu-bar popover, and on a real iPhone writing while locked · a folder in iCloud Drive or another app's provider · Obsidian reading it remain |
| Real-device sync of iCloud storage (§3 "Storage location") | No iCloud container registration · App ID capability · Mac Developer ID profile yet (human work). Only upload waiting · completion · out of space · listing · titles were checked, with core JVM tests and RecKit unit tests. Uploading on an iPhone · Mac with the same Apple ID → listing on the other device → renaming → deleting must be checked on real devices |
| Desktop updates on real installs (§12 "Updates", §14 "Updates", 2026-11-05) | No release carries `update.json` yet, so no installed app has updated from the published feed. On the Mac, the swap was run against the published 0.3.2 DMG — downloaded from GitHub, size and SHA-256 checked, Developer ID requirement satisfied, swapped into a copy outside `/Applications` — and the relaunch with a stand-in app. On Windows, the download checks and the PowerShell · `msiexec` command are unit-tested only: **no Windows PC** |

---

## 21. Conventions (formerly docs/21)

These are things that audits · cleanups **looked at and decided to keep**. Only the reasons are written down, briefly, so that the next audit does not
bring up and argue the same thing again. To reverse a decision, add a reason here or delete the entry.

### 1. Log event names are a stable contract — never rename them

Event names such as `rec.start` · `rec.part` · `rec.stop` · `rec.finalize` · `xfer.*` · `job.step.start/ok/fail` · `sync.*`
are a contract under which the four shells use **the same names** (§20), and measurement records and acceptance scenarios hang on these strings. Being
visible only in code is no reason to polish them to match the product name or current class names — they are not shown to users, so leaving them
as they are is the contract. `CoreMessage` codes are the same: the stored `last_error` and the shells' rendering use the code strings as is.

### 2. `WorkflowSync.reconcile` is dense but is not to be split up

The rules only read when local · remote · deletion watermark · `dirty` are **seen together on one screen**. Splitting it into helpers would make each piece
shorter, but following the whole sync rule would mean jumping between files; the body of this function is the rule itself.

### 3. The remaining length of `ShellModel` and `MenuModel` stays

Windows `ui/ShellModel.kt` and Mac `MenuModel.swift` are long, but **the logic worth extracting has already been moved out** —
`DisconnectGuard`/`Phase`/`Gate`, `StatusLine`, `runTracked`/`persistFlushed`, `DisconnectFlow`,
`WorkflowInspector`, `RecordingDialogs`, `RecorderStatusLine`. What remains is state fields and thin delegation to the shared implementations, so
a split that cuts more lines would only create churn without moving any contract.

### 4. Test doubles live once, in the shared test-support location

Drift starts the moment the same fake is written a second time inside a test file (copies that differ only in failure variants, different device
identifiers). When a second user appears, move it up to that module's shared test-support location, and build special behavior as **a delegate
wrapping the shared double**, not as a copy. Current locations: core `core/src/jvmTest/.../testing/` (`TestSupport`, `FakeDrive`),
Windows `windows/app/src/test/.../Fakes.kt`, and on Android a shared test file per module.

### 5. Three step→label maps are intentional

> **2026-09-24**: once the workflow editor (`WorkflowEditorScreen` · `StepEdit`) is removed, the editor-side maps among the subjects of this decision
> go away. The same principle (different wording, different maps) applies to the maps that remain.

Android `WorkflowsViewModel` has separate `Step`→label and `StepEdit`→label maps, and `WorkflowEditorScreen` has one more, `StepKind`→label.
**This is because the wording differs** — the list uses short names (`Drive`), and the editor and the add-step dialog use names that describe the action
(`Drive upload`). Merging them into one would break the wording on two of the three screens. What should be merged is not the maps, only cases that
write the same wording twice.

### 6. The codebase language is English

Identifiers, comments, doc comments, commit messages, log event names and messages, test names and module READMEs are written in English. **User-facing
strings are localized through resources** (§7) and not hardcoded in code. The documents in `docs/`, including this one, are
English.

---

## Open decisions

These are what remain for people, not code, to decide.

| Item | Status |
|---|---|
| **Trademark** | At the US USPTO, the identical word mark **RECLY** is registered and live in Class 9 (mobile apps) (Reg. 7739986, 2025-03-25), and there is no identical mark in Korea. Launching · filing in the US is risky. Options: launch in Korea first (excluding the US) / a US trademark attorney's opinion / rename (display name only). Keep the name if the release scope is Korea; renaming is recommended if it is global |
| **License · publication** | **Decided (2026-09-04)**: `AGPL-3.0-or-later` (`LICENSE` verbatim) + two §7 additional permissions (app store distribution, 7(e) trademark not granted — `LICENSE-EXCEPTIONS.md`) + `TRADEMARK.md`. **No CLA** — contributions are accepted under the same terms (including the additional permissions) (`CONTRIBUTING.md`). The name **stays Recly** even for a global release (the US RECLY trademark risk is accepted). The repository was made public on 2026-09-05, and the store launch was 2026-10-01 — App Store (iPhone · Apple Watch) and Google Play (Android phone · Wear OS). macOS · Windows are distributed directly through GitHub Releases |
| **Pricing · billing** | The §16 proposal (free app + user keys, paid convenience tier later) is **awaiting a decision**. Once decided, it moves up into the §0 rules. To decide along with it: keep a paid convenience tier open as a possibility, or nail down "there will never be a server" as a product promise / confirm the cost of Windows code signing and take it on or not |
| **Legal review of jurisdiction consent wording** | The jurisdiction table in §12 is a web summary, not legal advice. Before store submission, check at least the Korea · US (whether the state list is current) · EU entries, or keep the notice only at the level of "check your jurisdiction yourself" |
| **Privacy policy publication** | All implementation prerequisites are met. What remains: ① finalizing the per-provider retention policy URLs in the §15 §3 table (until they are final, the app notice carries no link either), ② a public contact email, ③ the legal review above. All three are human work |
| **Watch slice size criterion** | The original criterion was "watchOS slice < 20 MB", but after applying SKIE the pre-strip static slice is 20.1–21.8 MB, over that line. The actual app after linking · stripping is 13 MB, so there is room within the 75 MB budget. A decision is needed: rewrite the criterion as "linked watch app size", or shrink the watch source set to bring the slice back |
| **iCloud real-device acceptance** | From 0.1.2 (build 32, 2026-10-02) the builds ship with iCloud on (§3 "Storage location"; the container · App ID · Mac Developer ID profile · `Local.xcconfig` are in place). What remains is checking upload · completion · other-device listing · playback · deletion on a real iPhone · Mac with the same Apple ID, and fixing the statement in the App Store submission documents (`app-review.md` · `app-store-metadata.en.txt` · `app-store-copy.md`) that only Drive is used |
| **macOS echo (AEC)** | **Decided (2026-10-07)**: voice processing turns on automatically with the built-in speakers, with no setting and no warning (§12 "Echo"). What remains is listening to a real meeting |
