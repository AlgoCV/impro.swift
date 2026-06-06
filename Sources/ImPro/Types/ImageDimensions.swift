/// Two-dimensional image extent accepted by the ImPro C API.
public struct ImageDimensions: Equatable, Sendable {
    /// Number of columns in the image.
    public let cols: UInt16

    /// Number of rows in the image.
    public let rows: UInt16

    /// Creates image dimensions.
    public init(cols: UInt16, rows: UInt16) {
        self.cols = cols
        self.rows = rows
    }
}
