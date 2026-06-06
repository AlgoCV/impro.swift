import CImPro

/// Owned grayscale filter kernel backed by the opaque C API type.
public final class Kernel {
    /// Maximum row count supported for custom `Kernel256` objects in the C bridge.
    public static let maxCustomRows = UInt8(IMPRO_MAX_CUSTOM_KERNEL_ROWS)

    /// Maximum column count supported for custom `Kernel256` objects in the C bridge.
    public static let maxCustomCols = UInt8(IMPRO_MAX_CUSTOM_KERNEL_COLS)

    /// Maximum row count supported for custom nonlinear `Kernel256` objects.
    public static let maxCustomNonlinearRows = UInt8(IMPRO_MAX_CUSTOM_NONLINEAR_ROWS)

    /// Maximum column count supported for custom nonlinear `Kernel256` objects.
    public static let maxCustomNonlinearCols = UInt8(IMPRO_MAX_CUSTOM_NONLINEAR_COLS)

    /// Nonlinear reducer applied by a custom-dimension nonlinear kernel.
    ///
    /// `.median` requires the `rows * cols` window to be odd; even windows are
    /// rejected with `ImProError.invalidKernel`.
    public enum NonlinearOp: CaseIterable, Sendable {
        /// Per-window maximum reducer.
        case max
        /// Per-window minimum reducer.
        case min
        /// Per-window arithmetic-average reducer.
        case average
        /// Per-window harmonic-average reducer.
        case harmonicAverage
        /// Per-window geometric-average reducer.
        case geometricAverage
        /// Per-window bitwise-AND reducer.
        case and
        /// Per-window bitwise-OR reducer.
        case or
        /// Per-window bitwise-XOR reducer.
        case xor
        /// Per-window median reducer (odd-sized window only).
        case median
    }

    let opaquePointer: OpaquePointer

    /// Allocates a custom signed zero-sum `Kernel256`.
    public init(rows: UInt8, cols: UInt8, zeroSumWeights weights: [Int8]) throws {
        try Self.validateCustomDimensions(rows: rows, cols: cols, count: weights.count)
        try Self.validateZeroSumWeights(weights)

        let pointer = weights.withUnsafeBufferPointer { buffer in
            impro_kernel_zero_alloc(rows, cols, buffer.baseAddress)
        }
        guard let pointer else {
            throw ImProError.allocationFailed("Kernel")
        }
        self.opaquePointer = pointer
    }

    /// Allocates a custom unsigned unit-sum `Kernel256`.
    public init(rows: UInt8, cols: UInt8, unitWeights weights: [UInt8], denominator: UInt32) throws {
        try Self.validateCustomDimensions(rows: rows, cols: cols, count: weights.count)
        try Self.validateUnitWeights(weights, denominator: denominator)

        let pointer = weights.withUnsafeBufferPointer { buffer in
            impro_kernel_unit_alloc(rows, cols, buffer.baseAddress, denominator)
        }
        guard let pointer else {
            throw ImProError.allocationFailed("Kernel")
        }
        self.opaquePointer = pointer
    }

    /// Allocates a custom-dimension nonlinear box kernel applying `op` to every
    /// `rows x cols` neighborhood. `.median` requires an odd-sized window.
    public init(rows: UInt8, cols: UInt8, nonlinear op: NonlinearOp) throws {
        try Self.validateNonlinearDimensions(rows: rows, cols: cols, op: op)
        guard let pointer = impro_kernel_nonlinear_alloc(rows, cols, op.rawValue) else {
            throw ImProError.allocationFailed("Kernel")
        }
        self.opaquePointer = pointer
    }

    /// Allocates a custom-shape nonlinear kernel from a row-major 0/1 `shape`
    /// mask of length `rows * cols`. Only `.max`/`.min`/`.and`/`.or`/`.xor` are
    /// supported; `.average`/`.harmonicAverage`/`.geometricAverage`/`.median`
    /// are rejected because their reducers are not invariant under per-tap
    /// identity masking.
    public init(rows: UInt8, cols: UInt8, nonlinearShape shape: [UInt8], op: NonlinearOp) throws {
        try Self.validateNonlinearShape(rows: rows, cols: cols, shape: shape, op: op)
        let pointer = shape.withUnsafeBufferPointer { buffer in
            impro_kernel_nonlinear_custom_alloc(rows, cols, buffer.baseAddress, op.rawValue)
        }
        guard let pointer else {
            throw ImProError.allocationFailed("Kernel")
        }
        self.opaquePointer = pointer
    }

    deinit {
        impro_kernel_free(opaquePointer)
    }
}
