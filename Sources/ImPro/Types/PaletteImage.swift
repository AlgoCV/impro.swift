import CImPro

/// Owned 4-bit grayscale image backed by packed `Img16` from the C API.
public final class PaletteImage {
    private let pointer: UnsafeMutablePointer<Img16>

    /// Image dimensions.
    public let dimensions: ImageDimensions

    /// Number of pixels in row-major order.
    public let count: Int

    /// Number of packed storage bytes.
    public let byteCount: Int

    /// Number of columns in the image.
    public var cols: UInt16 { dimensions.cols }

    /// Number of rows in the image.
    public var rows: UInt16 { dimensions.rows }

    var mutablePointer: UnsafeMutablePointer<Img16> { pointer }

    /// Allocates a zero-dimension-checked packed 4-bit grayscale image.
    public init(cols: UInt16, rows: UInt16) throws {
        let dimensions = ImageDimensions(cols: cols, rows: rows)
        guard cols > 0, rows > 0 else { throw ImProError.invalidDimensions(dimensions) }
        guard let pointer = impro_img16_alloc(cols, rows) else {
            throw ImProError.allocationFailed("PaletteImage")
        }
        self.pointer = pointer
        self.dimensions = ImageDimensions(cols: pointer.pointee.cols, rows: pointer.pointee.rows)
        self.count = Int(pointer.pointee.size)
        self.byteCount = Int(pointer.pointee.byte_count)
        self.assertInvariants()
    }

    /// Quantizes an 8-bit grayscale image into packed 4-bit storage.
    public convenience init(quantizing source: GrayImage) throws {
        try self.init(cols: source.cols, rows: source.rows)
        impro_img16_from_gray(source.mutablePointer, pointer)
    }

    deinit {
        impro_img16_free(pointer)
    }
}
