import Foundation
import Testing
@testable import FITgapCore

private func demoFIT(_ id: String) throws -> Data {
    try Data(contentsOf: #require(Bundle.module.url(forResource: "FITgap-Demo-\(id)", withExtension: "fit")))
}

/// A folder with the given files, zipped with the system `zip` tool into `name` using `options`.
private func makeZIP(_ files: [String: Data], name: String, options: [String] = [], in folder: URL) throws -> URL {
    let content = folder.appendingPathComponent(UUID().uuidString)
    for (path, data) in files {
        let url = content.appendingPathComponent(path)
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try data.write(to: url)
    }
    let archive = folder.appendingPathComponent(name)
    let zip = Process()
    zip.executableURL = URL(fileURLWithPath: "/usr/bin/zip")
    zip.currentDirectoryURL = content
    zip.arguments = ["-q", "-r"] + options + [archive.path, "."]
    try zip.run()
    zip.waitUntilExit()
    #expect(zip.terminationStatus == 0)
    return archive
}

private func collect(_ url: URL, in folder: URL) throws -> [(name: String, data: Data?)] {
    var found: [(String, Data?)] = []
    try ZIPArchive.forEachFIT(in: url, temporaryDirectory: folder.appendingPathComponent("tmp")) { name, data in
        found.append((name, try? data.get()))
        return true
    }
    return found
}

private func temporaryFolder() throws -> URL {
    let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    return folder
}

@Test func zipYieldsStoredDeflatedAndNestedFITsAndSkipsOtherFiles() throws {
    let folder = try temporaryFolder()
    defer { try? FileManager.default.removeItem(at: folder) }
    let tempo = try demoFIT("tempo"), recovery = try demoFIT("recovery"), endurance = try demoFIT("endurance")
    // Like a Garmin export: FITs in archives inside the archive, next to JSON and other files.
    let part = try makeZIP(["a.fit": tempo, "b.FIT": recovery, "notes.txt": Data("x".utf8)], name: "UploadedFiles_Part1.zip", in: folder)
    let stored = try makeZIP(["c.fit": endurance], name: "stored.zip", options: ["-0"], in: folder)
    let outer = try makeZIP([
        "DI_CONNECT/DI-Connect-Uploaded-Files/UploadedFiles_Part1.zip": try Data(contentsOf: part),
        "DI_CONNECT/Stored/stored.zip": try Data(contentsOf: stored),
        "DI_CONNECT/summary.json": Data("{}".utf8),
        "__MACOSX/DI_CONNECT/._a.fit": Data("resource fork".utf8),
        "top.fit": tempo
    ], name: "export.zip", in: folder)

    let found = try collect(outer, in: folder)
    #expect(found.count == 4)
    #expect(Dictionary(uniqueKeysWithValues: found.map { ($0.name, $0.data) }) == [
        "a.fit": tempo, "b.FIT": recovery, "c.fit": endurance, "top.fit": tempo
    ])
    // Nested archives are extracted temporarily and removed again.
    #expect(try FileManager.default.contentsOfDirectory(atPath: folder.appendingPathComponent("tmp").path).isEmpty)
}

@Test func zip64ArchivesAreRead() throws {
    let folder = try temporaryFolder()
    defer { try? FileManager.default.removeItem(at: folder) }
    let tempo = try demoFIT("tempo")
    let archive = try makeZIP(["a.fit": tempo], name: "zip64.zip", options: ["-fz"], in: folder)
    let found = try collect(archive, in: folder)
    #expect(found.map(\.name) == ["a.fit"])
    #expect(found.first?.data == tempo)
}

@Test func damagedEntryIsReportedAndTheRestContinues() throws {
    let folder = try temporaryFolder()
    defer { try? FileManager.default.removeItem(at: folder) }
    let tempo = try demoFIT("tempo"), recovery = try demoFIT("recovery")
    let archive = try makeZIP(["a.fit": tempo, "b.fit": recovery], name: "damaged.zip", options: ["-0"], in: folder)
    var bytes = try Data(contentsOf: archive)
    let start = try #require(bytes.range(of: recovery.prefix(64))).lowerBound
    bytes[start + 100] ^= 0xFF
    try bytes.write(to: archive)

    let found = try collect(archive, in: folder)
    #expect(found.count == 2)
    #expect(found.first { $0.name == "a.fit" }?.data == tempo)
    #expect(found.first { $0.name == "b.fit" }.map { $0.data == nil } == true)
}

@Test func fileThatIsNoArchiveIsRejected() throws {
    let folder = try temporaryFolder()
    defer { try? FileManager.default.removeItem(at: folder) }
    let file = folder.appendingPathComponent("broken.zip")
    try Data(repeating: 7, count: 500).write(to: file)
    #expect(throws: ZIPArchive.ZIPError.notArchive) { try collect(file, in: folder) }
}

@Test func zipIterationStopsWhenAsked() throws {
    let folder = try temporaryFolder()
    defer { try? FileManager.default.removeItem(at: folder) }
    let archive = try makeZIP(["a.fit": try demoFIT("tempo"), "b.fit": try demoFIT("recovery")], name: "two.zip", in: folder)
    var count = 0
    try ZIPArchive.forEachFIT(in: archive, temporaryDirectory: folder.appendingPathComponent("tmp")) { _, _ in
        count += 1
        return false
    }
    #expect(count == 1)
}

@Test func zipWithDataDescriptorsIsRead() throws {
    let folder = try temporaryFolder()
    defer { try? FileManager.default.removeItem(at: folder) }
    let tempo = try demoFIT("tempo")
    let content = folder.appendingPathComponent("content")
    try FileManager.default.createDirectory(at: content, withIntermediateDirectories: true)
    try tempo.write(to: content.appendingPathComponent("a.fit"))
    // ditto streams entries and writes sizes after the data, like many export tools.
    let archive = folder.appendingPathComponent("ditto.zip")
    let ditto = Process()
    ditto.executableURL = URL(fileURLWithPath: "/usr/bin/ditto")
    ditto.arguments = ["-c", "-k", "--norsrc", content.path, archive.path]
    try ditto.run()
    ditto.waitUntilExit()
    let bytes = try Data(contentsOf: archive)
    #expect(bytes[bytes.startIndex + 6] & 0x08 != 0)
    let found = try collect(archive, in: folder)
    #expect(found.map(\.name) == ["a.fit"])
    #expect(found.first?.data == tempo)
}
