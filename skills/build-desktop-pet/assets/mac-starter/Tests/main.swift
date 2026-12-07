import Foundation
import CoreGraphics

func expect(_ result: @autoclosure () -> Bool, _ description: String) {
    guard result() else {
        FileHandle.standardError.write(Data("FAIL: \(description)\n".utf8))
        exit(1)
    }
}

let manifestURL = URL(fileURLWithPath: CommandLine.arguments[1])
let pet = try PetManifest.load(manifestURL)
var calendar = Calendar(identifier: .gregorian)
calendar.timeZone = TimeZone(identifier: "Asia/Shanghai")!
func time(_ hour: Int, _ minute: Int = 0, day: Int = 7) -> Date {
    calendar.date(from: DateComponents(year: 2031, month: 5, day: day, hour: hour, minute: minute))!
}

expect(pet.scheduled(at: time(11, 59), in: calendar) == nil, "before the noon window")
expect(pet.scheduled(at: time(12), in: calendar)?.action == "tea", "noon begins the scheduled clip")
expect(pet.scheduled(at: time(12, 30), in: calendar) == nil, "noon window ends at 12:30")
expect(pet.scheduled(at: time(23), in: calendar)?.action == "sleep", "night starts by local time")
expect(pet.scheduled(at: time(0, day: 8), in: calendar)?.action == "sleep", "night crosses midnight")
expect(pet.scheduled(at: time(6, day: 8), in: calendar) == nil, "night finishes at 06:00")

var player = PetPlayer(manifest: pet)
expect(player.frame(at: 0, date: time(10), calendar: calendar).id == "idle", "initial idle")
expect(player.frame(at: 9.1, date: time(10), calendar: calendar).id == "blink", "first idle rotation move")
_ = player.frame(at: 10, date: time(10), calendar: calendar)
expect(player.frame(at: 19, date: time(10), calendar: calendar).id == "stretch", "second idle rotation move")
player.play("wave", at: 100)
expect(player.frame(at: 100.1, date: time(12, 10), calendar: calendar).id == "wave", "manual action interrupts the schedule")
let scheduled = player.frame(at: 110, date: time(12, 20), calendar: calendar)
expect(scheduled.id == "tea" && scheduled.second == 1200, "resume based on current real time")
player.play("jump", at: 113)
expect(player.frame(at: 123, date: time(12, 30), calendar: calendar).id != "tea", "expired action does not resume")
expect(player.frame(at: 130, date: time(23), dragging: true, calendar: calendar).id == "run", "dragging interrupts night")
expect(player.frame(at: 132, date: time(0, day: 8), calendar: calendar).id == "sleep", "night resumes when dragging ends")

var clicks = ClickResolver()
expect(clicks.up(count: 1, at: 10, delay: 0.4) == nil && clicks.take(at: 10.39) == nil, "wait for a second click")
expect(clicks.up(count: 2, at: 10.2, delay: 0.4) == "jump" && clicks.take(at: 10.7) == nil, "double click only jumps")
expect(clicks.up(count: 1, at: 11, delay: 0.4) == nil && clicks.take(at: 11.5) == "wave", "single click eventually waves")
_ = clicks.up(count: 1, at: 12, delay: 0.4)
clicks.cancel()
expect(clicks.take(at: 14) == nil, "drag or menu cancels a pending wave")

let screen = CGRect(x: 10, y: 10, width: 710, height: 470)
for x: CGFloat in [screen.minX, screen.maxX - 160] {
    let anchor = CGRect(x: x, y: 17, width: 160, height: 168)
    let change = FittingLayout(anchor: anchor, screen: screen)
    expect(screen.contains(change.booth) && change.stage.contains(anchor), "keep the fitting room on screen")
    expect(change.booth.midX > anchor.midX ? x == screen.minX : x != screen.minX, "use the roomier side")
    expect(FittingStep(at: 1.3).swap && FittingStep(at: 1.3).cover == 1, "switch only behind the closed curtain")
    expect(!FittingStep(at: 0.6).swap && FittingStep(at: 2.6).complete, "fitting scene has a clean finish")
}
print("PASS: manifest, click arbiter, idle rotation, schedule, interruption, midnight and fitting layout")
