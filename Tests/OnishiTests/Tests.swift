import XCTest

@testable import OnishiTyping

final class Tests: XCTestCase {
  func testBoard() {
    XCTAssertEqual(Board.map.count, 43)
    XCTAssertEqual(Board.key(2, simulate: true), "a")
    XCTAssertEqual(Board.key(2, simulate: false), "d")
    XCTAssertEqual(Board.key(38, shift: true, simulate: true), "T")
    XCTAssertEqual(Board.key(5, simulate: true), "-")
    XCTAssertEqual(Board.key(14, simulate: true), "u")
    XCTAssertEqual(Board.key(44, simulate: true), "b")
    XCTAssertEqual(Board.key(15, simulate: true), ",")
    XCTAssertEqual(Board.key(17, simulate: true), ".")
    XCTAssertEqual(Board.key(11, simulate: true), ";")
    XCTAssertEqual(Board.finger("a"), "左手 中指")
    XCTAssertNil(Board.key(53, simulate: true))
  }
  func testEveryAnswer() {
    XCTAssertEqual(Course.all.count, 14)
    XCTAssertEqual(Course.all[0].items.count, 13)
    for course in Course.all {
      XCTAssertGreaterThan(course.items.count, 4)
      for item in course.items {
        for answer in item.answers {
          var r = Run(index: 0, items: [item])
          for c in answer {
            XCTAssertTrue(Board.map.values.contains(Character(c.lowercased())))
            r.type(c, 2)
          }
          XCTAssertEqual(r.correct, answer.count)
          XCTAssertTrue(r.passed)
        }
      }
    }
  }
  func testPauseAndMiss() {
    var r = Run(index: 0, items: [Item("愛", "ai")])
    r.type("x", 1)
    r.type("a", 2)
    r.pause(3)
    r.type("i", 5)
    XCTAssertNil(r.end)
    XCTAssertEqual(r.elapsed(6), 2)
    r.pause(9)
    r.type("i", 11)
    XCTAssertEqual(r.speed(20), 30)
    XCTAssertEqual(r.accuracy, 66.7)
    XCTAssertEqual(r.errors, ["a": 1])
    XCTAssertFalse(r.passed)
  }
  func testMinute() {
    var r = Run(index: -2, items: [Item("あ", "a")])
    r.type("a", 10)
    r.type("a", 69)
    r.type("a", 70)
    XCTAssertEqual(r.speed(90), 2)
    XCTAssertEqual(r.end, 70)
    XCTAssertEqual(r.number, 2)
  }
  func testProgress() {
    let id = UUID().uuidString
    let d = UserDefaults(suiteName: id)!
    defer { d.removePersistentDomain(forName: id) }
    let m = Model(d)
    for n in 1...2 {
      for item in m.run.items { for c in item.answers[0] { m.update(c) } }
      XCTAssertEqual(m.profile.open(1), n == 2)
      m.begin(0)
    }
    let p = Model(d).profile
    XCTAssertEqual(p.clears(0), 2)
    XCTAssertTrue(p.open(1))
    XCTAssertFalse(p.open(2))
  }
  func testWeak() {
    var p = Profile()
    var r = p.run(0)
    r.type("x", 1)
    for item in r.items { for c in item.answers[0] { r.type(c, 10) } }
    p.records = [Record(r)]
    XCTAssertEqual(p.run(-1).answer, "aaa")
  }
}
