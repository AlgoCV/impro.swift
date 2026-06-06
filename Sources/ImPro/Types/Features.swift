import CImPro

/// Per-component descriptor returned by `GrayImage.measure(connection:)`.
/// Mirrors the C `ImproFeature` layout.
public typealias Feature = ImproFeature

/// Fixed-capacity result of `GrayImage.measure(connection:)`. Mirrors
/// `ImproFeatures`: `items[0]` is reserved for background and `items[1...count]`
/// hold the populated features in label order.
public typealias Features = ImproFeatures
