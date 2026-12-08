import Foundation

enum ClientIdentifier {
    static func normalized(_ raw: String?) -> String? {
        guard let raw, let uuid = UUID(uuidString: raw.trimmingCharacters(in: .whitespacesAndNewlines)),
              uuid.uuidString != "00000000-0000-0000-0000-000000000000" else { return nil }
        return uuid.uuidString
    }

    static func generated(defaults: UserDefaults, key: String = "generatedClientUUID") -> String {
        if let existing = normalized(defaults.string(forKey: key)) { return existing }
        let value = UUID().uuidString
        defaults.set(value, forKey: key)
        return value
    }
}
