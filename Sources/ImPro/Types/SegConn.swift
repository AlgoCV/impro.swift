/// Pixel adjacency used by binary connected-component segmentation.
public enum SegConn: CaseIterable, Sendable {
    /// Four-neighbor adjacency.
    case cross

    /// Eight-neighbor adjacency.
    case square
}
