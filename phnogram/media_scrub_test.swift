// Checks that pictures and videos lose place, time and device before they are uploaded. On a Mac:
//
//   swiftc -parse-as-library phnogram/media_scrub_test.swift \
//     submodules/TelegramCore/Sources/Network/Phno{Media,Video}Scrub.swift -o /tmp/scrub && /tmp/scrub

import CoreGraphics
import Foundation
import ImageIO

typealias Bytes = [UInt8]

let place = "+52.3702+004.8952/"
let model = "PhoneModelX"
let date = "2026:12:22 10:00:00"
let secrets = [place, model, date]

var failures = 0

func check(_ condition: Bool, _ what: String) {
    if !condition {
        failures += 1
        print("FAILED: \(what)")
    }
}

func t(_ text: String) -> Bytes {
    return Bytes(text.utf8)
}

func z(_ count: Int) -> Bytes {
    return Bytes(repeating: 0, count: count)
}

func n(_ value: Int, _ size: Int) -> Bytes {
    return (0 ..< size).map { (i: Int) -> UInt8 in UInt8(truncatingIfNeeded: value >> (8 * (size - 1 - i))) }
}

func j(_ parts: Bytes...) -> Bytes {
    return parts.flatMap { $0 }
}

func find(_ text: String, in bytes: Bytes) -> Int? {
    return Data(bytes).range(of: Data(text.utf8))?.lowerBound
}

func strip(_ bytes: Bytes) -> Bytes {
    do {
        return Bytes(try PhnoMediaScrub.clean(Data(bytes)))
    } catch {
        check(false, "could not be cleaned: \(error)")
        return bytes
    }
}

func checkSecrets(_ before: Bytes, _ after: Bytes, _ what: String) {
    for secret in secrets {
        check(find(secret, in: before) != nil, "\(what): the test file has \(secret)")
        check(find(secret, in: after) == nil, "\(what): \(secret) is gone")
    }
    check(strip(after) == after, "\(what): cleaning again changes nothing")
}

func checkInPlace(_ before: Bytes, _ after: Bytes, _ kept: [String], _ what: String) {
    check(before.count == after.count, "\(what): same size")
    for text in kept {
        check(find(text, in: before) != nil && find(text, in: before) == find(text, in: after), "\(what): \(text) stays where it is")
    }
}

/// EXIF that turns the picture (6: a phone held upright) and says where, when and with what it was taken.
func exif(_ orientation: UInt8 = 6) -> Bytes {
    let head = j(t("MM"), [0, 0x2a, 0, 0, 0, 8, 0, 2])
    let maker = j(n(0x010f, 2), [0, 2, 0, 0, 0, 1], [0, 0, 0, 60])
    let turn = j(n(0x0112, 2), [0, 3, 0, 0, 0, 1], [0, orientation, 0, 0])
    return j(head, maker, turn, z(4), t(model), [0], t(date), [0], t(place))
}

func onlyTurn(_ orientation: UInt8) -> Bytes {
    return j(t("II"), [0x2a, 0, 8, 0, 0, 0, 1, 0, 0x12, 1, 3, 0, 1, 0, 0, 0, orientation, 0, 0, 0, 0, 0, 0, 0])
}

func testJpeg() {
    func segment(_ marker: UInt8, _ body: Bytes) -> Bytes {
        return j([0xff, marker], n(body.count + 2, 2), body)
    }
    let start = j([0xff, 0xd8], segment(0xe0, t("JFIF\0")))
    let profile = segment(0xe2, j(t("ICC_PROFILE\0"), [1, 1], t("Display P3")))
    let image = j(segment(0xdb, t("table")), segment(0xda, t("scan")), [1, 0xff, 0, 0xff, 0xd0, 2, 0xff, 0xd9])
    let xmp = segment(0xe1, t("http://ns.adobe.com/xap/1.0/\0" + place))
    let old = segment(0xe1, j(t("Exif\0\0"), exif()))
    let jpeg = j(start, old, xmp, profile, segment(0xed, t(date)), segment(0xfe, t(model)), image, t("clip " + place))
    let clean = strip(jpeg)
    checkSecrets(jpeg, clean, "JPEG")
    let turn = segment(0xe1, j(t("Exif\0\0"), onlyTurn(6)))
    check(clean == j(start, turn, profile, image), "JPEG keeps its rotation and colour profile only")
}

func testPngWebpGif() {
    func chunk(_ name: String, _ body: Bytes) -> Bytes {
        return j(n(body.count, 4), t(name), body, z(4))
    }
    let start = j([0x89], t("PNG\r\n"), [0x1a], t("\n"), chunk("IHDR", t("size")), chunk("iCCP", t("Display P3")))
    let rest = j(chunk("IDAT", t("data")), chunk("IEND", []))
    let png = j(start, chunk("tEXt", t(place)), chunk("tIME", t(date)), chunk("eXIf", exif(1)), rest, t(model))
    check(strip(png) == j(start, rest), "PNG keeps the picture only")
    let turned = j(start, chunk("eXIf", exif(6)), rest)
    checkSecrets(turned, strip(turned), "PNG")
    // The checksum is the one Python's zlib gives for this chunk.
    check(strip(turned) == j(start, n(26, 4), t("eXIf"), onlyTurn(6), n(0xb7481129, 4), rest), "PNG keeps its rotation")

    func riff(_ name: String, _ body: Bytes) -> Bytes {
        return j(t(name), n(body.count, 4).reversed(), body, z(body.count % 2))
    }
    func webp(_ flags: UInt8, _ parts: Bytes...) -> Bytes {
        return riff("RIFF", j(t("WEBP"), riff("VP8X", j([flags], z(9))), parts.flatMap { $0 }))
    }
    let picture = j(riff("ICCP", t("Display P3")), riff("VP8 ", t("data")))
    let upright = webp(0x2c, picture, riff("EXIF", exif(1)), riff("XMP ", t(place)))
    check(strip(upright) == webp(0x20, picture), "WebP keeps the picture only")
    let rotated = webp(0x2c, picture, riff("EXIF", exif(8)), riff("XMP ", t(place)))
    checkSecrets(rotated, strip(rotated), "WebP")
    check(strip(rotated) == webp(0x28, picture, riff("EXIF", onlyTurn(8))), "WebP keeps its rotation")

    let head = j(t("GIF89a"), [1, 0, 1, 0, 0, 0, 0], [0x21, 0xff, 11], t("NETSCAPE2.0"), [3, 1, 0, 0, 0])
    let frame = j([0x2c, 0, 0, 0, 0, 1, 0, 1, 0, 0, 2, 4], t("data"), [0, 0x3b])
    let gif = j(head, [0x21, 0xfe, UInt8(place.utf8.count)], t(place), [0], frame)
    check(strip(gif) == j(head, frame), "GIF loses its comments")
}

func box(_ name: String, _ parts: Bytes...) -> Bytes {
    let body = parts.flatMap { $0 }
    return j(n(body.count + 8, 4), t(name), body)
}

func track(_ handler: String, _ entry: Bytes, _ offset: Int = 0, _ length: Int = 0) -> Bytes {
    let descriptions = box("stsd", n(1, 8), entry)
    let sizes = box("stsz", z(4), n(length, 4), n(1, 4))
    let runs = box("stsc", n(1, 8), n(1, 4), n(1, 4), n(1, 4))
    let offsets = box("stco", n(1, 8), n(offset, 4))
    let table = box("stbl", descriptions, sizes, runs, offsets)
    let link = box("dinf", box("dref", n(1, 8), box("url ", n(1, 4))))
    let header = box("tkhd", z(4), t(String(date.prefix(8))), t("rotated!"))
    let times = box("mdhd", [1, 0, 0, 0], t(String(date.prefix(16))), t("scale"))
    let kind = box("hdlr", z(8), t(handler), z(12), t(model), [0])
    let media = box("mdia", times, kind, box("minf", box("vmhd", t("mode")), link, table))
    return box("trak", header, media, box("udta", t(place)))
}

func video(_ others: (Int) -> Bytes = { _ in [] }) -> Bytes {
    let start = box("ftyp", t("qt  "))
    let data = box("mdat", t("frames"), t(place), t("subtitle"))
    let dataAt = start.count + 8
    let encoder = j([UInt8(model.utf8.count)], t(model), z(20))
    let picture = box("avc1", z(42), encoder, [0, 24, 255, 255], t("colr P3"))
    let header = box("mvhd", z(4), t(String(date.prefix(8))), t("speed"))
    let user = box("udta", box("loci", t(place)), box("mak ", t(model)), box("day ", t(date)))
    let meta = box("meta", box("ilst", t(place), t(model)))
    let movie = box("moov", header, track("vide", picture, dataAt, 6), others(dataAt), user, meta)
    return j(start, data, movie, box("uuid", t(place)), box("sefd", t(model)))
}

func testVideo() {
    let before = video { track("meta", box("mebx", t(model)), $0 + 6, place.utf8.count) }
    let after = strip(before)
    checkSecrets(before, after, "video")
    check(find(String(date.prefix(8)), in: after) == nil, "video: the times are gone")
    checkInPlace(before, after, ["frames", "rotated!", "scale", "speed", "colr P3", "vide", "moov"], "video")

    let at = 6 + place.utf8.count
    let subtitles = video { track("sbtl", box("tx3g", t("style")), $0 + at, 8) }
    check(find("subtitle", in: strip(subtitles)) != nil, "subtitles stay")
    var log = subtitles
    log.replaceSubrange(find("subtitle", in: log)! ..< find("subtitle", in: log)! + 8, with: t("GPS(4,52"))
    check(find("GPS(4,52", in: strip(log)) == nil, "the flight log of a drone goes")

    let output = NSTemporaryDirectory() + "phno-scrub-test"
    let input = output + "-in"
    FileManager.default.createFile(atPath: input, contents: Data(before))
    check((try? PhnoMediaScrub.clean(path: input, output: output)) == true, "a file on disk is cleaned")
    check(FileManager.default.contents(atPath: output) == Data(after), "file and memory give the same")
    check((try? PhnoMediaScrub.clean(path: output, output: input)) == false, "a clean file is sent as it is")
}

func testHeic() {
    func info(_ id: UInt8, _ kind: String) -> Bytes {
        return box("infe", [2, 0, 0, 0, 0, id, 0, 0], t(kind), [0])
    }
    func location(_ id: UInt8, _ at: Int, _ length: Int) -> Bytes {
        return j([0, id, 0, 0, 0, 1], n(at, 4), n(length, 4))
    }
    func build(_ exifAt: Int) -> (Int, Bytes) {
        let data = j(z(4), exif(), t(date))
        let items = box("iinf", [0, 0, 0, 0, 0, 3], info(1, "hvc1"), info(2, "Exif"), info(3, "mime"))
        let first = location(1, exifAt - 6, 6)
        let second = location(2, exifAt, data.count)
        let third = location(3, exifAt + data.count, place.utf8.count)
        let places = box("iloc", [0, 0, 0, 0, 0x44, 0, 0, 3], first, second, third)
        let start = j(box("ftyp", t("heic")), box("meta", z(4), items, box("iprp", t("irot"), t("Display P3")), places))
        return (start.count + 8 + 6, j(start, box("mdat", t("pixels"), data, t(place))))
    }
    let before = build(build(0).0).1
    let after = strip(before)
    checkSecrets(before, after, "HEIC")
    checkInPlace(before, after, ["pixels", "irotDisplay P3", "hvc1"], "HEIC")
}

func testMatroska() {
    func element(_ id: Bytes, _ body: Bytes) -> Bytes {
        return j(id, [1], n(body.count, 7), body)
    }
    let open: Bytes = [1, 255, 255, 255, 255, 255, 255, 255]
    let information = j(element([0x44, 0x89], t("duration")), element([0x4d, 0x80], t(model)), element([0x44, 0x61], t(date)))
    let tracks = element([0x16, 0x54, 0xae, 0x6b], element([0xae], element([0x83], [1])))
    let head = j(element([0x1a, 0x45, 0xdf, 0xa3], t("webm")), [0x18, 0x53, 0x80, 0x67], open)
    let cluster = j([0x1f, 0x43, 0xb6, 0x75], open, element([0xa3], t("frames")))
    let before = j(head, element([0x15, 0x49, 0xa9, 0x66], information), tracks, cluster, element([0x12, 0x54, 0xc3, 0x67], t(place)))
    let after = strip(before)
    checkSecrets(before, after, "WebM")
    checkInPlace(before, after, ["frames", "duration"], "WebM")
}

/// The server, the web app and the Android app check the same file.
func testSound() {
    guard let file = FileManager.default.contents(atPath: "phnogram/place.m4a") else {
        check(false, "run this from the top folder: phnogram/place.m4a is missing")
        return
    }
    let memo = Bytes(file)
    let after = strip(memo)
    for secret in [place, model, "2026-12-22"] {
        check(find(secret, in: memo) != nil && find(secret, in: after) == nil, "voice memo: \(secret) is gone")
    }
    checkInPlace(memo, after, ["frames", "length", "Morning Song", "The Artist", "The Album", "trkn", "cover", "mdirappl"], "voice memo")
    check(!after.contains(0xd7), "voice memo: the times are gone")
    check(strip(after) == after, "voice memo: cleaning again changes nothing")
}

func testOtherFiles() {
    let long = " and thirty-two more bytes of text"
    let files = [t("%PDF-1.7" + model + long), t("PK\u{3}\u{4}" + model + long), t("ID3" + model + long), t("The free " + model + long)]
    for bytes in files {
        check(strip(bytes) == bytes, "documents and MP3 are not touched")
        check(PhnoMediaScrub.canStream(head: Data(bytes.prefix(32))), "documents and MP3 are sent while they load")
    }
    check(!PhnoMediaScrub.canStream(head: Data(z(32))), "a file whose start is not there yet waits")
    check(!PhnoMediaScrub.canStream(head: Data(video().prefix(32))), "a video waits until it is complete")
    for bytes in [Bytes(video().dropLast(3)), j(t("II"), [0x2a, 0], t(model)), t("RIFF1234AVI " + model)] {
        check((try? PhnoMediaScrub.clean(Data(bytes))) == nil, "what cannot be cleaned is refused")
    }
}

/// Pictures the system itself writes and reads, with GPS and camera data.
func testRealPictures() {
    let context = CGContext(data: nil, width: 40, height: 20, bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpace(name: CGColorSpace.displayP3)!, bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)!
    context.setFillColor(red: 1, green: 0.5, blue: 0, alpha: 1)
    context.fill(CGRect(x: 0, y: 0, width: 20, height: 20))
    let image = context.makeImage()!
    let gps: [CFString: Any] = [kCGImagePropertyGPSLatitude: 52.37, kCGImagePropertyGPSLatitudeRef: "N", kCGImagePropertyGPSLongitude: 4.89, kCGImagePropertyGPSLongitudeRef: "E"]
    let tiff: [CFString: Any] = [kCGImagePropertyTIFFModel: model, kCGImagePropertyTIFFDateTime: date]
    let camera: [CFString: Any] = [kCGImagePropertyExifDateTimeOriginal: date]
    let properties: [CFString: Any] = [kCGImagePropertyOrientation: 6, kCGImagePropertyGPSDictionary: gps, kCGImagePropertyTIFFDictionary: tiff, kCGImagePropertyExifDictionary: camera]
    for type in ["public.jpeg", "public.png", "public.heic", "public.tiff"] {
        let result = NSMutableData()
        guard let destination = CGImageDestinationCreateWithData(result as CFMutableData, type as CFString, 1, nil) else {
            print("skipped: this Mac cannot write \(type)")
            continue
        }
        CGImageDestinationAddImage(destination, image, properties as CFDictionary)
        guard CGImageDestinationFinalize(destination) else {
            print("skipped: this Mac cannot write \(type)")
            continue
        }
        let before = read(result as Data)
        check(before[kCGImagePropertyGPSDictionary] != nil, "\(type): the test picture has a place")
        guard let data = try? PhnoMediaScrub.clean(result as Data) else {
            check(false, "\(type): could not be cleaned")
            continue
        }
        let after = read(data)
        check(after[kCGImagePropertyGPSDictionary] == nil, "\(type): the place is gone")
        let device = (after[kCGImagePropertyTIFFDictionary] as? [CFString: Any])?[kCGImagePropertyTIFFModel]
        check(device == nil && find(model, in: Bytes(data)) == nil, "\(type): the device is gone")
        let time = (after[kCGImagePropertyExifDictionary] as? [CFString: Any])?[kCGImagePropertyExifDateTimeOriginal]
        check(time == nil && find(date, in: Bytes(data)) == nil, "\(type): the time is gone")
        check(after[kCGImagePropertyOrientation] as? Int == 6, "\(type): the rotation stays")
        check(after[kCGImagePropertyProfileName] as? String == before[kCGImagePropertyProfileName] as? String, "\(type): the colour profile stays")
        check(after[kCGImagePropertyPixelWidth] as? Int == 40, "\(type): the picture still opens")
    }
}

func read(_ data: Data) -> [CFString: Any] {
    guard let source = CGImageSourceCreateWithData(data as CFData, nil), CGImageSourceCreateImageAtIndex(source, 0, nil) != nil else {
        return [:]
    }
    return CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any] ?? [:]
}

@main
struct MediaScrubTest {
    static func main() {
        testJpeg()
        testPngWebpGif()
        testVideo()
        testHeic()
        testMatroska()
        testSound()
        testOtherFiles()
        testRealPictures()
        print(failures == 0 ? "pictures and videos lose place, time and device" : "\(failures) checks failed")
        exit(failures == 0 ? 0 : 1)
    }
}
