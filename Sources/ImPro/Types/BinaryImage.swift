import CImPro

/// Owned packed one-bit image backed by `ImgBw` from the C API.
public final class BinaryImage {
    let mutablePointer: UnsafeMutablePointer<ImgBw>

    /// Image dimensions.
    public let dimensions: ImageDimensions

    /// Number of 32-bit words per row.
    public let stride: UInt16

    /// Total number of 32-bit storage words.
    public let wordCount: Int

    /// Number of columns in the image.
    public var cols: UInt16 { dimensions.cols }

    /// Number of rows in the image.
    public var rows: UInt16 { dimensions.rows }

    /// Allocates a zero-dimension-checked packed binary image.
    public init(cols: UInt16, rows: UInt16) throws {
        let dimensions = ImageDimensions(cols: cols, rows: rows)
        guard cols > 0, rows > 0 else { throw ImProError.invalidDimensions(dimensions) }
        guard let pointer = impro_bw_alloc(cols, rows) else {
            throw ImProError.allocationFailed("BinaryImage")
        }

        self.mutablePointer = pointer
        self.dimensions = ImageDimensions(cols: pointer.pointee.cols, rows: pointer.pointee.rows)
        self.stride = pointer.pointee.stride
        self.wordCount = Int(pointer.pointee.total_words)
        self.assertInvariants()
    }

    deinit {
        impro_bw_free(mutablePointer)
    }
}
