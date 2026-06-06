import CImPro

/// Owned 8-bit grayscale image backed by `Img256` from the C API.
public final class GrayImage {
    private let pointer: UnsafeMutablePointer<Img256>

    /// Image dimensions.
    public let dimensions: ImageDimensions

    /// Number of pixels in row-major order.
    public let count: Int

    /// Number of columns in the image.
    public var cols: UInt16 { dimensions.cols }

    /// Number of rows in the image.
    public var rows: UInt16 { dimensions.rows }

    var mutablePointer: UnsafeMutablePointer<Img256> { pointer }

    /// Allocates a zero-dimension-checked grayscale image.
    public init(cols: UInt16, rows: UInt16) throws {
        let dimensions = ImageDimensions(cols: cols, rows: rows)
        guard cols > 0, rows > 0 else { throw ImProError.invalidDimensions(dimensions) }
        guard let pointer = impro_img256_alloc(cols, rows) else {
            throw ImProError.allocationFailed("GrayImage")
        }

        self.pointer = pointer
        self.dimensions = ImageDimensions(cols: pointer.pointee.cols, rows: pointer.pointee.rows)
        self.count = Int(pointer.pointee.size)
        self.assertInvariants()
    }

    /// Allocates a grayscale image and copies `pixels` into row-major storage.
    public convenience init(cols: UInt16, rows: UInt16, pixels: [UInt8]) throws {
        try self.init(cols: cols, rows: rows)
        try self.replacePixels(pixels)
    }

    /// Allocates and reconstructs a grayscale image from a frequency-domain
    /// image. Allocates a fresh `FFT` internally; callers that perform
    /// many transforms should allocate their own workspace and call
    /// `FFT.inverse(_:from:)` directly.
    public convenience init(inverseFourierOf source: GraySpectrum) throws {
        try self.init(cols: source.cols, rows: source.rows)
        let work = try FFT(cols: source.cols, rows: source.rows)
        try work.inverse(self, from: source)
    }

    deinit {
        impro_img256_free(pointer)
    }
}
