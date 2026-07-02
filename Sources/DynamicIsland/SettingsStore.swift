import Foundation

/// Las claves se guardan en UserDefaults (un plist local de tu usuario).
/// No se usa el Llavero a proposito: los binarios de `swift build` van
/// firmados ad-hoc y cambian en cada compilacion, asi que el Llavero
/// pediria la contrasena de sesion tras cada rebuild.
enum SettingsStore {
    private static let providerKey = "aiProvider"

    static var provider: AIProvider {
        get {
            if let raw = UserDefaults.standard.string(forKey: providerKey),
               let provider = AIProvider(rawValue: raw) {
                return provider
            }
            return .deepseek
        }
        set { UserDefaults.standard.set(newValue.rawValue, forKey: providerKey) }
    }

    static func apiKey(for provider: AIProvider) -> String {
        // "deepseekAPIKey" era la clave usada cuando solo existia DeepSeek;
        // se mantiene para no perder la clave ya guardada.
        let legacy = provider == .deepseek
            ? UserDefaults.standard.string(forKey: "deepseekAPIKey") : nil
        return UserDefaults.standard.string(forKey: "apiKey.\(provider.rawValue)") ?? legacy ?? ""
    }

    static func setAPIKey(_ key: String, for provider: AIProvider) {
        UserDefaults.standard.set(key, forKey: "apiKey.\(provider.rawValue)")
    }

    static func model(for provider: AIProvider) -> String {
        UserDefaults.standard.string(forKey: "model.\(provider.rawValue)") ?? provider.defaultModel
    }

    static func setModel(_ model: String, for provider: AIProvider) {
        UserDefaults.standard.set(model, forKey: "model.\(provider.rawValue)")
    }
}
