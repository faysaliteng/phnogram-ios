import Foundation
import ImageIO

/// Takes place, time and device out of pictures and videos before they are uploaded. The coded picture and sound, the
/// rotation and the colour profile stay as they are. The server checks again; both follow the same rules.
/// Videos keep their length: what goes is blanked where it stands, so every offset stays right.
///
/// shortcut: HDR gain maps and motion clips appended to a JPEG go too; keep them once they can be cleaned on their own.
///
/// These files use nothing but the system, so that phnogram/media_scrub_test.swift compiles with them alone.
enum PhnoMediaScrub {
    /// A picture or video whose metadata cannot be taken out. The sender must be asked.
    struct Unreadable: Error {
    }

    /// `count` bytes at `at` become `bytes`, or as many zeros when there are none.
    struct Edit {
        let at: Int
        let count: Int
        let bytes: [UInt8]?

        static func cut(_ from: Int, _ to: Int) -> Edit {
            return Edit(at: from, count: to - from, bytes: [])
        }
    }

    enum Kind {
        case jpeg
        case png
        case webp
        case gif
        case matroska
        case mp4
        /// Raw photos, TIFF and AVI.
        case unsupported
    }

    static let headSize = 32

    /// What the first bytes say the file is; nil for anything that is neither a picture nor a video.
    static func kind(head: Data) -> Kind? {
        return Array(head.prefix(self.headSize)).withUnsafeBytes { PhnoBytes(raw: $0).kind }
    }

    /// True when the upload may start before the file is complete.
    static func canStream(head: Data) -> Bool {
        return head.count >= self.headSize && head.contains(where: { $0 != 0 }) && self.kind(head: head) == nil
    }

    /// The file without its metadata; the same data when there is nothing to take out.
    static func clean(_ data: Data) throws -> Data {
        do {
            return try data.withUnsafeBytes { (raw: UnsafeRawBufferPointer) -> Data in
                let edits = try PhnoMediaScrub.edits(raw)
                if edits.isEmpty {
                    return data
                }
                var result = Data(capacity: raw.count)
                PhnoMediaScrub.apply(edits, count: raw.count, copy: { from, to in
                    result.append(contentsOf: raw[from ..< to])
                }, write: { bytes in
                    result.append(contentsOf: bytes)
                })
                return result
            }
        } catch is Unreadable {
            return try self.encodeAgain(data)
        }
    }

    /// Writes the file without its metadata to `output`. False when there is nothing to take out; `output` is not used then.
    static func clean(path: String, output: String) throws -> Bool {
        let data = try Data(contentsOf: URL(fileURLWithPath: path), options: .mappedIfSafe)
        do {
            return try data.withUnsafeBytes { (raw: UnsafeRawBufferPointer) -> Bool in
                let edits = try PhnoMediaScrub.edits(raw)
                if edits.isEmpty {
                    return false
                }
                guard let file = fopen(output, "wb") else {
                    throw CocoaError(.fileWriteUnknown)
                }
                var written = true
                PhnoMediaScrub.apply(edits, count: raw.count, copy: { from, to in
                    if written && to > from {
                        written = fwrite(raw.baseAddress! + from, 1, to - from, file) == to - from
                    }
                }, write: { bytes in
                    if written && !bytes.isEmpty {
                        written = fwrite(bytes, 1, bytes.count, file) == bytes.count
                    }
                })
                if fclose(file) != 0 || !written {
                    throw CocoaError(.fileWriteOutOfSpace)
                }
                return true
            }
        } catch is Unreadable {
            try self.encodeAgain(data).write(to: URL(fileURLWithPath: output))
            return true
        }
    }

    static func edits(_ raw: UnsafeRawBufferPointer) throws -> [Edit] {
        let bytes = PhnoBytes(raw: raw)
        guard let kind = bytes.kind else {
            return []
        }
        switch kind {
        case .jpeg:
            return try PhnoPictureScrub.jpeg(bytes)
        case .png:
            return try PhnoPictureScrub.png(bytes)
        case .webp:
            return try PhnoPictureScrub.webp(bytes)
        case .gif:
            return try PhnoPictureScrub.gif(bytes)
        case .matroska:
            return try PhnoMatroskaScrub.edits(bytes)
        case .mp4:
            var scrub = PhnoMp4Scrub(bytes: bytes)
            return try scrub.edits()
        case .unsupported:
            throw Unreadable()
        }
    }

    private static func apply(_ edits: [Edit], count: Int, copy: (Int, Int) -> Void, write: ([UInt8]) -> Void) {
        let zeros = [UInt8](repeating: 0, count: 64 * 1024)
        var done = 0
        for edit in edits.sorted(by: { $0.at < $1.at }) {
            // Tables of a broken file may point anywhere: an edit is cut back where the one before it reaches in.
            let start = max(edit.at, done)
            let end = edit.at + edit.count
            if edit.at < done && (edit.bytes != nil || end <= done) {
                continue
            }
            if start > done {
                copy(done, start)
            }
            if let bytes = edit.bytes {
                write(bytes)
            } else {
                var left = end - start
                while left > 0 {
                    let part = min(left, zeros.count)
                    write(part == zeros.count ? zeros : [UInt8](repeating: 0, count: part))
                    left -= part
                }
            }
            done = end
        }
        if done < count {
            copy(done, count)
        }
    }

    /// Decodes and encodes a still picture the rules above cannot follow, such as TIFF. Only the pixels and the rotation go
    /// over.
    private static func encodeAgain(_ data: Data) throws -> Data {
        guard let source = CGImageSourceCreateWithData(data as CFData, nil), CGImageSourceGetCount(source) == 1, let type = CGImageSourceGetType(source), let image = CGImageSourceCreateImageAtIndex(source, 0, nil) else {
            throw Unreadable()
        }
        var properties: [CFString: Any] = [kCGImageDestinationLossyCompressionQuality: 0.95]
        if let old = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any], let orientation = old[kCGImagePropertyOrientation] {
            properties[kCGImagePropertyOrientation] = orientation
        }
        let result = NSMutableData()
        guard let destination = CGImageDestinationCreateWithData(result as CFMutableData, type, 1, nil) else {
            throw Unreadable()
        }
        CGImageDestinationAddImage(destination, image, properties as CFDictionary)
        guard CGImageDestinationFinalize(destination) else {
            throw Unreadable()
        }
        return result as Data
    }
}

/// Reads anywhere in a file; everything past its end throws.
struct PhnoBytes {
    let raw: UnsafeRawBufferPointer

    var count: Int {
        return self.raw.count
    }

    var kind: PhnoMediaScrub.Kind? {
        if self.has(0, bytes: [0xff, 0xd8, 0xff]) {
            return .jpeg
        } else if self.has(0, bytes: [0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a]) {
            return .png
        } else if self.has(0, "RIFF") && self.has(8, "WEBP") {
            return .webp
        } else if self.has(0, "GIF87a") || self.has(0, "GIF89a") {
            return .gif
        } else if self.has(0, bytes: [0x1a, 0x45, 0xdf, 0xa3]) {
            return .matroska
        } else if self.has(4, "ftypcrx ") || self.has(0, "II*\0") || self.has(0, "MM\0*") || (self.has(0, "RIFF") && self.has(8, "AVI ")) {
            return .unsupported
        } else if self.has(4, "ftypM4A ") || self.has(4, "ftypM4B ") {
            // Music and audiobooks.
            return nil
        } else if ["ftyp", "moov", "mdat"].contains(where: { self.has(4, $0) }) {
            return .mp4
        } else if self.has(0, bytes: [0]) && ["wide", "free", "skip"].contains(where: { self.has(4, $0) }) {
            // The zero tells the size of a small box from a text such as "The free ones".
            return .mp4
        }
        return nil
    }

    func has(_ at: Int, bytes expected: [UInt8]) -> Bool {
        guard at >= 0, at <= self.count - expected.count else {
            return false
        }
        for i in 0 ..< expected.count {
            if self.raw[at + i] != expected[i] {
                return false
            }
        }
        return true
    }

    func has(_ at: Int, _ expected: String) -> Bool {
        return self.has(at, bytes: Array(expected.utf8))
    }

    func byte(_ at: Int) throws -> UInt8 {
        guard at >= 0, at < self.count else {
            throw PhnoMediaScrub.Unreadable()
        }
        return self.raw[at]
    }

    /// `at + size`, which must be in the file or its end.
    func end(_ at: Int, _ size: Int) throws -> Int {
        guard at >= 0, size >= 0, at <= self.count, size <= self.count - at else {
            throw PhnoMediaScrub.Unreadable()
        }
        return at + size
    }

    /// A number of up to 8 bytes.
    func number(_ at: Int, _ size: Int, littleEndian: Bool = false) throws -> Int {
        let end = try self.end(at, size)
        var value: UInt64 = 0
        for i in 0 ..< size {
            value = (value << 8) | UInt64(self.raw[littleEndian ? end - 1 - i : at + i])
        }
        guard let result = Int(exactly: value) else {
            throw PhnoMediaScrub.Unreadable()
        }
        return result
    }

    /// A four-letter name; bytes that are no text never match one.
    func name(_ at: Int) throws -> String {
        let end = try self.end(at, 4)
        return String(decoding: self.raw[at ..< end], as: UTF8.self)
    }

    /// Zeros over a stretch, unless it is blank already.
    func blanked(_ from: Int, _ to: Int) throws -> [PhnoMediaScrub.Edit] {
        let end = try self.end(from, to - from)
        if self.raw[from ..< end].contains(where: { $0 != 0 }) {
            return [PhnoMediaScrub.Edit(at: from, count: end - from, bytes: nil)]
        }
        return []
    }
}

/// JPEG, PNG, WebP and GIF.
enum PhnoPictureScrub {
    typealias Edit = PhnoMediaScrub.Edit
    typealias Unreadable = PhnoMediaScrub.Unreadable

    /// How the picture must be turned (2 to 8) by its EXIF block at `at`; nil when it is upright or does not say.
    private static func rotation(_ b: PhnoBytes, at: Int) -> UInt8? {
        let little = b.has(at, "II*\0")
        guard little || b.has(at, "MM\0*") else {
            return nil
        }
        guard let offset = try? b.number(at + 4, 4, littleEndian: little), let first = try? b.end(at, offset), let count = try? b.number(first, 2, littleEndian: little) else {
            return nil
        }
        for i in 0 ..< count {
            let entry = first + 2 + i * 12
            guard let tag = try? b.number(entry, 2, littleEndian: little), let value = try? b.number(entry + 8, 2, littleEndian: little) else {
                return nil
            }
            if tag == 0x0112 {
                return (2 ... 8).contains(value) ? UInt8(value) : nil
            }
        }
        return nil
    }

    /// An EXIF block that says nothing but how to turn the picture.
    private static func onlyRotation(_ value: UInt8) -> [UInt8] {
        let head: [UInt8] = [0x49, 0x49, 0x2a, 0, 8, 0, 0, 0]
        let entry: [UInt8] = [1, 0, 0x12, 1, 3, 0, 1, 0, 0, 0, value, 0, 0, 0]
        return head + entry + [0, 0, 0, 0]
    }

    /// Keeps what decodes the picture: APP0 (JFIF), the colour profile (APP2), Adobe's APP14 and everything that is
    /// neither APPn nor a comment. What follows the picture (phones append clips and maps) goes.
    static func jpeg(_ b: PhnoBytes) throws -> [Edit] {
        var edits: [Edit] = []
        var hasRotation = false
        var at = 2
        while true {
            guard try b.byte(at) == 0xff else {
                throw Unreadable()
            }
            let marker = try b.byte(at + 1)
            if marker == 0xff {
                at += 1
                continue
            }
            if marker == 0xd9 {
                break
            }
            let end = try b.end(at + 2, try b.number(at + 2, 2))
            let isProfile = marker == 0xe2 && b.has(at + 4, "ICC_PROFILE\0")
            if marker == 0xe1, !hasRotation, b.has(at + 4, "Exif\0\0"), let value = self.rotation(b, at: at + 10) {
                hasRotation = true
                let head: [UInt8] = [0xff, 0xe1, 0, 34]
                let small = head + Array("Exif\0\0".utf8) + self.onlyRotation(value)
                if end - at != small.count || !b.has(at, bytes: small) {
                    edits.append(Edit(at: at, count: end - at, bytes: small))
                }
            } else if marker == 0xfe || (marker >= 0xe1 && marker <= 0xef && marker != 0xee && !isProfile) {
                edits.append(.cut(at, end))
            }
            at = end
            if marker == 0xda {
                // The scan: up to the next marker that is neither an escaped 0xff nor a restart.
                while true {
                    let next = try b.byte(at + 1)
                    if b.raw[at] == 0xff && next != 0 && next != 0xff && !(next >= 0xd0 && next <= 0xd7) {
                        break
                    }
                    at += 1
                }
            }
        }
        if at + 2 < b.count {
            edits.append(.cut(at + 2, b.count))
        }
        return edits
    }

    /// The chunks PNG and animated PNG draw with; the rest is text, times and EXIF.
    private static let pngChunks: Set<String> = [
        "IHDR", "PLTE", "IDAT", "IEND", "tRNS", "gAMA", "cHRM", "sRGB", "iCCP", "sBIT", "pHYs", "bKGD", "hIST", "sPLT", "cICP", "mDCV", "cLLI",
        "acTL", "fcTL", "fdAT"
    ]

    static func png(_ b: PhnoBytes) throws -> [Edit] {
        var edits: [Edit] = []
        var at = 8
        while true {
            let end = try b.end(at, try b.number(at, 4) + 12)
            let name = try b.name(at + 4)
            if name == "eXIf", let value = self.rotation(b, at: at + 8) {
                let body = Array("eXIf".utf8) + self.onlyRotation(value)
                let small = self.bigEndian(26) + body + self.bigEndian(self.crc(body))
                if end - at != small.count || !b.has(at, bytes: small) {
                    edits.append(Edit(at: at, count: end - at, bytes: small))
                }
            } else if !self.pngChunks.contains(name) {
                edits.append(.cut(at, end))
            }
            at = end
            if name == "IEND" {
                break
            }
        }
        if at < b.count {
            edits.append(.cut(at, b.count))
        }
        return edits
    }

    private static func bigEndian(_ value: UInt32) -> [UInt8] {
        return [24, 16, 8, 0].map { (shift: UInt32) -> UInt8 in UInt8(truncatingIfNeeded: value >> shift) }
    }

    /// PNG's CRC-32.
    private static func crc(_ bytes: [UInt8]) -> UInt32 {
        var result: UInt32 = 0xffffffff
        for byte in bytes {
            result ^= UInt32(byte)
            for _ in 0 ..< 8 {
                result = (result & 1) == 1 ? (result >> 1) ^ 0xedb88320 : result >> 1
            }
        }
        return ~result
    }

    private static let webpChunks: Set<String> = ["VP8X", "VP8 ", "VP8L", "ANIM", "ANMF", "ALPH", "ICCP"]

    static func webp(_ b: PhnoBytes) throws -> [Edit] {
        let size = try b.number(4, 4, littleEndian: true)
        let riff = try b.end(8, size)
        var edits: [Edit] = []
        var kept = 4
        var flagsAt: Int?
        var hasRotation = false
        var at = 12
        while at < riff {
            let length = try b.number(at + 4, 4, littleEndian: true)
            guard length <= riff - at - 8 else {
                throw Unreadable()
            }
            // An odd last chunk may come without its padding.
            let end = min(at + 8 + length + length % 2, riff)
            let name = try b.name(at)
            if name == "VP8X" {
                guard length > 0 else {
                    throw Unreadable()
                }
                flagsAt = at + 8
            }
            if name == "EXIF", !hasRotation, let value = self.rotation(b, at: b.has(at + 8, "Exif\0\0") ? at + 14 : at + 8) {
                hasRotation = true
                let length: [UInt8] = [26, 0, 0, 0]
                let small = Array("EXIF".utf8) + length + self.onlyRotation(value)
                kept += small.count
                if end - at != small.count || !b.has(at, bytes: small) {
                    edits.append(Edit(at: at, count: end - at, bytes: small))
                }
            } else if self.webpChunks.contains(name) {
                kept += end - at
            } else {
                edits.append(.cut(at, end))
            }
            at = end
        }
        if let flagsAt {
            // The header's "has XMP" and "has EXIF" bits.
            let old = try b.byte(flagsAt)
            var new = old & 0b11110011
            if hasRotation {
                new |= 0b1000
            }
            if new != old {
                edits.append(Edit(at: flagsAt, count: 1, bytes: [new]))
            }
        }
        if kept != size {
            edits.append(Edit(at: 4, count: 4, bytes: self.bigEndian(UInt32(truncatingIfNeeded: kept)).reversed()))
        }
        if riff < b.count {
            edits.append(.cut(riff, b.count))
        }
        return edits
    }

    /// Drops comments and application blocks (XMP); the one that makes it loop stays.
    static func gif(_ b: PhnoBytes) throws -> [Edit] {
        func table(_ flags: UInt8) -> Int {
            return flags & 0x80 == 0 ? 0 : 3 << (Int(flags & 7) + 1)
        }
        // The end of a chain of data blocks.
        func chain(_ start: Int) throws -> Int {
            var at = start
            while true {
                let size = Int(try b.byte(at))
                at += size + 1
                if size == 0 {
                    return at
                }
            }
        }
        var edits: [Edit] = []
        var at = 13 + table(try b.byte(10))
        while true {
            let block = try b.byte(at)
            if block == 0x3b {
                break
            } else if block == 0x2c {
                at = try chain(at + 11 + table(try b.byte(at + 9)))
            } else if block == 0x21 {
                let end = try chain(at + 2)
                let keep: Bool
                switch try b.byte(at + 1) {
                case 0xf9, 0x01:
                    // Timing, and text drawn on the picture.
                    keep = true
                case 0xff:
                    keep = b.has(at + 3, "NETSCAPE2.0") || b.has(at + 3, "ANIMEXTS1.0")
                default:
                    keep = false
                }
                if !keep {
                    edits.append(.cut(at, end))
                }
                at = end
            } else {
                throw Unreadable()
            }
        }
        if at + 1 < b.count {
            edits.append(.cut(at + 1, b.count))
        }
        return edits
    }
}
