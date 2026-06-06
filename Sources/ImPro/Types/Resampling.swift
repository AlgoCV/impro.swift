/// Classic reconstruction strategy for resampling.
public enum Resampling: UInt8, Sendable {
    /// Pick the source pixel nearest to the mapped position (1 tap/axis).
    case nearest = 0
    /// Blend the surrounding 2 source pixels per axis by their phase (2 taps).
    case bilinear = 1
    /// Catmull-Rom cubic over 4 source pixels per axis (4 taps); sharper.
    case bicubic = 2
}
