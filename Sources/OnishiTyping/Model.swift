import Carbon
import ServiceManagement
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
  @Published var guideLayout: GuideLayout {
    didSet { defaults.set(guideLayout.rawValue, forKey: GuideLayout.defaultsKey) }
  }
  @Published var run: Run
  @Published var page = Page.practice
  @Published var error = ""
  @Published var now = ProcessInfo.processInfo.systemUptime
  var configure: () -> Void = {}
  var hide: () -> Void = {}
  var clock: Double { ProcessInfo.processInfo.systemUptime }
  let loginItem: LoginItem
  @Published var loginStatus: SMAppService.Status = .notRegistered
  @Published var loginFailed = false

  init(_ defaults: UserDefaults, loginItem: LoginItem = .readOnly) {
    self.loginItem = loginItem
    self.defaults = defaults
    let data =
      defaults.data(forKey: "profile").flatMap { try? JSONDecoder().decode(Profile.self, from: $0) }
      ?? Profile()
    guideLayout = GuideLayout(rawValue: defaults.string(forKey: GuideLayout.defaultsKey) ?? "") ?? .standard
    profile = data
    run = data.run(data.lesson)
  }
  static let settingNames = [
    "呼び出しキー", "大西配列をシミュレート", "次のキーと担当指を表示", "ミスしたときに音を鳴らす",
    "外観", "背景の濃さ", "表示サイズ", "画面中央に戻す", GuideLayout.settingName, "ログイン時に起動",
  ]
  @Published var searchRequest = 0
  @Published var query = "" {
    didSet {
      if !matchingSettings.contains(cursor) { cursor = matchingSettings.first ?? 0 }
    }
  }
  var matchingSettings: [Int] {
    let term = query.trimmingCharacters(in: .whitespacesAndNewlines)
    return Self.settingNames.indices.filter {
      term.isEmpty || Self.settingNames[$0].localizedStandardContains(term)
        || ($0 == LoginItem.index && LoginItem.detail.localizedStandardContains(term))
        || ($0 == GuideLayout.settingIndex && GuideLayout.searchTerms.localizedStandardContains(term))
    }
  }
  @Published var cursor = 0
  @Published var confirming = false
  var move: (UInt16) -> Void = { _ in }
  var quit: () -> Void = {}
  var canAdvance: Bool {
    run.index >= 0 && run.index + 1 < Course.all.count && profile.open(run.index + 1)
  }
  func begin(_ i: Int) {
    guard i < 0 || profile.open(i) else { return }
    if i >= 0 { profile.lesson = i }
    run = profile.run(i)
    cursor = 0
    page = .practice
  }
  func visit(_ p: Page) {
    if run.start != nil && run.paused == nil && run.end == nil && p != .practice {
      run.pause(clock)
    }
    confirming = false
    query = ""
    cursor = p == .courses ? profile.lesson : 0
    if p == .settings { refreshLoginItem() }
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
  func erase() {
    confirming = false
    profile.records = []
    begin(0)
  }
  func adjust(_ delta: Int) {
    switch cursor {
    case 0: profile.shortcut = (profile.shortcut + delta + shortcuts.count) % shortcuts.count
    case 1: profile.simulateOnishi.toggle()
    case 2: profile.guides.toggle()
    case 3: profile.sound.toggle()
    case LoginItem.index: setLoginEnabled(!loginEnabled)
    case 4: profile.theme = (profile.theme + delta + 3) % 3
    case 5: profile.opacity = min(0.98, max(0.35, profile.opacity + Double(delta) * 0.05))
    case 6: profile.size = min(1.25, max(0.8, profile.size + Double(delta) * 0.05))
    case GuideLayout.settingIndex: guideLayout = guideLayout == .standard ? .columnStaggered : .standard
    default:
      profile.origin = nil
      configure()
    }
  }
  func handle(_ e: NSEvent) -> Bool {
    let code = e.keyCode
    let mods = e.modifierFlags.intersection([.command, .control, .option])
    let shift = e.modifierFlags.contains(.shift)
    let arrow = (123...126).contains(code)
    let enter = code == 36 || code == 76
    if e.isARepeat && !arrow { return true }
    if mods == .command && code == 12 {
      quit()
      return true
    }
    if mods == .command && code == 13 {
      confirming = false
      hide()
      return true
    }
    if confirming {
      if mods.isEmpty {
        if code == 53 { confirming = false }
        if enter { erase() }
      }
      return true
    }
    if mods == [.command, .option] && arrow {
      move(code)
      return true
    }
    if mods == .command {
      if code == 3 && page == .settings {
        searchRequest += 1
        return true
      }
      if let i = Board.codes[0].prefix(6).firstIndex(of: code) {
        visit(Page.allCases[i])
        return true
      }
      if code == 53 && page == .practice {
        let destination: Page = run.index == -2 ? .minute : run.index == -1 ? .weak : .courses
        begin(profile.lesson)
        visit(destination)
        return true
      }
      if code == 15 {
        begin(run.index)
        return true
      }
      if code == 43 {
        visit(.settings)
        return true
      }
    }
    if mods == .control && code == 48 {
      let pages = Page.allCases
      visit(pages[(pages.firstIndex(of: page)! + pages.count + (shift ? -1 : 1)) % pages.count])
      return true
    }
    guard mods.isEmpty else { return false }
    if code == 53 {
      if page != .practice {
        visit(.practice)
      } else if run.end == nil {
        run.pause(clock)
      } else {
        visit(run.index == -2 ? .minute : run.index == -1 ? .weak : .courses)
      }
      return true
    }
    if page == .practice && run.end == nil {
      guard let c = Board.key(code, shift: shift, simulate: profile.simulateOnishi) else { return true }
      update(c)
      return true
    }
    let activate = enter || code == 49
    let delta = code == 123 || code == 126 || (code == 48 && shift) ? -1 : 1
    let horizontal = code == 123 || code == 124
    let count: Int
    switch page {
    case .practice:
      count = canAdvance ? 2 : 1
      let plainKey = e.modifierFlags.intersection(.deviceIndependentFlagsMask).isEmpty
      if (plainKey && code == kVK_ANSI_R) || (activate && cursor == 0) {
        begin(run.index)
      } else if canAdvance && ((plainKey && code == kVK_ANSI_N) || (activate && cursor == 1)) {
        begin(run.index + 1)
      }
    case .courses:
      count = Course.all.count
      if activate { begin(cursor) }
    case .minute, .weak:
      if activate { begin(page == .weak ? -1 : -2) }
      return true
    case .records:
      count = profile.records.count
      if count > 0 && code == 51 { confirming = true }
    case .settings:
      let matches = matchingSettings
      guard let position = matches.firstIndex(of: cursor) else { return true }
      if code == 48 || code == 125 || code == 126 {
        cursor = matches[(position + matches.count + delta) % matches.count]
        return true
      }
      count = matches.count
      if horizontal || activate {
        if cursor == LoginItem.index && horizontal {
          if !e.isARepeat { setLoginEnabled(delta > 0) }
        } else {
          adjust(delta)
        }
        return true
      }
    }
    if count > 0 && (arrow || code == 48) {
      let step = page == .courses && arrow && !horizontal ? 2 : 1
      cursor = (cursor + count + step * delta) % count
    }
    return true
  }
}
