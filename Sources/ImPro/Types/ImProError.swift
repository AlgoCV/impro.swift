/// Errors reported by the Swift ownership and validation layer.
public enum ImProError: Error, Equatable, CustomStringConvertible {
    /// At least one dimension is zero.
    case invalidDimensions(ImageDimensions)

    /// The C allocator failed to create the requested object.
    case allocationFailed(String)

    /// Two images must have identical dimensions for the requested operation.
    case incompatibleDimensions(expected: ImageDimensions, actual: ImageDimensions)

    /// A replacement buffer does not match the image storage size.
    case invalidElementCount(expected: Int, actual: Int)

    /// A row/column index is outside the image bounds.
    case indexOutOfBounds(row: UInt16, col: UInt16, dimensions: ImageDimensions)

    /// The underlying C API requires different source and destination images.
    case aliasingNotSupported(String)

    /// A histogram cellular-automation kernel definition is invalid.
    case invalidKernel(String)

    /// A binary morphology shape definition is invalid.
    case invalidShape(String)

    /// A `[lo, hi]` intensity range is not well-formed for the requested transform.
    case invalidRange(lo: UInt8, hi: UInt8)

    /// Human-readable error text.
    public var description: String {
        switch self {
        case .invalidDimensions(let dimensions):
            return "invalid image dimensions \(dimensions.cols)x\(dimensions.rows)"
        case .allocationFailed(let type):
            return "failed to allocate \(type)"
        case .incompatibleDimensions(let expected, let actual):
            return "expected dimensions \(expected.cols)x\(expected.rows), got \(actual.cols)x\(actual.rows)"
        case .invalidElementCount(let expected, let actual):
            return "expected \(expected) elements, got \(actual)"
        case .indexOutOfBounds(let row, let col, let dimensions):
            return "index (\(row), \(col)) is outside \(dimensions.cols)x\(dimensions.rows)"
        case .aliasingNotSupported(let operation):
            return "\(operation) requires distinct source and destination images"
        case .invalidKernel(let reason):
            return "invalid kernel: \(reason)"
        case .invalidShape(let reason):
            return "invalid shape: \(reason)"
        case .invalidRange(let lo, let hi):
            return "invalid intensity range [\(lo), \(hi)]"
        }
    }
}
