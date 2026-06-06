import CImPro

extension PaletteImage {
    /// Gives temporary read-only access to the packed byte buffer.
    public func withUnsafePackedPixels<Result>(
        _ body: (UnsafeBufferPointer<UInt8>) throws -> Result
    ) rethrows -> Result {
        assertInvariants()
        return try body(UnsafeBufferPointer(start: mutablePointer.pointee.pixels, count: byteCount))
    }

    /// Gives temporary mutable access to the packed byte buffer.
    public func withUnsafeMutablePackedPixels<Result>(
        _ body: (UnsafeMutableBufferPointer<UInt8>) throws -> Result
    ) rethrows -> Result {
        assertInvariants()
        return try body(UnsafeMutableBufferPointer(start: mutablePointer.pointee.pixels, count: byteCount))
    }

    /// Copies packed storage bytes into a Swift array.
    public func readPackedPixels() -> [UInt8] {
        withUnsafePackedPixels { Array($0) }
    }

    /// Expands this image into 8-bit grayscale storage.
    public func expanded() throws -> GrayImage {
        let destination = try GrayImage(cols: cols, rows: rows)
        impro_img16_to_gray(mutablePointer, destination.mutablePointer)
        return destination
    }

    /// Computes the forward FFT of this image into a frequency-domain image.
    public func fft() throws -> PaletteSpectrum {
        try PaletteSpectrum(fourierOf: self)
    }

    /// Reconstructs this image from a frequency-domain image.
    public func inverseFFT(_ source: PaletteSpectrum) throws {
        try requireSameDimensions(as: source.dimensions)
        impro_img16_inverse_fft(mutablePointer, source.mutablePointer)
    }

    /// Applies an in-place binary 4-bit grayscale operation using `source`.
    public func apply(_ operation: GrayOperation, source: PaletteImage) throws {
        try requireSameDimensions(as: source.dimensions)
        operation.apply(dst: mutablePointer, src: UnsafePointer(source.mutablePointer))
    }

    /// Applies bitwise NOT to this image in place.
    public func invert() {
        impro_img16_not(mutablePointer)
    }

    /// Thresholds this packed grayscale image into an existing packed binary image.
    public func threshold(into destination: BinaryImage, threshold: UInt8) throws {
        try destination.requireSameDimensions(as: dimensions)
        impro_img16_threshold(mutablePointer, destination.mutablePointer, threshold)
    }

    /// Creates a packed binary image by thresholding this image.
    public func thresholded(threshold: UInt8) throws -> BinaryImage {
        let destination = try BinaryImage(cols: cols, rows: rows)
        try self.threshold(into: destination, threshold: threshold)
        return destination
    }

    /// Applies `kernel` to this image and writes into `destination`.
    public func filter(_ kernel: Kernel, into destination: PaletteImage) throws {
        try destination.requireSameDimensions(as: dimensions)
        guard destination !== self else { throw ImProError.aliasingNotSupported("filter16") }
        impro_filter16(kernel.opaquePointer, mutablePointer, destination.mutablePointer)
    }

    /// Creates a packed 4-bit image by applying `kernel` to this image.
    public func filtered(_ kernel: Kernel) throws -> PaletteImage {
        let destination = try PaletteImage(cols: cols, rows: rows)
        try filter(kernel, into: destination)
        return destination
    }

    /// Resamples this image into `destination` using `strategy`.
    public func resample(_ strategy: Resampling, into destination: PaletteImage) throws {
        guard destination !== self else { throw ImProError.aliasingNotSupported("resample") }
        impro_img16_resample(mutablePointer, destination.mutablePointer, strategy.rawValue)
    }

    /// Creates a resampled image with the specified columns and rows using `strategy`.
    public func resampled(cols: UInt16, rows: UInt16, strategy: Resampling) throws -> PaletteImage {
        let destination = try PaletteImage(cols: cols, rows: rows)
        try resample(strategy, into: destination)
        return destination
    }

    /// Resamples this image into `destination` using `kernel`.
    public func resample(_ kernel: Kernel, into destination: PaletteImage) throws {
        guard destination !== self else { throw ImProError.aliasingNotSupported("resample_kernel") }
        impro_img16_resample_kernel(kernel.opaquePointer, mutablePointer, destination.mutablePointer)
    }

    /// Creates a resampled image with the specified columns and rows using `kernel`.
    public func resampled(cols: UInt16, rows: UInt16, kernel: Kernel) throws -> PaletteImage {
        let destination = try PaletteImage(cols: cols, rows: rows)
        try resample(kernel, into: destination)
        return destination
    }

    /// Crops or pads this image into `destination` at the specified offsets with a fill value.
    public func crop(offX: Int32, offY: Int32, fill: UInt8, into destination: PaletteImage) throws {
        guard destination !== self else { throw ImProError.aliasingNotSupported("crop") }
        impro_img16_crop(mutablePointer, destination.mutablePointer, offX, offY, fill)
    }

    /// Creates a cropped/padded image with the specified columns and rows.
    public func cropped(cols: UInt16, rows: UInt16, offX: Int32, offY: Int32, fill: UInt8) throws -> PaletteImage {
        let destination = try PaletteImage(cols: cols, rows: rows)
        try crop(offX: offX, offY: offY, fill: fill, into: destination)
        return destination
    }

    func requireSameDimensions(as actual: ImageDimensions) throws {
        guard dimensions == actual else {
            throw ImProError.incompatibleDimensions(expected: dimensions, actual: actual)
        }
    }

    func assertInvariants() {
        precondition(mutablePointer.pointee.cols == dimensions.cols, "Img16 column count must be immutable")
        precondition(mutablePointer.pointee.rows == dimensions.rows, "Img16 row count must be immutable")
        precondition(count == Int(dimensions.cols) * Int(dimensions.rows), "Img16 size must equal cols * rows")
        precondition(byteCount == (count + 1) / 2, "Img16 byte_count must match packed pixel count")
        precondition(mutablePointer.pointee.pixels != nil, "Img16 pixel storage must be allocated")
    }
}
