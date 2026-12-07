import Foundation
import CoreGraphics

struct PetManifest: Decodable {
    struct Outfit: Decodable {
        let id: String
        let label: String
        let color: String
        let garment: String
    }

    struct Action: Decodable {
        let id: String
        let label: String
        let motion: String
        let duration: Double
        let frames: [String: [String]]?
    }

    struct Interval: Decodable {
        let start: String
        let end: String
        let action: String
    }

    let schemaVersion: Int
    let name: String
    let defaultOutfit: String
    let speed: Double
    let idleEvery: Double
    let idleRotation: [String]
    let outfits: [Outfit]
    let actions: [Action]
    let schedule: [Interval]

    enum Invalid: LocalizedError {
        case manifest(String)
        var errorDescription: String? {
            switch self { case .manifest(let message): return "Invalid pet.json: " + message }
        }
    }

    static func load(_ url: URL) throws -> Self {
        let value = try JSONDecoder().decode(Self.self, from: Data(contentsOf: url))
        let actionIDs = Set(value.actions.map(\.id)), outfitIDs = Set(value.outfits.map(\.id))
        guard value.schemaVersion == 1, !value.name.isEmpty, outfitIDs.contains(value.defaultOutfit),
              value.speed.isFinite, (0.1...3).contains(value.speed),
              value.idleEvery.isFinite, value.idleEvery >= 1,
              actionIDs.count == value.actions.count, outfitIDs.count == value.outfits.count else {
            throw Invalid.manifest("check version, name, timing, default outfit and unique IDs")
        }
        let builtIns = ["idle", "wave", "jump", "run"]
        guard builtIns.allSatisfy(actionIDs.contains), value.idleRotation.allSatisfy(actionIDs.contains),
              value.outfits.allSatisfy({ validID($0.id) && !$0.label.isEmpty && ["none", "scarf", "coat"].contains($0.garment)
                && $0.color.range(of: "^[0-9A-Fa-f]{6}$", options: .regularExpression) != nil }) else {
            throw Invalid.manifest("check outfit entries and built-in or rotation action IDs")
        }
        let motions = ["idle", "wave", "jump", "run", "blink", "stretch", "sip", "sleep"]
        for action in value.actions {
            guard validID(action.id), !action.label.isEmpty, action.duration.isFinite, action.duration > 0,
                  action.duration <= 120, motions.contains(action.motion) else {
                throw Invalid.manifest("invalid action " + action.id)
            }
            for (outfit, paths) in action.frames ?? [:] {
                guard outfitIDs.contains(outfit), !paths.isEmpty, paths.allSatisfy(validFramePath) else {
                    throw Invalid.manifest("invalid frame paths for " + action.id)
                }
            }
        }
        for slot in value.schedule {
            guard let start = minute(slot.start), let end = minute(slot.end), start != end,
                  actionIDs.contains(slot.action) else {
                throw Invalid.manifest("invalid schedule interval " + slot.start + "–" + slot.end)
            }
        }
        return value
    }

    private static func validID(_ id: String) -> Bool {
        id.range(of: "^[a-z][a-z0-9-]{0,47}$", options: .regularExpression) != nil
    }

    private static func validFramePath(_ path: String) -> Bool {
        path.range(of: "^[A-Za-z0-9_-]+(/[A-Za-z0-9_-]+)*\\.png$", options: .regularExpression) != nil
    }

    private static func minute(_ time: String) -> Int? {
        guard time.range(of: "^[0-9]{2}:[0-9]{2}$", options: .regularExpression) != nil else { return nil }
        let parts = time.split(separator: ":").compactMap { Int($0) }
        guard parts.count == 2, (0..<24).contains(parts[0]), (0..<60).contains(parts[1]) else { return nil }
        return parts[0] * 60 + parts[1]
    }

    func action(_ id: String) -> Action {
        actions.first { $0.id == id } ?? actions.first { $0.id == "idle" }!
    }

    func scheduled(at date: Date, in calendar: Calendar) -> (action: String, second: Double)? {
        let clock = calendar.dateComponents([.hour, .minute, .second], from: date)
        guard let hour = clock.hour, let minute = clock.minute, let second = clock.second else { return nil }
        let time = hour * 60 + minute
        for interval in schedule {
            guard let start = Self.minute(interval.start), let end = Self.minute(interval.end) else { continue }
            let within = start < end ? (start..<end).contains(time) : time >= start || time < end
            if within { return (interval.action, Double(((time - start + 1440) % 1440) * 60 + second)) }
        }
        return nil
    }
}

struct PetPlayer {
    let manifest: PetManifest
    private var manual: (id: String, start: Double)?
    private var idleStart: Double?
    private var rotation = 0

    init(manifest: PetManifest) { self.manifest = manifest }

    mutating func play(_ id: String, at now: Double) {
        manual = (id, now)
    }

    mutating func resetIdle() {
        idleStart = nil
    }

    mutating func frame(at now: Double, date: Date, dragging: Bool = false, calendar: Calendar = .current)
        -> (id: String, second: Double) {
        if dragging { manual = nil; resetIdle(); return ("run", now) }
        if let manual {
            let length = manifest.action(manual.id).duration / manifest.speed
            if now - manual.start < length { resetIdle(); return (manual.id, max(0, now - manual.start)) }
            self.manual = nil
        }
        if let timed = manifest.scheduled(at: date, in: calendar) {
            resetIdle()
            return (timed.action, timed.second + date.timeIntervalSince1970.truncatingRemainder(dividingBy: 1))
        }
        if idleStart == nil { idleStart = now }
        let waited = max(0, now - (idleStart ?? now))
        if waited >= manifest.idleEvery, !manifest.idleRotation.isEmpty {
            let action = manifest.idleRotation[rotation]
            let duration = manifest.action(action).duration / manifest.speed
            if waited < manifest.idleEvery + duration { return (action, waited - manifest.idleEvery) }
            rotation = (rotation + 1) % manifest.idleRotation.count
            idleStart = (idleStart ?? now) + manifest.idleEvery + duration
            return ("idle", 0)
        }
        return ("idle", waited)
    }
}

struct ClickResolver {
    private var pending: Double?

    mutating func up(count: Int, at now: Double, delay: Double) -> String? {
        if count >= 2 { cancel(); return "jump" }
        pending = now + delay
        return nil
    }

    mutating func take(at now: Double) -> String? {
        guard let pending, now >= pending else { return nil }
        cancel()
        return "wave"
    }

    mutating func cancel() { pending = nil }
}

struct FittingLayout {
    let anchor: CGRect
    let booth: CGRect
    let stage: CGRect

    init(anchor: CGRect, screen: CGRect) {
        self.anchor = anchor
        let right = screen.maxX - anchor.midX
        let left = anchor.midX - screen.minX
        let width = min(104, max(4, min(screen.width - 8, max(right, left) - 53)))
        let height = min(width * 1.24, max(4, screen.height - 8))
        let desired = right >= left ? anchor.midX + 48 : anchor.midX - 48 - width
        let x = max(screen.minX + 4, min(desired, screen.maxX - width - 4))
        let y = max(screen.minY + 4, min(anchor.minY + 7, screen.maxY - height - 4))
        booth = CGRect(x: x, y: y, width: width, height: height)
        stage = anchor.union(booth)
    }

    func local(_ rect: CGRect) -> CGRect {
        rect.offsetBy(dx: -stage.minX, dy: -stage.minY)
    }
}

struct FittingStep {
    let travel: Double
    let cover: Double
    let swap: Bool
    let complete: Bool

    init(at second: Double) {
        func progress(_ start: Double, _ end: Double) -> Double {
            let t = min(1, max(0, (second - start) / (end - start)))
            return t * t * (3 - 2 * t)
        }
        travel = progress(0, 0.9) * (1 - progress(1.72, 2.48))
        cover = max(progress(0.69, 1.14) * (1 - progress(1.48, 1.83)), 0.07)
        swap = second >= 1.2
        complete = second >= 2.55
    }
}
