import CImPro

/// Owned 24-bit RGB image backed by `ImgRgb` from the C API. The backing byte
/// buffer is `count * 3` bytes long — three interleaved R/G/B bytes per pixel.
/// The only supported processing operation is `splitChannels(...)`, which
/// deinterleaves the buffer into three pre-allocated `GrayImage` planes.
public final class ImgRgb {
    private let pointer: UnsafeMutablePointer<CImPro.ImgRgb>

    /// Image dimensions.
    public let dimensions: ImageDimensions

    /// Number of pixels in row-major order (= `cols * rows`).
    public let count: Int

    /// Number of columns in the image.
    public var cols: UInt16 { dimensions.cols }

    /// Number of rows in the image.
    public var rows: UInt16 { dimensions.rows }

    /// Number of bytes in the packed pixel buffer (always `count * 3`).
    public var byteCount: Int { count * 3 }

    var mutablePointer: UnsafeMutablePointer<CImPro.ImgRgb> { pointer }

    /// Allocates a zero-initialised RGB image.
    public init(cols: UInt16, rows: UInt16) throws {
        let dimensions = ImageDimensions(cols: cols, rows: rows)
        guard cols > 0, rows > 0 else { throw ImProError.invalidDimensions(dimensions) }
        guard let pointer = impro_rgb_alloc(cols, rows) else {
            throw ImProError.allocationFailed("ImgRgb")
        }
        self.pointer = pointer
        self.dimensions = ImageDimensions(cols: pointer.pointee.cols, rows: pointer.pointee.rows)
        self.count = Int(pointer.pointee.size)
        self.assertInvariants()
    }

    /// Allocates an RGB image and copies `bytes` into row-major storage.
    /// The slice length must equal `cols * rows * 3`.
    public convenience init(cols: UInt16, rows: UInt16, bytes: [UInt8]) throws {
        try self.init(cols: cols, rows: rows)
        try self.replaceBytes(bytes)
    }

    deinit {
        impro_rgb_free(pointer)
    }
}
