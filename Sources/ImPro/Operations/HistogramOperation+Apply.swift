import CImPro

extension HistogramOperation {
    func apply(dst: UnsafeMutablePointer<Hist256>, src: UnsafePointer<Hist256>) {
        switch self {
        case .addSaturate:
            impro_hist_add_saturate(dst, src)
        case .diffSaturate:
            impro_hist_diff_saturate(dst, src)
        case .and:
            impro_hist_and(dst, src)
        case .or:
            impro_hist_or(dst, src)
        case .xor:
            impro_hist_xor(dst, src)
        }
    }
}
