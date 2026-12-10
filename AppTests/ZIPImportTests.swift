import Combine
import FITgapCore
import XCTest
@testable import FITgap

@MainActor
final class ZIPImportTests: XCTestCase {
    /// A short ride; the start time makes each file unique.
    private func fit(start: TimeInterval) -> Data {
        var export = FITExport(start: Date(timeIntervalSince1970: start), end: Date(timeIntervalSince1970: start + 600), sport: 2)
        export.distanceMeters = 5000
        return FITWriter.encode(export)
    }

    /// Minimal stored (uncompressed) ZIP, as the system zip tool is not available on iOS.
    private func zip(_ files: [(String, Data)]) -> Data {
        func le16(_ value: Int) -> [UInt8] { [UInt8(value & 0xFF), UInt8(value >> 8 & 0xFF)] }
        func le32(_ value: UInt32) -> [UInt8] { (0..<4).map { UInt8(value >> (8 * $0) & 0xFF) } }
        func crc32(_ data: Data) -> UInt32 {
            var crc: UInt32 = 0xFFFF_FFFF
            for byte in data {
                crc ^= UInt32(byte)
                for _ in 0..<8 { crc = crc & 1 == 1 ? 0xEDB8_8320 ^ (crc >> 1) : crc >> 1 }
            }
            return crc ^ 0xFFFF_FFFF
        }
        var archive = Data(), directory = Data()
        for (name, data) in files {
            let offset = UInt32(archive.count), crc = crc32(data), size = le32(UInt32(data.count)), path = Data(name.utf8)
            archive += le32(0x0403_4b50) + le16(20) + le16(0) + le16(0) + le16(0) + le16(0) + le32(crc) + size + size
                + le16(path.count) + le16(0)
            archive += path + data
            directory += le32(0x0201_4b50) + le16(20) + le16(20) + le16(0) + le16(0) + le16(0) + le16(0) + le32(crc) + size + size
                + le16(path.count) + le16(0) + le16(0) + le16(0) + le16(0) + le32(0) + le32(offset)
            directory += path
        }
        let directoryOffset = UInt32(archive.count)
        archive += directory
        archive += le32(0x0605_4b50) + le16(0) + le16(0) + le16(files.count) + le16(files.count)
            + le32(UInt32(directory.count)) + le32(directoryOffset) + le16(0)
        return archive
    }

    func testNestedArchiveImportsEachActivityOnceAndSummarizesTheRest() async throws {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: folder) }
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let id = UUID().uuidString
        let model = AppModel(library: ActivityLibrary(directory: folder.appendingPathComponent("Library")),
                             filesFolder: folder.appendingPathComponent("Files"),
                             credentials: CredentialStore(service: "org.fitgap.zip.\(id)"),
                             defaults: UserDefaults(suiteName: "org.fitgap.zip.\(id)")!,
                             purchases: Purchases(defaults: UserDefaults(suiteName: "org.fitgap.zip.purchases.\(id)")!,
                                                  store: FreeAllowanceStore(service: "org.fitgap.zip.allowance.\(id)"),
                                                  checksAppStore: false))
        let a = fit(start: 1_700_000_000), b = fit(start: 1_700_100_000)
        let inner = zip([("UploadedFiles/b.fit", b), ("UploadedFiles/a copy.fit", a)])
        let outer = zip([("DI_CONNECT/a.fit", a), ("DI_CONNECT/Part1.zip", inner), ("DI_CONNECT/summary.json", Data("{}".utf8)),
                         ("DI_CONNECT/broken.fit", Data("not a fit".utf8)), ("__MACOSX/DI_CONNECT/._a.fit", Data("fork".utf8))])
        let url = folder.appendingPathComponent("export.zip")
        try outer.write(to: url)

        let finished = expectation(description: "import summary")
        let observer = model.$errorMessage.compactMap { $0 }.first().sink { _ in finished.fulfill() }
        model.importFiles([url])
        await fulfillment(of: [finished], timeout: 20)
        observer.cancel()

        XCTAssertEqual(model.activities.filter { $0.source == .imported }.count, 2)
        XCTAssertEqual(try model.library.load().count, 2)
        let german = Bundle.main.preferredLocalizations.first == "de"
        XCTAssertEqual(model.errorMessage, german
            ? "2 importiert · 1 bereits in FITgap · 1 nicht lesbar\n\nNicht lesbar: broken.fit"
            : "2 imported · 1 already in FITgap · 1 unreadable\n\nUnreadable: broken.fit")
    }
}
