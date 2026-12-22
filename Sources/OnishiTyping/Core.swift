import Foundation

enum Board {
  static let rows = ["1234567890", "qlu,.fwryp", "eiao-ktnsh", "zxcv;gdmjb", " ⌫↵"]
  static let codes: [[UInt16]] = [
    [18, 19, 20, 21, 23, 22, 26, 28, 25, 29], [12, 13, 14, 15, 17, 16, 32, 34, 31, 35],
    [0, 1, 2, 3, 5, 4, 38, 40, 37, 41], [6, 7, 8, 9, 11, 45, 46, 43, 47, 44], [49, 51, 36],
  ]
  static let map = Dictionary(uniqueKeysWithValues: zip(codes.flatMap { $0 }, rows.joined()))
  static let standard = Dictionary(
    uniqueKeysWithValues: zip(
      codes.flatMap { $0 } + [27], "1234567890qwertyuiopasdfghjkl;zxcvbnm,./ ⌫↵-"))
  static func key(_ code: UInt16, shift: Bool = false, simulate: Bool) -> Character? {
    guard let c = (simulate ? map : standard)[code] else { return nil }
    return shift ? Character(c.uppercased()) : c
  }
  static func guide(_ key: Character, simulate: Bool) -> String {
    let c = Character(key.lowercased())
    guard simulate else { return "変更済み" }
    guard let code = map.first(where: { $0.value == c })?.key,
      let physical = standard[code]
    else { return "" }
    return "QWERTY の " + visibleKey(physical)
  }
  static func visibleKey(_ c: Character) -> String { c == " " ? "空白" : c.uppercased() }
  static func finger(_ key: Character) -> String {
    let k = Character(key.lowercased())
    if k == " " { return "親指" }
    guard let row = rows.prefix(4).first(where: { $0.contains(k) }),
      let i = Array(row).firstIndex(of: k)
    else { return "右手 小指" }
    return (i < 5 ? "左手 " : "右手 ")
      + ["小指", "薬指", "中指", "人差し指", "人差し指", "人差し指", "人差し指", "中指", "薬指", "小指"][i]
  }
}

struct Item {
  let label: String
  let answers: [String]
  init(_ label: String, _ keys: String) {
    self.label = label
    answers = keys.components(separatedBy: "|").map { $0.replacingOccurrences(of: "_", with: " ") }
  }
}
struct Course {
  let name: String
  let goal: Int
  let items: [Item]
  init(_ name: String, _ goal: Int, _ data: String) {
    self.name = name
    self.goal = goal
    items = data.split(separator: " ").map {
      let pair = $0.split(separator: ":").map(String.init)
      return Item(pair[0], pair.last!)
    }
  }
  static let all = [
    Course(
      "5母音", 94,
      "愛（あい）:ai 家（いえ）:ie 上（うえ）:ue 青（あお）:ao 会う:au 言う:iu 多い:ooi いいえ:iie 追う:ou 魚（うお）:uo あおい:aoi えいえいおう:eieiou いうえあお:iueao"
    ),
    Course(
      "母音のつながり", 95,
      "青い家:aoiie いい匂いの母音:iiioi あいうえお:aiueo おいおい:oioi いよいよの母音:ioio あおいうえ:aoiue 海の母音:ui 夕映えの母音:uuae"),
    Course(
      "右人差し指　K・T", 95,
      "秋:aki 時:toki 駅:eki 池:ike 糸:ito 竹:take 高い:takai 固い:katai 記憶:kioku きっと:kitto 切手:kitte"),
    Course(
      "右中指　N", 94,
      "犬:inu 猫:neko 谷:tani 国:kuni 何:nani 夏:natu|natsu 鬼:oni 肉:niku 天気:tenki|tennki 案内:annai|annnai"),
    Course(
      "右ホーム　S・H", 94,
      "星:hosi|hoshi 花:hana 砂:suna 寿司:susi|sushi 朝:asa 足:asi|ashi 話:hanasi|hanashi 芯:sinn|shinn 橋:hasi|hashi"
    ),
    Course(
      "右上　W・R・Y", 94, "夜:yoru 屋根:yane 川:kawa 春:haru 雪:yuki 庭:niwa 広い:hiroi 夕日:yuuhi 白い:siroi|shiroi"
    ),
    Course(
      "拗音", 94,
      "今日:kyou 客:kyaku 茶:tya|cha 秋季（しゅうき）:syuuki|shuuki 写真:syasinn|shashinn|syashinn|shasinn 社（しゃ）:sya|sha 急に:kyuuni 旅行:ryokou"
    ),
    Course(
      "G・D・M・J・B・Z", 93,
      "窓:mado 地図:tizu|chizu 風:kaze 水:mizu 文字:moji|mozi 道具:dougu 準備:junbi|junnbi|zyunbi 頑張る:ganbaru|gannbaru バッグ:baggu"
    ),
    Course(
      "左上　Q・L・U・，・．", 92,
      "quiz:quiz line:line aqua:aqua blue:blue ぁ:la|xa ぁぃぅ:lalilu う、う。:u,u. 空、海。:sora,umi. 静かに。:sizukani.|shizukani."
    ),
    Course(
      "左下　Z・X・C・V・；", 92,
      "zero:zero exit:exit voice:voice code;:code; mix;:mix; ぃ:xi|li っ:xtu|ltu|xtsu ざくざく:zakuzaku csv;:csv;"
    ),
    Course(
      "F・P・長音", 93,
      "風船:fuusenn|huusenn フォト:foto ピアノ:piano コーヒー:ko-hi- スープ:su-pu ペーパー:pe-pa- ファイル:fairu プール:pu-ru"
    ),
    Course(
      "短文", 93,
      "朝、窓を開ける。:asa,madowoakeru. 青い空を見上げた。:aoisorawomiageta. 風が木を揺らす。:kazegakiwoyurasu. 猫がそっと歩く。:nekogasottoaruku. 雨の音を聞く。:amenootowokiku. お茶を飲もう。:otyawonomou.|ochawonomou. 家に帰ろう。:ienikaerou."
    ),
    Course(
      "数字・大文字・操作キー", 93,
      "数字:1234567890 東京:Tokyo 空白を2回:__ 改行:↵ 取り消し:⌫⌫ Macで入力:Mac_2026↵ Vial:Vial LP:LP_01⌫2↵"),
    Course(
      "総合演習", 93,
      "駅で会おう。:ekideaou. 小さなバッグ:tiisanabaggu|chiisanabaggu 写真を撮った。:syasinnwototta.|shashinnwototta.|shashinwototta. キーボード:ki-bo-do 静かな夜。:sizukanayoru.|shizukanayoru. 予定を入力:Plan_12↵ quiz;:quiz; もう一度。:mouitido.|mouichido."
    ),
  ]
}
struct Run {
  var index: Int
  var items: [Item]
  var number = 0, prefix = "", correct = 0, misses = 0
  var errors = [String: Int]()
  var start: Double?, paused: Double?, end: Double?
  var timed: Bool { index == -2 }
  var name: String { index >= 0 ? Course.all[index].name : timed ? "1分測定" : "苦手キー練習" }
  var item: Item { items[number % items.count] }
  var answer: String { item.answers.first { $0.hasPrefix(prefix) }! }
  var next: Character { answer.dropFirst(prefix.count).first! }
  func elapsed(_ now: Double) -> Double {
    guard let start else { return 0 }
    return min(timed ? 60 : .infinity, max(0, (end ?? paused ?? now) - start))
  }
  func speed(_ now: Double) -> Int { Int((Double(correct) * 60 / max(1, elapsed(now))).rounded()) }
  var accuracy: Double {
    correct + misses == 0 ? 100 : (Double(correct) * 1000 / Double(correct + misses)).rounded() / 10
  }
  var passed: Bool {
    end != nil
      && (index < 0
        || (accuracy >= Double(Course.all[index].goal) && (index != 11 || speed(end!) >= 90)))
  }
  mutating func pause(_ now: Double) {
    if let paused {
      if let t = start { start = t + now - paused }
      self.paused = nil
    } else {
      paused = now
    }
  }
  mutating func tick(_ now: Double) { if timed && elapsed(now) >= 60 && end == nil { end = now } }
  mutating func type(_ c: Character, _ now: Double) {
    tick(now)
    guard end == nil, paused == nil else { return }
    if start == nil { start = now }
    let input = prefix + String(c)
    guard item.answers.contains(where: { $0.hasPrefix(input) }) else {
      errors[String(next), default: 0] += 1
      misses += 1
      return
    }
    correct += 1
    if item.answers.contains(input) {
      prefix = ""
      number += 1
      if !timed && number == items.count { end = now }
    } else {
      prefix = input
    }
  }
}
struct Record: Codable, Identifiable {
  var id = UUID(), date = Date()
  let index: Int, name: String, speed: Int, accuracy: Double, misses: Int, correct: Int,
    seconds: Double, passed: Bool, errors: [String: Int]
  init(_ r: Run) {
    index = r.index
    name = r.name
    speed = r.speed(r.end!)
    accuracy = r.accuracy
    misses = r.misses
    correct = r.correct
    seconds = r.elapsed(r.end!)
    passed = r.passed
    errors = r.errors
  }
}
struct Profile: Codable {
  var records = [Record]()
  var lesson = 0, sound = false, guides = true, opacity = 0.84, size = 1.0,
    theme = 0, shortcut = 0
  // Keep the saved key and its original polarity for existing profiles.
  private var mapped: Bool?
  var simulateOnishi: Bool {
    get { mapped == false }
    set { mapped = !newValue }
  }
  var origin: String?
  func clears(_ i: Int) -> Int { records.filter { $0.index == i && $0.passed }.count }
  func open(_ i: Int) -> Bool { i == 0 || clears(i - 1) >= 2 }
  var weak: [String: Int] { records.reduce(into: [:]) { $0.merge($1.errors, uniquingKeysWith: +) } }
  func run(_ i: Int) -> Run {
    if i >= 0 { return Run(index: i, items: Course.all[i].items) }
    let pool = Course.all.flatMap(\.items)
    if i == -2 { return Run(index: i, items: pool.shuffled()) }
    let keys = weak.keys.sorted { weak[$0]! > weak[$1]! }.prefix(5)
    let drills = keys.flatMap { k in
      [Item("同じキーを3回", String(repeating: k, count: 3))]
        + pool.filter { $0.answers[0].contains(k) }.shuffled().prefix(2)
    }
    return Run(index: i, items: drills.isEmpty ? Course.all[0].items : drills)
  }
}
