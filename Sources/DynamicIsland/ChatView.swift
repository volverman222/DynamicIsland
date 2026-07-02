import SwiftUI
import AppKit

// MARK: - Estilos compartidos

private struct PillButtonStyle: ButtonStyle {
    var prominent = false

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 12, weight: .semibold))
            .padding(.horizontal, 14)
            .padding(.vertical, 7)
            .background(prominent ? AnyShapeStyle(Color.white) : AnyShapeStyle(Color.white.opacity(0.08)))
            .foregroundStyle(prominent ? Color.black : Color.white.opacity(0.9))
            .clipShape(Capsule())
            .opacity(configuration.isPressed ? 0.6 : 1)
    }
}

private struct GhostIconButton: View {
    let systemName: String
    var active = false
    let action: () -> Void
    @State private var hovering = false

    var body: some View {
        Button(action: action) {
            Image(systemName: systemName)
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(.white.opacity(active ? 0.95 : (hovering ? 0.8 : 0.45)))
                .frame(width: 26, height: 26)
                .background(Color.white.opacity(hovering ? 0.1 : 0))
                .clipShape(Circle())
        }
        .buttonStyle(.plain)
        .onHover { hovering = $0 }
    }
}

private extension View {
    func fieldChrome() -> some View {
        self
            .font(.system(size: 13))
            .foregroundStyle(.white)
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(Color.white.opacity(0.06))
            .clipShape(RoundedRectangle(cornerRadius: 11, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 11, style: .continuous)
                    .strokeBorder(Color.white.opacity(0.09), lineWidth: 1)
            )
    }
}

private struct SectionLabel: View {
    let text: String

    var body: some View {
        Text(text.uppercased())
            .font(.system(size: 9.5, weight: .semibold))
            .tracking(1.3)
            .foregroundStyle(.white.opacity(0.4))
    }
}

private struct TypingIndicator: View {
    @State private var animating = false

    var body: some View {
        HStack(spacing: 4) {
            ForEach(0..<3, id: \.self) { i in
                Circle()
                    .fill(.white.opacity(0.6))
                    .frame(width: 5, height: 5)
                    .opacity(animating ? 0.15 : 0.8)
                    .animation(
                        .easeInOut(duration: 0.5)
                            .repeatForever(autoreverses: true)
                            .delay(Double(i) * 0.18),
                        value: animating
                    )
            }
        }
        .padding(.vertical, 6)
        .onAppear { animating = true }
    }
}

// MARK: - Chat

struct ChatView: View {
    @ObservedObject var viewModel: IslandViewModel
    @FocusState private var isFocused: Bool

    var body: some View {
        VStack(spacing: 14) {
            header

            if viewModel.showSettings {
                SettingsView(viewModel: viewModel)
            } else {
                messagesList
                inputBar
            }
        }
        .onExitCommand { viewModel.onClose?() }
    }

    private var header: some View {
        HStack(spacing: 8) {
            Image(systemName: "sparkles")
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(.white.opacity(0.9))
            Text("Asistente")
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(.white)

            if viewModel.hasAPIKey {
                HStack(spacing: 5) {
                    Circle().fill(Color.green.opacity(0.85)).frame(width: 5, height: 5)
                    Text(viewModel.activeProviderName)
                        .font(.system(size: 10, weight: .medium))
                        .foregroundStyle(.white.opacity(0.55))
                }
                .padding(.horizontal, 9)
                .padding(.vertical, 4)
                .background(Color.white.opacity(0.06))
                .clipShape(Capsule())
            } else if !viewModel.showSettings {
                HStack(spacing: 5) {
                    Circle().fill(Color.orange.opacity(0.9)).frame(width: 5, height: 5)
                    Text("sin clave")
                        .font(.system(size: 10, weight: .medium))
                        .foregroundStyle(.white.opacity(0.55))
                }
                .padding(.horizontal, 9)
                .padding(.vertical, 4)
                .background(Color.white.opacity(0.06))
                .clipShape(Capsule())
            }

            Spacer()

            GhostIconButton(systemName: "gearshape", active: viewModel.showSettings) {
                viewModel.showSettings.toggle()
            }
            GhostIconButton(systemName: "xmark") {
                viewModel.onClose?()
            }
        }
    }

    private var messagesList: some View {
        ScrollViewReader { proxy in
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    if viewModel.messages.isEmpty {
                        VStack(spacing: 8) {
                            Image(systemName: "bubble.left.and.text.bubble.right")
                                .font(.system(size: 22, weight: .light))
                                .foregroundStyle(.white.opacity(0.2))
                            Text(viewModel.hasAPIKey
                                 ? "Escribe algo para empezar"
                                 : "Elige un proveedor en ajustes y pega tu API key")
                                .font(.system(size: 12))
                                .foregroundStyle(.white.opacity(0.35))
                                .multilineTextAlignment(.center)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.top, 60)
                    }
                    ForEach(viewModel.messages) { message in
                        MessageBubble(message: message)
                            .id(message.id)
                    }
                    if viewModel.isThinking {
                        TypingIndicator()
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.vertical, 2)
            }
            .onChange(of: viewModel.messages.count) { _, _ in
                if let last = viewModel.messages.last {
                    withAnimation { proxy.scrollTo(last.id, anchor: .bottom) }
                }
            }
        }
    }

    private var canSend: Bool {
        !viewModel.draft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    private var inputBar: some View {
        HStack(spacing: 8) {
            TextField("Escribe un mensaje...", text: $viewModel.draft)
                .textFieldStyle(.plain)
                .font(.system(size: 13))
                .foregroundStyle(.white)
                .padding(.horizontal, 14)
                .padding(.vertical, 9)
                .background(Color.white.opacity(0.06))
                .clipShape(Capsule())
                .overlay(Capsule().strokeBorder(Color.white.opacity(0.09), lineWidth: 1))
                .focused($isFocused)
                .onSubmit { viewModel.send() }

            Button(action: viewModel.send) {
                Image(systemName: "arrow.up")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(canSend ? Color.black : Color.white.opacity(0.3))
                    .frame(width: 30, height: 30)
                    .background(canSend ? Color.white : Color.white.opacity(0.07))
                    .clipShape(Circle())
            }
            .buttonStyle(.plain)
            .disabled(!canSend)
            .animation(.easeOut(duration: 0.15), value: canSend)
        }
        .onAppear { isFocused = true }
    }
}

// MARK: - Mensajes

private struct MessageBubble: View {
    let message: ChatMessage

    var body: some View {
        if message.role == .user {
            HStack {
                Spacer(minLength: 50)
                Text(message.text)
                    .font(.system(size: 13))
                    .foregroundStyle(.white)
                    .textSelection(.enabled)
                    .padding(.horizontal, 13)
                    .padding(.vertical, 8)
                    .background(Color.white.opacity(0.12))
                    .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            }
        } else {
            // El asistente responde sin burbuja: texto directo, mas limpio.
            Text(message.text)
                .font(.system(size: 13))
                .lineSpacing(3)
                .foregroundStyle(.white.opacity(0.88))
                .textSelection(.enabled)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}

// MARK: - Ajustes

private struct SettingsView: View {
    @ObservedObject var viewModel: IslandViewModel
    @FocusState private var keyFieldFocused: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            VStack(alignment: .leading, spacing: 6) {
                SectionLabel(text: "Proveedor")
                Picker("Proveedor", selection: $viewModel.selectedProvider) {
                    ForEach(AIProvider.allCases) { provider in
                        Text(provider.displayName).tag(provider)
                    }
                }
                .pickerStyle(.menu)
                .labelsHidden()
                .tint(.white)
            }

            VStack(alignment: .leading, spacing: 6) {
                SectionLabel(text: "API key")
                SecureField(viewModel.selectedProvider.keyPlaceholder, text: $viewModel.apiKeyDraft)
                    .textFieldStyle(.plain)
                    .fieldChrome()
                    .focused($keyFieldFocused)
                    .onSubmit { viewModel.saveSettings() }
                Text("Consíguela en \(viewModel.selectedProvider.keyHint) · se guarda solo en este Mac")
                    .font(.system(size: 10))
                    .foregroundStyle(.white.opacity(0.3))
            }

            VStack(alignment: .leading, spacing: 6) {
                SectionLabel(text: "Modelo")
                TextField(viewModel.selectedProvider.defaultModel, text: $viewModel.modelDraft)
                    .textFieldStyle(.plain)
                    .fieldChrome()
            }

            HStack(spacing: 8) {
                Button("Guardar y usar", action: viewModel.saveSettings)
                    .buttonStyle(PillButtonStyle(prominent: true))
                if !viewModel.apiKeyDraft.isEmpty {
                    Button("Borrar clave", action: viewModel.clearAPIKey)
                        .buttonStyle(PillButtonStyle())
                }
            }
            .padding(.top, 2)

            Spacer()

            HStack {
                if viewModel.hasAPIKey {
                    HStack(spacing: 5) {
                        Circle().fill(Color.green.opacity(0.85)).frame(width: 5, height: 5)
                        Text("Usando \(viewModel.activeProviderName)")
                    }
                    .font(.system(size: 10, weight: .medium))
                    .foregroundStyle(.white.opacity(0.45))
                } else {
                    Text("Sin clave · modo de prueba")
                        .font(.system(size: 10))
                        .foregroundStyle(.white.opacity(0.35))
                }
                Spacer()
                Button {
                    NSApp.terminate(nil)
                } label: {
                    Label("Salir", systemImage: "power")
                        .font(.system(size: 11))
                        .foregroundStyle(.white.opacity(0.4))
                }
                .buttonStyle(.plain)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .onAppear { keyFieldFocused = true }
    }
}
