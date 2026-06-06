import ImPro

struct CheckFailure: Error, CustomStringConvertible {
    let message: String
    let file: StaticString
    let line: UInt

    var description: String {
        "\(file):\(line): \(message)"
    }
}

func expect(
    _ condition: @autoclosure () -> Bool,
    _ message: String,
    file: StaticString = #filePath,
    line: UInt = #line
) throws {
    guard condition() else { throw CheckFailure(message: message, file: file, line: line) }
}

func expectThrows(
    _ expected: ImProError,
    _ body: () throws -> Void,
    file: StaticString = #filePath,
    line: UInt = #line
) throws {
    do {
        try body()
        throw CheckFailure(message: "expected \(expected), got success", file: file, line: line)
    } catch let error as ImProError {
        try expect(error == expected, "expected \(expected), got \(error)", file: file, line: line)
    }
}

func checkGrayscaleAllocationCopiesAndAppliesOperations() throws {
    let zeroed = try GrayImage(cols: 2, rows: 1)
    try expect(zeroed.readPixels() == [0, 0], "grayscale allocation must be zero-initialized")

    let lhs = try GrayImage(cols: 4, rows: 1, pixels: [250, 10, 0xCC, 0xAA])
    let rhs = try GrayImage(cols: 4, rows: 1, pixels: [10, 20, 0xAA, 0x0F])

    try lhs.apply(.addSaturate, source: rhs)
    try expect(Array(lhs.readPixels()[0...1]) == [255, 30], "saturating add mismatch")

    try lhs.apply(.and, source: rhs)
    try expect(lhs.readPixels()[0] == 10, "bitwise AND mismatch")

    lhs.invert()
    try expect(lhs.readPixels()[0] == 245, "bitwise NOT mismatch")
}

func checkEveryGrayscaleOperationDispatches() throws {
    let cases: [(GrayOperation, [UInt8])] = [
        (.addSaturate, [255, 30, 150, 0]),
        (.addWrap, [4, 30, 150, 0]),
        (.diffSaturate, [240, 0, 50, 0]),
        (.diffWrap, [240, 246, 50, 0]),
        (.average, [130, 15, 75, 0]),
        (.minimum, [10, 10, 50, 0]),
        (.maximum, [250, 20, 100, 0]),
        (.harmonicAverage, [19, 13, 66, 0]),
        (.geometricAverage, [50, 14, 70, 0]),
        (.and, [10, 0, 32, 0]),
        (.or, [250, 30, 118, 0]),
        (.xor, [240, 30, 86, 0]),
    ]

    for (operation, expected) in cases {
        let lhs = try GrayImage(cols: 4, rows: 1, pixels: [250, 10, 100, 0])
        let rhs = try GrayImage(cols: 4, rows: 1, pixels: [10, 20, 50, 0])
        try lhs.apply(operation, source: rhs)
        try expect(lhs.readPixels() == expected, "\(operation) grayscale operation mismatch")
    }
}

func checkGrayscaleThresholdsIntoPackedBinaryImage() throws {
    let gray = try GrayImage(cols: 8, rows: 1, pixels: [0, 127, 128, 129, 255, 1, 2, 3])
    let binary = try gray.thresholded(threshold: 128)

    try expect(binary.readWords() == [0b0001_1100], "threshold packing mismatch")
    let col2 = try binary.bit(row: 0, col: 2)
    let col1 = try binary.bit(row: 0, col: 1)
    try expect(col2, "threshold bit at col 2 must be set")
    try expect(!col1, "threshold bit at col 1 must be clear")
}

func checkPackedBinaryExpandsIntoGrayscaleImage() throws {
    let binary = try BinaryImage(cols: 40, rows: 1)
    try binary.replaceWords([0xFFFF_FFFF, 0b0000_0001])

    let gray = try binary.toGray()

    var expected = [UInt8](repeating: 255, count: 32)
    expected.append(255)
    expected.append(contentsOf: [UInt8](repeating: 0, count: 7))
    try expect(gray.readPixels() == expected, "binary-to-gray expansion mismatch")
}

func checkGrayHistogramsAndKernel1Ds() throws {
    let gray = try GrayImage(cols: 4, rows: 2, pixels: [
        0, 3, 3, 7,
        7, 7, 9, 255,
    ])
    let hist = try gray.histogram()

    try expect(hist.size == 8, "histogram source size mismatch")
    try expect(hist.count(for: 0) == 1, "histogram bin 0 mismatch")
    try expect(hist.count(for: 3) == 2, "histogram bin 3 mismatch")
    try expect(hist.count(for: 7) == 3, "histogram bin 7 mismatch")
    try expect(hist.count(for: 255) == 1, "histogram bin 255 mismatch")
    try expect(hist.readCounts()[7] == 3, "histogram count copy mismatch")

    let mask = try GrayImage(cols: 4, rows: 2, pixels: [
        3, 7, 7, 7,
        7, 7, 7, 7,
    ])
    let maskHist = try mask.histogram()
    hist.apply(.diffSaturate, source: maskHist)
    try expect(hist.size == 8, "histogram operation must preserve source size")
    try expect(hist.count(for: 3) == 1, "histogram diff bin 3 mismatch")
    try expect(hist.count(for: 7) == 0, "histogram diff bin 7 mismatch")

    let smoothSrc = try GrayImage(cols: 4, rows: 4, pixels: [
        9,  9,  9,  9,
        10, 10, 10, 10,
        10, 10, 10, 10,
        11, 11, 11, 11,
    ])
    let smoothHist = try smoothSrc.histogram()
    let ca = try Ca256(weights: [1, 2, 1], denominator: 4)
    let smoothed = try smoothHist.convolved(ca)

    try expect(smoothed.size == 16, "CA histogram source size mismatch")
    try expect(smoothed.count(for: 8) == 1, "CA histogram bin 8 mismatch")
    try expect(smoothed.count(for: 9) == 4, "CA histogram bin 9 mismatch")
    try expect(smoothed.count(for: 10) == 6, "CA histogram bin 10 mismatch")
    try expect(smoothed.count(for: 11) == 4, "CA histogram bin 11 mismatch")
    try expect(smoothed.count(for: 12) == 1, "CA histogram bin 12 mismatch")
}

func checkEveryGrayHistogramOperationDispatches() throws {
    let cases: [(HistogramOperation, [(UInt8, UInt32)])] = [
        (.addSaturate, [(1, 4), (2, 5), (3, 1), (4, 2)]),
        (.diffSaturate, [(1, 2), (2, 0), (3, 1), (4, 0)]),
        (.and, [(1, 1), (2, 2), (3, 0), (4, 0)]),
        (.or, [(1, 3), (2, 3), (3, 1), (4, 2)]),
        (.xor, [(1, 2), (2, 1), (3, 1), (4, 2)]),
    ]

    for (operation, expectedCounts) in cases {
        let dst = try GrayImage(cols: 6, rows: 1, pixels: [1, 1, 1, 2, 2, 3]).histogram()
        let src = try GrayImage(cols: 6, rows: 1, pixels: [1, 2, 2, 2, 4, 4]).histogram()
        dst.apply(operation, source: src)
        try expect(dst.size == 6, "\(operation) histogram operation must preserve source size")
        for (bin, count) in expectedCounts {
            try expect(dst.count(for: bin) == count, "\(operation) histogram bin \(bin) mismatch")
        }
    }

    let hist = try GrayImage(cols: 4, rows: 1, pixels: [1, 1, 1, 2]).histogram()
    hist.invert()
    try expect(hist.size == 4, "histogram invert must preserve source size")
    try expect(hist.count(for: 1) == ~UInt32(3), "histogram invert bin 1 mismatch")
}

func checkBinaryOperationsPreservePaddingContract() throws {
    let lhs = try BinaryImage(cols: 33, rows: 1)
    let rhs = try BinaryImage(cols: 33, rows: 1)
    try lhs.replaceWords([0xAAAA_AAAA, 0xFFFF_FFFF])
    try rhs.replaceWords([0x5555_5555, 0xFFFF_FFFF])

    try lhs.apply(.xor, source: rhs)
    try expect(lhs.readWords() == [0xFFFF_FFFF, 0], "binary XOR mismatch")

    lhs.invert()
    try expect(lhs.readWords() == [0, 1], "binary NOT padding mismatch")
}

func checkEveryBinaryOperationDispatches() throws {
    let cases: [(BinaryOperation, [UInt32])] = [
        (.and, [0, 1]),
        (.or, [0xFFFF_FFFF, 1]),
        (.xor, [0xFFFF_FFFF, 0]),
    ]

    for (operation, expected) in cases {
        let lhs = try BinaryImage(cols: 33, rows: 1)
        let rhs = try BinaryImage(cols: 33, rows: 1)
        try lhs.replaceWords([0xAAAA_AAAA, 0xFFFF_FFFF])
        try rhs.replaceWords([0x5555_5555, 0xFFFF_FFFF])
        try lhs.apply(operation, source: rhs)
        try expect(lhs.readWords() == expected, "\(operation) binary operation mismatch")
    }
}

func checkMorphologyUsesBoxBinaryShape() throws {
    let src = try BinaryImage(cols: 5, rows: 5)
    try src.setBit(row: 2, col: 2)

    let shape = try BinaryShape(rows: 3, cols: 3, maskWords: [0b111, 0b111, 0b111])
    let dst = try src.dilated(using: shape)

    try expect(dst.readWords() == [0, 0b1110, 0b1110, 0b1110, 0], "box dilation mismatch")
}

func checkMorphologyUsesCustomBinaryShape() throws {
    let src = try BinaryImage(cols: 5, rows: 5)
    try src.setBit(row: 2, col: 2)

    let shape = try ShapeBw(rows: 3, cols: 3, maskWords: [
        0b010,
        0b111,
        0b010,
    ])
    let dst = try src.dilated(using: shape)

    try expect(dst.readWords() == [0, 0b00100, 0b01110, 0b00100, 0], "custom ShapeBw dilation mismatch")
}

func checkBinarySegmentationLabelsComponents() throws {
    let src = try BinaryImage(cols: 3, rows: 3)
    try src.setBit(row: 0, col: 0)
    try src.setBit(row: 1, col: 1)
    try src.setBit(row: 2, col: 2)

    let cross = try src.segmented(connection: .cross)
    let square = try src.segmented(connection: .square)

    try expect(SegConn.allCases.count == 2, "segmentation connection count mismatch")
    try expect(cross.readPixels() == [
        1, 0, 0,
        0, 2, 0,
        0, 0, 3,
    ], "cross segmentation mismatch")
    try expect(square.readPixels() == [
        1, 0, 0,
        0, 1, 0,
        0, 0, 1,
    ], "square segmentation mismatch")
}

func checkKernelsFilterImages() throws {
    let src = try GrayImage(cols: 5, rows: 5, pixels: Array(repeating: 16, count: 25))
    let kernel = try Kernel(rows: 3, cols: 3, unitWeights: [1, 2, 1, 2, 4, 2, 1, 2, 1], denominator: 16)
    let dst = try src.filtered(kernel)

    try expect(dst.readPixels()[2 * 5 + 2] == 16, "gaussian filter center mismatch")
}

func checkCustomKernel256FilterImages() throws {
    let src = try GrayImage(cols: 5, rows: 5, pixels: [
        0, 0, 0, 0, 0,
        0, 1, 2, 3, 0,
        0, 4, 5, 6, 0,
        0, 7, 8, 9, 0,
        0, 0, 0, 0, 0,
    ])
    let kernel = try Kernel256(rows: 3, cols: 3, unitWeights: Array(repeating: 1, count: 9), denominator: 9)
    let dst = try src.filtered(kernel)

    try expect(dst.readPixels()[2 * 5 + 2] == 5, "custom Kernel256 filter center mismatch")
}

func checkCustomNonlinearKernelDispatchesEachReducer() throws {
    let src = try GrayImage(cols: 5, rows: 5, pixels: [
        0, 0, 0, 0, 0,
        0, 1, 2, 3, 0,
        0, 4, 5, 6, 0,
        0, 7, 8, 9, 0,
        0, 0, 0, 0, 0,
    ])
    let expected: [(Kernel.NonlinearOp, UInt8)] = [
        (.median, 5),
        (.max, 9),
        (.min, 1),
        (.average, 5),
        (.harmonicAverage, 3),
        (.geometricAverage, 4),
        (.and, 0),
        (.or, 15),
        (.xor, 1),
    ]
    try expect(Kernel.NonlinearOp.allCases.count == expected.count, "NonlinearOp.allCases mismatch")

    for (op, center) in expected {
        let kernel = try Kernel(rows: 3, cols: 3, nonlinear: op)
        let dst = try src.filtered(kernel)
        try expect(dst.readPixels()[2 * 5 + 2] == center, "nonlinear \(op) filter center mismatch")
    }
}

func checkCustomNonlinearKernelSupportsLargerWindows() throws {
    var pixels = [UInt8](repeating: 0, count: 9 * 9)
    pixels[4 * 9 + 4] = 9
    let src = try GrayImage(cols: 9, rows: 9, pixels: pixels)

    let maxKernel = try Kernel(rows: 5, cols: 5, nonlinear: .max)
    let maxDst = try src.filtered(maxKernel)
    try expect(maxDst.readPixels()[4 * 9 + 4] == 9, "nonlinear max 5x5 center mismatch")

    let medianKernel = try Kernel(rows: 5, cols: 5, nonlinear: .median)
    let medianDst = try src.filtered(medianKernel)
    try expect(medianDst.readPixels()[4 * 9 + 4] == 0, "nonlinear median 5x5 center mismatch")
}

func checkCustomNonlinearKernelRejectsInvalidInputs() throws {
    try expectThrows(.invalidKernel("rows must be in 1...\(Kernel.maxCustomNonlinearRows)")) {
        _ = try Kernel(rows: 0, cols: 3, nonlinear: .max)
    }
    try expectThrows(.invalidKernel("rows must be in 1...\(Kernel.maxCustomNonlinearRows)")) {
        _ = try Kernel(rows: 10, cols: 3, nonlinear: .max)
    }
    try expectThrows(.invalidKernel("cols must be in 1...\(Kernel.maxCustomNonlinearCols)")) {
        _ = try Kernel(rows: 3, cols: 0, nonlinear: .max)
    }
    try expectThrows(.invalidKernel("cols must be in 1...\(Kernel.maxCustomNonlinearCols)")) {
        _ = try Kernel(rows: 3, cols: 10, nonlinear: .max)
    }
    try expectThrows(.invalidKernel("median nonlinear kernel requires an odd-sized window")) {
        _ = try Kernel(rows: 2, cols: 3, nonlinear: .median)
    }
}

func checkCustomShapeNonlinearKernelDispatchesSupportedReducers() throws {
    // Cross shape selects { 2, 4, 5, 6, 8 } from a 3x3 ramp { 1..9 }.
    let shape: [UInt8] = [0, 1, 0, 1, 1, 1, 0, 1, 0]
    let src = try GrayImage(cols: 3, rows: 3, pixels: Array(1...9))
    let expected: [(Kernel.NonlinearOp, UInt8)] = [
        (.max, 8),
        (.min, 2),
        (.and, 0),
        (.or, 15),
        (.xor, 13),
    ]
    for (op, center) in expected {
        let kernel = try Kernel(rows: 3, cols: 3, nonlinearShape: shape, op: op)
        let dst = try src.filtered(kernel)
        try expect(dst.readPixels()[1 * 3 + 1] == center, "nonlinearShape \(op) center mismatch")
    }
}

func checkCustomShapeNonlinearKernelRejectsInvalidInputs() throws {
    let cross: [UInt8] = [0, 1, 0, 1, 1, 1, 0, 1, 0]
    try expectThrows(.invalidKernel("rows must be in 1...\(Kernel.maxCustomNonlinearRows)")) {
        _ = try Kernel(rows: 0, cols: 3, nonlinearShape: cross, op: .max)
    }
    try expectThrows(.invalidKernel("rows must be in 1...\(Kernel.maxCustomNonlinearRows)")) {
        _ = try Kernel(rows: 10, cols: 3, nonlinearShape: cross, op: .max)
    }
    try expectThrows(.invalidKernel("cols must be in 1...\(Kernel.maxCustomNonlinearCols)")) {
        _ = try Kernel(rows: 3, cols: 0, nonlinearShape: cross, op: .max)
    }
    try expectThrows(.invalidKernel("cols must be in 1...\(Kernel.maxCustomNonlinearCols)")) {
        _ = try Kernel(rows: 3, cols: 10, nonlinearShape: cross, op: .max)
    }
    try expectThrows(.invalidElementCount(expected: 9, actual: 8)) {
        _ = try Kernel(rows: 3, cols: 3, nonlinearShape: Array(cross.prefix(8)), op: .max)
    }
    let unsupported: [Kernel.NonlinearOp] = [.average, .harmonicAverage, .geometricAverage, .median]
    for op in unsupported {
        try expectThrows(.invalidKernel("custom-shape nonlinear kernel supports only max/min/and/or/xor")) {
            _ = try Kernel(rows: 3, cols: 3, nonlinearShape: cross, op: op)
        }
    }
    try expectThrows(.invalidKernel("custom-shape nonlinear weights must be 0 or 1")) {
        let bad: [UInt8] = [0, 1, 0, 1, 2, 1, 0, 1, 0]
        _ = try Kernel(rows: 3, cols: 3, nonlinearShape: bad, op: .max)
    }
    try expectThrows(.invalidKernel("custom-shape nonlinear kernel requires at least one active tap")) {
        let zero: [UInt8] = Array(repeating: 0, count: 9)
        _ = try Kernel(rows: 3, cols: 3, nonlinearShape: zero, op: .max)
    }
}


func checkInvalidDimensionsThrowBeforeCallingC() throws {
    try expectThrows(.invalidDimensions(ImageDimensions(cols: 0, rows: 1))) {
        _ = try GrayImage(cols: 0, rows: 1)
    }

    try expectThrows(.invalidDimensions(ImageDimensions(cols: 1, rows: 0))) {
        _ = try BinaryImage(cols: 1, rows: 0)
    }

    try expectThrows(.invalidKernel("unit weights must sum to denominator")) {
        _ = try Kernel256(rows: 3, cols: 3, unitWeights: Array(repeating: 1, count: 9), denominator: 8)
    }

    try expectThrows(.invalidKernel("zero-sum weights must sum to zero")) {
        _ = try Kernel256(rows: 3, cols: 3, zeroSumWeights: Array(repeating: 1, count: 9))
    }

    try expectThrows(.invalidShape("rows must be in 1...\(ShapeBw.maxCustomRows)")) {
        _ = try ShapeBw(rows: 0, cols: 3, maskWords: [0, 0, 0])
    }
}

func checkSwiftValidationBoundaries() throws {
    let gray = try GrayImage(cols: 2, rows: 1, pixels: [1, 2])
    try expectThrows(.invalidElementCount(expected: 2, actual: 1)) {
        try gray.replacePixels([1])
    }

    let binary = try BinaryImage(cols: 33, rows: 1)
    try expectThrows(.invalidElementCount(expected: 2, actual: 1)) {
        try binary.replaceWords([0])
    }
    try expectThrows(.indexOutOfBounds(row: 0, col: 33, dimensions: binary.dimensions)) {
        _ = try binary.bit(row: 0, col: 33)
    }
    try expectThrows(.indexOutOfBounds(row: 1, col: 0, dimensions: binary.dimensions)) {
        try binary.setBit(row: 1, col: 0)
    }

    let otherGray = try GrayImage(cols: 1, rows: 2, pixels: [1, 2])
    try expectThrows(.incompatibleDimensions(expected: gray.dimensions, actual: otherGray.dimensions)) {
        try gray.apply(.addWrap, source: otherGray)
    }
    try expectThrows(.incompatibleDimensions(expected: otherGray.dimensions, actual: gray.dimensions)) {
        try gray.threshold(into: try BinaryImage(cols: 1, rows: 2), threshold: 1)
    }

    let kernel = try Kernel(rows: 3, cols: 3, unitWeights: [1, 2, 1, 2, 4, 2, 1, 2, 1], denominator: 16)
    try expectThrows(.aliasingNotSupported("filter")) {
        try gray.filter(kernel, into: gray)
    }

    let shape = try BinaryShape(rows: 3, cols: 3, maskWords: [0b111, 0b111, 0b111])
    try expectThrows(.aliasingNotSupported("dilation")) {
        try binary.dilate(source: binary, shape: shape)
    }

    try expectThrows(.invalidElementCount(expected: 9, actual: 8)) {
        _ = try Kernel256(rows: 3, cols: 3, unitWeights: Array(repeating: 1, count: 8), denominator: 8)
    }
    try expectThrows(.invalidKernel("denominator must be greater than zero")) {
        _ = try Kernel256(rows: 1, cols: 1, unitWeights: [1], denominator: 0)
    }
    try expectThrows(.invalidElementCount(expected: 3, actual: 2)) {
        _ = try ShapeBw(rows: 3, cols: 3, maskWords: [0, 0])
    }
}

func checkResampleAndCrop() throws {
    let src = try GrayImage(cols: 2, rows: 2, pixels: [10, 20, 30, 40])
    let dst = try src.resampled(cols: 4, rows: 4, strategy: .nearest)
    try expect(dst.cols == 4, "nearest cols mismatch")
    try expect(dst.rows == 4, "nearest rows mismatch")

    let kernel = try Kernel256(rows: 3, cols: 3, unitWeights: Array(repeating: 1, count: 9), denominator: 9)
    let dstK = try src.resampled(cols: 4, rows: 4, kernel: kernel)
    try expect(dstK.cols == 4, "resample_kernel cols mismatch")

    let cropped = try src.cropped(cols: 4, rows: 4, offX: 1, offY: 1, fill: 255)
    try expect(cropped.cols == 4, "crop cols mismatch")
    try expect(cropped.readPixels()[0] == 255, "crop fill mismatch")

    // Packed 4-bit resample/crop
    let src16 = try PaletteImage(cols: 2, rows: 2)
    let dst16 = try src16.resampled(cols: 4, rows: 4, strategy: .nearest)
    try expect(dst16.cols == 4, "nearest 16 cols mismatch")

    let dst16K = try src16.resampled(cols: 4, rows: 4, kernel: kernel)
    try expect(dst16K.cols == 4, "resample_kernel 16 cols mismatch")

    let cropped16 = try src16.cropped(cols: 4, rows: 4, offX: 1, offY: 1, fill: 15)
    try expect(cropped16.cols == 4, "crop 16 cols mismatch")
}

/// Runs the Swift wrapper checks against the Zig-backed C API.
public func runImProChecks() throws {
    try checkGrayscaleAllocationCopiesAndAppliesOperations()
    try checkEveryGrayscaleOperationDispatches()
    try checkGrayscaleThresholdsIntoPackedBinaryImage()
    try checkPackedBinaryExpandsIntoGrayscaleImage()
    try checkGrayHistogramsAndKernel1Ds()
    try checkEveryGrayHistogramOperationDispatches()
    try checkBinaryOperationsPreservePaddingContract()
    try checkEveryBinaryOperationDispatches()
    try checkMorphologyUsesBoxBinaryShape()
    try checkMorphologyUsesCustomBinaryShape()
    try checkBinarySegmentationLabelsComponents()
    try checkKernelsFilterImages()
    try checkCustomKernel256FilterImages()
    try checkCustomNonlinearKernelDispatchesEachReducer()
    try checkCustomNonlinearKernelSupportsLargerWindows()
    try checkCustomNonlinearKernelRejectsInvalidInputs()
    try checkCustomShapeNonlinearKernelDispatchesSupportedReducers()
    try checkCustomShapeNonlinearKernelRejectsInvalidInputs()
    try checkInvalidDimensionsThrowBeforeCallingC()
    try checkSwiftValidationBoundaries()
    try checkResampleAndCrop()
}
