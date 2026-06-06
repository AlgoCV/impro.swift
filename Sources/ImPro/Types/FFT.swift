import CImPro

/// Owned FFT scratch + precomputed twiddle workspace shared by `GraySpectrum`
/// forward and inverse transforms (`Fft` from the C API). Allocate it once for
/// a given `cols x rows` and reuse it across many transforms of the same size;
/// the scratch planes are cleared at every transform so the workspace serves
/// both directions interchangeably.
public final class FFT {
    private let pointer: UnsafeMutablePointer<Fft>

    /// Workspace dimensions.
    public let dimensions: ImageDimensions

    /// Number of columns in the workspace.
    public var cols: UInt16 { dimensions.cols }

    /// Number of rows in the workspace.
    public var rows: UInt16 { dimensions.rows }

    var mutablePointer: UnsafeMutablePointer<Fft> { pointer }

    /// Allocates a workspace sized for the given spectrum dimensions.
    public init(cols: UInt16, rows: UInt16) throws {
        let dimensions = ImageDimensions(cols: cols, rows: rows)
        guard cols > 0, rows > 0 else { throw ImProError.invalidDimensions(dimensions) }
        guard let pointer = impro_fft_alloc(cols, rows) else {
            throw ImProError.allocationFailed("FFT")
        }
        self.pointer = pointer
        self.dimensions = ImageDimensions(cols: pointer.pointee.cols, rows: pointer.pointee.rows)
    }

    deinit { impro_fft_free(pointer) }
}
