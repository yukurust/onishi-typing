import SwiftUI

let spectrum = LinearGradient(
  colors: [.pink, .orange, .yellow, .mint, .cyan, .purple], startPoint: .topLeading,
  endPoint: .bottomTrailing)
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
      RoundedRectangle(cornerRadius: 9).stroke(Color.accentColor, lineWidth: 2).padding(-3).opacity(
        on ? 1 : 0
      ).allowsHitTesting(false))
  }
  func card(_ padding: CGFloat = 14) -> some View {
    self.padding(padding).background(
      .white.opacity(0.105), in: RoundedRectangle(cornerRadius: 14)
    ).overlay(RoundedRectangle(cornerRadius: 14).strokeBorder(.primary.opacity(0.15)))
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
          ).frame(width: 740, height: 590).clipped())
      ).shadow(radius: 22, y: 10)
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
    VStack(spacing: 10) {
      HStack(spacing: 5) {
        Image(systemName: "keyboard.fill").font(.title2).foregroundStyle(spectrum).padding(
          .trailing, 8
        ).overlay(DragHandle()).help("ドラッグして移動")
        ForEach(Page.allCases, id: \.self) { page in
          Button {
            m.visit(page)
          } label: {
            Label(page.rawValue, systemImage: page.symbol).font(.system(size: 13, weight: .medium))
              .padding(.horizontal, 10).frame(height: 32).background(
                .primary.opacity(page == m.page ? 0.12 : 0), in: Capsule())
          }
        }
        Spacer()
        Button(action: m.hide) {
          Image(systemName: "xmark").frame(width: 26, height: 26).background(
            .primary.opacity(0.07), in: Circle())
        }.help("パネルを隠す")
      }.buttonStyle(.plain).padding(4).background(.white.opacity(0.09), in: Capsule())
      HStack {
        Text("⌘1〜6  画面切替    ⌥⌘矢印  移動    ⌘W  隠す    ⌘Q  終了")
        Spacer()
        Text(hint).bold()
      }.font(.caption).foregroundStyle(.secondary)
      Group {
        switch m.page {
        case .practice: if r.end != nil { result } else { practice }
        case .courses: courses
        case .settings: settings
        case .records: records
        case .weak, .minute: special
        }
      }.frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
    }.padding(18).frame(width: 740, height: 590)
      .background(
        (scheme == .dark ? Color(white: 0.075) : Color(white: 0.985)).opacity(
          0.08 + (p.opacity - 0.35) * 0.62)
      )
      .background(backdrop ?? AnyView(Frost())).clipShape(RoundedRectangle(cornerRadius: 24))
      .overlay(RoundedRectangle(cornerRadius: 24).strokeBorder(.white.opacity(0.34)))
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
      .tint(scheme == .dark ? .white : .black)
      .scaleEffect(p.size).frame(width: 740 * p.size, height: 590 * p.size)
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
          Capsule().fill(spectrum).frame(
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
      Keyboard(next: p.guides && r.paused == nil ? r.next : nil)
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
      ).foregroundStyle(spectrum)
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
        Text("練習コース").font(.title2.bold())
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
            .ring(m.cursor == i)
        }
      }
    }
  }
  var special: some View {
    let weak = m.page == .weak
    return VStack(spacing: 22) {
      Spacer()
      Image(systemName: m.page.symbol).font(.system(size: 48)).foregroundStyle(spectrum)
      Text(m.page.rawValue).font(.largeTitle.bold())
      Text(
        weak
          ? p.weak.isEmpty ? "ミスの記録がないため、母音から練習します。" : "間違えた回数が多いキーを、単独で打ってから単語で練習します。"
          : "最初の打鍵から60秒間、全コースの課題をランダムに出題します。")
      if weak {
        HStack {
          ForEach(p.weak.keys.sorted { p.weak[$0]! > p.weak[$1]! }.prefix(5).map { $0 }, id: \.self)
          { k in metric("ミス \(p.weak[k]!) 回", visible(k)) }
        }.card()
      } else {
        Text("自己ベスト   \(p.records.filter{$0.index == -2}.map(\.speed).max() ?? 0) 打 / 分").card()
      }
      Button("練習を始める") { m.begin(weak ? -1 : -2) }.controlSize(.large).ring(true)
      Spacer()
    }
  }
  var records: some View {
    VStack {
      HStack {
        Text("練習記録   \(p.records.count) 件").font(.title2.bold())
        Spacer()
        Button("記録を消去") { m.confirming = true }.disabled(p.records.isEmpty)
      }
      if p.records.isEmpty { ContentUnavailableView("まだ記録がありません", systemImage: "chart.bar") }
      ScrollViewReader { proxy in
        ScrollView {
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
        }.onChange(of: m.cursor) { proxy.scrollTo(m.cursor) }
      }
    }
  }
  var settings: some View {
    VStack(alignment: .leading, spacing: 16) {
      Text("入力と表示").font(.title2.bold())
      VStack(alignment: .leading, spacing: 12) {
        Picker("呼び出しキー", selection: $m.profile.shortcut) {
          ForEach(shortcuts.indices, id: \.self) { Text(shortcuts[$0]).tag($0) }
        }.onChange(of: p.shortcut) { m.configure() }.ring(m.cursor == 0)
        if !m.error.isEmpty { Text(m.error).foregroundStyle(.red) }
        Picker("入力方式", selection: $m.profile.mapped) {
          Text("物理位置（標準）").tag(false)
          Text("大西配列に変更済み").tag(true)
        }.pickerStyle(.segmented).ring(m.cursor == 1)
        Text(p.mapped ? "キーボード側で大西配列のキーコードを送る場合に選びます。" : "QWERTY の D を押すと、大西配列の A として判定します。")
          .foregroundStyle(.secondary)
        Toggle("次のキーと担当指を表示", isOn: $m.profile.guides).ring(m.cursor == 2)
        Toggle("ミスしたときに音を鳴らす", isOn: $m.profile.sound).ring(m.cursor == 3)
      }.card()
      VStack(spacing: 14) {
        Picker("外観", selection: $m.profile.theme) {
          Text("自動").tag(0)
          Text("ライト").tag(1)
          Text("ダーク").tag(2)
        }.pickerStyle(.segmented).onChange(of: p.theme) { m.configure() }.ring(m.cursor == 4)
        Slider(value: $m.profile.opacity, in: 0.35...0.98) { Text("背景の濃さ") }.ring(m.cursor == 5)
        Slider(value: $m.profile.size, in: 0.8...1.25, step: 0.05) { Text("表示サイズ") }.onChange(
          of: p.size
        ) { m.configure() }.ring(m.cursor == 6)
        Button("画面中央に戻す") {
          m.profile.origin = nil
          m.configure()
        }.ring(m.cursor == 7)
      }.card()
    }.toggleStyle(.switch)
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
      .overlay(RoundedRectangle(cornerRadius: 8).strokeBorder(.primary.opacity(0.15)))
      .overlay(alignment: .bottom) {
        if ["O", "T"].contains(label) {
          Capsule().fill(.secondary).frame(width: 14, height: 2).padding(.bottom, 3)
        }
      }
  }
}
