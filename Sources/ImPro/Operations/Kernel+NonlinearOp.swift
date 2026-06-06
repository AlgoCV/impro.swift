import CImPro

extension Kernel.NonlinearOp {
    var rawValue: impro_nonlinear_op {
        switch self {
        case .max: return IMPRO_NONLINEAR_MAX
        case .min: return IMPRO_NONLINEAR_MIN
        case .average: return IMPRO_NONLINEAR_AVG
        case .harmonicAverage: return IMPRO_NONLINEAR_HARM_AVG
        case .geometricAverage: return IMPRO_NONLINEAR_GEOM_AVG
        case .and: return IMPRO_NONLINEAR_AND
        case .or: return IMPRO_NONLINEAR_OR
        case .xor: return IMPRO_NONLINEAR_XOR
        case .median: return IMPRO_NONLINEAR_MEDIAN
        }
    }
}
