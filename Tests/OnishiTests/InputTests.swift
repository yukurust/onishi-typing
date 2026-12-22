import AppKit
import XCTest

@testable import OnishiTyping

final class InputTests: XCTestCase {
  let id = UUID().uuidString
  lazy var m = Model(UserDefaults(suiteName: id)!)
  override func tearDown() { m.defaults.removePersistentDomain(forName: id) }
  func press(_ code: UInt16, _ flags: NSEvent.ModifierFlags = []) {
    XCTAssertTrue(
      m.handle(
        NSEvent.keyEvent(
          with: .keyDown, location: .zero, modifierFlags: flags, timestamp: 0, windowNumber: 0,
          context: nil, characters: "", charactersIgnoringModifiers: "", isARepeat: false,
          keyCode: code)!))
  }
  func testGuideAndInputModeCombinations() {
    for layout in GuideLayout.allCases {
      for simulate in [false, true] {
        m.guideLayout = layout
        m.profile.simulateOnishi = simulate
        let restored = Model(m.defaults)
        XCTAssertEqual(restored.guideLayout, layout)
        XCTAssertEqual(restored.profile.simulateOnishi, simulate)
        m.run = m.profile.run(4)
        XCTAssertEqual(m.run.next, "h")
        XCTAssertEqual(Board.finger(m.run.next), "右手 小指")
        XCTAssertEqual(Board.guide(m.run.next, simulate: simulate), simulate ? "QWERTY の ;" : "変更済み")
        for code: UInt16 in simulate ? [41, 3, 37, 1] : [4, 31, 1, 34] { press(code) }
        XCTAssertEqual(m.run.number, 1)
        XCTAssertEqual(m.run.misses, 0)
      }
    }
  }
  func testResultShortcutsInBothInputModes() {
    for simulate in [false, true] {
      m.profile.records = []
      m.profile.simulateOnishi = simulate
      m.begin(0)
      let answer = simulate ? ",g" : "rn"
      m.run = Run(index: 0, items: [Item(answer, answer)])
      press(15)
      press(45)
      XCTAssertNotNil(m.run.end)
      XCTAssertEqual(m.run.correct, 2)
      XCTAssertFalse(m.canAdvance)
      press(45)
      press(48)
      XCTAssertEqual(m.cursor, 0)
      XCTAssertNotNil(m.run.end)
      press(15, .shift)
      XCTAssertNotNil(m.run.end)
      press(15)
      XCTAssertNil(m.run.end)
      XCTAssertEqual(m.run.index, 0)
      while m.run.end == nil { m.update(m.run.next) }
      XCTAssertTrue(m.canAdvance)
      press(45, .shift)
      XCTAssertNotNil(m.run.end)
      press(45)
      XCTAssertEqual(m.run.index, 1)
      XCTAssertNil(m.run.end)
      press(23, .command)
      XCTAssertEqual(m.page, .records)
      XCTAssertEqual(Model(m.defaults).profile.records.count, 2)
    }
  }

  func testStar() {
    for (simulate, codes) in [
      (true, [41, 3, 37, 1]), (true, [41, 3, 37, 41, 1]), (false, [4, 31, 1, 34]),
      (false, [4, 31, 1, 4, 34]),
    ] {
      m.profile.simulateOnishi = simulate
      m.run = m.profile.run(4)
      for code in codes { press(UInt16(code)) }
      XCTAssertEqual(m.run.number, 1, "\(codes)")
      XCTAssertEqual(m.run.misses, 0, "\(codes)")
    }
  }
  func testWrongKeyForHInBothModes() {
    for simulate in [false, true] {
      m.profile.simulateOnishi = simulate
      m.run = m.profile.run(4)
      press(simulate ? 4 : 41)
      XCTAssertEqual(m.run.misses, 1)
      XCTAssertEqual(m.run.prefix, "")
      press(simulate ? 41 : 4)
      XCTAssertEqual(m.run.prefix, "h")
    }
  }

  func testSimulationSwitchDuringPractice() {
    XCTAssertFalse(m.profile.simulateOnishi)
    m.run = m.profile.run(4)
    press(4)
    press(22, .command)
    press(48)
    press(49)
    XCTAssertTrue(Model(m.defaults).profile.simulateOnishi)
    XCTAssertEqual(Board.guide(m.run.next, simulate: m.profile.simulateOnishi), "QWERTY の F")
    press(53)
    press(53)
    press(3)
    XCTAssertEqual(m.run.prefix, "ho")
    press(22, .command)
    press(48)
    press(36)
    XCTAssertFalse(Model(m.defaults).profile.simulateOnishi)
    XCTAssertEqual(Board.guide(m.run.next, simulate: m.profile.simulateOnishi), "変更済み")
    press(53)
    press(53)
    press(1)
    press(34)
    XCTAssertEqual(m.run.number, 1)
    XCTAssertEqual(m.run.misses, 0)
  }

  func testExistingInputSetting() throws {
    for mapped: Bool? in [nil, true, false] {
      var saved: [String: Any] = [
        "lesson": 4, "sound": true, "guides": false, "opacity": 0.9,
        "size": 1, "theme": 2, "shortcut": 1, "records": [],
      ]
      saved["mapped"] = mapped
      m.defaults.set(try JSONSerialization.data(withJSONObject: saved), forKey: "profile")
      let restored = Model(m.defaults)
      XCTAssertEqual(restored.profile.simulateOnishi, mapped == false)
      XCTAssertEqual(restored.profile.lesson, 4)
      XCTAssertTrue(restored.profile.sound)
    }
  }

  func testEveryPositionAndSpelling() {
    let codes: [UInt16] = [
      18, 19, 20, 21, 23, 22, 26, 28, 25, 29, 12, 13, 14, 15, 17, 16, 32, 34, 31, 35, 0, 1, 2, 3, 5,
      4, 38, 40, 37, 41, 6, 7, 8, 9, 11, 45, 46, 43, 47, 44, 49, 51, 36, 27,
    ]
    for simulate in [false, true] {
      m.profile.simulateOnishi = simulate
      let chars =
        !simulate
        ? "1234567890qwertyuiopasdfghjkl;zxcvbnm,./ ⌫↵-"
        : "1234567890qlu,.fwrypeiao-ktnshzxcv;gdmjb ⌫↵"
      let keys = Dictionary(uniqueKeysWithValues: zip(chars, codes))
      for (char, code) in keys {
        XCTAssertEqual(Board.key(code, simulate: simulate), char)
        XCTAssertEqual(Board.key(code, shift: true, simulate: simulate), Character(char.uppercased()))
      }
      for item in Course.all.flatMap(\.items) {
        for answer in item.answers {
          m.run = Run(index: 0, items: [item, item])
          for c in answer { press(keys[Character(c.lowercased())]!, c.isUppercase ? .shift : []) }
          XCTAssertEqual(m.run.number, 1, answer)
          XCTAssertEqual(m.run.misses, 0, answer)
        }
      }
    }
  }
  func testFilteredSettingsNavigation() {
    press(22, .command)
    m.query = "キー"
    XCTAssertEqual(m.matchingSettings, [0, 2])
    press(48, .shift)
    XCTAssertEqual(m.cursor, 2)
    press(124)
    XCTAssertFalse(m.profile.guides)
    m.query = "一致なし"
    press(124)
    XCTAssertEqual(m.profile.shortcut, 0)
    m.query = "外観"
    XCTAssertEqual(m.cursor, 4)
    press(124)
    XCTAssertEqual(m.profile.theme, 1)
    press(53)
    XCTAssertTrue(m.query.isEmpty)
  }

  func testNavigation() {
    press(19, .command)
    press(125)
    XCTAssertEqual(m.cursor, 2)
    press(36)
    XCTAssertEqual(m.page, .courses)
    press(126)
    press(36)
    XCTAssertEqual(m.page, .practice)
    press(0)
    press(53)
    press(34)
    XCTAssertEqual(m.run.prefix, "a")
    press(53)
    press(34)
    XCTAssertEqual(m.run.number, 1)
    for _ in 0..<2 {
      press(15, .command)
      while m.run.end == nil { m.update(m.run.next) }
    }
    press(48)
    press(36)
    XCTAssertEqual(m.run.index, 1)
    press(20, .command)
    press(49)
    XCTAssertEqual(m.run.index, -1)
    press(21, .command)
    press(36)
    XCTAssertTrue(m.run.timed)
    press(23, .command)
    press(125)
    XCTAssertEqual(m.cursor, 1)
    press(51)
    press(53)
    XCTAssertEqual(m.profile.records.count, 2)
    press(51)
    press(36)
    XCTAssertTrue(m.profile.records.isEmpty)
    XCTAssertEqual(m.profile.lesson, 0)
    press(48, [.control, .shift])
    XCTAssertEqual(m.page, .settings)
    for _ in m.matchingSettings {
      press(124)
      press(48)
    }
    XCTAssertEqual(m.profile.shortcut, 1)
    XCTAssertTrue(m.profile.simulateOnishi && m.profile.sound && !m.profile.guides)
    XCTAssertEqual(m.profile.theme, 1)
    XCTAssertEqual(m.profile.opacity, 0.89, accuracy: 0.001)
    XCTAssertEqual(m.profile.size, 1.05, accuracy: 0.001)
    XCTAssertEqual(m.cursor, 0)
    press(53)
    XCTAssertEqual(m.page, .practice)
  }
}
