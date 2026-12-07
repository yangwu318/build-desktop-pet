import AppKit

final class Delegate: NSObject, NSApplicationDelegate {
    private var panel: NSPanel?
    private var pet: PetView?

    func applicationDidFinishLaunching(_ notification: Notification) {
        do {
            guard let resources = Bundle.main.resourceURL else {
                throw PetManifest.Invalid.manifest("the app bundle has no Resources directory")
            }
            let manifest = try PetManifest.load(resources.appendingPathComponent("pet.json"))
            let view = try PetView(manifest: manifest, resources: resources, prefs: .standard)
            let window = NSPanel(contentRect: CGRect(origin: .zero, size: Artwork.size),
                                 styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
            window.title = manifest.name
            window.isOpaque = false
            window.backgroundColor = .clear
            window.hasShadow = false
            window.level = .floating
            window.hidesOnDeactivate = false
            window.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .ignoresCycle]
            window.contentView = view
            panel = window
            pet = view
            view.placeOnVisibleScreen()
            window.orderFrontRegardless()
            view.start()
        } catch {
            let alert = NSAlert(error: error)
            alert.runModal()
            NSApp.terminate(nil)
        }
    }

    func applicationDidChangeScreenParameters(_ notification: Notification) { pet?.placeOnVisibleScreen() }
    func applicationWillTerminate(_ notification: Notification) { pet?.savePosition() }
}

let app = NSApplication.shared
let delegate = Delegate()
app.setActivationPolicy(.accessory)
app.delegate = delegate
app.run()
