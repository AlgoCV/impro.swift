/// In-place histogram operations exposed by the C API.
public enum HistogramOperation: CaseIterable, Sendable {
    /// Saturating bin-wise addition.
    case addSaturate

    /// Saturating bin-wise subtraction.
    case diffSaturate

    /// Bin-wise bitwise AND.
    case and

    /// Bin-wise bitwise OR.
    case or

    /// Bin-wise bitwise XOR.
    case xor
}
