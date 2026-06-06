import CImPro

extension FFT {
    /// Computes the forward FFT of `source` into `destination` using this
    /// workspace's precomputed twiddles and scratch buffers.
    public func forward(_ destination: GraySpectrum, from source: GrayImage) throws {
        guard destination.dimensions == dimensions else {
            throw ImProError.incompatibleDimensions(expected: dimensions, actual: destination.dimensions)
        }
        guard destination.dimensions == source.dimensions else {
            throw ImProError.incompatibleDimensions(expected: destination.dimensions, actual: source.dimensions)
        }
        impro_fft_forward(mutablePointer, destination.mutablePointer, UnsafePointer(source.mutablePointer))
    }

    /// Reconstructs `destination` from `source` using this workspace's scratch
    /// + twiddle buffers (cleared on entry).
    public func inverse(_ destination: GrayImage, from source: GraySpectrum) throws {
        guard source.dimensions == dimensions else {
            throw ImProError.incompatibleDimensions(expected: dimensions, actual: source.dimensions)
        }
        guard destination.dimensions == source.dimensions else {
            throw ImProError.incompatibleDimensions(expected: source.dimensions, actual: destination.dimensions)
        }
        impro_fft_inverse(mutablePointer, destination.mutablePointer, UnsafePointer(source.mutablePointer))
    }
}
