import AppKit
import Carbon
import SwiftUI

final class Panel: NSPanel {
  override var canBecomeKey: Bool { true }
  override func performKeyEquivalent(with event: NSEvent) -> Bool {
    if handleEditingShortcut(event) { return true }
    if event.type == .keyDown, event.modifierFlags.contains(.command), model?.handle(event) == true
    {
      return true
    }
    return super.performKeyEquivalent(with: event)
  }
  // The accessory panel has no Edit menu to dispatch field-editor shortcuts.
  private func handleEditingShortcut(_ event: NSEvent) -> Bool {
    guard event.type == .keyDown, model?.page == .settings,
      event.modifierFlags.intersection([.command, .control, .option, .shift]) == .command,
      let editor = firstResponder as? NSTextView, editor.isFieldEditor
    else { return false }
    switch event.charactersIgnoringModifiers?.lowercased() {
    case "a": editor.selectAll(nil)
    case "x": editor.cut(nil)
    case "c": editor.copy(nil)
    case "v": editor.paste(nil)
    default: return false
    }
    return true
  }
  weak var model: Model?
  override func sendEvent(_ event: NSEvent) {
    if handleEditingShortcut(event) { return }
    if event.type == .keyDown, let editor = firstResponder as? NSTextView, editor.isFieldEditor,
      model?.page == .settings, event.modifierFlags.intersection([.command, .control]).isEmpty
    {
      if !editor.hasMarkedText(), [36, 48, 53, 76].contains(event.keyCode) {
        makeFirstResponder(nil)
        return
      }
      super.sendEvent(event)
      return
    }
    if event.type == .keyDown, let model {
      if model.handle(event) { return }
    }
    super.sendEvent(event)
  }
}
final class Delegate: NSObject, NSApplicationDelegate, NSWindowDelegate {
  let panel = Panel(
    contentRect: NSRect(x: 0, y: 0, width: 920, height: 620),
    styleMask: [.borderless, .nonactivatingPanel, .resizable], backing: .buffered, defer: false)
  let status = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
  var hot: EventHotKeyRef?
  var lastShortcut: Int?
  var pending: String?
  var ready = false
  let shots = ProcessInfo.processInfo.environment["ONISHI_SHOTS"]
  lazy var suite = "com.yukurust.onishityping.test." + UUID().uuidString
  lazy var model = Model(
    shots == nil ? .standard : UserDefaults(suiteName: suite)!,
    loginItem: shots == nil ? .system : .readOnly)
  func applicationDidFinishLaunching(_ notification: Notification) {
    panel.becomesKeyOnlyIfNeeded = false
    panel.isFloatingPanel = true
    panel.level = .floating
    panel.hidesOnDeactivate = false
    panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
    panel.isMovableByWindowBackground = true
    panel.backgroundColor = .clear
    panel.isOpaque = false
    panel.hasShadow = true
    panel.isReleasedWhenClosed = false
    panel.delegate = self
    let host = NSHostingView(rootView: Root(m: model))
    host.sizingOptions = []
    // Keep the behind-window material outside the SwiftUI clipping/compositing layer.
    let frost = NSVisualEffectView(frame: panel.contentLayoutRect)
    frost.blendingMode = .behindWindow
    frost.material = .sidebar
    frost.state = .active
    let cornerMask = NSImage(size: NSSize(width: 41, height: 41), flipped: false) { rect in
      NSColor.white.setFill()
      NSBezierPath(roundedRect: rect, xRadius: 20, yRadius: 20).fill()
      return true
    }
    cornerMask.capInsets = NSEdgeInsets(top: 20, left: 20, bottom: 20, right: 20)
    cornerMask.resizingMode = .stretch
    frost.maskImage = cornerMask
    panel.contentView = frost
    host.frame = frost.bounds
    host.autoresizingMask = [.width, .height]
    frost.addSubview(host)
    model.hide = { [weak self] in self?.hide() }
    model.quit = { [weak self] in self?.quit() }
    model.move = { [weak self] code in
      guard let self else { return }
      var origin = self.panel.frame.origin
      origin.x += code == 123 ? -32 : code == 124 ? 32 : 0
      origin.y += code == 125 ? -32 : code == 126 ? 32 : 0
      self.model.profile.origin = NSStringFromPoint(origin)
      self.configure()
    }
    model.configure = { [weak self] in self?.configure() }
    let icon =
      Bundle.main.url(forResource: "MenuTemplate", withExtension: "png").flatMap {
        NSImage(contentsOf: $0)
      } ?? NSImage(systemSymbolName: "keyboard", accessibilityDescription: "OnishiTyping")
    icon?.isTemplate = true
    icon?.size = NSSize(width: 20, height: 20)
    status.button?.image = icon
    let menu = NSMenu()
    for (name, action) in [
      ("表示 / 非表示", #selector(toggle)), ("設定…", #selector(settings)),
      ("OnishiTyping を終了", #selector(quit)),
    ] { menu.addItem(withTitle: name, action: action, keyEquivalent: "").target = self }
    status.menu = menu
    var spec = EventTypeSpec(
      eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
    InstallEventHandler(
      GetApplicationEventTarget(),
      { _, _, ctx in
        guard let ctx else { return noErr }
        Unmanaged<Delegate>.fromOpaque(ctx).takeUnretainedValue().toggle()
        return noErr
      }, 1, &spec, Unmanaged.passUnretained(self).toOpaque(), nil)
    configure()
    panel.model = model
    Timer.scheduledTimer(withTimeInterval: 0.1, repeats: true) { [weak self] _ in
      guard let self, self.model.run.start != nil else { return }
      self.model.update()
    }
    ready = true
    route(pending ?? "show")
    if let shots { smoke(shots) }
  }
  var previousScale: CGFloat?
  func configure() {
    let p = model.profile
    panel.appearance = p.theme == 0 ? nil : NSAppearance(named: p.theme == 1 ? .aqua : .darkAqua)
    let base = previousScale ?? 1
    var size = NSSize(
      width: panel.frame.width * p.size / base, height: panel.frame.height * p.size / base)
    previousScale = p.size
    panel.minSize = NSSize(width: 680 * p.size, height: 400 * p.size)
    var frame = NSRect(
      origin: p.origin.map { NSPointFromString($0) } ?? panel.frame.origin, size: size)
    let screen =
      NSScreen.screens.first { $0.visibleFrame.contains(NSPoint(x: frame.midX, y: frame.midY)) }
      ?? NSScreen.main!
    let bounds = screen.visibleFrame
    size.width = min(size.width, bounds.width)
    size.height = min(size.height, bounds.height)
    frame.size = size
    if p.origin == nil {
      frame.origin = NSPoint(x: bounds.midX - size.width / 2, y: bounds.midY - size.height / 2)
    }
    frame.origin.x = max(bounds.minX, min(frame.minX, bounds.maxX - size.width))
    frame.origin.y = max(bounds.minY, min(frame.minY, bounds.maxY - size.height))
    panel.setFrame(frame, display: true)
    guard shots == nil, lastShortcut != p.shortcut else { return }
    if let hot {
      UnregisterEventHotKey(hot)
      self.hot = nil
    }
    let i = p.shortcut
    let result = RegisterEventHotKey(
      hotCodes[i], (1...7).contains(i) ? 0 : UInt32(controlKey | optionKey | cmdKey),
      EventHotKeyID(signature: 0x4F4E_4953, id: 1), GetApplicationEventTarget(), 0, &hot)
    lastShortcut = i
    DispatchQueue.main.async {
      self.model.error = result == noErr ? "" : "登録できません。別の呼び出しキーを選んでください。"
    }
  }
  func windowDidMove(_ notification: Notification) {
    if ready { model.profile.origin = NSStringFromPoint(panel.frame.origin) }
  }
  // This nonactivating panel can regain focus without activating the app.
  func windowDidBecomeKey(_ notification: Notification) {
    if model.page == .settings { model.refreshLoginItem() }
  }
  func windowDidResignKey(_ notification: Notification) { pause() }
  func pause() {
    if model.run.start != nil && model.run.end == nil && model.run.paused == nil {
      model.run.pause(model.clock)
    }
  }
  func hide() {
    pause()
    panel.orderOut(nil)
  }
  func show() {

    panel.makeKeyAndOrderFront(nil)
    panel.makeKey()
  }
  @objc func toggle() { if panel.isVisible { hide() } else { show() } }
  @objc func settings() {
    model.visit(.settings)
    show()
  }
  @objc func quit() { NSApp.terminate(nil) }
  func route(_ action: String) {
    switch action {
    case "toggle": toggle()
    case "hide": hide()
    case "settings": settings()
    default: show()
    }
  }
  func application(_ application: NSApplication, open urls: [URL]) {
    let action = urls.first?.host ?? "show"
    if shots != nil { print("URL", action) }
    if ready { route(action) } else { pending = action }
  }
  func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool
  {
    show()
    return false
  }
  // Exercise the same panel dispatch path as interactive use, in a throwaway suite.
  private func key(_ code: UInt16, _ flags: NSEvent.ModifierFlags = []) {
    let event = NSEvent.keyEvent(
      with: .keyDown, location: .zero, modifierFlags: flags, timestamp: model.clock,
      windowNumber: panel.windowNumber, context: nil, characters: "", charactersIgnoringModifiers: "",
      isARepeat: false, keyCode: code)!
    panel.sendEvent(event)
  }

  func exerciseKeyboard() {
    let m = model
    m.begin(0)
    key(19, .command)
    key(36)
    for _ in 0..<2 {
      key(15, .command)
      for item in Course.all[0].items {
        for c in item.answers[0] { key(Board.standard.first { $0.value == c }!.key) }
      }
      precondition(m.run.passed)
    }
    key(19, .command)
    key(124)
    key(36)
    precondition(m.run.index == 1)
    key(2)
    key(53)
    precondition(m.run.paused != nil)
    key(53)
    precondition(m.run.paused == nil)
    key(20, .command)
    key(36)
    precondition(m.run.index == -1)
    key(53, .command)
    precondition(m.page == .weak)
    key(21, .command)
    key(36)
    key(2)
    precondition(m.run.timed && m.run.start != nil)
    key(15, .command)
    precondition(m.run.timed && m.run.start == nil)
    key(53, .command)
    precondition(m.page == .minute)
    key(23, .command)
    key(125)
    precondition(m.cursor == 1)
    key(51)
    precondition(m.confirming)
    key(53)
    precondition(!m.confirming)
    key(22, .command)
    key(48)
    key(49)
    precondition(m.profile.simulateOnishi)
    key(124, [.command, .option])
    precondition(m.profile.origin != nil)
    key(13, .command)
    precondition(!panel.isVisible)
    print("keyboard smoke passed: lessons, pause, weak, minute, records, settings, move, hide")
    key(12, .command)
  }
  func smoke(_ path: String) {
    let m = model
    func finishLesson() {
      let keys = m.profile.simulateOnishi ? Board.map : Board.standard
      m.run.start = m.clock - 22
      for item in Course.all[0].items {
        for letter in item.answers[0] { key(keys.first { $0.value == letter }!.key) }
      }
      precondition(m.run.passed)
    }
    let steps: [(String, () -> Void)] = [
      (
        "practice",
        {
          m.profile.theme = 2
          self.configure()
        }
      ),
      ("star", { m.run = m.profile.run(4) }),
      ("star-columns", { m.guideLayout = .columnStaggered }),
      ("star-sim-columns", { m.profile.simulateOnishi = true }),
      ("star-sim-standard", { m.guideLayout = .standard }),
      ("star-guides-off", { m.profile.guides = false }),
      ("star-guides-off-columns", { m.guideLayout = .columnStaggered }),
      ("star-restored", {
        m.profile.simulateOnishi = false
        m.profile.guides = true
        m.guideLayout = .standard
      }),
      ("courses", { m.visit(.courses) }),
      ("settings", { m.visit(.settings) }),
      (
        "settings-light",
        {
          m.profile.theme = 1
          self.configure()
        }
      ),
      ("login", {
        m.cursor = LoginItem.index
        print("SMAppService.mainApp.status", m.loginStatus.rawValue)
      }),
      ("compact", { self.panel.setContentSize(NSSize(width: 680, height: 400)) }),
      ("scrolled", { m.cursor = 7 }),
      ("search", { m.query = "キー" }),
      (
        "light",
        {
          self.panel.setContentSize(NSSize(width: 920, height: 620))
          m.profile.theme = 1
          self.configure()
          m.guideLayout = .standard
          m.begin(0)
          m.update("a")
        }
      ),
      ("light-columns", { m.guideLayout = .columnStaggered }),
      ("compact-columns", { self.panel.setContentSize(NSSize(width: 680, height: 400)) }),
      ("compact-standard", { m.guideLayout = .standard }),
      (
        "result",
        {
          m.profile.theme = 2
          self.configure()
          m.begin(0)
          self.panel.setContentSize(NSSize(width: 920, height: 620))
          m.profile.origin = nil
          self.configure()
          finishLesson()
          self.key(15)
          finishLesson()
          precondition(m.canAdvance)
        }
      ),
      ("result-simulated", {
        m.profile.simulateOnishi = true
        m.profile.theme = 1
        self.configure()
        self.key(15)
        finishLesson()
        precondition(m.canAdvance)
      }),
      ("records", {
        self.key(45)
        precondition(m.run.index == 1)
        m.profile.simulateOnishi = false
        m.visit(.records)
      }),
      ("weak", { m.visit(.weak) }),
      ("minute-intro", { m.visit(.minute) }),
      (
        "minute",
        {
          m.begin(-2)
          m.update(m.run.next)
        }
      ),
    ]
    func capture(_ i: Int) {
      let step = steps[i]
      DispatchQueue.main.asyncAfter(deadline: .now() + 0.65) {
        if i == 0 {
          print(
            "active", NSApp.isActive, "canKey", self.panel.canBecomeKey, "keyWindow",
            NSApp.keyWindow as Any, "visible", self.panel.isVisible, "key", self.panel.isKeyWindow,
            "registered", self.hot != nil)
          self.toggle()
          print("hidden", !self.panel.isVisible)
          self.toggle()
        }
        if i == 1 {
          let e = NSEvent.keyEvent(
            with: .keyDown, location: .zero, modifierFlags: [], timestamp: m.clock,
            windowNumber: self.panel.windowNumber, context: nil, characters: "a",
            charactersIgnoringModifiers: "a", isARepeat: false, keyCode: 0)!
          self.panel.sendEvent(e)
          print("key after toggle", self.panel.isKeyWindow, "A ->", m.run.prefix)
        }
        step.1()
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.55) {
          let v: NSView
          if step.0.hasPrefix("star") || ["light", "light-columns"].contains(step.0) {
            let preview = NSHostingView(rootView: DesktopPreview(m: m))
            preview.appearance = self.panel.effectiveAppearance
            preview.frame = NSRect(x: 0, y: 0, width: 980, height: 740)
            v = preview
          } else {
            v = self.panel.contentView!
          }
          v.layoutSubtreeIfNeeded()
          v.displayIfNeeded()
          let rep = v.bitmapImageRepForCachingDisplay(in: v.bounds)!
          v.cacheDisplay(in: v.bounds, to: rep)
          try! rep.representation(using: .png, properties: [:])!.write(
            to: URL(fileURLWithPath: path + "/" + step.0 + ".png"))
          if i == steps.count - 1 {
            print(
              "finalKey", self.panel.isKeyWindow, "saved", Model(m.defaults).profile.records.count,
              Model(m.defaults).profile.theme)
            m.quit = {
              m.defaults.removePersistentDomain(forName: self.suite)
              print("keyboard quit")
              self.quit()
            }
            self.exerciseKeyboard()
          } else {
            capture(i + 1)
          }
        }
      }
    }
    capture(0)
  }
}
let app = NSApplication.shared
let delegate = Delegate()
app.delegate = delegate
app.setActivationPolicy(.accessory)
app.run()
