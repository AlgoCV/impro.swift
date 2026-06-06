import CImPro

/// Owned signed 1D histogram cellular-automation kernel backed by the C API.
public final class Kernel1D {
    let opaquePointer: OpaquePointer

    /// Allocates a signed 1D histogram kernel.
    public init(weights: [Int16], denominator: UInt32 = 1) throws {
        guard !weights.isEmpty else { throw ImProError.invalidKernel("width must be greater than zero") }
        guard weights.count <= GrayHistogram.binCount else { throw ImProError.invalidKernel("width must not exceed 256") }
        guard denominator > 0 else { throw ImProError.invalidKernel("denominator must be greater than zero") }

        let pointer = weights.withUnsafeBufferPointer { buffer in
            impro_ca_alloc(UInt16(weights.count), buffer.baseAddress, denominator)
        }
        guard let pointer else {
            throw ImProError.allocationFailed("Kernel1D")
        }
        self.opaquePointer = pointer
    }

    deinit {
        impro_ca_free(opaquePointer)
    }
}
