extension Kernel {
    static func validateCustomDimensions(rows: UInt8, cols: UInt8, count: Int) throws {
        guard rows > 0, rows <= maxCustomRows else {
            throw ImProError.invalidKernel("rows must be in 1...\(maxCustomRows)")
        }
        guard cols > 0, cols <= maxCustomCols else {
            throw ImProError.invalidKernel("cols must be in 1...\(maxCustomCols)")
        }
        let expected = Int(rows) * Int(cols)
        guard count == expected else {
            throw ImProError.invalidElementCount(expected: expected, actual: count)
        }
    }

    static func validateZeroSumWeights(_ weights: [Int8]) throws {
        var sum: Int32 = 0
        for weight in weights {
            sum += Int32(weight)
        }
        guard sum == 0 else {
            throw ImProError.invalidKernel("zero-sum weights must sum to zero")
        }
    }

    static func validateUnitWeights(_ weights: [UInt8], denominator: UInt32) throws {
        guard denominator > 0 else {
            throw ImProError.invalidKernel("denominator must be greater than zero")
        }
        let sum = weights.reduce(UInt64(0)) { $0 + UInt64($1) }
        guard sum == UInt64(denominator) else {
            throw ImProError.invalidKernel("unit weights must sum to denominator")
        }
    }

    static func validateNonlinearDimensions(rows: UInt8, cols: UInt8, op: NonlinearOp) throws {
        guard rows > 0, rows <= maxCustomNonlinearRows else {
            throw ImProError.invalidKernel("rows must be in 1...\(maxCustomNonlinearRows)")
        }
        guard cols > 0, cols <= maxCustomNonlinearCols else {
            throw ImProError.invalidKernel("cols must be in 1...\(maxCustomNonlinearCols)")
        }
        if op == .median, (Int(rows) * Int(cols)) & 1 == 0 {
            throw ImProError.invalidKernel("median nonlinear kernel requires an odd-sized window")
        }
    }

    static func validateNonlinearShape(
        rows: UInt8,
        cols: UInt8,
        shape: [UInt8],
        op: NonlinearOp
    ) throws {
        guard rows > 0, rows <= maxCustomNonlinearRows else {
            throw ImProError.invalidKernel("rows must be in 1...\(maxCustomNonlinearRows)")
        }
        guard cols > 0, cols <= maxCustomNonlinearCols else {
            throw ImProError.invalidKernel("cols must be in 1...\(maxCustomNonlinearCols)")
        }
        let expected = Int(rows) * Int(cols)
        guard shape.count == expected else {
            throw ImProError.invalidElementCount(expected: expected, actual: shape.count)
        }
        switch op {
        case .max, .min, .and, .or, .xor:
            break
        case .average, .harmonicAverage, .geometricAverage, .median:
            throw ImProError.invalidKernel("custom-shape nonlinear kernel supports only max/min/and/or/xor")
        }
        var anyActive = false
        for weight in shape {
            if weight > 1 {
                throw ImProError.invalidKernel("custom-shape nonlinear weights must be 0 or 1")
            }
            if weight == 1 {
                anyActive = true
            }
        }
        guard anyActive else {
            throw ImProError.invalidKernel("custom-shape nonlinear kernel requires at least one active tap")
        }
    }
}
