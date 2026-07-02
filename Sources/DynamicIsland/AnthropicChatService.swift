import Foundation

struct AnthropicChatService: AIChatService {
    let apiKey: String
    let model: String

    private struct MessagesResponse: Decodable {
        struct ContentBlock: Decodable {
            let type: String
            let text: String?
        }
        let content: [ContentBlock]
        let stop_reason: String?
    }

    private struct ErrorEnvelope: Decodable {
        struct APIError: Decodable { let message: String }
        let error: APIError
    }

    func send(message: String, history: [ChatMessage]) async throws -> String {
        // `history` ya incluye el ultimo mensaje del usuario.
        let apiMessages = history.map { m in
            ["role": m.role == .user ? "user" : "assistant", "content": m.text]
        }

        var request = URLRequest(url: URL(string: "https://api.anthropic.com/v1/messages")!)
        request.httpMethod = "POST"
        request.timeoutInterval = 120
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue(apiKey, forHTTPHeaderField: "x-api-key")
        request.setValue("2023-06-01", forHTTPHeaderField: "anthropic-version")
        request.httpBody = try JSONSerialization.data(withJSONObject: [
            "model": model,
            "max_tokens": 16000,
            "messages": apiMessages,
        ])

        let (data, response) = try await URLSession.shared.data(for: request)
        let status = (response as? HTTPURLResponse)?.statusCode ?? 0
        guard status == 200 else {
            let detail = (try? JSONDecoder().decode(ErrorEnvelope.self, from: data))?.error.message
            throw AIServiceError(message: detail ?? "Claude respondió HTTP \(status).")
        }

        let decoded = try JSONDecoder().decode(MessagesResponse.self, from: data)
        if decoded.stop_reason == "refusal" {
            throw AIServiceError(message: "Claude rechazó la petición por motivos de seguridad.")
        }
        let text = decoded.content
            .filter { $0.type == "text" }
            .compactMap(\.text)
            .joined()
        guard !text.isEmpty else {
            throw AIServiceError(message: "Claude devolvió una respuesta vacía.")
        }
        return text
    }
}
