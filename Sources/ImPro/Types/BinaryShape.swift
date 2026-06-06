import CImPro

/// Owned binary morphology shape backed by the opaque C API type.
public final class BinaryShape {
    /// Maximum row count supported for custom `ShapeBw` objects in the C bridge.
    public static let maxCustomRows = UInt8(IMPRO_MAX_CUSTOM_SHAPE_ROWS)

    /// Maximum column count supported for custom `ShapeBw` objects in the C bridge.
    public static let maxCustomCols = UInt8(IMPRO_MAX_CUSTOM_SHAPE_COLS)

    let opaquePointer: OpaquePointer

    /// Allocates a custom packed binary morphology `ShapeBw`.
    public init(rows: UInt8, cols: UInt8, maskWords: [UInt32]) throws {
        let expected = try Self.validateCustomDimensions(rows: rows, cols: cols)
        guard maskWords.count == expected else {
            throw ImProError.invalidElementCount(expected: expected, actual: maskWords.count)
        }

        let pointer = maskWords.withUnsafeBufferPointer { buffer in
            impro_shape_alloc(rows, cols, buffer.baseAddress)
        }
        guard let pointer else {
            throw ImProError.allocationFailed("BinaryShape")
        }
        self.opaquePointer = pointer
    }

    deinit {
        impro_shape_free(opaquePointer)
    }
}
