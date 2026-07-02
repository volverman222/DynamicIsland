import AppKit

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
// .accessory = sin icono en el Dock ni en el Cmd+Tab, como una utilidad de menu bar.
app.setActivationPolicy(.accessory)
app.run()
