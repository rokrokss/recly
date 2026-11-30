package app.recly.android.ui

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.collectAsState
import androidx.compose.runtime.getValue
import androidx.compose.runtime.produceState
import androidx.compose.runtime.remember
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.text.style.TextDirection
import app.recly.android.R
import app.recly.android.core.CoreModule
import app.recly.android.core.coreMessage
import app.recly.android.ui.component.BlueprintButton
import app.recly.android.ui.component.BlueprintDialog
import app.recly.android.ui.component.BlueprintDialogText
import app.recly.android.ui.component.BlueprintDropdown
import app.recly.android.ui.component.ButtonTone
import app.recly.android.ui.component.HairLine
import app.recly.android.ui.component.ProcessingButton
import app.recly.android.ui.component.SectionFootnote
import app.recly.android.ui.component.SectionHeader
import app.recly.android.ui.component.TableRow
import app.recly.android.ui.component.TextLink
import app.recly.android.ui.theme.MinTouch
import app.recly.android.ui.theme.Space
import app.recly.android.ui.theme.blueprint
import app.recly.android.ui.theme.mono
import recly.core.chatgpt.ChatGptConnection

/**
 * docs/09 "AI view" · docs/15 §10: the user's own ChatGPT plan — the Drive account's rows in shape. The provider
 * alone: its sign-in and its model, so another AI provider can take its place; what the notes are asked for is
 * Settings → Notes ([NotesSection]). Not drawn at all where ChatGPT is not offered.
 */
@Composable
fun ChatGptSection() {
    val palette = blueprint
    val context = LocalContext.current
    val signIn = remember { ChatGptSignIn.get(context) }
    val ui by signIn.state.collectAsState()
    val connection by produceState<ChatGptConnection>(ChatGptConnection.Unavailable) {
        CoreModule.get(context).core.chatGpt.observe().collect { value = it }
    }
    LaunchedEffect(Unit) { signIn.refresh() }
    // docs/08 "Organizing": the question first, then — still signed in — the welcome.
    if (ui.notesConsent) NotesConsentDialog(onContinue = signIn::agreeToNotes, onLater = signIn::notesLater)
    else if (ui.welcome) WelcomeDialog(onManageUsage = { signIn.dismissWelcome(); context.openUrl(CHATGPT_USAGE_URL) }, onDone = signIn::dismissWelcome)
    val current = connection
    if (current is ChatGptConnection.Unavailable) return

    SectionHeader(stringResource(R.string.chatgpt_title), Modifier.padding(horizontal = Space.m))
    HairLine()
    // The same accent outline as Connect Drive: the way in, whether it is the first time or again.
    val continueButton: @Composable () -> Unit = {
        ProcessingButton(stringResource(R.string.chatgpt_continue), state = ui.action, onClick = { signIn.signIn { context.openSignIn(it) } },
            tone = ButtonTone.ACCENT, enabled = !ui.signingIn, modifier = Modifier.testTag("chatgpt-continue"))
    }
    when (current) {
        is ChatGptConnection.SignedIn -> {
            // Manage usage is a page at OpenAI, so a link under the plan line rather than a button of its own row (docs/09, 2026-10-09).
            TableRow(current.account, subtitle = stringResource(R.string.chatgpt_using_plan), modifier = Modifier.testTag("chatgpt-account"), trailing = {
                BlueprintButton(stringResource(R.string.chatgpt_sign_out), signIn::signOut, tone = ButtonTone.QUIET, modifier = Modifier.testTag("chatgpt-sign-out"))
            }, under = {
                TextLink(stringResource(R.string.chatgpt_manage_usage), { context.openUrl(CHATGPT_USAGE_URL) }, Modifier.testTag("chatgpt-usage"),
                    style = MaterialTheme.typography.bodySmall)
            })
            // Offline, the plan's list is not known; nothing to choose from then.
            if (current.models.isNotEmpty()) {
                TableRow(stringResource(R.string.chatgpt_model), trailing = {
                    BlueprintDropdown(
                        label = stringResource(R.string.chatgpt_model),
                        options = current.models,
                        selected = current.models.firstOrNull { it.id == current.model } ?: current.models.first(),
                        onSelect = { signIn.selectModel(it.id) },
                        modifier = Modifier.testTag("chatgpt-model"),
                        // OpenAI's own names for its models, as it lists them: never translated.
                        title = { it.label },
                    )
                })
            }
        }

        is ChatGptConnection.Expired -> TableRow(current.account, subtitle = stringResource(R.string.chatgpt_expired),
            subtitleColor = palette.warningInk, trailing = continueButton)

        else -> TableRow(stringResource(R.string.chatgpt_use_plan), subtitle = stringResource(R.string.chatgpt_use_plan_note), trailing = continueButton)
    }
    // Not a failure: this device is signed out either way, and the sentence says where the rest is done. Directly under
    // the account rows it is about (D20).
    if (ui.revokeUnconfirmed) SectionFootnote(stringResource(R.string.chatgpt_revoke_unconfirmed))
    // While the browser has the sign-in: what to do there, and the way out of it here.
    if (ui.signingIn) {
        Row(
            Modifier.fillMaxWidth().padding(horizontal = Space.m, vertical = Space.s),
            horizontalArrangement = Arrangement.spacedBy(Space.sm),
            verticalAlignment = Alignment.CenterVertically,
        ) {
            Text(stringResource(R.string.chatgpt_finish_in_browser), Modifier.weight(1f), style = MaterialTheme.typography.bodySmall, color = palette.textMuted)
            BlueprintButton(stringResource(R.string.action_cancel), signIn::cancel, tone = ButtonTone.QUIET, minWidth = MinTouch,
                modifier = Modifier.testTag("chatgpt-cancel"))
        }
    }
    ui.failure?.let { reason ->
        // A failure in the failure colour; under it what OpenAI or the core said, as it came.
        Column(Modifier.fillMaxWidth().padding(horizontal = Space.m, vertical = Space.s), verticalArrangement = Arrangement.spacedBy(Space.xxs)) {
            Text(stringResource(R.string.chatgpt_sign_in_failed), style = MaterialTheme.typography.bodySmall, color = palette.danger)
            val spoken = spokenReason(reason)
            if (spoken != null) {
                Text(coreMessage(spoken).text(), style = MaterialTheme.typography.bodySmall, color = palette.textMuted)
            } else {
                reasonDetail(reason)?.let { Text(it, style = mono.small.copy(textDirection = TextDirection.Ltr), color = palette.textMuted) }
            }
        }
    }
    SectionFootnote(stringResource(R.string.chatgpt_footnote))
}

/**
 * docs/08 "Organizing": the express consent OpenAI's terms ask for before the plan is used in the background — after a
 * sign-in, and at a recording start from the record screen while the core says it is still to ask. Continue agrees;
 * Not now, back or a tap outside it answers nothing, and the next start asks again.
 */
@Composable
internal fun NotesConsentDialog(onContinue: () -> Unit, onLater: () -> Unit) {
    BlueprintDialog(
        title = stringResource(R.string.notes_consent_title),
        onDismissRequest = onLater,
        actions = {
            BlueprintButton(stringResource(R.string.action_not_now), onLater, tone = ButtonTone.QUIET,
                modifier = Modifier.testTag("notes-consent-later"))
            BlueprintButton(stringResource(R.string.notes_consent_continue), onContinue, tone = ButtonTone.PRIMARY,
                modifier = Modifier.testTag("notes-consent-continue"))
        },
    ) { BlueprintDialogText(stringResource(R.string.notes_consent_body)) }
}

/** docs/09 "AI view": once, after the first sign-in on this device. */
@Composable
private fun WelcomeDialog(onManageUsage: () -> Unit, onDone: () -> Unit) {
    BlueprintDialog(
        title = stringResource(R.string.chatgpt_welcome_title),
        onDismissRequest = onDone,
        actions = {
            BlueprintButton(stringResource(R.string.chatgpt_manage_usage), onManageUsage, tone = ButtonTone.QUIET)
            BlueprintButton(stringResource(R.string.chatgpt_got_it), onDone, tone = ButtonTone.PRIMARY, modifier = Modifier.testTag("chatgpt-got-it"))
        },
    ) { BlueprintDialogText(stringResource(R.string.chatgpt_welcome_body)) }
}
