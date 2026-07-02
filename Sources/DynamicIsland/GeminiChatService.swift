import Foundation

struct GeminiChatService: AIChatService {
    let apiKey: String
    let model: String

    private struct GenerateResponse: Decodable {
        struct Candidate: Decodable {
            struct Content: Decodable {
                struct Part: Decodable { let text: String? }
                let parts: [Part]?
            }
            let content: Content?
        }
        let candidates: [Candidate]?
    }

    private struct ErrorEnvelope: Decodable {
        struct APIError: Decodable { let message: String }
        let error: APIError
    }

    func send(message: String, history: [ChatMessage]) async throws -> String {
        // `history` ya incluye el ultimo mensaje del usuario.
        // Gemini usa "model" en lugar de "assistant" como rol.
        let contents = history.map { m in
            [
                "role": m.role == .user ? "user" : "model",
                "parts": [["text": m.text]],
            ] as [String: Any]
        }

        let url = URL(string: "https://generativelanguage.googleapis.com/v1beta/models/\(model):generateContent")!
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.timeoutInterval = 120
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue(apiKey, forHTTPHeaderField: "x-goog-api-key")
        request.httpBody = try JSONSerialization.data(withJSONObject: ["contents": contents])

        let (data, response) = try await URLSession.shared.data(for: request)
        let status = (response as? HTTPURLResponse)?.statusCode ?? 0
        guard status == 200 else {
            let detail = (try? JSONDecoder().decode(ErrorEnvelope.self, from: data))?.error.message
            throw AIServiceError(message: detail ?? "Gemini respondió HTTP \(status).")
        }

        let text = (try JSONDecoder().decode(GenerateResponse.self, from: data)
            .candidates?.first?.content?.parts ?? [])
            .compactMap(\.text)
            .joined()
        guard !text.isEmpty else {
            throw AIServiceError(message: "Gemini devolvió una respuesta vacía.")
        }
        return text
    }
}
