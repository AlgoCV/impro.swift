/// In-place packed binary image operations exposed by the C API.
public enum BinaryOperation: CaseIterable, Sendable {
    /// Per-word bitwise AND.
    case and

    /// Per-word bitwise OR.
    case or

    /// Per-word bitwise XOR.
    case xor
}
