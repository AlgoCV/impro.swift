import CImPro

extension SegConn {
    func apply(src: UnsafePointer<ImgBw>, dst: UnsafeMutablePointer<Img256>) {
        switch self {
        case .cross:
            impro_bw_segment4(src, dst)
        case .square:
            impro_bw_segment8(src, dst)
        }
    }
}
