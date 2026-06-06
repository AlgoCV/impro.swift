import CImPro

extension GrayHistogram {
    /// Number of pixels in the source image used to build the histogram.
    public var size: UInt32 {
        impro_hist_size(mutablePointer)
    }

    /// Clears all bins and resets the source size to zero.
    public func clear() {
        impro_hist_clear(mutablePointer)
    }

    /// Reads one bin count.
    public func count(for bin: UInt8) -> UInt32 {
        impro_hist_bin(mutablePointer, bin)
    }

    /// Copies all 256 bin counts into a Swift array.
    public func readCounts() -> [UInt32] {
        var counts = Array(repeating: UInt32(0), count: Self.binCount)
        counts.withUnsafeMutableBufferPointer { buffer in
            impro_hist_copy_counts(mutablePointer, buffer.baseAddress)
        }
        return counts
    }

    /// Applies an in-place histogram operation using `source`.
    public func apply(_ operation: HistogramOperation, source: GrayHistogram) {
        operation.apply(dst: mutablePointer, src: UnsafePointer(source.mutablePointer))
    }

    /// Applies bin-wise bitwise NOT in place.
    public func invert() {
        impro_hist_not(mutablePointer)
    }

    /// Applies `kernel` to this histogram and writes into `destination`.
    public func convolve(_ kernel: Kernel1D, into destination: GrayHistogram) {
        impro_hist_convolve(kernel.opaquePointer, mutablePointer, destination.mutablePointer)
    }

    /// Creates a histogram by applying `kernel` to this histogram.
    public func convolved(_ kernel: Kernel1D) throws -> GrayHistogram {
        let destination = try GrayHistogram()
        convolve(kernel, into: destination)
        return destination
    }
}
