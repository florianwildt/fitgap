import Compression
import Foundation

/// Read-only ZIP reader for importing FIT files from archives, such as a Garmin account export.
/// Supports stored and deflated entries, data descriptors and ZIP64; encrypted entries and other methods are reported per entry.
/// Archives inside the archive are searched as well, up to `maxDepth` levels.
public struct ZIPArchive {
    public enum ZIPError: Error, Equatable {
        /// No ZIP structure: not an archive, truncated or damaged directory.
        case notArchive
        /// The entry is encrypted, uses an unsupported method or its data is damaged.
        case unreadableEntry(String)
    }

    struct Entry {
        var name: String
        var method: UInt16
        var flags: UInt16
        var crc32: UInt32
        var compressedSize: UInt64
        var size: UInt64
        var localHeaderOffset: UInt64
    }

    /// Entries larger than this are not FIT activities and would only fill memory.
    static let maxFITSize: UInt64 = 256 * 1024 * 1024
    static let maxDepth = 4

    let handle: FileHandle
    let entries: [Entry]

    init(url: URL) throws {
        handle = try FileHandle(forReadingFrom: url)
        do { entries = try Self.readDirectory(handle) } catch { try? handle.close(); throw error }
    }

    /// Calls `body` for every `.fit` entry, including those in nested archives, with its file name and data or the reason it could not be read.
    /// Directories, macOS resource forks and other files are skipped. `body` returns false to stop.
    /// Nested archives are extracted to `temporaryDirectory` one at a time and removed afterwards.
    public static func forEachFIT(in url: URL, temporaryDirectory: URL,
                                  _ body: (_ name: String, _ data: Result<Data, Error>) throws -> Bool) throws {
        try FileManager.default.createDirectory(at: temporaryDirectory, withIntermediateDirectories: true)
        _ = try visit(url, depth: 0, temporaryDirectory: temporaryDirectory, body)
    }

    private static func visit(_ url: URL, depth: Int, temporaryDirectory: URL,
                              _ body: (String, Result<Data, Error>) throws -> Bool) throws -> Bool {
        let archive = try ZIPArchive(url: url)
        defer { try? archive.handle.close() }
        for entry in archive.entries {
            try Task.checkCancellation()
            let path = entry.name
            let name = (path as NSString).lastPathComponent
            guard !path.hasSuffix("/"), !path.hasPrefix("__MACOSX/"), !name.hasPrefix("._") else { continue }
            switch (name as NSString).pathExtension.lowercased() {
            case "fit":
                let result: Result<Data, Error>
                if entry.size > maxFITSize { result = .failure(ZIPError.unreadableEntry(name)) }
                else { result = Result { try archive.data(for: entry) } }
                guard try body(name, result) else { return false }
            case "zip" where depth < maxDepth:
                let nested = temporaryDirectory.appendingPathComponent(UUID().uuidString + ".zip")
                defer { try? FileManager.default.removeItem(at: nested) }
                do {
                    try archive.extract(entry, to: nested)
                    guard try visit(nested, depth: depth + 1, temporaryDirectory: temporaryDirectory, body) else { return false }
                } catch let error as CancellationError {
                    throw error
                } catch {
                    guard try body(name, .failure(ZIPError.unreadableEntry(name))) else { return false }
                }
            default:
                continue
            }
        }
        return true
    }

    // MARK: Entry data

    func data(for entry: Entry) throws -> Data {
        var data = Data()
        data.reserveCapacity(Int(entry.size))
        try read(entry) { data.append($0) }
        return data
    }

    func extract(_ entry: Entry, to url: URL) throws {
        guard FileManager.default.createFile(atPath: url.path, contents: nil) else { throw CocoaError(.fileWriteUnknown) }
        let output = try FileHandle(forWritingTo: url)
        defer { try? output.close() }
        try read(entry) { try output.write(contentsOf: $0) }
    }

    /// Streams the uncompressed bytes of `entry` to `sink`, checking size and CRC-32.
    private func read(_ entry: Entry, _ sink: (Data) throws -> Void) throws {
        let failure = ZIPError.unreadableEntry((entry.name as NSString).lastPathComponent)
        guard entry.flags & 1 == 0, entry.method == 0 || entry.method == 8 else { throw failure }
        try handle.seek(toOffset: entry.localHeaderOffset)
        guard let header = try handle.read(upToCount: 30), header.count == 30, header.uint32(at: 0) == 0x0403_4b50 else { throw failure }
        let dataStart = entry.localHeaderOffset + 30 + UInt64(header.uint16(at: 26)) + UInt64(header.uint16(at: 28))
        try handle.seek(toOffset: dataStart)

        var crc = CRC32()
        var written: UInt64 = 0
        func emit(_ chunk: Data) throws {
            written += UInt64(chunk.count)
            guard written <= entry.size else { throw failure }
            crc.update(chunk)
            try sink(chunk)
        }
        // ZIP's deflate is raw DEFLATE, which Compression calls zlib. The filter collects output; it is passed on after each step.
        let inflated = InflatedChunks()
        let filter: OutputFilter? = entry.method == 8
            ? try OutputFilter(.decompress, using: .zlib) { chunk in if let chunk { inflated.chunks.append(chunk) } }
            : nil
        func drain() throws {
            let chunks = inflated.chunks
            inflated.chunks.removeAll()
            for chunk in chunks { try emit(chunk) }
        }
        var remaining = entry.compressedSize
        while remaining > 0 {
            try Task.checkCancellation()
            guard let chunk = try handle.read(upToCount: Int(min(remaining, 1 << 20))), !chunk.isEmpty else { throw failure }
            remaining -= UInt64(chunk.count)
            if let filter {
                do { try filter.write(chunk) } catch { throw failure }
                try drain()
            } else {
                try emit(chunk)
            }
        }
        if let filter {
            do { try filter.finalize() } catch { throw failure }
            try drain()
        }
        guard written == entry.size, crc.value == entry.crc32 else { throw failure }
    }

    // MARK: Central directory

    private static func readDirectory(_ handle: FileHandle) throws -> [Entry] {
        let length = try handle.seekToEnd()
        // The end record is 22 bytes plus a comment of up to 65,535 bytes.
        let tailLength = min(length, 22 + 65_535)
        try handle.seek(toOffset: length - tailLength)
        guard let tail = try handle.read(upToCount: Int(tailLength)), tail.count >= 22 else { throw ZIPError.notArchive }
        guard let end = stride(from: tail.count - 22, through: 0, by: -1).first(where: { tail.uint32(at: $0) == 0x0605_4b50 })
        else { throw ZIPError.notArchive }
        var count = UInt64(tail.uint16(at: end + 10))
        var directorySize = UInt64(tail.uint32(at: end + 12))
        var directoryOffset = UInt64(tail.uint32(at: end + 16))

        // ZIP64: the locator right before the end record points to the ZIP64 end record with the full values.
        let endOffset = length - tailLength + UInt64(end)
        if endOffset >= 20, count == 0xFFFF || directorySize == 0xFFFF_FFFF || directoryOffset == 0xFFFF_FFFF {
            try handle.seek(toOffset: endOffset - 20)
            guard let locator = try handle.read(upToCount: 20), locator.count == 20, locator.uint32(at: 0) == 0x0706_4b50
            else { throw ZIPError.notArchive }
            try handle.seek(toOffset: locator.uint64(at: 8))
            guard let record = try handle.read(upToCount: 56), record.count == 56, record.uint32(at: 0) == 0x0606_4b50
            else { throw ZIPError.notArchive }
            count = record.uint64(at: 32)
            directorySize = record.uint64(at: 40)
            directoryOffset = record.uint64(at: 48)
        }
        guard directoryOffset + directorySize <= length, directorySize < 1 << 31 else { throw ZIPError.notArchive }
        try handle.seek(toOffset: directoryOffset)
        guard let directory = try handle.read(upToCount: Int(directorySize)), directory.count == Int(directorySize)
        else { throw ZIPError.notArchive }

        var entries: [Entry] = []
        entries.reserveCapacity(Int(min(count, 1_000_000)))
        var position = 0
        while position + 46 <= directory.count, directory.uint32(at: position) == 0x0201_4b50 {
            let nameLength = Int(directory.uint16(at: position + 28))
            let extraLength = Int(directory.uint16(at: position + 30))
            let commentLength = Int(directory.uint16(at: position + 32))
            let next = position + 46 + nameLength + extraLength + commentLength
            guard next <= directory.count else { throw ZIPError.notArchive }
            let nameBytes = directory.subdata(in: position + 46 ..< position + 46 + nameLength)
            var entry = Entry(name: String(decoding: nameBytes, as: UTF8.self),
                              method: directory.uint16(at: position + 10),
                              flags: directory.uint16(at: position + 8),
                              crc32: directory.uint32(at: position + 16),
                              compressedSize: UInt64(directory.uint32(at: position + 20)),
                              size: UInt64(directory.uint32(at: position + 24)),
                              localHeaderOffset: UInt64(directory.uint32(at: position + 42)))
            // ZIP64 extra field: only the values marked 0xFFFFFFFF follow, in this order.
            var extra = position + 46 + nameLength
            let extraEnd = extra + extraLength
            while extra + 4 <= extraEnd {
                let id = directory.uint16(at: extra), size = Int(directory.uint16(at: extra + 2))
                if id == 0x0001 {
                    var field = extra + 4
                    let fieldEnd = min(field + size, extraEnd)
                    func next64() -> UInt64? {
                        guard field + 8 <= fieldEnd else { return nil }
                        defer { field += 8 }
                        return directory.uint64(at: field)
                    }
                    if entry.size == 0xFFFF_FFFF, let value = next64() { entry.size = value }
                    if entry.compressedSize == 0xFFFF_FFFF, let value = next64() { entry.compressedSize = value }
                    if entry.localHeaderOffset == 0xFFFF_FFFF, let value = next64() { entry.localHeaderOffset = value }
                }
                extra += 4 + size
            }
            entries.append(entry)
            position = next
        }
        return entries
    }
}

private final class InflatedChunks {
    var chunks: [Data] = []
}

/// CRC-32 as used by ZIP (polynomial 0xEDB88320).
struct CRC32 {
    private static let table: [UInt32] = (0..<256).map { index in
        (0..<8).reduce(UInt32(index)) { crc, _ in crc & 1 == 1 ? 0xEDB8_8320 ^ (crc >> 1) : crc >> 1 }
    }
    private var crc: UInt32 = 0xFFFF_FFFF
    var value: UInt32 { crc ^ 0xFFFF_FFFF }

    mutating func update(_ data: Data) {
        var crc = self.crc
        Self.table.withUnsafeBufferPointer { table in
            data.withUnsafeBytes { bytes in
                for byte in bytes { crc = table[Int((crc ^ UInt32(byte)) & 0xFF)] ^ (crc >> 8) }
            }
        }
        self.crc = crc
    }
}

private extension Data {
    func uint16(at offset: Int) -> UInt16 {
        let start = startIndex + offset
        return UInt16(self[start]) | UInt16(self[start + 1]) << 8
    }
    func uint32(at offset: Int) -> UInt32 {
        UInt32(uint16(at: offset)) | UInt32(uint16(at: offset + 2)) << 16
    }
    func uint64(at offset: Int) -> UInt64 {
        UInt64(uint32(at: offset)) | UInt64(uint32(at: offset + 4)) << 32
    }
}
