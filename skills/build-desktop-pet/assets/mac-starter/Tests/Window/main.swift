import AppKit

func expect(_ result: @autoclosure () -> Bool, _ description: String) {
    guard result() else {
        FileHandle.standardError.write(Data("FAIL: \(description)\n".utf8))
        exit(1)
    }
}

let app = NSApplication.shared
app.setActivationPolicy(.accessory)
guard let screen = NSScreen.main?.visibleFrame else { fatalError("The window test needs an active macOS desktop.") }
let root = URL(fileURLWithPath: CommandLine.arguments[1], isDirectory: true)
let manifest = try PetManifest.load(root.appendingPathComponent("pet.json"))
let suite = "desktop-pet-window-test-" + UUID().uuidString
let prefs = UserDefaults(suiteName: suite)!
defer { prefs.removePersistentDomain(forName: suite) }
func makePanel(_ view: PetView, _ frame: CGRect) -> NSPanel {
    let panel = NSPanel(contentRect: frame, styleMask: [.borderless, .nonactivatingPanel],
                        backing: .buffered, defer: false)
    panel.isOpaque = false
    panel.backgroundColor = .clear
    panel.contentView = view
    return panel
}
let origin = CGPoint(x: screen.minX + 14, y: screen.minY + 25)
let base = CGRect(origin: origin, size: Artwork.size)
let view = try PetView(manifest: manifest, resources: root, prefs: prefs)
let panel = makePanel(view, base)
panel.orderFrontRegardless()
defer { panel.orderOut(nil) }
let face = CGPoint(x: origin.x + 79, y: origin.y + 77)
let corner = CGPoint(x: origin.x + 3, y: origin.y + 161)
let date = Calendar.current.startOfDay(for: Date()).addingTimeInterval(10 * 3600)
func tick(_ time: Double, _ point: CGPoint = face, date when: Date = date) {
    view.tick(now: time, date: when, mouse: point)
}
tick(0, corner)
expect(panel.ignoresMouseEvents, "transparent corner lets the window underneath receive clicks")
tick(0.2)
expect(!panel.ignoresMouseEvents, "opaque face receives a click")
view.press(at: face, count: 1)
view.release(count: 1, now: 1, doubleClickInterval: 0.4)
tick(1.3)
expect(view.visibleAction != "wave", "single click waits")
tick(1.42)
expect(view.visibleAction == "wave", "single click waves")
view.press(at: face, count: 1)
view.release(count: 1, now: 6, doubleClickInterval: 0.4)
view.press(at: face, count: 2)
view.release(count: 2, now: 6.15, doubleClickInterval: 0.4)
tick(6.2)
expect(view.visibleAction == "jump", "double click jumps")
tick(8)
expect(view.visibleAction != "wave", "double click never leaves a pending wave")
view.press(at: face, count: 1)
view.drag(to: CGPoint(x: face.x + 32, y: face.y + 8))
tick(9)
expect(view.visibleAction == "run", "drag runs")
view.release(count: 1, now: 9.1)
tick(10)
let moved = panel.frame
expect(view.visibleAction != "wave" && moved.minX == base.minX + 32, "drag moves the anchor and does not wave")
view.changeOutfit("berry", now: 12, in: screen)
tick(12.8)
expect(view.outfitID == "plain" && view.isChangingOutfit, "keep first outfit while walking to the booth")
let booth = FittingLayout(anchor: moved, screen: screen).booth
tick(13.6, CGPoint(x: booth.midX, y: booth.minY + 60))
expect(view.outfitID == "berry", "apply outfit while the curtain is closed")
expect(panel.ignoresMouseEvents, "closed curtain and hidden pet let clicks through")
tick(16)
expect(panel.frame == moved && !view.isChangingOutfit, "restore the original window geometry")
let reopened = try PetView(manifest: manifest, resources: root, prefs: prefs)
let other = makePanel(reopened, base)
reopened.placeOnVisibleScreen()
expect(reopened.outfitID == "berry" && other.frame.origin == moved.origin, "reopen with saved outfit and position")
let noon = Calendar.current.date(bySettingHour: 12, minute: 10, second: 0, of: date)!
tick(17, date: noon)
expect(view.visibleAction == "tea", "wall-clock slot drives the actual AppKit view")
view.press(at: face, count: 2)
view.release(count: 2, now: 17.1)
tick(17.2, date: noon)
expect(view.visibleAction == "jump", "gesture has priority in the window")
tick(19, date: noon)
expect(view.visibleAction == "tea", "scheduled animation resumes after the jump")
if CommandLine.arguments.count > 2, !CommandLine.arguments[2].isEmpty {
    let board = NSImage(size: CGSize(width: 580, height: 232))
    board.lockFocus()
    Artwork.color("EEF4F6").setFill()
    NSBezierPath(rect: CGRect(origin: .zero, size: board.size)).fill()
    for (index, entry) in manifest.outfits.prefix(3).enumerated() {
        let rect = CGRect(x: 22 + index * 186, y: 29, width: 160, height: 168)
        Artwork.draw(in: rect, outfit: entry, motion: ["wave", "sip", "sleep"][index], phase: 0.35, mirror: false)
        (entry.label as NSString).draw(at: CGPoint(x: rect.minX + 33, y: 24),
            withAttributes: [.font: NSFont.systemFont(ofSize: 15, weight: .semibold), .foregroundColor: Artwork.color("263550")])
    }
    board.unlockFocus()
    let bitmap = NSBitmapImageRep(data: board.tiffRepresentation!)!
    try bitmap.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: CommandLine.arguments[2]))
}
print("PASS: AppKit hit testing, gestures, fitting, position and outfit persistence, and scheduled resume")
