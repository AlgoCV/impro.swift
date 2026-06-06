/// In-place grayscale operations exposed by the C API.
public enum GrayOperation: CaseIterable, Sendable {
    /// Saturating addition.
    case addSaturate

    /// Wrapping addition.
    case addWrap

    /// Saturating subtraction.
    case diffSaturate

    /// Wrapping subtraction.
    case diffWrap

    /// Per-pixel arithmetic average.
    case average

    /// Per-pixel minimum.
    case minimum

    /// Per-pixel maximum.
    case maximum

    /// Per-pixel harmonic average.
    case harmonicAverage

    /// Per-pixel geometric average.
    case geometricAverage

    /// Per-pixel bitwise AND.
    case and

    /// Per-pixel bitwise OR.
    case or

    /// Per-pixel bitwise XOR.
    case xor
}
