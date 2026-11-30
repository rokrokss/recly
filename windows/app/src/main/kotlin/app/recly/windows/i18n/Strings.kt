package app.recly.windows.i18n

import java.util.Locale
import java.util.Properties

/**
 * Every sentence this app says to a person (docs/07 rule 4). The enum *is* the key list, so a
 * string that is not in the table does not compile into existence: [key] is the name lowercased
 * with dots for underscores, which is what `resources/i18n/strings_*.properties` holds.
 *
 * **Why `.properties` and not Compose Multiplatform resources** (docs/07, Windows row): a tray app
 * says most of what it says from outside a composition — `TrayIcon.displayMessage`, the loopback
 * sign-in page Ktor serves, `Recents.stateLabel` — and the generated
 * CMP accessors are `@Composable` or `suspend`. A plain table is readable from any thread at any
 * time, which is the only shape that fits, and it costs no plugin and no generated code.
 */
enum class Str {
    PROCESSING_LANGUAGE_AUTO,
    PROCESSING_LANGUAGE_MIXED,
    PROCESSING_LANGUAGE_UNSUPPORTED,

    CORE_LOCAL_TRANSCRIPTION_UNAVAILABLE,
    CORE_LOCAL_MODEL_REQUIRED,
    CORE_LOCAL_DIARIZATION_UNAVAILABLE,
    PROCESSING_TITLE,
    PROCESSING_LOCAL,
    PROCESSING_EXTERNAL,
    PROCESSING_OFF,
    PROCESSING_STORAGE,
    PROCESSING_TRANSCRIPTION,
    PROCESSING_PREPARE,
    PROCESSING_MODEL_DOWNLOAD,
    PROCESSING_SPEECH_MODEL,
    PROCESSING_EXPORT,
    PROCESSING_IMPORT,
    PROCESSING_SETTINGS_FILE,
    PROCESSING_IMPORT_BODY,
    PROCESSING_UNREADABLE,

    DRIVE_PENDING,
    DRIVE_CONNECT,
    DRIVE_CONNECT_FAILED,
    DRIVE_DISCONNECT,
    DRIVE_DISCONNECTING,
    DRIVE_ATTENTION,
    DRIVE_OPTIONAL,
    CLOSE,
    TRANSCRIPT_SEARCH,
    TRANSCRIPT_COPY,
    TRANSCRIPT_COPIED,
    TRANSCRIPT_NO_MATCHES,
    TRANSCRIPT_CLEAR_SEARCH,
    TRANSCRIPT_SEEK,

    DELETE_KEY_TITLE,
    DETAIL_NOT_REQUESTED,
    DETAIL_PENDING,
    DETAIL_FAILED,
    DETAIL_PARKED,
    DETAIL_UNAVAILABLE,
    DETAIL_TRANSCRIPT_EMPTY,
    PLAYER_ERROR,
    PLAYER_BUFFERING,
    LIST_LOADING,
    LIST_WAITING,
    LIST_FAILED,

    STATUS_OPENING,
    STATUS_CORE_ERROR,
    STATUS_WAITING,
    STATUS_RECORDING,
    STATUS_SAVING,
    STATUS_DEFERRED,
    STATUS_NAMING,
    STATUS_MIC_DENIED,
    /** docs/03 "Free storage on the device": a start refused under 200 MB free. */
    STATUS_STORAGE_LOW,
    STATUS_SIGN_IN_NEEDED,
    STATUS_SIGNING_IN,
    STATUS_NO_CLIENT,
    RECORDING_FAILED,
    RECORDING_TITLE_TOO_LATE,
    ENQUEUE_SKIPPED_SHORT,
    ENQUEUE_NO_WORKFLOW,
    ENQUEUE_PARTS_PURGED,
    ENQUEUE_ALREADY_DONE,
    ENQUEUE_FAILED,

    TRAY_TOOLTIP,
    TRAY_SIGN_IN,
    TRAY_STOP,
    TRAY_START_DETECTED,
    TRAY_START,
    /** docs/12 "Menu bar" (2026-11-04): the microphone and the output a start would capture, named before it. */
    TRAY_MICROPHONE,
    TRAY_SYSTEM_AUDIO,
    TRAY_OPEN,
    TRAY_SETTINGS,
    TRAY_QUIT,
    /** docs/12: a quit under a running capture finalizes it first, and the label says so. */
    TRAY_QUIT_SAVING,

    // The tray popup (docs/09 screen principle 6): the record control, a ledger, a footer.
    /** ADR-016: nothing is chosen on this PC yet, so a start would run nothing. */
    LEDGER_TIME,
    LEDGER_TITLE,
    LEDGER_LENGTH,
    LEDGER_ANNOUNCE,
    LEDGER_EMPTY,
    LEDGER_EMPTY_HINT,
    RECENT_OPEN_DRIVE,
    RECENT_RETRY,
    RECENT_RETRY_UNAVAILABLE,

    WINDOW_SETTINGS,
    RECORDING_TITLE,
    RECORDING_DISCARD_FAILED,
    // docs/03: the stop dialog also asks how many people were in the room, as the phones do.
    RECORDING_PARTICIPANTS,
    PARTICIPANTS_UNKNOWN,
    PARTICIPANTS_MANY,
    SAVE,
    SKIP,
    CANCEL,
    DELETE,
    ACTION_PROCESSING,
    ACTION_DONE,

    CONSENT_QUESTION,
    CONSENT_BODY,
    CONSENT_CONFIRM,
    CONSENT_SUPPRESS,
    CONSENT_LINK,

    SETTINGS_ACCOUNT,
    // docs/03 "Storage location": Google Drive or a folder the user picked on this PC, and that folder's row.
    SETTINGS_STORAGE,
    STORAGE_LOCAL_FOLDER,
    STORAGE_NO_FOLDER,
    STORAGE_CHOOSE_FOLDER,
    STORAGE_CHANGE_FOLDER,
    STORAGE_FOLDER_UNREACHABLE,
    SETTINGS_SIGNED_IN,
    SETTINGS_SIGNED_OUT,
    SIGN_IN,
    SIGN_OUT,
    SETTINGS_NO_CLIENT,
    SETTINGS_LAUNCH_AT_LOGIN,
    SETTINGS_LAUNCH_UNSUPPORTED,
    SETTINGS_CONSENT_REMINDER,
    SETTINGS_CONSENT_REMINDER_NOTE,
    SETTINGS_RECORDING,
    // docs/14 "Capture": the microphone alone or the whole meeting, in the Mac's own two labels.
    /** docs/14 "Permissions": the Windows page that turns the microphone back on for desktop apps. */
    SETTINGS_OPEN_MICROPHONE,
    SETTINGS_MICROPHONE,
    SETTINGS_OPEN_FOLDER,
    SETTINGS_PRIVACY_POLICY,

    SETTINGS_LANGUAGE,
    SETTINGS_APP_LANGUAGE,
    LANGUAGE_KO,
    LANGUAGE_JA,
    LANGUAGE_ZH_HANS,
    LANGUAGE_ZH_HANT,
    LANGUAGE_ES,
    LANGUAGE_FR,
    LANGUAGE_DE,
    LANGUAGE_PT_BR,
    LANGUAGE_PT_PT,
    LANGUAGE_AR,
    LANGUAGE_HI,
    LANGUAGE_RU,
    LANGUAGE_IT,
    LANGUAGE_PL,
    LANGUAGE_TR,
    LANGUAGE_FIL,
    LANGUAGE_BN,
    LANGUAGE_UR,
    LANGUAGE_SW,
    LANGUAGE_VI,
    LANGUAGE_FA,
    LANGUAGE_TH,

    LANGUAGE_EN,

    // docs/09 screen principle 4: the theme the user chooses, and the honest system block.
    SETTINGS_THEME,
    THEME_SYSTEM,
    THEME_LIGHT,
    THEME_DARK,
    SETTINGS_ABOUT,
    SETTINGS_ABOUT_APP,
    SETTINGS_ABOUT_DEVICE,
    SETTINGS_OPEN_SOURCE,
    SETTINGS_OPEN_SOURCE_VALUE,

    MIC_GUIDANCE,

    NOTIFY_MEETING_TITLE,
    NOTIFY_MEETING_BODY,
    NOTIFY_IDLE_TITLE,
    NOTIFY_IDLE_BODY,
    NOTIFY_REMINDER_TITLE,
    NOTIFY_REMINDER_BODY,
    NOTIFY_WATCHDOG_TITLE,
    NOTIFY_WATCHDOG_BODY,
    NOTIFY_BATTERY_STOP,
    NOTIFY_STORAGE_STOP,

    STATE_UPLOADING,
    STATE_RETRY_WAIT,
    STATE_DONE,
    STATE_FAILED,
    STATE_TOO_SHORT,
    /** docs/10 "Drive out of space": parked because Drive is full, and no retry gets past that. */
    STATE_CONSENT_REQUIRED,
    STATE_NO_SPACE,
    /** docs/03 "Storage location": a wait, not a failure — the local folder cannot be reached. */
    STATE_WAITING_FOLDER,
    /** docs/08 "Polling · status": a provider is transcribing and the only news is how long it has been. */
    STATE_WAITING_TRANSCRIPTION,
    /**
     * docs/03 "Recordings from other devices": the three things that are happening somewhere other than here. Their
     * own keys rather than the local states' ([STATE_UPLOADING]) — the badge is the same word, but
     * the sentence has to say *where*, and the State node reads the key to tell this PC's own upload
     * from another device's ([app.recly.windows.jobs.Recents.uploading]).
     *
     * [STATE_RECEIVING] cannot happen on this shell — a PC has no watch to receive from — but the
     * mapping is one product's, so it is complete here too.
     */
    STATE_RECEIVING,
    STATE_REMOTE_UPLOADING,
    STATE_REMOTE_TRANSCRIBING,
    /**
     * A recording nobody named: docs/07 rule 11 keeps the shells literally the same, and the Mac says
     * `Untitled` for a recording (`Recents.titleLabel`).
     */
    UNTITLED,

    // docs/08 "Result files" · "Errors": the transcripts and notes window.
    WINDOW_RECORDINGS,
    DETAIL_PICK,
    DETAIL_LOADING,
    DETAIL_EMPTY,
    /** docs/03: the name of a recording, changed from the one screen that shows the recording. */
    DETAIL_RENAME,
    REASON_CHECK_KEY,

    // docs/08 "Result files": the recording itself, under the transcript's header. One button and the
    // recording's own clock; docs/03 ADR-017 is what the other three lines are about.
    PLAYER_PLAY,
    PLAYER_PAUSE,
    PLAYER_NO_AUDIO,
    PLAYER_FETCHING,
    PLAYER_FETCH_FAILED,
    PLAYER_FOLDER_FETCHING,
    PLAYER_FOLDER_FETCH_FAILED,
    /** docs/03: a delete refused because the speaker would not let go of the part it was reading. */
    PLAYER_STOP_FAILED,
    /** docs/09 Accessibility: what the waveform row is, for a reader that cannot see the shape. */
    PLAYER_POSITION,

    SECRET_NAME_INVALID,
    SECRET_VALUE_REQUIRED,

    FIELD_MIN_DURATION,

    // docs/08: the transcription settings.
    FIELD_PROVIDER,
    FIELD_API_KEY,
    FIELD_INVOKE_URL,
    FIELD_LANGUAGE,

    AUTH_PAGE_OK,
    AUTH_PAGE_DECLINED,
    AUTH_PAGE_DONE,
    AUTH_NO_REFRESH_TOKEN,
    AUTH_STATE_MISMATCH,
    AUTH_NO_CODE,

    // docs/03 "Deleting in the app": one recording, and Drive is a separate answer whose default is
    // "leave it" — the irreversible half is never the default one.
    DELETE_TITLE,
    DELETE_LOCAL_ONLY,
    DELETE_WITH_DRIVE,
    /**
     * A recording another device uploaded has nothing on this PC to keep, so there is no choice to
     * offer — the deletion is the Drive folder, and every device loses it.
     */
    DELETE_REMOTE_BODY,
    DELETE_UNUPLOADED,
    DELETE_BUSY,
    DELETE_DRIVE_FAILED,
    /** The same three lines for a recording in the local folder (docs/03 "Storage location"). */
    DELETE_WITH_FOLDER,
    DELETE_FOLDER_UNUPLOADED,
    DELETE_FOLDER_FAILED,

    // docs/03 "Sign out vs Disconnect" · docs/06: signing out is this PC, disconnecting is the grant.
    SETTINGS_DISCONNECT,
    DISCONNECT_TITLE,
    DISCONNECT_OTHER_DEVICES,
    DISCONNECT_PERMISSIONS,
    DISCONNECT_REVOKE_FAILED,
    DISCONNECT_DONE,
    DISCONNECT_DELETED,
    DISCONNECT_BUSY,
    DISCONNECT_STOP_RECORDING,
    DISCONNECT_PENDING_SIGN_IN,
    DISCONNECT_IN_PROGRESS,
    DISCONNECT_CLEANUP_FAILED,
    DISCONNECT_STILL_LISTED,
    DISCONNECT_REMOVED,
    DISCONNECT_SAVE_FAILED,

    // docs/10 "Failures the user can fix, and their notices": the seven reasons a person has to do something
    // about, folded one balloon and one banner line per reason.
    JOBS_OPEN_STORAGE,
    ALERT_NEEDS_AUTH,
    ALERT_NEEDS_SPACE,
    ALERT_MISSING_SECRET,
    ALERT_AUTH_REJECTED,
    ALERT_QUOTA,
    ALERT_UPLOADS_WAITING,
    ALERT_WAITING,

    // docs/15 §3: what leaves this PC when the step runs, and whose policy decides the rest.
    PROVIDER_DISCLOSURE_TRANSCRIBE,

    CORE_PROVIDER_REGION_RESTRICTED,
    CORE_PROVIDER_NOT_OFFERED,
    CORE_STOREFRONT_UNAVAILABLE,
    CORE_TRANSFER_CONSENT_REQUIRED,
    CORE_NEEDS_AUTH,
    CORE_DRIVE_REAUTH,
    CORE_DRIVE_CONSENT_REQUIRED,
    CORE_DRIVE_STORAGE_FULL,
    CORE_ICLOUD_UNAVAILABLE,
    CORE_ICLOUD_STORAGE_FULL,
    CORE_ICLOUD_UPLOADING,
    CORE_FOLDER_UNAVAILABLE,
    CORE_SIGN_IN_CANCELLED,
    CORE_MISSING_SECRET,
    CORE_FOLDER_TEMPLATE,
    CORE_RETRY_BUDGET_SPENT,
    CORE_NO_RUNNER,
    CORE_STEP_MISSING,
    CORE_UNSUPPORTED_STEP,
    CORE_STEP_FAILED,

    // docs/08 "Errors": the transcribe table, in the words of someone who has to decide what to do
    // next. The provider's own line rides along as the code's detail.
    CORE_AUTH_REJECTED,
    CORE_QUOTA,
    CORE_PROVIDER_ERROR,
    CORE_UNSUPPORTED_AUDIO,
    CORE_NO_INPUT_TRACK,
    CORE_RESULT_TIMEOUT,

    PROCESSING_MODEL,
    PROCESSING_SAVE_KEY,
    PROCESSING_KEY_REPLACE,
    PROCESSING_OTHER_KEYS,
    PROCESSING_KEY_CLIENT_PAIR,
    PROCESSING_KEY_ON_DEVICE,
    PROCESSING_KEY_NOT_ON_DEVICE,
    PROCESSING_LOCAL_RUNNING,
    PROCESSING_LOCAL_PENDING,

    // The on-device speech model: a recording waiting for it, the first-run card, and the download.
    STATE_NEEDS_MODEL,
    PROCESSING_MODEL_CARD_TITLE,
    PROCESSING_MODEL_CARD_BODY,
    PROCESSING_MODEL_NOT_NOW,
    PROCESSING_MODEL_DOWNLOADING,
    PROCESSING_MODEL_BYTES,
    PROCESSING_MODEL_RESUME,
    PROCESSING_METERED_TITLE,
    PROCESSING_MODEL_SIZE,
    PROCESSING_DOWNLOAD,
    PROCESSING_MODEL_CANCEL,

    /** The detail's waveform row while its parts are decoded into a shape — what a reader hears. */
    PLAYER_WAVEFORM_LOADING,

    // docs/03 "Naming rules": an import that left nothing behind, and why.
    CORE_IMPORT_UNSUPPORTED,
    CORE_IMPORT_UNREADABLE,

    // Competitive features (2026-10-07): the detail's menus, exports, editing, search,
    // import, playback speed, vocabulary and on-device speakers.
    DETAIL_MORE,
    DETAIL_EDIT,
    DETAIL_RETRANSCRIBE,
    DETAIL_NO_TRANSCRIPT,
    DETAIL_TRANSCRIBING,
    DETAIL_TRANSCRIPTION_OFF,
    DETAIL_NOT_UPLOADED,
    EXPORT,
    EXPORT_TRANSCRIPT,
    EXPORT_TRANSCRIPT_FORMAT,
    EXPORT_NOTES,
    EXPORT_NOTES_FORMAT,
    EXPORT_SUBTITLES,
    EXPORT_SUBTITLES_FORMAT,
    EXPORT_WEB_SUBTITLES,
    EXPORT_WEB_SUBTITLES_FORMAT,
    EXPORT_AUDIO,
    EXPORT_AUDIO_FORMAT,
    EXPORT_PREPARING,
    TRANSCRIPT_BACK_TO_PLAYBACK,
    TRANSCRIPT_TRANSCRIBING_AGAIN,
    SPEAKER_RENAME,
    SPEAKER_CHANGE,
    SPEAKER_NEW,
    SPEAKER_NAME,
    SPEAKER_NAME_PLACEHOLDER,
    SPEAKER_ADD,
    EDIT_DONE,
    EDIT_SAVING,
    EDIT_DISCARD_TITLE,
    EDIT_DISCARD_BODY,
    EDIT_KEEP,
    EDIT_DISCARD,
    EDIT_NOTE_DRIVE,
    EDIT_NOTE,
    SEARCH_PLACEHOLDER,
    SEARCH_EMPTY,
    SEARCH_EMPTY_HINT,
    FIND_PREVIOUS,
    FIND_NEXT,
    FIND_POSITION,
    FIND_CLOSE,
    IMPORT_AUDIO,
    STATE_IMPORTING,
    IMPORT_FAILED,
    RETRANSCRIBE_TITLE,
    RETRANSCRIBE_BODY,
    RETRANSCRIBE_EDITS,
    RETRANSCRIBE_LOCAL,
    RETRANSCRIBE_CONFIRM,
    PLAYER_SPEED,
    PLAYER_SKIP_SILENCE,
    PLAYER_SPEED_VALUE,
    PLAYER_SPEED_VALUE_SKIP,
    VOCABULARY,
    VOCABULARY_PLACEHOLDER,
    VOCABULARY_ADD,
    VOCABULARY_REMOVE,
    VOCABULARY_LIMIT,
    VOCABULARY_EXTERNAL,
    VOCABULARY_LOCAL,
    VOCABULARY_UNSUPPORTED,
    VOCABULARY_LOCAL_UNSUPPORTED,
    PROCESSING_SPEAKER_MODEL,
    PROCESSING_LOCAL_SPEAKERS,

    // The UX decisions of 2026-10-08: the badges and the State node say words, not codes.
    BADGE_RETRY,
    BADGE_RECEIVING,
    BADGE_TRANSCRIBING,
    BADGE_NEEDS_CONSENT,
    BADGE_NEEDS_MODEL,
    BADGE_STORAGE_FULL,
    BADGE_WAITING_FOLDER,
    BADGE_FILLING,
    BADGE_ORGANIZING,
    BADGE_UNKNOWN,
    /** docs/03 "Titles": the naming sheet's second button, which deletes the take that just ended. */
    RECORDING_DISCARD,
    /** The detail of a recording whose upload waits for the Drive connection (2026-10-08). */
    DETAIL_WAITING_DRIVE,
    /** docs/05 "Fixed processing settings": the Drive folder template as two choices (2026-10-08). */
    PROCESSING_FOLDER_MONTHLY,
    PROCESSING_FOLDER_SINGLE,
    /** Why Rename, Transcribe again and the audio export wait while the take is still being written. */
    DETAIL_STILL_RECORDING,

    CORE_STALE,

    // docs/15 §10 "Sign in with ChatGPT" and docs/08 "AI requests".
    CHATGPT_TITLE,
    CHATGPT_USE_PLAN,
    CHATGPT_USE_PLAN_NOTE,
    CHATGPT_CONTINUE,
    CHATGPT_USING_PLAN,
    CHATGPT_SIGN_OUT,
    CHATGPT_MODEL,
    CHATGPT_MANAGE_USAGE,
    CHATGPT_EXPIRED,
    CHATGPT_FINISH_IN_BROWSER,
    CHATGPT_SIGN_IN_FAILED,
    CHATGPT_REVOKE_UNCONFIRMED,
    CHATGPT_FOOTNOTE,
    CHATGPT_WELCOME_TITLE,
    CHATGPT_WELCOME_BODY,
    CHATGPT_GOT_IT,
    SUMMARY_MODEL,
    CORE_CHATGPT_SIGN_IN_REQUIRED,
    CORE_CHATGPT_USAGE_LIMIT,
    CORE_CHATGPT_PLAN_REQUIRED,
    CHATGPT_PAGE_OK,
    CHATGPT_PAGE_RETURN,
    HELPER_UNAVAILABLE,

    // docs/08 "AI requests" · "Ask" · "Me and others" (round 3).
    SUMMARY_ABOUT,
    SUMMARY_ABOUT_PLACEHOLDER,
    SUMMARY_ABOUT_NOTE,
    SUMMARY_PLAY_FROM,
    ASK_ACTION_ITEMS,
    ASK_OPEN_QUESTIONS,
    ASK_TRANSLATE,
    ASK_MY_SPEAKING,
    ASK_FAILED,
    FILL_RUNNING,
    FILL_TITLE_MENU,
    FILL_NAMES_MENU,
    FILL_HAS_TITLE,
    FILL_NO_UNNAMED,
    FILL_TITLE_RUNNING,
    FILL_NAMES_RUNNING,
    FILL_TITLE_FAILED,
    FILL_NAMES_FAILED,
    FILL_NAMES_NONE,
    SPEAKER_ME,

    // docs/08 "Organizing".
    ORGANIZE_CONSENT_TITLE,
    ORGANIZE_CONSENT_BODY,
    TITLE_AUTO_FILL,
    ORGANIZE_CONSENT_CONTINUE,
    ORGANIZE_CONSENT_LATER,
    NOTES_DECISIONS,
    NOTES_TODOS,
    NOTES_QUESTIONS,

    // docs/08 "Organizing" · docs/09 "AI view": Organize, Edit notes and Settings → Notes (2026-10-28).
    NOTES_TAB,
    NOTES_KEY_POINTS,
    NOTES_ORGANIZE,
    NOTES_ORGANIZE_AGAIN,
    NOTES_ORGANIZING,
    NOTES_FAILED,
    NOTES_NONE,
    NOTES_EDIT,
    NOTES_DISCARD_BODY,
    NOTES_EDIT_DELETES,
    NOTES_EDIT_NOTE_SHARED,
    NOTES_EDIT_NOTE_LOCAL,
    NOTES_INSTRUCTIONS,
    NOTES_INSTRUCTIONS_PLACEHOLDER,
    NOTES_INSTRUCTIONS_NOTE,
    NOTES_SECTIONS,
    NOTES_SECTION_NAME,
    NOTES_SECTION_NAME_PLACEHOLDER,
    NOTES_SECTION_DESCRIPTION,
    NOTES_SECTION_DESCRIPTION_PLACEHOLDER,
    NOTES_SECTION_REMOVE,
    NOTES_SECTION_ADD,
    NOTES_SECTIONS_NOTE,
    NOTES_SECTION_RESTORE,
    NOTES_KEY_POINTS_ABOUT,
    NOTES_DECISIONS_ABOUT,
    NOTES_TODOS_ABOUT,
    NOTES_QUESTIONS_ABOUT,

    // docs/08 "Memo": the user's own memo of a recording — the tray's row while recording, the detail's chip and More item.
    MEMO_TITLE,
    MEMO_PLACEHOLDER,
    MEMO_NOTE,

    // docs/09 "Ask": the composer at the foot of the detail — a question, or a change to the transcript and the summary.
    ASK_PLACEHOLDER,
    ASK_SEND,
    ASK_WORKING,
    ASK_NOTHING,
    ASK_CHANGED,
    ASK_CHANGED_TRANSCRIPT,
    ASK_CHANGED_SUMMARY,
    ASK_UNDO,
    ASK_UNDOING,
    ASK_UNDO_FAILED,

    // docs/08 "Versions" (2026-11-04): More → Version history.
    VERSIONS_TITLE,
    VERSIONS_TRANSCRIBED,
    VERSIONS_EDITED,
    VERSIONS_CORRECTED,
    VERSIONS_RESTORED,
    VERSIONS_RECEIVED,
    VERSIONS_RESTORE,
    VERSIONS_RESTORING,
    VERSIONS_RESTORE_LABEL,
    VERSIONS_NOTE,
    VERSIONS_RESTORE_FAILED,

    // docs/14 "Updates": Settings → Updates and the popup's banner. The Mac says the same words.
    SETTINGS_UPDATES,
    UPDATE_AUTOMATIC,
    UPDATE_AUTOMATIC_NOTE,
    UPDATE_CHECK,
    UPDATE_CHECKING,
    UPDATE_INSTALL,
    UPDATE_INSTALLING,
    UPDATE_CURRENT,
    UPDATE_UP_TO_DATE,
    UPDATE_AVAILABLE,
    UPDATE_WAIT_FOR_RECORDING,
    UPDATE_CHECK_FAILED,
    UPDATE_DOWNLOAD_FAILED,
    UPDATE_SIGNATURE_FAILED,
    UPDATE_INSTALL_FAILED,
    UPDATE_QUESTION,
    UPDATE_QUESTION_NOTE,
    UPDATE_ALLOW,
    UPDATE_DENY,
    ;

    val key: String = name.lowercase(Locale.ROOT).replace('_', '.')
}

/**
 * One language's table. Immutable, so a screen that has one is looking at one language for as long
 * as it holds it — which is what makes a language change a new [Strings] rather than a mutation
 * anything could half-observe.
 */
class Strings internal constructor(
    /** `en` or `ko` — the language actually loaded, never `system`. */
    val language: String,
    values: Map<Str, String>,
) {
    private val locale: Locale = Locale.forLanguageTag(language)

    /** Korean keeps its words whole on a line ([joinKoreanWords]); the other languages are as written. */
    private val values: Map<Str, String> =
        if (language == StringTable.KOREAN) values.mapValues { joinKoreanWords(it.value) } else values

    /** [args] are `String.format` positionals, so `%1$d` gets an `Int` and `%1$s` anything. */
    operator fun get(key: Str, vararg args: Any?): String {
        val pattern = values[key] ?: key.key
        return if (args.isEmpty()) pattern else String.format(locale, pattern, *args)
    }
}

/**
 * Korean breaks between words, never inside one — but Skia, which draws every line of this app, breaks
 * Hangul between any two syllables, so "않았습니다" could end one line with "않" and start the next with
 * "았습니다". A WORD JOINER (U+2060, zero width, no break either side) goes between two neighbouring
 * characters of one word when either is a Hangul syllable, so the only places left to break are the
 * spaces. Applied to this app's own sentences when the table is loaded, before any argument is put
 * in: a title or a transcript the user wrote is never touched.
 */
internal fun joinKoreanWords(text: String): String {
    if (text.none(::isHangul)) return text
    val joined = StringBuilder(text.length * 2)
    text.forEachIndexed { index, char ->
        val previous = text.getOrNull(index - 1)
        if (previous != null && !previous.isWhitespace() && !char.isWhitespace() && (isHangul(previous) || isHangul(char))) {
            joined.append(WORD_JOINER)
        }
        joined.append(char)
    }
    return joined.toString()
}

private fun isHangul(char: Char): Boolean = char in '\uAC00'..'\uD7A3'

/** U+2060: holds its two neighbours on one line, and draws nothing. */
internal const val WORD_JOINER: Char = '\u2060'

/** Where supported language tables are loaded, once each per process. */
object StringTable {

    const val BASE: String = "en"

    const val KOREAN: String = "ko"

    private val tables = mutableMapOf<String, Strings>()

    /** Resolve regional variants; unknown languages use [BASE] (docs/07 rule 1). */
    @Synchronized
    fun of(language: String): Strings {
        val tag = AppLanguage.of(language).tag.ifEmpty { BASE }
        return tables.getOrPut(tag) { Strings(tag, load(tag)) }
    }

    /**
     * Read as UTF-8 rather than left to `Properties.load(InputStream)`, which is ISO-8859-1 — the
     * Korean table is UTF-8 on disk and would otherwise come back as mojibake.
     */
    private fun load(tag: String): Map<Str, String> {
        val path = "/i18n/strings_$tag.properties"
        val properties = Properties()
        val stream = checkNotNull(StringTable::class.java.getResourceAsStream(path)) { "missing $path" }
        stream.reader(Charsets.UTF_8).use { properties.load(it) }
        return Str.entries.mapNotNull { key -> properties.getProperty(key.key)?.let { key to it } }.toMap()
    }
}
