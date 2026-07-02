import SwiftUI

struct IslandContentView: View {
    @ObservedObject var viewModel: IslandViewModel

    private var cornerRadius: CGFloat { viewModel.isExpanded ? 28 : 18 }

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                .fill(background)
                .overlay(
                    RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                        .strokeBorder(Color.white.opacity(viewModel.isExpanded ? 0.09 : 0.0), lineWidth: 1)
                )
                .shadow(color: .black.opacity(0.45), radius: 18, y: 6)

            if viewModel.isExpanded {
                ChatView(viewModel: viewModel)
                    .padding(18)
                    .transition(.opacity.combined(with: .scale(scale: 0.97, anchor: .top)))
            } else {
                collapsedContent
            }
        }
        .animation(.spring(response: 0.35, dampingFraction: 0.85), value: viewModel.isExpanded)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.clear)
    }

    /// Colapsada: negro puro para fundirse con el notch fisico.
    /// Expandida: degradado sutil que da profundidad sin dejar de ser oscuro.
    private var background: AnyShapeStyle {
        if viewModel.isExpanded {
            return AnyShapeStyle(LinearGradient(
                colors: [Color(white: 0.07), Color.black],
                startPoint: .top, endPoint: .bottom
            ))
        }
        return AnyShapeStyle(Color.black)
    }

    // El centro de la isla colapsada coincide con el notch fisico, que el
    // sistema siempre pinta en negro: cualquier contenido ahi queda oculto.
    // Por eso el icono va pegado al borde derecho, en la zona visible.
    private var collapsedContent: some View {
        HStack {
            Spacer()
            Image(systemName: "sparkles")
                .foregroundStyle(.white.opacity(0.85))
                .font(.system(size: 11, weight: .medium))
        }
        .padding(.trailing, 13)
    }
}
