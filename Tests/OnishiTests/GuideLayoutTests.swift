import AppKit
import XCTest

@testable import OnishiTyping

final class GuideLayoutTests: XCTestCase {
  func testFilteredKeyboardSelectionAndPersistence() {
    let id = UUID().uuidString
    let defaults = UserDefaults(suiteName: id)!
    defer { defaults.removePersistentDomain(forName: id) }
    let m = Model(defaults)
    XCTAssertEqual(m.guideLayout, .standard)
    m.run = Run(index: 0, items: [Item("12", "12"), Item("3", "3")])
    m.update("1")
    m.visit(.settings)
    for query in ["配列ガイド", "カラム", "cornix"] {
      m.query = query
      XCTAssertEqual(m.matchingSettings.map { Model.settingNames[$0] }, [GuideLayout.settingName])
    }
    func press(_ code: UInt16) {
      let event = NSEvent.keyEvent(
        with: .keyDown, location: .zero, modifierFlags: [], timestamp: 0, windowNumber: 0,
        context: nil, characters: "", charactersIgnoringModifiers: "", isARepeat: false,
        keyCode: code)!
      XCTAssertTrue(m.handle(event))
    }
    for code: UInt16 in [124, 123, 49, 36, 124] {
      let previous = m.guideLayout
      press(code)
      XCTAssertNotEqual(m.guideLayout, previous)
    }
    XCTAssertEqual(m.guideLayout, .columnStaggered)
    XCTAssertEqual(Model(defaults).guideLayout, .columnStaggered)
    press(53)
    XCTAssertEqual(m.page, .practice)
    XCTAssertEqual(m.run.prefix, "1")
    XCTAssertNotNil(m.run.paused)
    press(53)
    press(19)
    XCTAssertEqual(m.run.number, 1)
    XCTAssertEqual(m.run.misses, 0)
  }
}
