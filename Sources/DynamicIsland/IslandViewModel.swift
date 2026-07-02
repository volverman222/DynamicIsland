import Foundation

enum ChatRole {
    case user, assistant
}

struct ChatMessage: Identifiable {
    let id = UUID()
    let role: ChatRole
    let text: String
}

@MainActor
final class IslandViewModel: ObservableObject {
    @Published var isExpanded = false
    @Published var messages: [ChatMessage] = []
    @Published var draft: String = ""
    @Published var isThinking = false
    @Published var showSettings = false

    /// Proveedor seleccionado en el panel de ajustes. Al cambiarlo se
    /// recargan los drafts de clave y modelo de ese proveedor.
    @Published var selectedProvider: AIProvider {
        didSet { loadDrafts(for: selectedProvider) }
    }
    @Published var apiKeyDraft: String = ""
    @Published var modelDraft: String = ""
    @Published var hasAPIKey: Bool

    /// Asignado por el IslandWindowController para poder colapsar la isla
    /// desde el boton de cerrar dentro de la UI de SwiftUI.
    var onClose: (() -> Void)?

    init() {
        let provider = SettingsStore.provider
        selectedProvider = provider
        hasAPIKey = !SettingsStore.apiKey(for: provider).isEmpty
        loadDrafts(for: provider)
    }

    /// Nombre del proveedor activo (el guardado, no el que se este
    /// explorando en ajustes) para mostrarlo en la cabecera.
    var activeProviderName: String {
        SettingsStore.provider.displayName
    }

    private func loadDrafts(for provider: AIProvider) {
        apiKeyDraft = SettingsStore.apiKey(for: provider)
        modelDraft = SettingsStore.model(for: provider)
    }

    private var service: AIChatService {
        let provider = SettingsStore.provider
        let key = SettingsStore.apiKey(for: provider)
        guard !key.isEmpty else { return MockAIChatService() }
        return provider.makeService(apiKey: key, model: SettingsStore.model(for: provider))
    }

    func send() {
        let text = draft.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty, !isThinking else { return }

        messages.append(ChatMessage(role: .user, text: text))
        draft = ""
        isThinking = true

        let service = self.service
        let history = messages
        Task {
            do {
                let reply = try await service.send(message: text, history: history)
                messages.append(ChatMessage(role: .assistant, text: reply))
            } catch {
                messages.append(ChatMessage(role: .assistant, text: "⚠️ \(error.localizedDescription)"))
            }
            isThinking = false
        }
    }

    func saveSettings() {
        let key = apiKeyDraft.trimmingCharacters(in: .whitespacesAndNewlines)
        var model = modelDraft.trimmingCharacters(in: .whitespacesAndNewlines)
        if model.isEmpty { model = selectedProvider.defaultModel }

        apiKeyDraft = key
        modelDraft = model
        SettingsStore.provider = selectedProvider
        SettingsStore.setAPIKey(key, for: selectedProvider)
        SettingsStore.setModel(model, for: selectedProvider)
        hasAPIKey = !key.isEmpty
        showSettings = false
        objectWillChange.send()
    }

    func clearAPIKey() {
        apiKeyDraft = ""
        SettingsStore.setAPIKey("", for: selectedProvider)
        hasAPIKey = !SettingsStore.apiKey(for: SettingsStore.provider).isEmpty
    }
}
