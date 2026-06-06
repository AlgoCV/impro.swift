import CImPro

/// Owned 2D frequency spectrum backed by `Freq256` from the C API.
public final class GraySpectrum {
    private let pointer: UnsafeMutablePointer<Freq256>

    /// Spectrum dimensions.
    public let dimensions: ImageDimensions

    /// Number of complex coefficients in row-major order.
    public let count: Int

    /// Number of columns in the spectrum.
    public var cols: UInt16 { dimensions.cols }

    /// Number of rows in the spectrum.
    public var rows: UInt16 { dimensions.rows }

    var mutablePointer: UnsafeMutablePointer<Freq256> { pointer }

    /// Allocates a zero-initialized frequency-domain image.
    public init(cols: UInt16, rows: UInt16) throws {
        let dimensions = ImageDimensions(cols: cols, rows: rows)
        guard cols > 0, rows > 0 else { throw ImProError.invalidDimensions(dimensions) }
        guard let pointer = impro_freq256_alloc(cols, rows) else {
            throw ImProError.allocationFailed("GraySpectrum")
        }

        self.pointer = pointer
        self.dimensions = ImageDimensions(cols: pointer.pointee.cols, rows: pointer.pointee.rows)
        self.count = Int(pointer.pointee.size)
        self.assertInvariants()
    }

    /// Computes the forward FFT of `source` into a new frequency-domain image.
    /// Allocates a fresh `FFT` internally; callers that perform many
    /// transforms should allocate their own workspace and call
    /// `FFT.forward(_:from:)`.
    public convenience init(fourierOf source: GrayImage) throws {
        try self.init(cols: source.cols, rows: source.rows)
        let work = try FFT(cols: source.cols, rows: source.rows)
        try work.forward(self, from: source)
    }

    /// Allocates a spectrum of the given dimensions and fills it from explicit
    /// real and imaginary planes.
    public convenience init(cols: UInt16, rows: UInt16, real: [Int32], imag: [Int32]) throws {
        try self.init(cols: cols, rows: rows)
        try writeReal(real)
        try writeImag(imag)
    }

    deinit {
        impro_freq256_free(pointer)
    }
}
