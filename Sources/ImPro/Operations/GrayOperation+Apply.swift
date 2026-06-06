import CImPro

extension GrayOperation {
    func apply(dst: UnsafeMutablePointer<Img256>, src: UnsafePointer<Img256>) {
        switch self {
        case .addSaturate:
            impro_img256_add_saturate(dst, src)
        case .addWrap:
            impro_img256_add_wrap(dst, src)
        case .diffSaturate:
            impro_img256_diff_saturate(dst, src)
        case .diffWrap:
            impro_img256_diff_wrap(dst, src)
        case .average:
            impro_img256_avg(dst, src)
        case .minimum:
            impro_img256_min(dst, src)
        case .maximum:
            impro_img256_max(dst, src)
        case .harmonicAverage:
            impro_img256_harm_avg(dst, src)
        case .geometricAverage:
            impro_img256_geom_avg(dst, src)
        case .and:
            impro_img256_and(dst, src)
        case .or:
            impro_img256_or(dst, src)
        case .xor:
            impro_img256_xor(dst, src)
        }
    }

    func apply(dst: UnsafeMutablePointer<Img16>, src: UnsafePointer<Img16>) {
        switch self {
        case .addSaturate:
            impro_img16_add_saturate(dst, src)
        case .addWrap:
            impro_img16_add_wrap(dst, src)
        case .diffSaturate:
            impro_img16_diff_saturate(dst, src)
        case .diffWrap:
            impro_img16_diff_wrap(dst, src)
        case .average:
            impro_img16_avg(dst, src)
        case .minimum:
            impro_img16_min(dst, src)
        case .maximum:
            impro_img16_max(dst, src)
        case .harmonicAverage:
            impro_img16_harm_avg(dst, src)
        case .geometricAverage:
            impro_img16_geom_avg(dst, src)
        case .and:
            impro_img16_and(dst, src)
        case .or:
            impro_img16_or(dst, src)
        case .xor:
            impro_img16_xor(dst, src)
        }
    }
}
