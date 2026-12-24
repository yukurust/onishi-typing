import AppKit
import ServiceManagement
import XCTest

@testable import OnishiTyping

final class LoginItemTests: XCTestCase {
  let suite = UUID().uuidString
  var status: SMAppService.Status = .notRegistered
  var requests: [Bool] = []
  var opened = false
  var fail = false
  var needsApproval = false
  lazy var model = Model(
    UserDefaults(suiteName: suite)!,
    loginItem: LoginItem(
      status: { [unowned self] in status },
      setEnabled: { [unowned self] enabled in
        requests.append(enabled)
        if fail { throw CocoaError(.fileWriteNoPermission) }
        status = needsApproval ? .requiresApproval : enabled ? .enabled : .notRegistered
      },
      openSettings: { [unowned self] in opened = true }))

  override func tearDown() { model.defaults.removePersistentDomain(forName: suite) }

  func testSearchAndKeyboard() {
    model.visit(.settings)
    XCTAssertFalse(model.loginEnabled)
    XCTAssertNil(model.loginNotice)
    XCTAssertTrue(requests.isEmpty)
    model.query = "自動的に起動"
    XCTAssertEqual(model.matchingSettings, [LoginItem.index])
    for code: UInt16 in [124, 124, 123, 49, 36] {
      let event = NSEvent.keyEvent(
        with: .keyDown, location: .zero, modifierFlags: [], timestamp: 0, windowNumber: 0,
        context: nil, characters: "", charactersIgnoringModifiers: "", isARepeat: false,
        keyCode: code)!
      XCTAssertTrue(model.handle(event))
    }
    XCTAssertEqual(requests, [true, false, true, false])
    XCTAssertFalse(model.loginEnabled)
    XCTAssertNil(model.defaults.persistentDomain(forName: suite)?["profile"])
  }

  func testExistingAndExternalChanges() {
    status = .enabled
    model.visit(.settings)
    XCTAssertTrue(model.loginEnabled)
    model.setLoginEnabled(true)
    status = .notRegistered
    model.setLoginEnabled(false)
    XCTAssertFalse(model.loginEnabled)
    XCTAssertTrue(requests.isEmpty)
  }

  func testApprovalAndReturn() {
    needsApproval = true
    model.setLoginEnabled(true)
    XCTAssertFalse(model.loginEnabled)
    XCTAssertNotNil(model.loginNotice)
    XCTAssertFalse(opened)
    model.setLoginEnabled(true)
    XCTAssertTrue(opened)
    XCTAssertEqual(requests, [true])
    status = .enabled
    model.refreshLoginItem()
    XCTAssertTrue(model.loginEnabled)
    XCTAssertNil(model.loginNotice)
  }

  func testFailureInBothDirectionsAndRetry() {
    for initial in [false, true] {
      status = initial ? .enabled : .notRegistered
      fail = true
      model.setLoginEnabled(!initial)
      XCTAssertEqual(model.loginEnabled, initial)
      XCTAssertNotNil(model.loginNotice)
      fail = false
      model.setLoginEnabled(!initial)
      XCTAssertEqual(model.loginEnabled, !initial)
      XCTAssertNil(model.loginNotice)
    }
  }

  func testMissingRecordAllowsExplicitRegistration() {
    status = .notFound
    model.visit(.settings)
    XCTAssertFalse(model.loginEnabled)
    XCTAssertNil(model.loginNotice)
    XCTAssertTrue(requests.isEmpty)
    fail = true
    model.setLoginEnabled(true)
    XCTAssertNotNil(model.loginNotice)
    XCTAssertFalse(model.loginEnabled)
    fail = false
    model.setLoginEnabled(true)
    XCTAssertTrue(model.loginEnabled)
    XCTAssertNil(model.loginNotice)
    XCTAssertEqual(requests, [true, true])
  }
}
