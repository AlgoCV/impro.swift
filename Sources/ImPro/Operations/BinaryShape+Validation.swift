import CImPro

extension BinaryShape {
    static func validateCustomDimensions(rows: UInt8, cols: UInt8) throws -> Int {
        guard rows > 0, rows <= maxCustomRows else {
            throw ImProError.invalidShape("rows must be in 1...\(maxCustomRows)")
        }
        guard cols > 0, cols <= maxCustomCols else {
            throw ImProError.invalidShape("cols must be in 1...\(maxCustomCols)")
        }
        return Int(rows) * ((Int(cols) + 31) >> 5)
    }
}
