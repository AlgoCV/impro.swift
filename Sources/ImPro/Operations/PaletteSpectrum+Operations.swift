import CImPro

extension PaletteSpectrum {
    /// Gives temporary read-only access to the real coefficient plane.
    public func withUnsafeReal<Result>(
        _ body: (UnsafeBufferPointer<Int32>) throws -> Result
    ) rethrows -> Result {
        assertInvariants()
        return try body(UnsafeBufferPointer(start: mutablePointer.pointee.real, count: count))
    }

    /// Gives temporary read-only access to the imaginary coefficient plane.
    public func withUnsafeImag<Result>(
        _ body: (UnsafeBufferPointer<Int32>) throws -> Result
    ) rethrows -> Result {
        assertInvariants()
        return try body(UnsafeBufferPointer(start: mutablePointer.pointee.imag, count: count))
    }

    /// Copies the real coefficient plane into a Swift array.
    public func readReal() -> [Int32] {
        withUnsafeReal { Array($0) }
    }

    /// Copies the imaginary coefficient plane into a Swift array.
    public func readImag() -> [Int32] {
        withUnsafeImag { Array($0) }
    }

    /// Replaces the real coefficient plane with values from `source`. The array
    /// must contain exactly `count` elements in row-major order.
    public func writeReal(_ source: [Int32]) throws {
        guard source.count == count else {
            throw ImProError.incompatibleDimensions(expected: dimensions, actual: dimensions)
        }
        assertInvariants()
        source.withUnsafeBufferPointer { buffer in
            mutablePointer.pointee.real.update(from: buffer.baseAddress!, count: count)
        }
    }

    /// Replaces the imaginary coefficient plane with values from `source`. The
    /// array must contain exactly `count` elements in row-major order.
    public func writeImag(_ source: [Int32]) throws {
        guard source.count == count else {
            throw ImProError.incompatibleDimensions(expected: dimensions, actual: dimensions)
        }
        assertInvariants()
        source.withUnsafeBufferPointer { buffer in
            mutablePointer.pointee.imag.update(from: buffer.baseAddress!, count: count)
        }
    }

    /// Computes the forward FFT of `source` into this spectrum.
    public func fft(_ source: PaletteImage) throws {
        try requireSameDimensions(as: source.dimensions)
        impro_freq16_fft(mutablePointer, source.mutablePointer)
    }

    func requireSameDimensions(as actual: ImageDimensions) throws {
        guard dimensions == actual else {
            throw ImProError.incompatibleDimensions(expected: dimensions, actual: actual)
        }
    }

    func assertInvariants() {
        precondition(mutablePointer.pointee.cols == dimensions.cols, "Freq16 column count must be immutable")
        precondition(mutablePointer.pointee.rows == dimensions.rows, "Freq16 row count must be immutable")
        precondition(count == Int(dimensions.cols) * Int(dimensions.rows), "Freq16 size must equal cols * rows")
        precondition(mutablePointer.pointee.real != nil, "Freq16 real storage must be allocated")
        precondition(mutablePointer.pointee.imag != nil, "Freq16 imaginary storage must be allocated")
    }
}
