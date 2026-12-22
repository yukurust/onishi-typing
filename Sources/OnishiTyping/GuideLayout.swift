import SwiftUI

enum GuideLayout: String, CaseIterable {
  case standard, columnStaggered

  static let defaultsKey = "guideLayout"
  static let settingName = "配列ガイドの表示"
  static let settingIndex = 8
  static let searchTerms = "通常 カラムスタッガード Cornix LP 左右分割"

  var title: String {
    switch self {
    case .standard: return "通常"
    case .columnStaggered: return "カラムスタッガード"
    }
  }
}

struct GuideLayoutPicker: View {
  @Binding var selection: GuideLayout

  var body: some View {
    Picker(GuideLayout.settingName, selection: $selection) {
      ForEach(GuideLayout.allCases, id: \.self) { layout in
        Text(layout.title).tag(layout)
      }
    }.pickerStyle(.segmented).frame(maxWidth: 242)
  }
}

struct Keyboard: View {
  let layout: GuideLayout
  let next: Character?
  var body: some View {
    switch layout {
    case .standard: standard
    case .columnStaggered: columnStaggered
    }
  }

  private var standard: some View {
    VStack(spacing: 5) {
      ForEach(0..<4, id: \.self) { i in
        HStack(spacing: 5) {
          ForEach(Array(Board.rows[i]), id: \.self) { c in
            letter(c, row: i)
          }
        }.offset(x: [-22, -14, 0, 21][i])
      }
      HStack(spacing: 5) {
        shift(oppositeHand: "右")
        cap("空白", next == " ", false, 200)
        cap("⌫", next == "⌫")
        cap("Enter", next == "↵", false, 80)
        shift(oppositeHand: "左")
      }
    }
  }
  private var columnStaggered: some View {
    HStack(alignment: .top, spacing: 32) {
      half(left: true)
      half(left: false)
    }
  }

  private func half(left: Bool) -> some View {
    VStack(spacing: 5) {
      HStack(alignment: .top, spacing: 5) {
        ForEach(0..<5) { index in
          let column = left ? index : index + 5
          VStack(spacing: 4) {
            ForEach(0..<4) { row in
              letter(Array(Board.rows[row])[column], row: row, height: 29)
            }
          }
          .padding(.top, [16, 6, 0, 6, 10][left ? index : 4 - index])
        }
      }
      HStack(spacing: 5) {
        if left {
          shift(oppositeHand: "右")
          cap("空白", next == " ", false, 100)
        } else {
          cap("Enter", next == "↵", false, 80)
          cap("⌫", next == "⌫")
          shift(oppositeHand: "左")
        }
      }
      .frame(maxWidth: .infinity, alignment: left ? .trailing : .leading)
    }.fixedSize()
  }

  private func shift(oppositeHand: String) -> some View {
    cap(
      "⇧ Shift", next.map { $0.isUppercase && Board.finger($0).hasPrefix(oppositeHand) } ?? false,
      false, 90)
  }

  private func letter(_ c: Character, row: Int, height: CGFloat = 33) -> some View {
    cap(c.uppercased(), next?.lowercased() == String(c), row == 2, height: height)
  }
  private func cap(
    _ label: String, _ on: Bool, _ home: Bool = false, _ width: CGFloat = 52, height: CGFloat = 33
  ) -> some View {
    Text(label).font(.system(size: label.count > 1 ? 12 : 16, weight: .semibold, design: .rounded))
      .foregroundStyle(on ? Color.black : Color.primary).frame(width: width, height: height)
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
