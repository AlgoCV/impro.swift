extension SegConn: Codable {
    private var serializedName: String {
        switch self {
        case .cross: return "cross"
        case .square: return "square"
        }
    }

    public init(from decoder: any Decoder) throws {
        let container = try decoder.singleValueContainer()
        let name = try container.decode(String.self)
        switch name {
        case "cross": self = .cross
        case "square": self = .square
        default:
            throw DecodingError.dataCorruptedError(
                in: container,
                debugDescription: "Unknown SegConn \(name)"
            )
        }
    }

    public func encode(to encoder: any Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(serializedName)
    }
}
