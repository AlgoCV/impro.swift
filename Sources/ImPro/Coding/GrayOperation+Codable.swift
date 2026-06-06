extension GrayOperation: Codable {
    private var serializedName: String {
        switch self {
        case .addSaturate: return "addSaturate"
        case .addWrap: return "addWrap"
        case .diffSaturate: return "diffSaturate"
        case .diffWrap: return "diffWrap"
        case .average: return "average"
        case .minimum: return "minimum"
        case .maximum: return "maximum"
        case .harmonicAverage: return "harmonicAverage"
        case .geometricAverage: return "geometricAverage"
        case .and: return "and"
        case .or: return "or"
        case .xor: return "xor"
        }
    }

    public init(from decoder: any Decoder) throws {
        let container = try decoder.singleValueContainer()
        let name = try container.decode(String.self)
        switch name {
        case "addSaturate": self = .addSaturate
        case "addWrap": self = .addWrap
        case "diffSaturate": self = .diffSaturate
        case "diffWrap": self = .diffWrap
        case "average": self = .average
        case "minimum": self = .minimum
        case "maximum": self = .maximum
        case "harmonicAverage": self = .harmonicAverage
        case "geometricAverage": self = .geometricAverage
        case "and": self = .and
        case "or": self = .or
        case "xor": self = .xor
        default:
            throw DecodingError.dataCorruptedError(
                in: container,
                debugDescription: "Unknown GrayOperation \(name)"
            )
        }
    }

    public func encode(to encoder: any Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(serializedName)
    }
}
