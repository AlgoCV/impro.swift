import CImPro

extension BinaryImage {
    /// Gives temporary read-only access to the packed word buffer.
    public func withUnsafeWords<Result>(
        _ body: (UnsafeBufferPointer<UInt32>) throws -> Result
    ) rethrows -> Result {
        assertInvariants()
        return try body(UnsafeBufferPointer(start: mutablePointer.pointee.pixels, count: wordCount))
    }

    /// Gives temporary mutable access to the packed word buffer.
    public func withUnsafeMutableWords<Result>(
        _ body: (UnsafeMutableBufferPointer<UInt32>) throws -> Result
    ) rethrows -> Result {
        assertInvariants()
        return try body(UnsafeMutableBufferPointer(start: mutablePointer.pointee.pixels, count: wordCount))
    }

    /// Copies all packed storage words into a Swift array.
    public func readWords() -> [UInt32] {
        withUnsafeWords { Array($0) }
    }

    /// Replaces all packed storage words from a Swift array.
    public func replaceWords(_ words: [UInt32]) throws {
        guard words.count == wordCount else {
            throw ImProError.invalidElementCount(expected: wordCount, actual: words.count)
        }

        withUnsafeMutableWords { dst in
            words.withUnsafeBufferPointer { src in
                guard let dstBase = dst.baseAddress, let srcBase = src.baseAddress else {
                    preconditionFailure("non-empty image buffers must expose base addresses")
                }
                dstBase.update(from: srcBase, count: wordCount)
            }
        }
    }

    /// Reads a single unpacked bit.
    public func bit(row: UInt16, col: UInt16) throws -> Bool {
        try requireInBounds(row: row, col: col)
        return withUnsafeWords { words in
            let word = words[wordIndex(row: row, col: col)]
            return (word & bitMask(col: col)) != 0
        }
    }

    /// Writes a single unpacked bit.
    public func setBit(row: UInt16, col: UInt16, to value: Bool = true) throws {
        try requireInBounds(row: row, col: col)
        withUnsafeMutableWords { words in
            let index = wordIndex(row: row, col: col)
            let mask = bitMask(col: col)
            words[index] = value ? (words[index] | mask) : (words[index] & ~mask)
        }
    }

    /// Applies an in-place packed binary operation using `source`.
    public func apply(_ operation: BinaryOperation, source: BinaryImage) throws {
        try requireSameDimensions(as: source)
        operation.apply(dst: mutablePointer, src: UnsafePointer(source.mutablePointer))
    }

    /// Applies bitwise NOT in place and clears row padding bits.
    public func invert() {
        impro_bw_not(mutablePointer)
    }

    /// Labels connected foreground components into `destination`.
    public func segment(into destination: GrayImage, connection: SegConn) throws {
        try destination.requireSameDimensions(as: dimensions)
        connection.apply(src: UnsafePointer(mutablePointer), dst: destination.mutablePointer)
    }

    /// Creates a grayscale label image from binary connected components.
    public func segmented(connection: SegConn) throws -> GrayImage {
        let destination = try GrayImage(cols: cols, rows: rows)
        try segment(into: destination, connection: connection)
        return destination
    }

    /// Fills holes in foreground components from `source` into this image.
    public func fillHoles(source: BinaryImage, connection: SegConn) throws {
        try requireSameDimensions(as: source)
        switch connection {
        case .cross:
            impro_bw_fill_holes4(source.mutablePointer, mutablePointer)
        case .square:
            impro_bw_fill_holes8(source.mutablePointer, mutablePointer)
        }
    }

    /// Creates a binary image by filling holes in this image.
    public func filledHoles(connection: SegConn) throws -> BinaryImage {
        let destination = try BinaryImage(cols: cols, rows: rows)
        try destination.fillHoles(source: self, connection: connection)
        return destination
    }

    /// Applies binary erosion from `source` into this image.
    public func erode(source: BinaryImage, shape: BinaryShape) throws {
        try applyMorphology("erosion", source: source) {
            impro_bw_erode(mutablePointer, source.mutablePointer, shape.opaquePointer)
        }
    }

    /// Applies binary dilation from `source` into this image.
    public func dilate(source: BinaryImage, shape: BinaryShape) throws {
        try applyMorphology("dilation", source: source) {
            impro_bw_dilate(mutablePointer, source.mutablePointer, shape.opaquePointer)
        }
    }

    /// Creates a binary image by eroding this image with `shape`.
    public func eroded(using shape: BinaryShape) throws -> BinaryImage {
        let destination = try BinaryImage(cols: cols, rows: rows)
        try destination.erode(source: self, shape: shape)
        return destination
    }

    /// Creates a binary image by dilating this image with `shape`.
    public func dilated(using shape: BinaryShape) throws -> BinaryImage {
        let destination = try BinaryImage(cols: cols, rows: rows)
        try destination.dilate(source: self, shape: shape)
        return destination
    }

    /// Expands this packed binary image into the existing grayscale `destination`.
    ///
    /// Each set bit becomes byte `255`, each cleared bit becomes byte `0`.
    public func toGray(into destination: GrayImage) throws {
        try requireSameDimensions(as: destination.dimensions)
        impro_bw_to_gray(mutablePointer, destination.mutablePointer)
    }

    /// Creates an 8-bit grayscale image by expanding this packed binary image.
    public func toGray() throws -> GrayImage {
        let destination = try GrayImage(cols: cols, rows: rows)
        try toGray(into: destination)
        return destination
    }

    /// Applies binary skeletonization (thinning) from `source` into this image.
    public func skeletonize(source: BinaryImage) throws {
        try requireSameDimensions(as: source)
        impro_bw_skeletonize(source.mutablePointer, mutablePointer)
    }

    /// Creates a binary image by skeletonizing this image.
    public func skeletonized() throws -> BinaryImage {
        let destination = try BinaryImage(cols: cols, rows: rows)
        try destination.skeletonize(source: self)
        return destination
    }

    func requireSameDimensions(as source: BinaryImage) throws {
        try requireSameDimensions(as: source.dimensions)
    }

    func requireSameDimensions(as actual: ImageDimensions) throws {
        guard dimensions == actual else {
            throw ImProError.incompatibleDimensions(expected: dimensions, actual: actual)
        }
    }

    private func applyMorphology(
        _ operation: String,
        source: BinaryImage,
        body: () -> Void
    ) throws {
        try requireSameDimensions(as: source)
        guard self !== source else { throw ImProError.aliasingNotSupported(operation) }
        body()
    }

    private func requireInBounds(row: UInt16, col: UInt16) throws {
        guard row < rows, col < cols else {
            throw ImProError.indexOutOfBounds(row: row, col: col, dimensions: dimensions)
        }
    }

    private func wordIndex(row: UInt16, col: UInt16) -> Int {
        Int(row) * Int(stride) + Int(col >> 5)
    }

    private func bitMask(col: UInt16) -> UInt32 {
        UInt32(1) << UInt32(col & 31)
    }

    func assertInvariants() {
        precondition(mutablePointer.pointee.cols == dimensions.cols, "ImgBw column count must be immutable")
        precondition(mutablePointer.pointee.rows == dimensions.rows, "ImgBw row count must be immutable")
        precondition(mutablePointer.pointee.stride == stride, "ImgBw stride must be immutable")
        precondition(wordCount == Int(mutablePointer.pointee.total_words), "ImgBw word count must be immutable")
        precondition(wordCount == Int(stride) * Int(rows), "ImgBw total words must equal stride * rows")
        precondition(mutablePointer.pointee.pixels != nil, "ImgBw word storage must be allocated")
    }
}
