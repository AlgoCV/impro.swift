/// One RGB pixel triplet (`u24`-equivalent) exposed by `ImgRgb`.
public struct Rgb: Equatable, Sendable {
    /// Red channel.
    public var r: UInt8
    /// Green channel.
    public var g: UInt8
    /// Blue channel.
    public var b: UInt8

    /// Creates an RGB pixel triplet.
    public init(r: UInt8, g: UInt8, b: UInt8) {
        self.r = r
        self.g = g
        self.b = b
    }
}
