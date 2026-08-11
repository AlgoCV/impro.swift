import CImPro

/// Owned 2D frequency spectrum backed by `Freq16` from the C API.
public final class PaletteSpectrum {
    private let pointer: UnsafeMutablePointer<Freq16>

    /// Spectrum dimensions.
    public let dimensions: ImageDimensions

    /// Number of complex coefficients.
    public let count: Int

    /// Number of columns in the spectrum.
    public var cols: UInt16 { dimensions.cols }

    /// Number of rows in the spectrum.
    public var rows: UInt16 { dimensions.rows }

    var mutablePointer: UnsafeMutablePointer<Freq16> { pointer }

    /// Allocates a zero-initialized frequency-domain image.
    public init(cols: UInt16, rows: UInt16) throws {
        let dimensions = ImageDimensions(cols: cols, rows: rows)
        guard cols > 0, rows > 0 else { throw ImProError.invalidDimensions(dimensions) }
        guard let pointer = impro_freq16_alloc(cols, rows) else {
            throw ImProError.allocationFailed("PaletteSpectrum")
        }
        self.pointer = pointer
        self.dimensions = ImageDimensions(cols: pointer.pointee.cols, rows: pointer.pointee.rows)
        self.count = Int(pointer.pointee.size)
        self.assertInvariants()
    }

    /// Computes the forward FFT of `source` into a new frequency-domain image.
    public convenience init(fourierOf source: PaletteImage) throws {
        try self.init(cols: source.cols, rows: source.rows)
        try self.fft(source)
    }

    /// Allocates a spectrum of the given dimensions and fills it from explicit
    /// real and imaginary planes.
    public convenience init(cols: UInt16, rows: UInt16, real: [Int32], imag: [Int32]) throws {
        try self.init(cols: cols, rows: rows)
        try writeReal(real)
        try writeImag(imag)
    }

    deinit {
        impro_freq16_free(pointer)
    }
}
