import Foundation

enum AIProvider: String, CaseIterable, Identifiable {
    case deepseek
    case openai
    case gemini
    case claude
    case nvidia

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .deepseek: return "DeepSeek"
        case .openai: return "ChatGPT (OpenAI)"
        case .gemini: return "Gemini (Google)"
        case .claude: return "Claude (Anthropic)"
        case .nvidia: return "NVIDIA NIM"
        }
    }

    var defaultModel: String {
        switch self {
        case .deepseek: return "deepseek-chat"
        case .openai: return "gpt-5.1"
        case .gemini: return "gemini-2.5-flash"
        case .claude: return "claude-opus-4-8"
        case .nvidia: return "meta/llama-3.3-70b-instruct"
        }
    }

    var keyPlaceholder: String {
        switch self {
        case .deepseek: return "sk-..."
        case .openai: return "sk-..."
        case .gemini: return "AIza..."
        case .claude: return "sk-ant-..."
        case .nvidia: return "nvapi-..."
        }
    }

    var keyHint: String {
        switch self {
        case .deepseek: return "platform.deepseek.com"
        case .openai: return "platform.openai.com"
        case .gemini: return "aistudio.google.com/apikey"
        case .claude: return "console.anthropic.com"
        case .nvidia: return "build.nvidia.com"
        }
    }

    func makeService(apiKey: String, model: String) -> AIChatService {
        switch self {
        case .deepseek:
            return OpenAICompatibleChatService(
                endpoint: URL(string: "https://api.deepseek.com/chat/completions")!,
                apiKey: apiKey, model: model, providerName: displayName)
        case .openai:
            return OpenAICompatibleChatService(
                endpoint: URL(string: "https://api.openai.com/v1/chat/completions")!,
                apiKey: apiKey, model: model, providerName: displayName)
        case .nvidia:
            return OpenAICompatibleChatService(
                endpoint: URL(string: "https://integrate.api.nvidia.com/v1/chat/completions")!,
                apiKey: apiKey, model: model, providerName: displayName)
        case .gemini:
            return GeminiChatService(apiKey: apiKey, model: model)
        case .claude:
            return AnthropicChatService(apiKey: apiKey, model: model)
        }
    }
}
