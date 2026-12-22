import SwiftUI

private let practiceAccent = Color(red: 0.42, green: 0.70, blue: 0.68)
struct Frost: NSViewRepresentable {
  func makeNSView(context: Context) -> NSVisualEffectView {
    let v = NSVisualEffectView()
    v.blendingMode = .behindWindow
    v.material = .sidebar
    v.state = .active
    return v
  }
  func updateNSView(_ view: NSVisualEffectView, context: Context) {}
}
extension View {
  func ring(_ on: Bool) -> some View {
    overlay(
      RoundedRectangle(cornerRadius: 9).stroke(.primary.opacity(0.55), lineWidth: 1.5).padding(-3)
        .opacity(
          on ? 1 : 0
        ).allowsHitTesting(false))
  }
  func card(_ padding: CGFloat = 14) -> some View {
    self.padding(padding).background(
      .primary.opacity(0.035), in: RoundedRectangle(cornerRadius: 14)
    ).overlay(RoundedRectangle(cornerRadius: 14).strokeBorder(.primary.opacity(0.11)))
  }
}
func visible(_ s: String) -> String { s.replacingOccurrences(of: " ", with: "␣") }
struct DragHandle: NSViewRepresentable {
  final class Handle: NSView {
    override func mouseDown(with event: NSEvent) { window?.performDrag(with: event) }
  }
  func makeNSView(context: Context) -> Handle { Handle() }
  func updateNSView(_ view: Handle, context: Context) {}
}
// Offscreen captures cannot sample a window behind ours.
struct DesktopPreview: View {
  @ObservedObject var m: Model
  static let wallpaper = CIImage(
    contentsOf: URL(fileURLWithPath: "/System/Library/Desktop Pictures/Sonoma.heic"))
  func background(_ blur: Double) -> some View {
    let source =
      Self.wallpaper
      ?? CIImage(color: .black).cropped(to: CGRect(x: 0, y: 0, width: 980, height: 740))
    let scaled = source.transformed(
      by: CGAffineTransform(scaleX: 1600 / source.extent.height, y: 1600 / source.extent.height))
    let output = scaled.clampedToExtent().applyingGaussianBlur(sigma: blur)
    let image = CIContext().createCGImage(output, from: scaled.extent)!
    return Image(decorative: image, scale: 2).resizable().scaledToFill().frame(
      width: 980, height: 740
    ).clipped()
  }
  var body: some View {
    return ZStack {
      background(0)
      Root(
        m: m,
        backdrop: AnyView(
          background(54).overlay(
            (m.profile.theme == 1 ? Color.white : Color.black).opacity(0.38)
          ).frame(width: 920, height: 620).clipped())
      ).frame(width: 920, height: 620).shadow(radius: 22, y: 10)
    }.environment(\.colorScheme, m.profile.theme == 1 ? .light : .dark)
  }
}
struct Root: View {
  @ObservedObject var m: Model
  var backdrop: AnyView? = nil
  @Environment(\.colorScheme) var scheme
  var hint: String {
    switch m.page {
    case .practice: return r.end == nil ? "Esc 停止・再開   ⌘R やり直し   ⌘Esc 終了" : "Tab 選択   ↵ 決定   Esc 戻る"
    case .courses: return "矢印 / Tab 選択   ↵ 開始   Esc 戻る"
    case .settings: return "↑↓ / Tab 選択   ←→ 変更   Esc 戻る"
    case .records: return "↑↓ 記録を移動   ⌫ 消去   Esc 戻る"
    default: return "↵ 開始   Esc 戻る"
    }
  }
  var r: Run { m.run }
  var p: Profile { m.profile }
  var body: some View {
    GeometryReader { geometry in
      HStack(spacing: 0) {
        sidebar
        ScrollViewReader { proxy in
          ScrollView {
            VStack(alignment: .leading, spacing: 22) {
              HStack(alignment: .firstTextBaseline) {
                Text(m.page.rawValue).font(.system(size: 24, weight: .bold))
                Spacer()
                Text(hint).font(.caption).foregroundStyle(.secondary)
              }
              switch m.page {
              case .practice: if r.end != nil { result } else { practice }
              case .courses: courses
              case .settings: settings
              case .records: records
              case .weak, .minute: special
              }
            }
            .padding(.horizontal, 32).padding(.vertical, 28)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(OverlayScroller())
          }
          .id(m.page)
          .onChange(of: m.cursor) {
            if m.page == .settings && !searching {
              proxy.scrollTo("setting-\(m.cursor)", anchor: .center)
            } else if m.page == .courses || m.page == .records {
              proxy.scrollTo(m.cursor)
            }
          }
        }
        .background(
          (scheme == .dark ? Color(white: 0.09) : Color(white: 0.91))
            .opacity(0.7 + p.opacity * 0.3)
        )
        .clipShape(RoundedRectangle(cornerRadius: 14))
        .overlay(
          RoundedRectangle(cornerRadius: 14).strokeBorder(.primary.opacity(0.045)).allowsHitTesting(
            false)
        )
        .padding([.vertical, .trailing], 8)
      }
      .frame(width: geometry.size.width / p.size, height: geometry.size.height / p.size)
      .scaleEffect(p.size, anchor: .topLeading)
    }
    .background((scheme == .dark ? Color.black : Color.white).opacity(p.opacity * 0.5))
    .tint(scheme == .dark ? Color(white: 0.66) : Color(white: 0.38))
    .background(backdrop ?? AnyView(Frost()))
    .clipShape(RoundedRectangle(cornerRadius: 20))
    .overlay(
      RoundedRectangle(cornerRadius: 20).strokeBorder(.primary.opacity(0.12)).allowsHitTesting(
        false)
    )
    .overlay {
      if m.confirming {
        ZStack {
          Color.black.opacity(0.3).clipShape(RoundedRectangle(cornerRadius: 24))
          VStack(spacing: 20) {
            Text("記録とコースの進捗をすべて消去しますか？").font(.headline)
            HStack {
              Button("キャンセル  Esc") { m.confirming = false }
              Button("消去  ↵", role: .destructive) { m.erase() }.ring(true)
            }
          }.padding(24).background(.regularMaterial, in: RoundedRectangle(cornerRadius: 16))
        }
      }
    }
  }
  var sidebar: some View {
    VStack(alignment: .leading, spacing: 4) {
      Label("OnishiTyping", systemImage: "keyboard").font(.headline)
        .frame(maxWidth: .infinity, alignment: .leading).padding(.bottom, 20)
        .overlay(DragHandle()).help("ドラッグして移動")
      ForEach(Page.allCases, id: \.self) { page in
        Button {
          m.visit(page)
        } label: {
          HStack(spacing: 8) {
            Image(systemName: page.symbol).frame(width: 20)
            Text(page.rawValue)
            Spacer()
          }.padding(.horizontal, 10).frame(height: 32).contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .background(
          .primary.opacity(page == m.page ? 0.09 : 0), in: RoundedRectangle(cornerRadius: 7)
        )
        .accessibilityAddTraits(page == m.page ? .isSelected : [])
      }
      Spacer()
      Text("⌘1〜6  画面切替\n⌥⌘矢印  移動\n⌘Q  終了")
        .font(.caption).foregroundStyle(.secondary).lineSpacing(3)
      Divider().padding(.vertical, 5)
      Button(action: m.hide) { Label("隠す   ⌘W", systemImage: "eye.slash") }.buttonStyle(.plain)
    }.padding(.horizontal, 12).padding(.vertical, 18).frame(width: 150)
  }
  var practice: some View {
    VStack(spacing: 12) {
      HStack {
        Text(r.index >= 0 ? String(format: "%02d   %@", r.index + 1, r.name) : r.name).font(
          .headline)
        Spacer()
        Text(r.timed ? "完了  \(r.number) 問" : "課題  \(r.number+1) / \(r.items.count)")
          .monospacedDigit()
        Button {
          m.begin(r.index)
        } label: {
          Image(systemName: "arrow.counterclockwise")
        }.help("最初から")
        Button {
          m.run.pause(m.clock)
        } label: {
          Image(systemName: r.paused == nil ? "pause.fill" : "play.fill")
        }
      }
      GeometryReader { g in
        Capsule().fill(.primary.opacity(0.10)).overlay(alignment: .leading) {
          Capsule().fill(practiceAccent).frame(
            width: g.size.width
              * (r.timed
                ? r.elapsed(m.now) / 60
                : (Double(r.number) + Double(r.prefix.count) / Double(r.answer.count))
                  / Double(r.items.count)))
        }
      }.frame(height: 4)
      VStack(spacing: 8) {
        Text(r.paused != nil ? "一時停止中" : r.item.label).font(.system(size: 27, weight: .semibold))
        if r.paused == nil {
          (Text(visible(r.prefix)).foregroundColor(.secondary)
            + Text(visible(String(r.next))).underline().bold()
            + Text(visible(String(r.answer.dropFirst(r.prefix.count + 1))))).font(
              .system(size: 25, design: .monospaced)
            ).lineLimit(1).minimumScaleFactor(0.6)
          Text(
            p.guides
              ? "\(r.next.isUppercase ? "⇧ + ":"")\(visible(r.next.uppercased()))    \(Board.finger(r.next))    ·    \(p.mapped ? "変更済み" : Board.guide(r.next,mapped:false))"
              : "ガイドなし"
          ).foregroundStyle(.secondary)
        } else {
          Button("Esc で再開") { m.run.pause(m.clock) }
        }
      }.frame(maxWidth: .infinity).frame(height: 96).card(10)
      GeometryReader { geometry in
        let scale = min(1, geometry.size.width / 690)
        Keyboard(next: p.guides && r.paused == nil ? r.next : nil)
          .frame(width: 690).scaleEffect(scale, anchor: .top)
          .frame(width: geometry.size.width)
      }.frame(height: 185)
      metrics
      HStack {
        Text(r.start == nil ? "最初の打鍵で開始   ·   Esc で停止" : "Esc で一時停止・再開")
        Spacer()
        if r.index >= 0 && r.index < 13 {
          Text("次は \(Course.all[r.index+1].name)   ·   合格 \(min(2,p.clears(r.index))) / 2 回")
        }
      }.font(.callout).foregroundStyle(.secondary)
    }
  }
  var metrics: some View {
    HStack {
      metric("打 / 分", "\(r.speed(m.now))")
      metric("正確率", String(format: "%.1f%%", r.accuracy))
      metric("ミス", "\(r.misses)")
      metric(
        r.timed ? "残り" : "経過",
        String(format: "%.1f 秒", r.timed ? 60 - r.elapsed(m.now) : r.elapsed(m.now)))
    }.card(10)
  }
  func metric(_ label: String, _ value: String) -> some View {
    VStack(spacing: 3) {
      Text(value).font(.system(size: 20, weight: .semibold, design: .rounded)).monospacedDigit()
      Text(label).font(.caption).foregroundStyle(.secondary)
    }.frame(maxWidth: .infinity)
  }
  var result: some View {
    VStack(spacing: 24) {
      Spacer()
      Image(systemName: r.passed ? "checkmark.circle" : "arrow.clockwise.circle").font(
        .system(size: 52)
      ).foregroundStyle(practiceAccent)
      Text(r.name + "   ·   " + (r.index < 0 ? "終了" : r.passed ? "合格" : "もう一歩")).font(
        .largeTitle.bold())
      metrics
      if r.index >= 0 {
        Text(
          "目標  \(goal(r.index))    合格 \(p.clears(r.index)) 回"
            + (r.index < 13 && !p.open(r.index + 1) ? "    あと \(2-p.clears(r.index)) 回で次のコースへ" : "")
        )
      }
      HStack {
        Button("もう一度") { m.begin(r.index) }.ring(m.cursor == 0)
        if m.canAdvance {
          Button("次のコースへ") { m.begin(r.index + 1) }.ring(m.cursor == 1)
        }
        Button("記録を見る") { m.visit(.records) }.ring(m.cursor == (m.canAdvance ? 2 : 1))
      }.controlSize(.large)
      Spacer()
    }
  }
  func goal(_ i: Int) -> String { "正確率 \(Course.all[i].goal)%" + (i == 11 ? "・90打/分" : "") }
  var courses: some View {
    VStack(spacing: 10) {
      HStack {
        Spacer()
        Text("直前のコースに2回合格すると選べます").foregroundStyle(.secondary)
      }
      LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 8) {
        ForEach(0..<14, id: \.self) { i in
          let c = Course.all[i]
          Button {
            m.begin(i)
          } label: {
            HStack(spacing: 12) {
              Text(String(format: "%02d", i + 1)).font(.system(.title3, design: .rounded).bold())
                .foregroundStyle(.secondary)
              VStack(alignment: .leading, spacing: 3) {
                Text(c.name).font(.headline)
                Text("\(c.items.count) 問    \(goal(i))").font(.caption).foregroundStyle(.secondary)
              }
              Spacer()
              if p.open(i) { Text("\(p.clears(i)) 回") } else { Image(systemName: "lock") }
            }.frame(height: 37).card(9)
          }.buttonStyle(.plain).allowsHitTesting(p.open(i)).opacity(p.open(i) ? 1 : 0.64)
            .ring(m.cursor == i).id(i)
        }
      }
    }
  }
  var special: some View {
    let weak = m.page == .weak
    return VStack(spacing: 22) {
      Spacer()
      Image(systemName: m.page.symbol).font(.system(size: 48)).foregroundStyle(practiceAccent)

      Text(
        weak
          ? p.weak.isEmpty ? "ミスの記録がないため、母音から練習します。" : "間違えた回数が多いキーを、単独で打ってから単語で練習します。"
          : "最初の打鍵から60秒間、全コースの課題をランダムに出題します。")
      if weak && !p.weak.isEmpty {
        HStack {
          ForEach(p.weak.keys.sorted { p.weak[$0]! > p.weak[$1]! }.prefix(5).map { $0 }, id: \.self)
          { k in metric("ミス \(p.weak[k]!) 回", visible(k)) }
        }.card()
      } else if !weak {
        Text("自己ベスト   \(p.records.filter{$0.index == -2}.map(\.speed).max() ?? 0) 打 / 分").card()
      }
      Button("練習を始める") { m.begin(weak ? -1 : -2) }.controlSize(.large).ring(true)
      Spacer()
    }.frame(maxWidth: .infinity)
  }
  var records: some View {
    VStack {
      HStack {
        Text("\(p.records.count) 件").foregroundStyle(.secondary)
        Spacer()
        Button("記録を消去") { m.confirming = true }.disabled(p.records.isEmpty)
      }
      if p.records.isEmpty { ContentUnavailableView("まだ記録がありません", systemImage: "chart.bar") }
      LazyVStack {
        ForEach(Array(p.records.enumerated()), id: \.element.id) { i, a in
          HStack {
            VStack(alignment: .leading) {
              Text(a.name).bold()
              Text(a.date.formatted()).font(.caption).foregroundStyle(.secondary)
            }
            Spacer()
            Text(
              "\(a.speed) 打/分    \(a.accuracy,specifier:"%.1f")%    ミス \(a.misses) 回    \(a.seconds,specifier:"%.1f") 秒    \(a.index<0 ? "終了":a.passed ? "合格":"再挑戦")"
            ).monospacedDigit()
          }.card().ring(i == m.cursor).padding(4).id(i)
        }
      }
    }
  }
  @FocusState private var searching: Bool
  var settings: some View {
    VStack(alignment: .leading, spacing: 20) {
      HStack(spacing: 7) {
        Image(systemName: "magnifyingglass").foregroundStyle(.secondary).accessibilityHidden(true)
        TextField("設定を検索", text: $m.query).textFieldStyle(.plain).focused($searching)
          .accessibilityLabel("設定を検索")
        if !m.query.isEmpty {
          Button {
            m.query = ""
          } label: {
            Image(systemName: "xmark.circle.fill")
          }
          .buttonStyle(.plain).accessibilityLabel("検索をクリア")
        } else {
          Button("⌘F") { searching = true }.buttonStyle(.plain).foregroundStyle(.secondary)
            .accessibilityLabel("設定を検索")
        }
      }.padding(.horizontal, 10).frame(maxWidth: 320).frame(height: 32)
        .background(.primary.opacity(0.045), in: RoundedRectangle(cornerRadius: 7))

      ForEach(0..<2) { section in
        let rows = m.matchingSettings.filter { $0 / 4 == section }
        if !rows.isEmpty {
          VStack(alignment: .leading, spacing: 8) {
            Text(section == 0 ? "入力" : "表示").font(.headline)
            VStack(spacing: 0) {
              ForEach(rows, id: \.self) { i in
                if i != rows.first { Divider() }
                VStack(alignment: .leading, spacing: 6) {
                  HStack {
                    Text(Model.settingNames[i])
                    Spacer(minLength: 12)
                    settingControl(i).labelsHidden().accessibilityLabel(Model.settingNames[i])
                  }
                  if i == 0 && !m.error.isEmpty { Text(m.error).foregroundStyle(.red) }
                  if i == 1 {
                    Text(
                      p.mapped
                        ? "キーボード側で大西配列のキーコードを送る場合に選びます。" : "QWERTY の D を押すと、大西配列の A として判定します。"
                    )
                    .font(.callout).foregroundStyle(.secondary)
                  }
                }.padding(.horizontal, 14).padding(.vertical, 10)
                  .background(.primary.opacity(i == m.cursor && !searching ? 0.07 : 0))
                  .overlay(alignment: .leading) {
                    if i == m.cursor && !searching {
                      Capsule().fill(.secondary).frame(width: 2, height: 14).padding(.leading, 5)
                    }
                  }
                  .accessibilityAddTraits(i == m.cursor ? .isSelected : []).id("setting-\(i)")
              }
            }.card(0).clipShape(RoundedRectangle(cornerRadius: 14))
          }
        }
      }
      if m.matchingSettings.isEmpty { Text("一致する設定がありません").foregroundStyle(.secondary) }
    }.toggleStyle(.switch)
      .onChange(of: m.searchRequest) { searching = true }
  }

  @ViewBuilder func settingControl(_ i: Int) -> some View {
    switch i {
    case 0:
      Picker("呼び出しキー", selection: $m.profile.shortcut) {
        ForEach(shortcuts.indices, id: \.self) { Text(shortcuts[$0]).tag($0) }
      }.fixedSize().onChange(of: p.shortcut) { m.configure() }
    case 1:
      Picker("入力方式", selection: $m.profile.mapped) {
        Text("物理位置（標準）").tag(false)
        Text("大西配列に変更済み").tag(true)
      }.pickerStyle(.segmented).frame(maxWidth: 242)
    case 2: Toggle(Model.settingNames[i], isOn: $m.profile.guides)
    case 3: Toggle(Model.settingNames[i], isOn: $m.profile.sound)
    case 4:
      Picker("外観", selection: $m.profile.theme) {
        Text("自動").tag(0)
        Text("ライト").tag(1)
        Text("ダーク").tag(2)
      }.pickerStyle(.segmented).frame(maxWidth: 220).onChange(of: p.theme) { m.configure() }
    case 5: Slider(value: $m.profile.opacity, in: 0.35...0.98).frame(maxWidth: 210)
    case 6:
      Slider(value: $m.profile.size, in: 0.8...1.25, step: 0.05)
        .frame(maxWidth: 210).onChange(of: p.size) { m.configure() }
    default:
      Button {
        m.profile.origin = nil
        m.configure()
      } label: {
        Image(systemName: "rectangle.center.inset.filled")
      }
    }
  }
}
struct Keyboard: View {
  let next: Character?
  var body: some View {
    VStack(spacing: 5) {
      ForEach(0..<4, id: \.self) { i in
        HStack(spacing: 5) {
          ForEach(Array(Board.rows[i]), id: \.self) { c in
            cap(c.uppercased(), next?.lowercased() == String(c), i == 2)
          }
        }.offset(x: [-22, -14, 0, 21][i])
      }
      HStack(spacing: 5) {
        cap("⇧ Shift", next?.isUppercase == true && Board.finger(next!).hasPrefix("右"), false, 90)
        cap("空白", next == " ", false, 200)
        cap("⌫", next == "⌫")
        cap("Enter", next == "↵", false, 80)
        cap("⇧ Shift", next?.isUppercase == true && Board.finger(next!).hasPrefix("左"), false, 90)
      }
    }
  }
  func cap(_ label: String, _ on: Bool, _ home: Bool = false, _ width: CGFloat = 52) -> some View {
    Text(label).font(.system(size: label.count > 1 ? 12 : 16, weight: .semibold, design: .rounded))
      .foregroundStyle(on ? Color.black : Color.primary).frame(width: width, height: 33)
      .background(RoundedRectangle(cornerRadius: 8).fill(.primary.opacity(home ? 0.14 : 0.06)))
      .background {
        if on { RoundedRectangle(cornerRadius: 8).fill(Color(red: 0.68, green: 0.93, blue: 0.9)) }
      }
      .overlay(RoundedRectangle(cornerRadius: 8).strokeBorder(.primary.opacity(0.11)))
      .overlay(alignment: .bottom) {
        if ["O", "T"].contains(label) {
          Capsule().fill(.secondary).frame(width: 14, height: 2).padding(.bottom, 3)
        }
      }
  }
}

// Scope the scroller preference to the panel containing this document.
private struct OverlayScroller: NSViewRepresentable {
  final class Marker: NSView {
    private var observation: NSKeyValueObservation?
    override func viewDidMoveToWindow() {
      super.viewDidMoveToWindow()
      observation = nil
      guard window != nil, let scroll = enclosingScrollView else { return }
      scroll.autohidesScrollers = true
      // AppKit can switch back to a legacy gutter when the input device changes.
      observation = scroll.observe(\.scrollerStyle, options: [.initial, .new]) { scroll, _ in
        if scroll.scrollerStyle != .overlay { scroll.scrollerStyle = .overlay }
      }
    }
  }
  func makeNSView(context: Context) -> Marker { Marker() }
  func updateNSView(_ view: Marker, context: Context) {}
}
