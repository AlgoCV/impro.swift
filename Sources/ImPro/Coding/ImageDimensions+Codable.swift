extension ImageDimensions: Codable {
    private enum CodingKeys: String, CodingKey {
        case cols
        case rows
    }

    public init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.init(
            cols: try container.decode(UInt16.self, forKey: .cols),
            rows: try container.decode(UInt16.self, forKey: .rows)
        )
    }

    public func encode(to encoder: any Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(cols, forKey: .cols)
        try container.encode(rows, forKey: .rows)
    }
}
