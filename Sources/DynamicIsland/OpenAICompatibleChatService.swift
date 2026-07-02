import Foundation

struct AIServiceError: LocalizedError {
    let message: String
    var errorDescription: String? { message }
}

/// DeepSeek, OpenAI y NVIDIA NIM comparten el mismo formato de API
/// ("chat/completions" estilo OpenAI); solo cambian endpoint, clave y modelo.
struct OpenAICompatibleChatService: AIChatService {
    let endpoint: URL
    let apiKey: String
    let model: String
    let providerName: String

    private struct CompletionResponse: Decodable {
        struct Choice: Decodable {
            struct Message: Decodable { let content: String }
            let message: Message
        }
        let choices: [Choice]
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

        var request = URLRequest(url: endpoint)
        request.httpMethod = "POST"
        request.timeoutInterval = 120
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        request.httpBody = try JSONSerialization.data(withJSONObject: [
            "model": model,
            "messages": apiMessages,
        ])

        let (data, response) = try await URLSession.shared.data(for: request)
        let status = (response as? HTTPURLResponse)?.statusCode ?? 0
        guard status == 200 else {
            let detail = (try? JSONDecoder().decode(ErrorEnvelope.self, from: data))?.error.message
            throw AIServiceError(message: detail ?? "\(providerName) respondió HTTP \(status).")
        }

        guard let content = try JSONDecoder().decode(CompletionResponse.self, from: data)
            .choices.first?.message.content, !content.isEmpty else {
            throw AIServiceError(message: "\(providerName) devolvió una respuesta vacía.")
        }
        return content
    }
}
