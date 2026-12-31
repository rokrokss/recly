@file:OptIn(ExperimentalTime::class)

package recly.core.drive

import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertNotNull
import kotlin.test.assertTrue
import kotlin.time.Duration.Companion.seconds
import kotlin.time.ExperimentalTime
import kotlinx.coroutines.runBlocking
import recly.core.job.Executor
import recly.core.job.JobStatus
import recly.core.job.JobStore
import recly.core.job.StepStatus
import recly.core.message.CoreMessage
import recly.core.message.CoreMessageRef
import recly.core.model.Step
import recly.core.recording.MetaWriter
import recly.core.storage.StorageKind
import recly.core.testing.START
import recly.core.testing.testWorkflow

/**
 * docs/03 "Storage location", end to end: a job bound for iCloud runs with no Google account at all, waits
 * — spending no attempt — while the system uploads, and is done once iCloud holds the recording.
 */
class ICloudJobTest {
    @Test
    fun `an iCloud job needs no Drive, waits for the system's upload, then is done`() = runBlocking<Unit> {
        val h = DriveHarness(
            partCount = 2,
            partBytes = DriveHarness.SMALL_BYTES,
            tokens = ScriptedTokenProvider(),
            icloud = true,
        )
        h.register()
        val store = JobStore(h.db, h.deps)
        // Drive reads as disconnected: only iCloud is there to upload to.
        store.disconnectDrive()
        val access = DriveJobAccess(h.deps, store)
        val executor = Executor(
            h.deps, store, h.recordings, mapOf(DriveUploadRunner.TYPE to h.runner),
            prepare = { access.prepare() },
            requireAccess = { access.requireAccess(it) },
        )
        val workflow = testWorkflow(steps = listOf(Step.DriveUpload(id = "up", store = StorageKind.ICLOUD)))
        val job = assertNotNull(store.enqueue(h.recordingId, workflow, START))

        executor.runDueJobs(START)

        val waiting = assertNotNull(store.get(job.id))
        assertEquals(JobStatus.WAITING, waiting.status)
        val step = store.stepsOf(job.id).single()
        assertEquals(StepStatus.PENDING, step.status)
        assertEquals(0, step.attempts, "waiting for iCloud spends nothing")
        assertEquals(CoreMessage.ICLOUD_UPLOADING, CoreMessageRef.parse(step.lastError!!)!!.message)
        assertTrue(h.drive.requests.isEmpty())

        h.container!!.settle()
        executor.runDueJobs(START + 31.seconds)

        assertEquals(JobStatus.DONE, assertNotNull(store.get(job.id)).status)
        assertEquals(setOf(h.recordingId), store.uploadedRecordings())
    }

    /**
     * A file the shell gave up waiting for: that recording waits and spends no attempt, the one behind it goes on,
     * and the next look copies only what is missing.
     */
    @Test
    fun `a file held too long parks its own recording and not the queue`() = runBlocking<Unit> {
        val h = DriveHarness(partCount = 2, partBytes = DriveHarness.SMALL_BYTES, icloud = true)
        h.register()
        val container = assertNotNull(h.container)
        val behind = registerSecond(h)
        val store = JobStore(h.db, h.deps)
        val executor = Executor(h.deps, store, h.recordings, mapOf(DriveUploadRunner.TYPE to h.runner))
        val workflow = testWorkflow(steps = listOf(Step.DriveUpload(id = "up", store = StorageKind.ICLOUD)))
        val job = assertNotNull(store.enqueue(h.recordingId, workflow, START))
        val next = assertNotNull(store.enqueue(behind, workflow, START + 1.seconds))
        container.held = { it.endsWith(h.partName(2)) }

        executor.runDueJobs(START + 2.seconds)

        assertEquals(JobStatus.WAITING, assertNotNull(store.get(job.id)).status)
        val step = store.stepsOf(job.id).single()
        assertEquals(0, step.attempts, "a wait spends nothing")
        assertEquals(CoreMessage.ICLOUD_UNAVAILABLE, CoreMessageRef.parse(step.lastError!!)!!.message)
        val stepBehind = store.stepsOf(next.id).single()
        assertEquals(CoreMessage.ICLOUD_UPLOADING, CoreMessageRef.parse(stepBehind.lastError!!)!!.message)

        val first = container.entries.entries.single { it.key.endsWith(h.partName(1)) }
        val copied = first.value.modifiedAt
        container.held = { false }
        executor.runDueJobs(START + 400.seconds)
        container.settle()
        executor.runDueJobs(START + 800.seconds)

        assertEquals(JobStatus.DONE, assertNotNull(store.get(job.id)).status)
        assertEquals(JobStatus.DONE, assertNotNull(store.get(next.id)).status)
        assertEquals(copied, container.entries.getValue(first.key).modifiedAt, "the part already there is not copied again")
    }

    /** Another finalized recording on the same device, with one part. */
    private suspend fun registerSecond(h: DriveHarness): String {
        val original = assertNotNull(h.recordings.get(h.recordingId)).meta
        val second = original.copy(recordingId = "01J9SECOND0123456789ABCDEF", parts = emptyList())
        val base = MetaWriter.baseName(second)
        val dir = assertNotNull(h.dir.parent) / base
        h.fs.createDirectories(dir)
        val part = original.parts.first()
        val copy = part.copy(file = MetaWriter.partFileName(base, 1, part.track))
        h.fs.copy(h.dir / part.file, dir / copy.file)
        val meta = second.copy(parts = listOf(copy))
        MetaWriter.write(h.fs, dir, meta)
        h.recordings.create(meta, dir)
        return second.recordingId
    }

    /**
     * Disconnecting Google Drive clears Drive's completed jobs and leaves iCloud's: a completed iCloud
     * job's output is where playback finds the file ids once the local audio is swept.
     */
    @Test
    fun `disconnecting Drive keeps the completed iCloud jobs`() = runBlocking<Unit> {
        val h = DriveHarness(partCount = 1, partBytes = DriveHarness.SMALL_BYTES, icloud = true)
        h.register()
        val store = JobStore(h.db, h.deps)
        val icloud = assertNotNull(store.enqueue(
            h.recordingId,
            testWorkflow(id = "01J9C10VDW0RKF10W000000000", steps = listOf(Step.DriveUpload(id = "up", store = StorageKind.ICLOUD))),
            START,
        ))
        val drive = assertNotNull(store.enqueue(h.recordingId, testWorkflow(id = "01J9DR1VEW0RKF10W000000000"), START))
        store.updateJob(icloud.id, JobStatus.DONE, null, START)
        store.updateJob(drive.id, JobStatus.DONE, null, START)

        store.disconnectDrive()

        assertEquals(JobStatus.DONE, assertNotNull(store.get(icloud.id)).status)
        assertTrue(store.stepsOf(icloud.id).isNotEmpty())
        assertEquals(null, store.get(drive.id))
    }
}
