import AppKit

private let uptime = { ProcessInfo.processInfo.systemUptime }

final class PetView: NSView {
    private let manifest: PetManifest
    private let prefs: UserDefaults
    private let sprites: SpriteFrames
    private var player: PetPlayer
    private var clicks = ClickResolver()
    private var timer: Timer?
    private var current = (id: "idle", second: 0.0)
    private var dragStart: CGPoint?
    private var dragAnchor = CGPoint.zero
    private var dragging = false
    private var mirror = false
    private var menuOpen = false
    private var fitting: (layout: FittingLayout, target: String, started: Double)?
    private var fittingTime = 0.0
    private(set) var outfitID: String
    var visibleAction: String { current.id }
    var isChangingOutfit: Bool { fitting != nil }

    init(manifest: PetManifest, resources: URL, prefs: UserDefaults) throws {
        self.manifest = manifest
        self.prefs = prefs
        sprites = try SpriteFrames(manifest: manifest, resources: resources)
        player = PetPlayer(manifest: manifest)
        let saved = prefs.string(forKey: "outfit")
        outfitID = manifest.outfits.first(where: { $0.id == saved })?.id ?? manifest.defaultOutfit
        super.init(frame: CGRect(origin: .zero, size: Artwork.size))
    }

    required init?(coder: NSCoder) { nil }
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }

    private var outfit: PetManifest.Outfit { manifest.outfits.first { $0.id == outfitID }! }
    private var action: PetManifest.Action { manifest.action(current.id) }
    private var phase: Double {
        (max(0, current.second) * manifest.speed).truncatingRemainder(dividingBy: action.duration) / action.duration
    }

    func start() {
        let animation = Timer(timeInterval: 1 / 30.0, repeats: true) { [weak self] _ in self?.tick() }
        animation.tolerance = 0.004
        RunLoop.main.add(animation, forMode: .common)
        timer = animation
        tick()
    }

    func tick(now: Double = uptime(), date: Date = Date(), mouse: CGPoint = NSEvent.mouseLocation) {
        guard let window else { return }
        if let fitting {
            fittingTime = max(0, now - fitting.started) * manifest.speed
            let step = FittingStep(at: fittingTime)
            if step.swap && outfitID != fitting.target {
                outfitID = fitting.target
                prefs.set(outfitID, forKey: "outfit")
            }
            if step.complete { cancelFitting(); player.resetIdle() }
        }
        if fitting == nil && !menuOpen {
            if dragStart == nil, let gesture = clicks.take(at: now) { player.play(gesture, at: now) }
            current = player.frame(at: now, date: date, dragging: dragging)
        }
        if !dragging && fitting == nil { mirror = false }
        let local = convert(window.convertPoint(fromScreen: mouse), from: nil)
        window.ignoresMouseEvents = dragStart == nil && !menuOpen && !hit(local)
        needsDisplay = true
    }

    private func hit(_ point: CGPoint) -> Bool {
        if let fitting {
            let step = FittingStep(at: fittingTime)
            let booth = fitting.layout.local(fitting.layout.booth)
            let door = fittingDoor(booth)
            if step.travel > 0.82 && !door.contains(point) { return false }
            if curtains(in: door, cover: step.cover).contains(where: { $0.contains(point) }) { return false }
            let motion = fittingMotion(fitting.layout, step: step)
            let local = CGPoint(x: point.x - motion.rect.minX, y: point.y - motion.rect.minY)
            return hitPet(local, action: motion.action, phase: motion.phase, mirror: motion.mirror)
        }
        return hitPet(point, action: action, phase: phase, mirror: mirror)
    }

    private func hitPet(_ point: CGPoint, action: PetManifest.Action, phase: Double, mirror: Bool) -> Bool {
        if let frame = sprites.frame(for: action, outfit: outfitID, phase: phase) {
            let source = mirror ? CGPoint(x: Artwork.size.width - point.x, y: point.y) : point
            return frame.hit(source)
        }
        return Artwork.hit(point, motion: action.motion, phase: phase, mirror: mirror)
    }

    override func draw(_ dirtyRect: NSRect) {
        NSColor.clear.setFill()
        dirtyRect.fill(using: .copy)
        if let fitting {
            drawFitting(fitting.layout, step: FittingStep(at: fittingTime))
        } else {
            drawPet(in: CGRect(origin: .zero, size: Artwork.size), action: action, phase: phase, mirror: mirror)
        }
    }

    private func drawPet(in rect: CGRect, action: PetManifest.Action, phase: Double, mirror: Bool) {
        if let frame = sprites.frame(for: action, outfit: outfitID, phase: phase) {
            NSGraphicsContext.saveGraphicsState()
            if mirror {
                let flip = NSAffineTransform()
                flip.translateX(by: rect.minX + rect.maxX, yBy: 0)
                flip.scaleX(by: -1, yBy: 1)
                flip.concat()
            }
            frame.image.draw(in: rect, from: .zero, operation: .sourceOver, fraction: 1)
            NSGraphicsContext.restoreGraphicsState()
        } else {
            Artwork.draw(in: rect, outfit: outfit, motion: action.motion, phase: phase, mirror: mirror)
        }
    }

    private func fittingDoor(_ booth: CGRect) -> CGRect {
        booth.insetBy(dx: booth.width * 0.09, dy: booth.height * 0.08)
    }

    private func curtains(in door: CGRect, cover: Double) -> [CGRect] {
        let width = door.width * cover / 2
        return [door.minX, door.maxX - width].map {
            CGRect(x: $0, y: door.minY, width: width + 0.2, height: door.height)
        }
    }

    private func fittingMotion(_ layout: FittingLayout, step: FittingStep)
        -> (rect: CGRect, action: PetManifest.Action, phase: Double, mirror: Bool) {
        let booth = layout.local(layout.booth)
        let pet = layout.local(layout.anchor)
        let moved = pet.offsetBy(dx: (booth.midX - pet.midX) * step.travel,
                                 dy: (booth.minY - pet.minY) * step.travel)
        let inMotion = step.travel > 0 && step.travel < 0.99
        let travelPhase = (fittingTime * 2.2).truncatingRemainder(dividingBy: 1)
        let facingLeft = (booth.midX < pet.midX) != (fittingTime > 1.7)
        return (moved, manifest.action(inMotion ? "run" : "idle"), travelPhase, facingLeft)
    }

    private func drawFitting(_ layout: FittingLayout, step: FittingStep) {
        let booth = layout.local(layout.booth)
        let door = fittingDoor(booth)
        Artwork.rounded(booth, radius: booth.width * 0.12, color: Artwork.color("79566C"))
        Artwork.rounded(door, radius: booth.width * 0.06, color: Artwork.color("4A3549"))
        if step.travel > 0.82 {
            NSGraphicsContext.saveGraphicsState()
            NSBezierPath(rect: door).addClip()
        }
        let motion = fittingMotion(layout, step: step)
        drawPet(in: motion.rect, action: motion.action, phase: motion.phase, mirror: motion.mirror)
        if step.travel > 0.82 { NSGraphicsContext.restoreGraphicsState() }
        for curtain in curtains(in: door, cover: step.cover) {
            Artwork.rounded(curtain, radius: 1, color: Artwork.color("BE7585"))
            Artwork.rounded(curtain.insetBy(dx: curtain.width * 0.32, dy: 0), radius: 1,
                            color: Artwork.color("D78C99"))
        }
    }

    func changeOutfit(_ id: String, now: Double = uptime(), in screen: CGRect? = nil) {
        guard manifest.outfits.contains(where: { $0.id == id }), let window else { return }
        cancelFitting()
        guard id != outfitID else { return }
        clicks.cancel()
        let anchor = window.frame
        let area = screen ?? window.screen?.visibleFrame ?? NSScreen.main?.visibleFrame ?? anchor.insetBy(dx: -250, dy: -150)
        let layout = FittingLayout(anchor: anchor, screen: area)
        fitting = (layout, id, now)
        fittingTime = 0
        window.setFrame(layout.stage, display: false)
        needsDisplay = true
    }

    private func cancelFitting() {
        guard let fitting else { return }
        window?.setFrame(fitting.layout.anchor, display: false)
        self.fitting = nil
    }

    func savePosition() {
        if let position = fitting?.layout.anchor.origin ?? window?.frame.origin {
            prefs.set([Double(position.x), Double(position.y)], forKey: "position")
        }
    }

    func placeOnVisibleScreen() {
        cancelFitting()
        guard let window else { return }
        let areas = NSScreen.screens.map(\.visibleFrame)
        let saved = prefs.array(forKey: "position") as? [Double]
        let fallback = areas.first ?? CGRect(x: 0, y: 0, width: 1000, height: 620)
        let preferred = saved.flatMap { $0.count == 2 && $0.allSatisfy(\.isFinite) ? CGPoint(x: $0[0], y: $0[1]) : nil }
            ?? CGPoint(x: fallback.maxX - Artwork.size.width - 26, y: fallback.minY + 30)
        let center = CGPoint(x: preferred.x + Artwork.size.width / 2, y: preferred.y + Artwork.size.height / 2)
        let screen = areas.first { $0.contains(center) } ?? fallback
        let origin = CGPoint(x: max(screen.minX, min(preferred.x, screen.maxX - Artwork.size.width)),
                             y: max(screen.minY, min(preferred.y, screen.maxY - Artwork.size.height)))
        window.setFrameOrigin(origin)
    }

    func press(at point: CGPoint, count: Int) {
        cancelFitting()
        if count == 1 { clicks.cancel() }
        dragStart = point
        dragAnchor = window?.frame.origin ?? .zero
        dragging = false
    }

    func drag(to point: CGPoint) {
        guard let dragStart, let window,
              dragging || hypot(point.x - dragStart.x, point.y - dragStart.y) > 4 else { return }
        clicks.cancel()
        dragging = true
        if abs(point.x - dragStart.x) > 2 { mirror = point.x < dragStart.x }
        window.setFrameOrigin(CGPoint(x: dragAnchor.x + point.x - dragStart.x,
                                      y: dragAnchor.y + point.y - dragStart.y))
    }

    func release(count: Int, now: Double = uptime(), doubleClickInterval: Double = NSEvent.doubleClickInterval) {
        guard dragStart != nil else { return }
        dragStart = nil
        if dragging {
            dragging = false
            savePosition()
            placeOnVisibleScreen()
            savePosition()
        } else if let gesture = clicks.up(count: count, at: now, delay: doubleClickInterval) {
            player.play(gesture, at: now)
        }
    }

    override func mouseDown(with event: NSEvent) {
        if event.modifierFlags.contains(.control) { showMenu(event); return }
        press(at: NSEvent.mouseLocation, count: event.clickCount)
    }

    override func mouseDragged(with event: NSEvent) { drag(to: NSEvent.mouseLocation) }
    override func mouseUp(with event: NSEvent) { release(count: event.clickCount) }
    override func rightMouseDown(with event: NSEvent) { showMenu(event) }

    private func showMenu(_ event: NSEvent) {
        clicks.cancel()
        menuOpen = true
        defer { menuOpen = false }
        let menu = NSMenu(title: manifest.name)
        let wardrobe = NSMenu(title: "Outfits")
        for option in manifest.outfits {
            let item = wardrobe.addItem(withTitle: option.label, action: #selector(wear(_:)), keyEquivalent: "")
            item.target = self
            item.representedObject = option.id
            item.state = option.id == outfitID ? .on : .off
        }
        menu.addItem(withTitle: "Outfits", action: nil, keyEquivalent: "").submenu = wardrobe
        let actions = NSMenu(title: "Actions")
        for option in manifest.actions {
            let item = actions.addItem(withTitle: option.label, action: #selector(play(_:)), keyEquivalent: "")
            item.target = self
            item.representedObject = option.id
        }
        menu.addItem(withTitle: "Actions", action: nil, keyEquivalent: "").submenu = actions
        menu.addItem(.separator())
        menu.addItem(withTitle: "Quit \(manifest.name)", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "").target = NSApp
        NSMenu.popUpContextMenu(menu, with: event, for: self)
    }

    @objc private func wear(_ sender: NSMenuItem) {
        guard let id = sender.representedObject as? String else { return }
        changeOutfit(id)
    }

    @objc private func play(_ sender: NSMenuItem) {
        guard let id = sender.representedObject as? String else { return }
        cancelFitting()
        player.play(id, at: uptime())
    }
}
