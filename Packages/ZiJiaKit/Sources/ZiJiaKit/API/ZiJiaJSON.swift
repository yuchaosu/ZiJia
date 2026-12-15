import Foundation

/// 客户端和服务端统一的 JSON 编码：日期用带毫秒的 ISO 8601，增量同步不丢精度
public enum ZiJiaJSON {
    private static let style = Date.ISO8601FormatStyle(includingFractionalSeconds: true)

    public static var encoder: JSONEncoder {
        let e = JSONEncoder()
        e.dateEncodingStrategy = .custom { date, enc in
            var c = enc.singleValueContainer()
            try c.encode(date.formatted(style))
        }
        return e
    }

    public static var decoder: JSONDecoder {
        let d = JSONDecoder()
        d.dateDecodingStrategy = .custom { dec in
            let c = try dec.singleValueContainer()
            let s = try c.decode(String.self)
            if let date = try? style.parse(s) { return date }
            if let date = try? Date.ISO8601FormatStyle().parse(s) { return date }
            throw DecodingError.dataCorruptedError(in: c, debugDescription: "无法解析日期 \(s)")
        }
        return d
    }
}
