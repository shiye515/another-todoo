#!/usr/bin/env python3
"""Second compile check for the Swift skeletons in design.md.

The first check (fix-dithering-add-algorithms.skeleton-check.swift) covered the pure
algorithms. This one covers the snippets that only compile inside the app's types:

  * appendix B.6  ImageLibrary.invalidateOutdatedVariantImages()
  * appendix B.7  test helpers makeCGImage(width:height:pixels:) / paletteLetter / letters()

Both are extracted verbatim from design.md and pasted into stand-in declarations that
mirror the real ones. `letters` is compiled against the real `pixelBytes` helper, which is
extracted from macos/Tests/QuantizationAlgorithmTests.swift. Nothing is retyped by hand.

Run:  python3 -I outputs/.plans/fix-dithering-add-algorithms.skeleton-check2.py
"""
import pathlib
import subprocess
import sys
import tempfile

ROOT = pathlib.Path(__file__).resolve().parents[2]
DESIGN = ROOT / "openspec/changes/fix-dithering-add-algorithms/design.md"
TESTS = ROOT / "macos/Tests/QuantizationAlgorithmTests.swift"


def fenced_block_containing(lines, needle):
    """Return the ```swift block that contains the first line matching `needle`."""
    for i, line in enumerate(lines):
        if needle in line:
            start = i
            while start > 0 and lines[start - 1].strip() != "```swift":
                start -= 1
            assert start > 0, f"{needle!r}: no opening fence"
            end = i
            while lines[end].strip() != "```":
                end += 1
            return lines[start:end]
    raise SystemExit(f"not found in design.md: {needle!r}")


def method(lines, signature_needle):
    """Return one 4-space-indented method, from its signature line to its closing brace."""
    for i, line in enumerate(lines):
        if signature_needle in line:
            end = i
            while lines[end] != "    }":
                end += 1
            return lines[i:end + 1]
    raise SystemExit(f"not found in tests: {signature_needle!r}")


design = DESIGN.read_text(encoding="utf-8").splitlines()
b6 = fenced_block_containing(design, "func invalidateOutdatedVariantImages() {")
b7 = fenced_block_containing(design, "private func makeCGImage(width: Int, height: Int, pixels:")
pixel_bytes = method(TESTS.read_text(encoding="utf-8").splitlines(), "private func pixelBytes(_ image: CGImage) throws -> [UInt8] {")
for name, snippet in (("B.6", b6), ("B.7", b7), ("pixelBytes", pixel_bytes)):
    print(f"extracted {name}: {len(snippet)} lines, first = {snippet[0].strip()[:70]}")

HARNESS_HEAD = r'''
import CoreGraphics
import Foundation
import os

// ---- stand-ins for XCTest's free functions (only the signatures the snippets use)
func XCTAssertEqual<T: Equatable>(_ a: T, _ b: T, _ message: String = "") { precondition(a == b, "XCTAssertEqual failed: \(message)") }
func XCTUnwrap<T>(_ value: T?, _ message: String = "") throws -> T {
    guard let value = value else { throw NSError(domain: "XCTUnwrap", code: 1, userInfo: [NSLocalizedDescriptionKey: message]) }
    return value
}

// ---- stand-ins for the app's types (same shape and access levels as the real declarations)
enum QuantizationPrePass: String, Hashable { case identity, lineArt }
enum QuantizationAlgorithm: String, CaseIterable { case none, floydSteinberg, atkinson, ostromoukhov }
struct QuantizationOptions: Hashable, Sendable {
    var serpentine = true
    static let standard = QuantizationOptions()
}
struct QuantizedVariant: Identifiable, Hashable {
    let id: String
    let fileName: String
    let isPlanned: Bool
    let algorithm: QuantizationAlgorithm
    let prePass: QuantizationPrePass
    let options: QuantizationOptions
    let revision: Int
    static let quantizerRevision = 2
    init(id: String, fileName: String, isPlanned: Bool, algorithm: QuantizationAlgorithm, prePass: QuantizationPrePass,
         options: QuantizationOptions = .standard, revision: Int = 1) {
        self.id = id; self.fileName = fileName; self.isPlanned = isPlanned; self.algorithm = algorithm
        self.prePass = prePass; self.options = options; self.revision = revision
    }
    static var implemented: [QuantizedVariant] { registry.filter { !$0.isPlanned } }
    static let registry = [
        QuantizedVariant(id: "plain", fileName: "quantized.png", isPlanned: false, algorithm: .none, prePass: .identity),
        QuantizedVariant(id: "floyd", fileName: "dithered.png", isPlanned: false, algorithm: .floydSteinberg, prePass: .identity,
                         revision: quantizerRevision),
        QuantizedVariant(id: "atkinson", fileName: "atkinson.png", isPlanned: false, algorithm: .atkinson, prePass: .identity,
                         revision: quantizerRevision),
        QuantizedVariant(id: "ostromoukhov", fileName: "ostromoukhov.png", isPlanned: false, algorithm: .ostromoukhov, prePass: .identity,
                         revision: quantizerRevision),
        QuantizedVariant(id: "lineart", fileName: "lineart.png", isPlanned: false, algorithm: .none, prePass: .lineArt),
        QuantizedVariant(id: "lab-floyd", fileName: "lab-floyd.png", isPlanned: false, algorithm: .floydSteinberg, prePass: .identity,
                         revision: quantizerRevision),
    ]
}
struct LibraryImage: Identifiable { let id: UUID; var selectedVariantID: String? }
struct PlatformImage {}

final class Library {
    enum ImageFile: Hashable { case processed, variant(QuantizedVariant) }
    struct Key: Hashable { let id: UUID; let file: ImageFile }
    let directory: URL
    let logger = Logger(subsystem: "test", category: "library")
    var entries: [LibraryImage] = []
    var imageCache: [Key: PlatformImage] = [:]
    init(directory: URL) { self.directory = directory }
    private func fileURL(for entry: LibraryImage, file: ImageFile) -> URL {
        let dir = directory.appendingPathComponent(entry.id.uuidString, isDirectory: true)
        switch file {
        case .processed: return dir.appendingPathComponent("processed.png")
        case .variant(let variant): return dir.appendingPathComponent(variant.fileName)
        }
    }
'''

HARNESS_MIDDLE = r'''
}

final class Helpers {
'''

HARNESS_TAIL = r'''

    func run() throws {
        // The discriminator image of appendix A.5: 8x3, row 1 = 4x gray64 then 4x gray192, rest gray128.
        var pixels: [(UInt8, UInt8, UInt8)] = []
        for y in 0..<3 {
            for x in 0..<8 {
                pixels.append((y == 1 && x < 4) ? (64, 64, 64) : ((y == 1) ? (192, 192, 192) : (128, 128, 128)))
            }
        }
        let image = try makeCGImage(width: 8, height: 3, pixels: pixels)
        let bytes = try pixelBytes(image)
        XCTAssertEqual(bytes.count, 8 * 3 * 4, "byte count")
        XCTAssertEqual(Int(bytes[(1 * 8 + 0) * 4]), 64, "row 1, x 0")
        XCTAssertEqual(Int(bytes[(1 * 8 + 7) * 4]), 192, "row 1, x 7")
        XCTAssertEqual(Int(bytes[(2 * 8 + 0) * 4]), 128, "row 2, x 0")
        print("helpers: makeCGImage/pixelBytes keep the caller's row order")

        // An output image laid out from a letter grid, read back through letters().
        let palette: [(UInt8, UInt8, UInt8)] = [(0, 0, 0), (255, 255, 255), (255, 255, 0), (255, 0, 0), (0, 0, 255), (0, 255, 0)]
        let letters6 = ["B", "W", "Y", "R", "U", "G"]
        let expected = ["WBWBWBWB", "BBBBWWWW", "WWBWBBBW"]
        let context = try XCTUnwrap(CGContext(
            data: nil, width: 8, height: 3, bitsPerComponent: 8, bytesPerRow: 8 * 4,
            space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ))
        var out = [UInt8](repeating: 255, count: 8 * 3 * 4)
        var i = 0
        for row in expected {
            for ch in row {
                let c = palette[letters6.firstIndex(of: String(ch))!]
                out[i * 4] = c.0; out[i * 4 + 1] = c.1; out[i * 4 + 2] = c.2
                i += 1
            }
        }
        out.withUnsafeBytes { _ = context.data?.copyMemory(from: $0.baseAddress!, byteCount: $0.count) }
        XCTAssertEqual(try letters(try XCTUnwrap(context.makeImage())), expected, "letters() must return the top row first")
        print("helpers: letters() returns the top row first and matches a known grid")

        // A pixel that is not one of the six palette colours must make letters() throw.
        out[0] = 37
        out.withUnsafeBytes { _ = context.data?.copyMemory(from: $0.baseAddress!, byteCount: $0.count) }
        let bad = try XCTUnwrap(context.makeImage())
        var threw = false
        do { _ = try letters(bad) } catch { threw = true }
        XCTAssertTrue(threw, "letters() must throw on a non-palette pixel")
        print("helpers: letters() rejects a non-palette pixel")

        XCTAssertTrue(paletteLetter(0, 255, 0) == "G" && paletteLetter(0, 0, 255) == "U" && paletteLetter(255, 255, 0) == "Y", "letters")
        XCTAssertTrue(paletteLetter(255, 0, 255) == nil && paletteLetter(128, 128, 128) == nil, "non-palette")
    }
}

func XCTAssertTrue(_ value: Bool, _ message: String = "") { precondition(value, "XCTAssertTrue failed: \(message)") }

func withLibrary(_ body: (Library, LibraryImage, URL) throws -> Void) throws {
    let dir = FileManager.default.temporaryDirectory.appendingPathComponent("skel2-\(UUID().uuidString)", isDirectory: true)
    try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
    let library = Library(directory: dir)
    let entry = LibraryImage(id: UUID(), selectedVariantID: nil)
    library.entries = [entry]
    try FileManager.default.createDirectory(at: dir.appendingPathComponent(entry.id.uuidString), withIntermediateDirectories: true)
    defer { try? FileManager.default.removeItem(at: dir) }
    try body(library, entry, dir)
}

func fillJunk(_ entryDir: URL) throws {
    for variant in QuantizedVariant.implemented {
        try Data("junk-\(variant.id)".utf8).write(to: entryDir.appendingPathComponent(variant.fileName))
    }
    try Data("processed".utf8).write(to: entryDir.appendingPathComponent("processed.png"))
}

func names(_ dir: URL) -> Set<String> { Set((try? FileManager.default.contentsOfDirectory(atPath: dir.path)) ?? []) }

func sidecar(_ dir: URL) throws -> String {
    try String(contentsOf: dir.appendingPathComponent("quantizer-revision.txt"), encoding: .utf8)
}

func writeSidecar(_ dir: URL, _ text: String) throws {
    try text.write(to: dir.appendingPathComponent("quantizer-revision.txt"), atomically: true, encoding: .utf8)
}

// A. first launch after the upgrade: no sidecar file at all
try withLibrary { library, entry, dir in
    let entryDir = dir.appendingPathComponent(entry.id.uuidString)
    try fillJunk(entryDir)
    library.entries[0].selectedVariantID = "floyd"
    library.imageCache[Library.Key(id: entry.id, file: .variant(QuantizedVariant.registry[0]))] = PlatformImage()
    library.imageCache[Library.Key(id: entry.id, file: .processed)] = PlatformImage()
    library.invalidateOutdatedVariantImages()
    let n = names(entryDir)
    let kept = ["quantized.png", "lineart.png"].allSatisfy(n.contains)
    let deleted = ["dithered.png", "atkinson.png", "ostromoukhov.png", "lab-floyd.png"].allSatisfy { !n.contains($0) }
    XCTAssertTrue(kept, "revision-1 variants must survive a missing sidecar; dir = \(n.sorted())")
    XCTAssertTrue(deleted, "revision-2 variants must be deleted; dir = \(n.sorted())")
    XCTAssertTrue(n.contains("processed.png"), "processed.png must survive")
    XCTAssertEqual(library.entries[0].selectedVariantID, "floyd", "selection must survive")
    XCTAssertEqual(library.imageCache.count, 1, "only the processed cache entry may survive")
    XCTAssertEqual(try sidecar(dir), "2", "sidecar must record the current revision")
    print("A  no sidecar       : kept plain+lineart, deleted the revision-2 variants, selection intact, sidecar=2")

    // B. a second call is a no-op
    try fillJunk(entryDir)
    library.invalidateOutdatedVariantImages()
    XCTAssertTrue(names(entryDir).contains("dithered.png"), "second call must not delete anything")
    print("B  sidecar == current: no-op")

    // C. a library that recorded revision 1
    try writeSidecar(dir, "1")
    library.invalidateOutdatedVariantImages()
    let n2 = names(entryDir)
    XCTAssertTrue(!n2.contains("dithered.png") && n2.contains("quantized.png") && n2.contains("lineart.png"), "stored 1")
    XCTAssertEqual(try Data(contentsOf: entryDir.appendingPathComponent("quantized.png")), Data("junk-plain".utf8), "plain untouched")
    XCTAssertEqual(try sidecar(dir), "2", "sidecar")
    print("C  sidecar == 1      : deleted the revision-2 variants only, plain bytes untouched, sidecar=2")

    // D. an unparsable sidecar counts as revision 1
    try fillJunk(entryDir)
    try writeSidecar(dir, "abc")
    library.invalidateOutdatedVariantImages()
    XCTAssertTrue(!names(entryDir).contains("dithered.png") && names(entryDir).contains("quantized.png"), "garbage sidecar")
    XCTAssertEqual(try sidecar(dir), "2", "sidecar")
    print("D  unparsable sidecar: treated as 1")

    // E. whitespace around the number is tolerated
    try fillJunk(entryDir)
    try writeSidecar(dir, " 2\n")
    library.invalidateOutdatedVariantImages()
    XCTAssertTrue(names(entryDir).contains("dithered.png"), "stored 2 with whitespace")
    print("E  sidecar ' 2\\n'    : equals current, no-op")

    // F. a sidecar from a newer build (downgrade): nothing has a higher revision, so nothing is deleted
    try fillJunk(entryDir)
    try writeSidecar(dir, "3")
    library.invalidateOutdatedVariantImages()
    XCTAssertTrue(names(entryDir).contains("dithered.png") && names(entryDir).contains("quantized.png"), "stored 3")
    XCTAssertEqual(try sidecar(dir), "2", "sidecar")
    print("F  sidecar == 3      : nothing deleted, sidecar rewritten to 2")
}

// G. an empty library on a fresh install still gets the sidecar
try withLibrary { library, _, dir in
    library.entries = []
    library.invalidateOutdatedVariantImages()
    XCTAssertEqual(try sidecar(dir), "2", "sidecar")
    print("G  empty library     : sidecar written")
}

try Helpers().run()
print("ALL SNIPPETS COMPILED AND RAN")
'''

with tempfile.TemporaryDirectory(prefix="skeleton-check2-") as tmp:
    harness = pathlib.Path(tmp) / "main.swift"
    harness.write_text(
        "\n".join(
            [
                HARNESS_HEAD.rstrip("\n"),
                *b6,
                HARNESS_MIDDLE.rstrip("\n"),
                *pixel_bytes,
                "",
                *b7,
                HARNESS_TAIL.lstrip("\n"),
            ]
        ),
        encoding="utf-8",
    )
    result = subprocess.run(["swift", str(harness)], capture_output=True, text=True)
    sys.stdout.write(result.stdout)
    sys.stderr.write(result.stderr)
    print(f"exit status: {result.returncode}")
    sys.exit(result.returncode)
