import CImPro

extension GrayImage {
    /// Gives temporary read-only access to the contiguous pixel buffer.
    public func withUnsafePixels<Result>(
        _ body: (UnsafeBufferPointer<UInt8>) throws -> Result
    ) rethrows -> Result {
        assertInvariants()
        return try body(UnsafeBufferPointer(start: mutablePointer.pointee.pixels, count: count))
    }

    /// Gives temporary mutable access to the contiguous pixel buffer.
    public func withUnsafeMutablePixels<Result>(
        _ body: (UnsafeMutableBufferPointer<UInt8>) throws -> Result
    ) rethrows -> Result {
        assertInvariants()
        return try body(UnsafeMutableBufferPointer(start: mutablePointer.pointee.pixels, count: count))
    }

    /// Copies all pixels into a Swift array.
    public func readPixels() -> [UInt8] {
        withUnsafePixels { Array($0) }
    }

    /// Computes the forward FFT of this image into a frequency-domain image.
    /// Allocates a fresh `FFT` internally; callers that perform many
    /// transforms should allocate their own workspace and call
    /// `FFT.forward(_:from:)` directly.
    public func fft() throws -> GraySpectrum {
        try GraySpectrum(fourierOf: self)
    }

    /// Replaces all pixels from a row-major Swift array.
    public func replacePixels(_ pixels: [UInt8]) throws {
        guard pixels.count == count else {
            throw ImProError.invalidElementCount(expected: count, actual: pixels.count)
        }

        withUnsafeMutablePixels { dst in
            pixels.withUnsafeBufferPointer { src in
                guard let dstBase = dst.baseAddress, let srcBase = src.baseAddress else {
                    preconditionFailure("non-empty image buffers must expose base addresses")
                }
                dstBase.update(from: srcBase, count: count)
            }
        }
    }

    /// Applies an in-place binary grayscale operation using `source`.
    public func apply(_ operation: GrayOperation, source: GrayImage) throws {
        try requireSameDimensions(as: source)
        operation.apply(dst: mutablePointer, src: UnsafePointer(source.mutablePointer))
    }

    /// Applies bitwise NOT to this image in place.
    public func invert() {
        impro_img256_not(mutablePointer)
    }

    /// Linearly stretches the `[lo, hi]` intensity range onto the full `0..=255` diapason.
    public func histScale(lo: UInt8, hi: UInt8) throws {
        guard lo < hi else { throw ImProError.invalidRange(lo: lo, hi: hi) }
        impro_img256_hist_scale(mutablePointer, lo, hi)
    }

    /// Replaces every pixel outside the inclusive `[lo, hi]` range with `replacement`.
    public func histMask(lo: UInt8, hi: UInt8, replacement: UInt8) throws {
        guard lo <= hi else { throw ImProError.invalidRange(lo: lo, hi: hi) }
        impro_img256_hist_mask(mutablePointer, lo, hi, replacement)
    }

    /// Equalises the grayscale histogram of this image in-place.
    public func histEqualize() {
        impro_img256_hist_equalize(mutablePointer)
    }

    /// Thresholds this grayscale image into an existing packed binary image.
    public func threshold(into destination: BinaryImage, threshold: UInt8) throws {
        try destination.requireSameDimensions(as: dimensions)
        impro_img256_threshold(mutablePointer, destination.mutablePointer, threshold)
    }

    /// Creates a packed binary image by thresholding this grayscale image.
    public func thresholded(threshold: UInt8) throws -> BinaryImage {
        let destination = try BinaryImage(cols: cols, rows: rows)
        try self.threshold(into: destination, threshold: threshold)
        return destination
    }

    /// Builds a 256-bin histogram from this grayscale image.
    public func histogram(into destination: GrayHistogram) {
        impro_img256_histogram(mutablePointer, destination.mutablePointer)
    }

    /// Creates a 256-bin histogram from this grayscale image.
    public func histogram() throws -> GrayHistogram {
        let destination = try GrayHistogram()
        histogram(into: destination)
        return destination
    }

    /// Applies `kernel` to this image and writes into `destination`.
    public func filter(_ kernel: Kernel, into destination: GrayImage) throws {
        try destination.requireSameDimensions(as: self)
        guard destination !== self else { throw ImProError.aliasingNotSupported("filter") }
        impro_filter(kernel.opaquePointer, mutablePointer, destination.mutablePointer)
    }

    /// Creates a grayscale image by applying `kernel` to this image.
    public func filtered(_ kernel: Kernel) throws -> GrayImage {
        let destination = try GrayImage(cols: cols, rows: rows)
        try filter(kernel, into: destination)
        return destination
    }

    /// Resamples this image into `destination` using `strategy`.
    public func resample(_ strategy: Resampling, into destination: GrayImage) throws {
        guard destination !== self else { throw ImProError.aliasingNotSupported("resample") }
        impro_img256_resample(mutablePointer, destination.mutablePointer, strategy.rawValue)
    }

    /// Creates a resampled image with the specified columns and rows using `strategy`.
    public func resampled(cols: UInt16, rows: UInt16, strategy: Resampling) throws -> GrayImage {
        let destination = try GrayImage(cols: cols, rows: rows)
        try resample(strategy, into: destination)
        return destination
    }

    /// Resamples this image into `destination` using `kernel`.
    public func resample(_ kernel: Kernel, into destination: GrayImage) throws {
        guard destination !== self else { throw ImProError.aliasingNotSupported("resample_kernel") }
        impro_img256_resample_kernel(kernel.opaquePointer, mutablePointer, destination.mutablePointer)
    }

    /// Creates a resampled image with the specified columns and rows using `kernel`.
    public func resampled(cols: UInt16, rows: UInt16, kernel: Kernel) throws -> GrayImage {
        let destination = try GrayImage(cols: cols, rows: rows)
        try resample(kernel, into: destination)
        return destination
    }

    /// Crops or pads this image into `destination` at the specified offsets with a fill value.
    public func crop(offX: Int32, offY: Int32, fill: UInt8, into destination: GrayImage) throws {
        guard destination !== self else { throw ImProError.aliasingNotSupported("crop") }
        impro_img256_crop(mutablePointer, destination.mutablePointer, offX, offY, fill)
    }

    /// Creates a cropped/padded image with the specified columns and rows.
    public func cropped(cols: UInt16, rows: UInt16, offX: Int32, offY: Int32, fill: UInt8) throws -> GrayImage {
        let destination = try GrayImage(cols: cols, rows: rows)
        try crop(offX: offX, offY: offY, fill: fill, into: destination)
        return destination
    }

    /// Treating this image as a label image (the output of
    /// `BinaryImage.segment(into:connection:)`), extracts per-component
    /// features (bbox, area, perimeter, coordinate sums, holes, parts).
    public func measure(connection: SegConn) throws -> Features {
        var out = Features()
        let square: UInt8 = (connection == .square) ? 1 : 0
        let ok = impro_bw_measure(UnsafePointer(mutablePointer), square, &out)
        guard ok != 0 else { throw ImProError.allocationFailed("Features") }
        return out
    }

    func requireSameDimensions(as source: GrayImage) throws {
        try requireSameDimensions(as: source.dimensions)
    }

    func requireSameDimensions(as actual: ImageDimensions) throws {
        guard dimensions == actual else {
            throw ImProError.incompatibleDimensions(expected: dimensions, actual: actual)
        }
    }

    func assertInvariants() {
        precondition(mutablePointer.pointee.cols == dimensions.cols, "Img256 column count must be immutable")
        precondition(mutablePointer.pointee.rows == dimensions.rows, "Img256 row count must be immutable")
        precondition(count == Int(dimensions.cols) * Int(dimensions.rows), "Img256 size must equal cols * rows")
        precondition(mutablePointer.pointee.pixels != nil, "Img256 pixel storage must be allocated")
    }
}
