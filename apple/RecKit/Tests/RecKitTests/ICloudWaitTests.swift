#if os(macOS)
import RecKitTestSupport
import ReclyCore
import XCTest
@testable import RecKit

/// docs/03 "Storage location": a file in the iCloud folder that something else will not give up. The wait for it ends, and
/// only the recording it belongs to waits — over a real core, because the queue it would otherwise hold is the core's.
///
/// The folder is a temporary one: what holds a file is a file presenter that never answers, which needs no iCloud.
final class ICloudWaitTests: XCTestCase {
    private var directory: URL!
    private var presenters: [NeverLetsGo] = []

    override func setUpWithError() throws {
        directory = FileManager.default.temporaryDirectory
            .appendingPathComponent("ICloudWaitTests-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
    }

    override func tearDownWithError() throws {
        presenters.forEach(NSFileCoordinator.removeFilePresenter)
        try? FileManager.default.removeItem(at: directory)
    }

    // MARK: - The wait

    func testAHeldFileIsGivenUpOnAndNeverWritten() throws {
        let url = try held("part.m4a")
        var written = false
        let start = Date()

        XCTAssertThrowsError(
            try FileTurn(storage: .icloud).write("import", url, options: .forReplacing, limit: 0.5) { _ in written = true }
        ) { XCTAssertTrue(Self.isUnavailable($0), "\($0)") }

        XCTAssertFalse(written, "nothing may be written after the wait was given up on")
        XCTAssertLessThan(Date().timeIntervalSince(start), 10)
        XCTAssertEqual(try String(contentsOf: url, encoding: .utf8), "before")
    }

    func testAHeldFileIsGivenUpOnWhenRead() throws {
        let url = try held("part.m4a")
        var read = false

        XCTAssertThrowsError(
            try FileTurn(storage: .icloud).read("md5", url, limit: 0.5) { _ in read = true }
        ) { XCTAssertTrue(Self.isUnavailable($0), "\($0)") }

        XCTAssertFalse(read)
    }

    /// The limit is on the wait for the file, not on what is done with it: a slow copy is finished.
    func testWorkThatOutlastsTheLimitIsNotCutOff() throws {
        let url = directory.appendingPathComponent("part.m4a")

        try FileTurn(storage: .icloud).write("import", url, options: .forReplacing, limit: 0.3) { target in
            Thread.sleep(forTimeInterval: 1)
            try Data("after".utf8).write(to: target)
        }

        XCTAssertEqual(try String(contentsOf: url, encoding: .utf8), "after")
    }

    /// What the work itself fails with is that failure, not a wait: it must still spend an attempt.
    func testAFailureOfTheWorkIsNotAWait() {
        let url = directory.appendingPathComponent("part.m4a")

        XCTAssertThrowsError(
            try FileTurn(storage: .icloud).write("import", url, options: .forReplacing, limit: 5) { _ in
                throw CocoaError(.fileWriteOutOfSpace)
            }
        ) { error in
            XCTAssertFalse(Self.isUnavailable(error))
            XCTAssertEqual((error as? CocoaError)?.code, .fileWriteOutOfSpace)
        }
    }

    // MARK: - The queue

    func testARecordingWhoseFileIsHeldWaitsAndTheOneBehindItGoesOn() async throws {
        let container = TemporaryContainer(root: directory.appendingPathComponent("Documents", isDirectory: true), limit: 0.5)
        let bridge = try await CoreBridge.make(
            deviceName: "RecKitTests", dataDirectory: directory.appendingPathComponent("data", isDirectory: true),
            databaseName: "icloud-wait-tests.db", secureStore: InMemorySecureStore(), ubiquity: container
        )
        _ = try await bridge.core.processingSettings.setStorage(provider: .icloud)
        let stuck = try await record(bridge, minutesAgo: 10)
        let behind = try await record(bridge, minutesAgo: 5)
        container.onImport = { [weak self] url in
            guard url.lastPathComponent == stuck.part else { return }
            self?.hold(url)
        }

        let ended = expectation(description: "the pass ends")
        Task {
            _ = try? await bridge.core.runDueJobs(now: bridge.deps.clock.now())
            ended.fulfill()
        }
        await fulfillment(of: [ended], timeout: 20)

        let stuckStep = try await uploadStep(bridge, stuck.id)
        XCTAssertEqual(message(stuckStep), .icloudUnavailable)
        XCTAssertEqual(stuckStep.attempts, 0, "a wait spends no attempt")
        XCTAssertNotNil(stuckStep.nextAttemptAt, "and is looked at again")
        let behindStep = try await uploadStep(bridge, behind.id)
        XCTAssertEqual(message(behindStep), .icloudUploading, "copied, and with iCloud now")
    }

    // MARK: - Pieces

    private static func isUnavailable(_ error: Error) -> Bool {
        (error as NSError).userInfo["KotlinException"] is StorageUnavailableException
    }

    private func held(_ name: String) throws -> URL {
        let url = directory.appendingPathComponent(name)
        try Data("before".utf8).write(to: url)
        hold(url)
        return url
    }

    private func hold(_ url: URL) {
        let presenter = NeverLetsGo(url)
        NSFileCoordinator.addFilePresenter(presenter)
        presenters.append(presenter)
    }

    private func message(_ step: StepRun) -> CoreMessage? {
        step.lastError.flatMap { CoreMessageRef.companion.parse(code: $0)?.message }
    }

    private func uploadStep(_ bridge: CoreBridge, _ recordingId: String) async throws -> StepRun {
        let jobs = try await bridge.core.jobs.list()
        let job = try XCTUnwrap(jobs.first { $0.recordingId == recordingId })
        let steps = try await bridge.core.jobs.steps(jobId: job.id)
        return try XCTUnwrap(steps.first)
    }

    /// A finished recording with one part, queued.
    private func record(_ bridge: CoreBridge, minutesAgo: Int64) async throws -> (id: String, part: String) {
        let startedAt = KotlinInstant.companion.fromEpochMilliseconds(
            epochMilliseconds: bridge.deps.clock.now().toEpochMilliseconds() - minutesAgo * 60_000
        )
        let id = Ulid.shared.generate(clock: FixedKotlinClock(startedAt))
        func meta(_ parts: [Part_]) -> RecordingMeta {
            RecordingMeta(
                schema: 1, recordingId: id, source: .desktop, platform: .macos,
                deviceId: bridge.deps.device.deviceId, deviceName: bridge.deps.device.name,
                workflowId: nil, title: nil, startedAt: startedAt.isoUtc, endedAt: startedAt.isoUtc, durationSec: 120,
                timezone: "Asia/Seoul",
                audio: AudioSettings(
                    codec: .aacLc, container: .m4A, sampleRateHz: 16_000, channels: 1, bitrateKbps: 32, segmentSec: 900
                ),
                tracks: [.mono], parts: parts, gaps: [], silenced: [], context: nil, drive: nil, status: .finalized
            )
        }
        let base = MetaWriter.shared.baseName(meta: meta([]))
        let folder = directory.appendingPathComponent("data/recordings/\(base)", isDirectory: true)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let name = MetaWriter.shared.partFileName(base: base, part: 1, track: .mono)
        let file = folder.appendingPathComponent(name)
        try Data("audio of \(id)".utf8).write(to: file)
        let fileSystem = OkioFileSystem.companion.SYSTEM
        let part = Part_(
            part: 1, track: .mono, file: name, bytes: Int64(try Data(contentsOf: file).count),
            sha256: try await PartHasher.shared.sha256(fs: fileSystem, path: file.okioPath),
            startOffsetSec: 0, durationSec: 120
        )
        MetaWriter.shared.write(fs: fileSystem, dir: folder.okioPath, meta: meta([part]))
        try await bridge.core.recordings.create(meta: meta([part]), dir: folder.okioPath)
        _ = try await bridge.core.enqueue(recordingId: id)
        return (id, name)
    }
}

/// A folder on this Mac standing in for the iCloud container, which a test bundle is not signed for. The files go in and
/// out through [FileTurn], with a limit a test can wait for.
private final class TemporaryContainer: NSObject, ReclyCore.UbiquityContainer, @unchecked Sendable {
    private let root: URL
    private let limit: TimeInterval
    /// Called with the target of each copy just before it is made.
    var onImport: (URL) -> Void = { _ in }

    init(root: URL, limit: TimeInterval) {
        self.root = root
        self.limit = limit
        super.init()
    }

    func __available() async throws -> KotlinBoolean { true }
    func __files() async throws -> [UbiquityFile] { [] }

    func __file(path: String) async throws -> UbiquityFile? {
        let values = try? url(path).resourceValues(forKeys: [.isDirectoryKey, .fileSizeKey, .contentModificationDateKey])
        guard let values, values.isDirectory != true, let size = values.fileSize else { return nil }
        return UbiquityFile(
            path: path, size: Int64(size),
            modifiedAt: Int64((values.contentModificationDate ?? .distantPast).timeIntervalSince1970 * 1000),
            downloaded: true, uploaded: false, uploadFailure: nil
        )
    }

    func __isDirectory(path: String) async throws -> KotlinBoolean {
        KotlinBoolean(bool: (try? url(path).resourceValues(forKeys: [.isDirectoryKey]).isDirectory) ?? false)
    }

    func __makeDirectories(path: String) async throws {
        try FileManager.default.createDirectory(at: url(path), withIntermediateDirectories: true)
    }

    func __importFile(source: String, path: String) async throws {
        let target = url(path)
        onImport(target)
        try FileTurn(storage: .icloud).write("import", target, options: .forReplacing, limit: limit) { url in
            try FileManager.default.copyItem(at: URL(fileURLWithPath: source), to: url)
        }
    }

    func __writeText(path: String, text: String) async throws {
        try Data(text.utf8).write(to: url(path), options: .atomic)
    }

    func __readText(path: String, waitSeconds: Int32) async throws -> String? {
        try? String(contentsOf: url(path), encoding: .utf8)
    }

    func __exportFile(path: String, destination: String, waitSeconds: Int32) async throws -> KotlinBoolean { false }

    func __md5(path: String) async throws -> String? {
        try await PartHasher.shared.md5(fs: OkioFileSystem.companion.SYSTEM, path: url(path).okioPath)
    }

    func __delete(path: String) async throws { try? FileManager.default.removeItem(at: url(path)) }

    private func url(_ path: String) -> URL { path.isEmpty ? root : root.appendingPathComponent(path) }
}
#endif
