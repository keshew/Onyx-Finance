import Foundation

protocol AppStorageType {
    func load() -> AppState?
    func save(_ state: AppState)
    func reset()
}

final class UserDefaultsAppStorage: AppStorageType {
    private let key = "premium_finance_app_state_v1"
    private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    func load() -> AppState? {
        guard let data = defaults.data(forKey: key) else { return nil }
        do {
            return try JSONDecoder().decode(AppState.self, from: data)
        } catch {
            return nil
        }
    }

    func save(_ state: AppState) {
        do {
            let data = try JSONEncoder().encode(state)
            defaults.set(data, forKey: key)
        } catch {
            // ignore in demo
        }
    }

    func reset() {
        defaults.removeObject(forKey: key)
    }
}
