import CImPro

extension ImgRgb {
    /// Gives temporary read-only access to the packed R/G/B byte buffer.
    public func withUnsafeBytes<Result>(
        _ body: (UnsafeBufferPointer<UInt8>) throws -> Result
    ) rethrows -> Result {
        assertInvariants()
        return try body(UnsafeBufferPointer(start: mutablePointer.pointee.pixels, count: byteCount))
    }

    /// Gives temporary mutable access to the packed R/G/B byte buffer.
    public func withUnsafeMutableBytes<Result>(
        _ body: (UnsafeMutableBufferPointer<UInt8>) throws -> Result
    ) rethrows -> Result {
        assertInvariants()
        return try body(UnsafeMutableBufferPointer(start: mutablePointer.pointee.pixels, count: byteCount))
    }

    /// Copies all bytes into a Swift array.
    public func readBytes() -> [UInt8] {
        withUnsafeBytes { Array($0) }
    }

    /// Replaces all bytes from a row-major Swift array of length `cols * rows * 3`.
    public func replaceBytes(_ bytes: [UInt8]) throws {
        guard bytes.count == byteCount else {
            throw ImProError.invalidElementCount(expected: byteCount, actual: bytes.count)
        }
        withUnsafeMutableBytes { dst in
            bytes.withUnsafeBufferPointer { src in
                guard let dstBase = dst.baseAddress, let srcBase = src.baseAddress else {
                    preconditionFailure("non-empty image buffers must expose base addresses")
                }
                dstBase.update(from: srcBase, count: dst.count)
            }
        }
    }

    /// Returns the i-th RGB pixel triplet.
    public func pixel(at i: Int) -> Rgb {
        precondition(i >= 0 && i < count, "pixel index out of range")
        return withUnsafeBytes { bytes in
            Rgb(r: bytes[i * 3], g: bytes[i * 3 + 1], b: bytes[i * 3 + 2])
        }
    }

    /// Writes the i-th RGB pixel triplet.
    public func setPixel(at i: Int, to value: Rgb) {
        precondition(i >= 0 && i < count, "pixel index out of range")
        withUnsafeMutableBytes { bytes in
            bytes[i * 3] = value.r
            bytes[i * 3 + 1] = value.g
            bytes[i * 3 + 2] = value.b
        }
    }

    /// Deinterleaves this image into three pre-allocated grayscale planes
    /// (red, green, blue). All three destinations must share this image's
    /// dimensions and must be three distinct, non-aliasing images.
    public func splitChannels(red: GrayImage, green: GrayImage, blue: GrayImage) throws {
        guard red.dimensions == dimensions else {
            throw ImProError.incompatibleDimensions(expected: dimensions, actual: red.dimensions)
        }
        guard green.dimensions == dimensions else {
            throw ImProError.incompatibleDimensions(expected: dimensions, actual: green.dimensions)
        }
        guard blue.dimensions == dimensions else {
            throw ImProError.incompatibleDimensions(expected: dimensions, actual: blue.dimensions)
        }
        if red === green || red === blue || green === blue {
            throw ImProError.aliasingNotSupported("splitChannels")
        }
        impro_rgb_split_channels(
            UnsafePointer(mutablePointer),
            red.mutablePointer,
            green.mutablePointer,
            blue.mutablePointer
        )
    }

    /// Convenience wrapper around `splitChannels(...)` that allocates the three
    /// destination planes and returns them as `(red, green, blue)`.
    public func split() throws -> (red: GrayImage, green: GrayImage, blue: GrayImage) {
        let red = try GrayImage(cols: cols, rows: rows)
        let green = try GrayImage(cols: cols, rows: rows)
        let blue = try GrayImage(cols: cols, rows: rows)
        try splitChannels(red: red, green: green, blue: blue)
        return (red, green, blue)
    }

    func assertInvariants() {
        precondition(mutablePointer.pointee.cols == dimensions.cols, "ImgRgb column count must be immutable")
        precondition(mutablePointer.pointee.rows == dimensions.rows, "ImgRgb row count must be immutable")
        precondition(count == Int(dimensions.cols) * Int(dimensions.rows), "ImgRgb size must equal cols * rows")
        precondition(mutablePointer.pointee.pixels != nil, "ImgRgb pixel storage must be allocated")
    }
}
