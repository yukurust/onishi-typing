import ServiceManagement

struct LoginItem {
  static let index = 9
  static let detail = "Macにログインすると自動的に起動します"

  var status: () -> SMAppService.Status
  var setEnabled: (Bool) throws -> Void
  var openSettings: () -> Void

  static let system = LoginItem(
    status: { SMAppService.mainApp.status },
    setEnabled: { enabled in
      if enabled { try SMAppService.mainApp.register() }
      else { try SMAppService.mainApp.unregister() }
    },
    openSettings: { SMAppService.openSystemSettingsLoginItems() })

  // Screenshots read the installed app's status but cannot modify login items.
  static let readOnly = LoginItem(status: system.status, setEnabled: { _ in }, openSettings: {})
}

extension Model {
  var loginEnabled: Bool { loginStatus == .enabled }

  var loginNotice: String? {
    switch loginStatus {
    case .requiresApproval:
      return "システム設定の「ログイン項目」で OnishiTyping を許可してください。"
    case .notRegistered, .notFound, .enabled:
      return loginFailed ? "変更できませんでした。システム設定の「ログイン項目」を確認してください。" : nil
    default:
      return "登録状態を取得できません。システム設定の「ログイン項目」を確認してください。"
    }
  }

  func refreshLoginItem() {
    let current = loginItem.status()
    if current != loginStatus { loginFailed = false }
    loginStatus = current
  }

  func setLoginEnabled(_ enabled: Bool) {
    refreshLoginItem()
    // On macOS 27 mainApp can return .notFound before the first registration.
    switch loginStatus {
    case .notRegistered, .notFound, .enabled: break
    default:
      loginItem.openSettings()
      return
    }
    loginFailed = false
    guard enabled != loginEnabled else { return }
    do {
      try loginItem.setEnabled(enabled)
      refreshLoginItem()
      loginFailed = loginEnabled != enabled && loginStatus != .requiresApproval
    } catch {
      refreshLoginItem()
      loginFailed = true
    }
  }
}
