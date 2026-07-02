import Foundation

protocol AIChatService {
    func send(message: String, history: [ChatMessage]) async throws -> String
}

/// Se usa mientras no haya API key guardada: responde en local para poder
/// probar la interfaz sin conexion.
struct MockAIChatService: AIChatService {
    func send(message: String, history: [ChatMessage]) async throws -> String {
        try? await Task.sleep(nanoseconds: 400_000_000)
        return "Aun no hay API key configurada. Pulsa el engranaje de arriba, elige un proveedor (DeepSeek, ChatGPT, Gemini, Claude o NVIDIA) y pega tu clave."
    }
}
