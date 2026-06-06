extension Rgb: Codable {
    private enum CodingKeys: String, CodingKey {
        case r
        case g
        case b
    }

    public init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.init(
            r: try container.decode(UInt8.self, forKey: .r),
            g: try container.decode(UInt8.self, forKey: .g),
            b: try container.decode(UInt8.self, forKey: .b)
        )
    }

    public func encode(to encoder: any Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(r, forKey: .r)
        try container.encode(g, forKey: .g)
        try container.encode(b, forKey: .b)
    }
}
