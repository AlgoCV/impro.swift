import CImPro

/// Owned fixed 256-bin histogram backed by `Hist256` from the C API.
public final class GrayHistogram {
    /// Number of 8-bit grayscale bins.
    public static let binCount = 256

    let mutablePointer: UnsafeMutablePointer<Hist256>

    /// Allocates an empty histogram.
    public init() throws {
        guard let pointer = impro_hist_alloc() else {
            throw ImProError.allocationFailed("GrayHistogram")
        }
        self.mutablePointer = pointer
    }

    /// Allocates and fills a histogram from a grayscale image.
    public convenience init(image: GrayImage) throws {
        try self.init()
        image.histogram(into: self)
    }

    deinit {
        impro_hist_free(mutablePointer)
    }
}
