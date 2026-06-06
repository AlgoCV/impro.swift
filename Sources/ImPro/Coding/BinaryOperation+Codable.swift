extension BinaryOperation: Codable {
    private var serializedName: String {
        switch self {
        case .and: return "and"
        case .or: return "or"
        case .xor: return "xor"
        }
    }

    public init(from decoder: any Decoder) throws {
        let container = try decoder.singleValueContainer()
        let name = try container.decode(String.self)
        switch name {
        case "and": self = .and
        case "or": self = .or
        case "xor": self = .xor
        default:
            throw DecodingError.dataCorruptedError(
                in: container,
                debugDescription: "Unknown BinaryOperation \(name)"
            )
        }
    }

    public func encode(to encoder: any Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(serializedName)
    }
}
