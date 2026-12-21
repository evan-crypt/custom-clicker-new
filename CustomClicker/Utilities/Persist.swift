import Foundation

enum Persist {
    static var documents: URL {
        FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
    }

    static var configURL: URL { documents.appendingPathComponent("config.json") }
    static var stateURL: URL { documents.appendingPathComponent("state.json") }

    static func save<T: Encodable>(_ value: T, to url: URL) {
        guard let data = try? JSONEncoder().encode(value) else { return }
        try? data.write(to: url, options: .atomic)
    }

    static func load<T: Codable>(_ url: URL, defaults: T) -> T? {
        guard let data = try? Data(contentsOf: url) else { return nil }
        return decode(data, defaults: defaults)
    }

    static func decode<T: Codable>(_ data: Data, defaults: T) -> T? {
        if let v = try? JSONDecoder().decode(T.self, from: data) { return v }
        guard let defData = try? JSONEncoder().encode(defaults),
              let base = try? JSONSerialization.jsonObject(with: defData),
              let saved = try? JSONSerialization.jsonObject(with: data) else { return nil }
        let merged = merge(base, saved)
        guard JSONSerialization.isValidJSONObject(merged),
              let mergedData = try? JSONSerialization.data(withJSONObject: merged) else { return nil }
        return try? JSONDecoder().decode(T.self, from: mergedData)
    }

    static func merge(_ base: Any, _ over: Any) -> Any {
        if let b = base as? [String: Any], let o = over as? [String: Any] {
            var result = b
            for (key, value) in o {
                if let existing = b[key] {
                    result[key] = merge(existing, value)
                } else {
                    result[key] = value
                }
            }
            return result
        }
        if let b = base as? [Any], let o = over as? [Any] {
            if let template = b.first as? [String: Any] {
                return o.map { merge(template, $0) }
            }
            return o
        }
        return over
    }
}
