import Foundation

/// One picture from a `Pictures/world-NN.sfpx` pack: a square of palette indices, one per grain.
public struct Picture: Sendable {
    public enum Kind: UInt8, Sendable { case level = 0, bonus = 1 }
    public let level: Int
    public let kind: Kind
    public let size: Int
    /// Colours as 0xRRGGBB, in the order the level's jar colours (`Jar.c`) index.
    public let palette: [UInt32]
    /// size x size palette indices, row by row, top row first.
    public let pixels: [UInt8]

    public func index(x: Int, y: Int) -> UInt8 { pixels[y * size + x] }
}

public enum PicturePackError: Error, Equatable { case badMagic, badVersion(Int), truncated, badIndex(level: Int), badLength(level: Int) }

/// Reads the SFPX format written by tools/export/levels.js (docs/DATA.md).
public enum PicturePack {
    public static func read(_ data: Data) throws -> [Picture] {
        let b = [UInt8](data)
        var o = 0
        func need(_ n: Int) throws { if o + n > b.count { throw PicturePackError.truncated } }
        func u8() throws -> Int { try need(1); defer { o += 1 }; return Int(b[o]) }
        func u16() throws -> Int { try need(2); defer { o += 2 }; return Int(b[o]) | Int(b[o + 1]) << 8 }
        func u32() throws -> Int { let lo = try u16(); return lo | (try u16()) << 16 }
        try need(4)
        guard b[0] == 0x53, b[1] == 0x46, b[2] == 0x50, b[3] == 0x58 else { throw PicturePackError.badMagic }
        o = 4
        let version = try u16()
        guard version == 1 else { throw PicturePackError.badVersion(version) }
        let count = try u16()
        var out: [Picture] = []
        out.reserveCapacity(count)
        for _ in 0..<count {
            let n = try u32(), kind = try u8(), size = try u16(), colours = try u8()
            var palette: [UInt32] = []
            for _ in 0..<colours { let r = try u8(), g = try u8(), bl = try u8(); palette.append(UInt32(r << 16 | g << 8 | bl)) }
            let runs = try u32()
            var px = [UInt8](); px.reserveCapacity(size * size)
            for _ in 0..<runs {
                let len = try u16(), ix = try u8()
                guard ix < colours else { throw PicturePackError.badIndex(level: n) }
                px.append(contentsOf: repeatElement(UInt8(ix), count: len))
            }
            guard px.count == size * size else { throw PicturePackError.badLength(level: n) }
            out.append(Picture(level: n, kind: Picture.Kind(rawValue: UInt8(kind)) ?? .level, size: size, palette: palette, pixels: px))
        }
        return out
    }

    public static func world(_ w: Int, at dir: URL) throws -> [Picture] {
        try read(Data(contentsOf: dir.appendingPathComponent(String(format: "world-%02d.sfpx", w + 1))))
    }
}

/// The sand a level starts with: its picture scaled to the grid, minus the raised floor. Cell values follow the
/// golden-fixture hash: a palette index for sand, 0xFE for floor (wall), 0xFF for empty.
public struct StartGrid: Sendable {
    public static let wall: UInt8 = 0xFE, empty: UInt8 = 0xFF
    public let width: Int, height: Int
    public var cells: [UInt8]

    public init(picture: Picture, floorDepth: [Int], width: Int = 192, height: Int = 192) {
        self.width = width; self.height = height
        var c = [UInt8](repeating: StartGrid.empty, count: width * height)
        for y in 0..<height {
            let ay = y * picture.size / height
            for x in 0..<width {
                c[y * width + x] = y >= height - floorDepth[x] ? StartGrid.wall : picture.pixels[ay * picture.size + x * picture.size / width]
            }
        }
        cells = c
    }

    public var sandCount: Int { cells.reduce(0) { $0 + ($1 < 0xF0 ? 1 : 0) } }

    /// FNV-1a (32-bit) over every cell, row by row: the same hash as the exporter's startHash.
    public var hash: UInt32 { FNV.hash(cells) }
}

public enum FNV {
    public static let offset: UInt32 = 2166136261, prime: UInt32 = 16777619
    @inlinable public static func add(_ h: UInt32, _ byte: UInt8) -> UInt32 { (h ^ UInt32(byte)) &* prime }
    public static func hash(_ bytes: [UInt8]) -> UInt32 { bytes.reduce(offset) { add($0, $1) } }
    public static func hex(_ h: UInt32) -> String {
        let s = String(h, radix: 16); return String(repeating: "0", count: 8 - s.count) + s
    }
}
