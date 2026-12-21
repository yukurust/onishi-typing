import Carbon
import SwiftUI

let shortcuts = ["⌃⌥⌘T", "F13", "F14", "F15", "F16", "F17", "F18", "F19", "⌃⌥⌘O", "⌃⌥⌘Space"]
let hotCodes: [UInt32] = [17, 105, 107, 113, 106, 64, 79, 80, 31, 49]
enum Page: String, CaseIterable {
  case practice = "練習"
  case courses = "コース"
  case weak = "苦手キー"
  case minute = "1分測定"
  case records = "記録"
  case settings = "設定"
  var symbol: String {
    switch self {
    case .practice: return "keyboard"
    case .courses: return "square.grid.2x2"
    case .weak: return "target"
    case .minute: return "timer"
    case .records: return "chart.bar"
    case .settings: return "gearshape"
    }
  }
}
class Model: ObservableObject {
  let defaults: UserDefaults
  @Published var profile: Profile {
    didSet { defaults.set(try? JSONEncoder().encode(profile), forKey: "profile") }
  }
  @Published var run: Run
  @Published var page = Page.practice
  @Published var error = ""
  @Published var now = ProcessInfo.processInfo.systemUptime
  var configure: () -> Void = {}
  var hide: () -> Void = {}
  var clock: Double { ProcessInfo.processInfo.systemUptime }
  init(_ defaults: UserDefaults) {
    self.defaults = defaults
    let data =
      defaults.data(forKey: "profile").flatMap { try? JSONDecoder().decode(Profile.self, from: $0) }
      ?? Profile()
    profile = data
    run = data.run(data.lesson)
  }
  func begin(_ i: Int) {
    guard i < 0 || profile.open(i) else { return }
    if i >= 0 { profile.lesson = i }
    run = profile.run(i)
    page = .practice
  }
  func visit(_ p: Page) {
    if run.start != nil && run.paused == nil && run.end == nil && p != .practice {
      run.pause(clock)
    }
    page = p
  }
  func update(_ key: Character? = nil) {
    guard page == .practice, run.end == nil, run.paused == nil else { return }
    now = clock
    let old = run.misses
    if let key { run.type(key, now) } else if run.start != nil { run.tick(now) }
    if run.misses > old && profile.sound { NSSound.beep() }
    if run.end != nil { profile.records.insert(Record(run), at: 0) }
  }
  func handle(_ e: NSEvent) -> Bool {
    guard e.modifierFlags.intersection([.command, .control, .option]).isEmpty else { return false }
    if e.keyCode == 53 {
      if !e.isARepeat {
        if page != .practice {
          visit(.practice)
        } else if run.end == nil {
          run.pause(clock)
        } else {
          hide()
        }
      }
      return true
    }
    guard page == .practice else { return false }
    if e.isARepeat { return true }
    if run.end != nil {
      if e.keyCode == 36 { begin(run.index) }
      return true
    }
    if profile.mapped && e.keyCode == 27 {
      update("-")
    } else if let c = Board.key(
      e.keyCode, shift: e.modifierFlags.contains(.shift), mapped: profile.mapped)
    {
      update(c)
    }
    return true
  }
}
