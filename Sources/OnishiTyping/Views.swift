import SwiftUI

let spectrum = LinearGradient(
  colors: [.pink, .orange, .yellow, .mint, .cyan, .purple], startPoint: .topLeading,
  endPoint: .bottomTrailing)
struct Frost: NSViewRepresentable {
  func makeNSView(context: Context) -> NSVisualEffectView {
    let v = NSVisualEffectView()
    v.blendingMode = .behindWindow
    v.material = .underWindowBackground
    v.state = .active
    return v
  }
  func updateNSView(_ view: NSVisualEffectView, context: Context) {}
}
extension View {
  func card(_ padding: CGFloat = 14) -> some View {
    self.padding(padding).background(
      .primary.opacity(0.055), in: RoundedRectangle(cornerRadius: 14)
    ).overlay(RoundedRectangle(cornerRadius: 14).strokeBorder(.primary.opacity(0.09)))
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
struct Root: View {
  @ObservedObject var m: Model
  @Environment(\.colorScheme) var scheme
  @State var confirm = false
  var r: Run { m.run }
  var p: Profile { m.profile }
  var body: some View {
    VStack(spacing: 16) {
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
      }.buttonStyle(.plain)
      Divider()
      Group {
        switch m.page {
        case .practice: if r.end != nil { result } else { practice }
        case .courses: courses
        case .settings: settings
        case .records: records
        case .weak, .minute: special
        }
      }.frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
    }.padding(22).frame(width: 740, height: 590)
      .background((scheme == .dark ? Color(white: 0.075) : Color(white: 0.985)).opacity(p.opacity))
      .background(Frost()).clipShape(RoundedRectangle(cornerRadius: 24))
      .overlay(RoundedRectangle(cornerRadius: 24).strokeBorder(.primary.opacity(0.14)))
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
              ? "\(r.next.isUppercase ? "⇧ + ":"")\(visible(r.next.uppercased()))    \(Board.finger(r.next))    ·    打ったらホームへ"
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
        Button("もう一度  ↵") { m.begin(r.index) }
        if r.index >= 0 && r.index < 13 && p.open(r.index + 1) {
          Button("次のコースへ") { m.begin(r.index + 1) }
        }
        Button("記録を見る") { m.visit(.records) }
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
        Text("各コースに2回合格すると次へ進めます").foregroundStyle(.secondary)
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
            .accessibilityHidden(!p.open(i))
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
      Button("練習を始める") { m.begin(weak ? -1 : -2) }.controlSize(.large)
      Spacer()
    }
  }
  var records: some View {
    VStack {
      HStack {
        Text("練習記録   \(p.records.count) 件").font(.title2.bold())
        Spacer()
        Button("記録を消去") { confirm = true }.disabled(p.records.isEmpty)
      }
      if p.records.isEmpty { ContentUnavailableView("まだ記録がありません", systemImage: "chart.bar") }
      ScrollView {
        LazyVStack {
          ForEach(p.records) { a in
            HStack {
              VStack(alignment: .leading) {
                Text(a.name).bold()
                Text(a.date.formatted()).font(.caption).foregroundStyle(.secondary)
              }
              Spacer()
              Text(
                "\(a.speed) 打/分    \(a.accuracy,specifier:"%.1f")%    ミス \(a.misses) 回    \(a.seconds,specifier:"%.1f") 秒    \(a.index<0 ? "終了":a.passed ? "合格":"再挑戦")"
              ).monospacedDigit()
            }.card()
          }
        }
      }
    }.alert("記録とコースの進捗をすべて消去しますか？", isPresented: $confirm) {
      Button("キャンセル", role: .cancel) {}
      Button("消去", role: .destructive) {
        m.profile.records = []
        m.begin(0)
      }
    }
  }
  var settings: some View {
    VStack(alignment: .leading, spacing: 16) {
      Text("入力と表示").font(.title2.bold())
      VStack(alignment: .leading, spacing: 12) {
        Picker("呼び出しキー", selection: $m.profile.shortcut) {
          ForEach(shortcuts.indices, id: \.self) { Text(shortcuts[$0]).tag($0) }
        }.onChange(of: p.shortcut) { m.configure() }
        if !m.error.isEmpty { Text(m.error).foregroundStyle(.red) }
        Picker("入力方式", selection: $m.profile.mapped) {
          Text("物理位置（標準）").tag(false)
          Text("大西配列に変更済み").tag(true)
        }.pickerStyle(.segmented)
        Text(p.mapped ? "キーボード側で大西配列のキーコードを送る場合に選びます。" : "QWERTY の D を押すと、大西配列の A として判定します。")
          .foregroundStyle(.secondary)
        Toggle("次のキーと担当指を表示", isOn: $m.profile.guides)
        Toggle("ミスしたときに音を鳴らす", isOn: $m.profile.sound)
      }.card()
      VStack(spacing: 14) {
        Picker("外観", selection: $m.profile.theme) {
          Text("自動").tag(0)
          Text("ライト").tag(1)
          Text("ダーク").tag(2)
        }.pickerStyle(.segmented).onChange(of: p.theme) { m.configure() }
        Slider(value: $m.profile.opacity, in: 0.35...0.98) { Text("背景の濃さ") }
        Slider(value: $m.profile.size, in: 0.8...1.25, step: 0.05) { Text("表示サイズ") }.onChange(
          of: p.size
        ) { m.configure() }
        Button("画面中央に戻す") {
          m.profile.origin = nil
          m.configure()
        }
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
      .overlay(RoundedRectangle(cornerRadius: 8).strokeBorder(.primary.opacity(0.09)))
      .overlay(alignment: .bottom) {
        if ["O", "T"].contains(label) {
          Capsule().fill(.secondary).frame(width: 14, height: 2).padding(.bottom, 3)
        }
      }
  }
}
