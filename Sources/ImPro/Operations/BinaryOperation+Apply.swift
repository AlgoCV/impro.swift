import CImPro

extension BinaryOperation {
    func apply(dst: UnsafeMutablePointer<ImgBw>, src: UnsafePointer<ImgBw>) {
        switch self {
        case .and:
            impro_bw_and(dst, src)
        case .or:
            impro_bw_or(dst, src)
        case .xor:
            impro_bw_xor(dst, src)
        }
    }
}
