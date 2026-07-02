import AppKit
import SwiftUI

/// Un NSPanel sin bordes devuelve false en canBecomeKey, lo que impide
/// escribir en cualquier campo de texto del panel. Este subclass lo permite;
/// junto con .nonactivatingPanel, el panel recibe teclado al hacer clic
/// sin robarle el foco de aplicacion a la app en la que estabas.
private final class IslandPanel: NSPanel {
    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { false }
}

@MainActor
final class IslandWindowController: NSObject {
    private var panel: NSPanel!
    private let viewModel = IslandViewModel()

    private var pollTimer: Timer?
    private var collapseWorkItem: DispatchWorkItem?
    /// Tras un colapso, ignora el hover un instante para que cerrar con la X
    /// (con el raton aun encima) no vuelva a expandir la isla al momento.
    private var hoverCooldownUntil = Date.distantPast

    private let collapsedSize = CGSize(width: 260, height: 37)
    private let expandedSize = CGSize(width: 420, height: 520)

    func show() {
        setupPanel()
        startHoverPolling()
    }

    private func setupPanel() {
        let panel = IslandPanel(
            contentRect: NSRect(origin: .zero, size: collapsedSize),
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = true
        panel.level = .statusBar
        panel.collectionBehavior = [.canJoinAllSpaces, .stationary, .fullScreenAuxiliary, .ignoresCycle]
        panel.isMovableByWindowBackground = false
        panel.isReleasedWhenClosed = false
        panel.hidesOnDeactivate = false

        viewModel.onClose = { [weak self] in self?.collapse() }

        let hosting = NSHostingView(rootView: IslandContentView(viewModel: viewModel))
        panel.contentView = hosting

        self.panel = panel
        positionPanel(size: collapsedSize)
        panel.orderFrontRegardless()
    }

    /// La pantalla con notch (no necesariamente NSScreen.main, que sigue a la
    /// ventana activa y puede ser un monitor externo).
    private var targetScreen: NSScreen {
        NSScreen.screens.first(where: { $0.safeAreaInsets.top > 0 })
            ?? NSScreen.main
            ?? NSScreen.screens[0]
    }

    private func frame(for size: CGSize) -> NSRect {
        let screenFrame = targetScreen.frame
        return NSRect(
            x: screenFrame.midX - size.width / 2,
            y: screenFrame.maxY - size.height,
            width: size.width,
            height: size.height
        )
    }

    private func positionPanel(size: CGSize) {
        panel.setFrame(frame(for: size), display: true)
    }

    private func animatedResize(to size: CGSize) {
        NSAnimationContext.runAnimationGroup { context in
            context.duration = 0.32
            context.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
            panel.animator().setFrame(frame(for: size), display: true)
        }
    }

    // MARK: - Deteccion de proximidad del raton

    private func startHoverPolling() {
        pollTimer = Timer.scheduledTimer(withTimeInterval: 1.0 / 60.0, repeats: true) { [weak self] _ in
            Task { @MainActor in self?.checkHover() }
        }
    }

    private func hoverZone() -> NSRect {
        let base = panel.frame
        if viewModel.isExpanded {
            // Expandida: se cierra en cuanto el raton sale de la ventana
            // (con un margen minimo para no parpadear en el borde).
            return base.insetBy(dx: -10, dy: -10)
        }
        // Colapsada: zona generosa alrededor del notch para abrirla facil.
        return NSRect(
            x: base.minX - 60,
            y: base.minY - 30,
            width: base.width + 120,
            height: base.height + 30
        )
    }

    private func checkHover() {
        guard Date() >= hoverCooldownUntil else { return }

        let isHovering = hoverZone().contains(NSEvent.mouseLocation)

        if isHovering {
            collapseWorkItem?.cancel()
            collapseWorkItem = nil
            if !viewModel.isExpanded {
                expand()
            }
        } else if viewModel.isExpanded && collapseWorkItem == nil {
            scheduleCollapse()
        }
    }

    private func expand() {
        viewModel.isExpanded = true
        // Primera vez sin clave: abre directamente los ajustes.
        if !viewModel.hasAPIKey && viewModel.messages.isEmpty {
            viewModel.showSettings = true
        }
        animatedResize(to: expandedSize)
    }

    private func scheduleCollapse() {
        let item = DispatchWorkItem { [weak self] in
            self?.collapse()
        }
        collapseWorkItem = item
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.35, execute: item)
    }

    private func collapse() {
        collapseWorkItem?.cancel()
        collapseWorkItem = nil
        viewModel.isExpanded = false
        viewModel.showSettings = false
        panel.makeFirstResponder(nil)

        if panel.isKeyWindow {
            // Ocultar y volver a mostrar devuelve el estado de key window a la
            // app del usuario; si solo redimensionaramos, la pildora colapsada
            // seguiria siendo key y se tragaria el teclado.
            panel.orderOut(nil)
            positionPanel(size: collapsedSize)
            panel.orderFrontRegardless()
        } else {
            animatedResize(to: collapsedSize)
        }
        hoverCooldownUntil = Date().addingTimeInterval(0.8)
    }
}
