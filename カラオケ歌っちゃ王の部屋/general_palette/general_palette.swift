// 汎用パレット: どのシーンでも使う道具をまとめた小窓（歌っちゃ王パレットとは別）。普通の窓の重なりで、OBS を前に出したときは OBS の上に出る。押しても他の窓のフォーカスを奪わない。
// × で閉じても隠れるだけでアプリは動き続け、OBS を前に出すとまた出る。
// 枠は見出し（⠿）をドラッグして好きな位置に動かせ、位置は覚える（歌っちゃ王パレットと同じ部品）。
//   カメラ モーションキャプチャ（水色）: 部長の顔を追うカメラを選ぶ。選んだ名前を ../avatar_bucho/camera.txt に書き（部長の画面は読み込むときにこれを読む）、
//                                     動いている部長の画面には obs-websocket の BroadcastCustomEvent {to: "bucho", cmd: "camera", name} で知らせてすぐ切り替える。
//                                     部長の画面が 2 秒ごとに送る状態 {from: "bucho_track"} を受けて、使っているカメラと顔を捉えている回数を出す。
//                                     リセット: {to: "bucho", cmd: "reset"} で、部長の画面に正面の向きを測り直させる（首が傾いたままになったときなど）
//   ECHO（赤）: 歌唱ルームの声のエコー（OBS の入力「マイク エコー1〜3」）の ON/OFF と大きさ。もとは ../echo_button/（ECHOボタン.app）。
//              OFF はミュートではなく音量を -100dB にして作る（ミュートの要求は Audio Monitor プラグインとぶつかって OBS が固まったため。2026-11-04）
//   マイク（緑）: 声を拾うマイクを「Yeti ｜ HORI」で切り替える（HORI は Nintendo Switch で使っていた USB マイク〔HORI CO.,LTD. の USB Microphone〕。2026-11-05）。
//                選んだものは ../mic_select.txt に yeti / hori と書いて覚え（歌っちゃ王パレットもこれを読んで、モニタリングミキサーの声を拾うマイクを替える）、
//                OBS の入力「マイク」「マイク エコー1〜3」の機器も替える。Yeti の出力は歌っちゃ王のミキサーの通り道に使うので、HORI のときも Yeti は挿したままにする。
//                選んでいるマイク本体の入力音量（macOS のサウンド設定の「入力音量」と同じもの）は見るだけで、変えない（Mac のシステムには触らない）。
//                ダブルクリックすると macOS のサウンド設定の「入力」を開く（変えるのは本人）。
//                OBS の入力「マイク」の音量はスライダーで変えられる（配信に乗る声の大きさ。モニタリングの大きさとは別。確かめるときはテスト録音・再生で聞く）
//   配信（橙）: 今 YouTube で配信しているかの札。手で押して切り替えるだけ（OBS の配信の状態では変わらない。起動したときは必ず「配信していない」）。
//              ON の間は {from: "general_palette", live: true} を 2 秒ごとに流し、歌っちゃ王パレットのキーを原曲に固定する
//              （歌っちゃ王はキーを変えての配信を禁じているため）
//   OBS出力モニタ（藍）: CalDigit（OBS が配信に出す音を鳴らす機器）の音量のつまみ。機器の側の音量なので配信の音は変わらない。上下のドラッグで回し（スクロールでは回らない）、ダブルクリックでミュート
//   ボイトレで見た動画（青緑）: ルーム_ボイトレ部屋 を配信に出している間、ShuffleTube で映した動画（再生履歴 ~/Library/Application Support/ShuffleTube/history.json の先頭）を
//              ../youtube/watched.json に 1 本ずつ足していき、一覧に出す（同じ動画は 1 回だけ。2026-11-06）。
//              ボタンで ../youtube/youtube_live.py を呼び、YouTube Data API で、いま配信中の動画の概要欄に一覧を書き込む・サムネを差し替える・最初の接続（OAuth の許可）をする
//   テスト録音・再生（桃）: OBS が配信に出す音（Audio Monitor プラグインが CalDigit に出しているトラック 1）を、プロセスタップで録る（最長 5 分、メモリの中だけ）。
//              ▶ 再生 で CalDigit からくり返し鳴らし（タップを消音にして OBS の CalDigit への音を横取りする）、■ 停止 で OBS の音に戻す。入れ替えは 0.8 秒のフェード
// obs-websocket v5 に直接つなぐ。パスワードは ~/.config/obs-studio-mcp/credentials.json から読む。
// 公開版（gObsDevKitForVTuber）: 接続先・パスワード・ファイルの置き場・機器の名前を、.app と同じフォルダの config.json で変えられるようにした（下の GConfig）。
import AppKit
import AVFoundation
import CoreAudio
import CryptoKit

let ECHOES = ["マイク エコー1", "マイク エコー2", "マイク エコー3"]
let BASE_DB: [Double] = [-9, -15, -21]   // こだま 3 つの基準の音量（obs_add_mic_echo.py と同じ）。スライダーはここからの上げ下げ（dB）
let LEVEL_MIN = -24.0, LEVEL_MAX = 9.0, OFF_DB = -100.0
// 保存先はアプリの場所から決める（general_palette/汎用パレット.app の 2 つ上が OBS/）。#filePath はビルドのときにファイル名だけを渡すと場所が分からない（2026-11-05 に直した）
// ---- 設定（公開版で足した）: .app と同じフォルダの config.json。ない項目は、GridJapan の環境の値（右の初期値） ----
struct GConfig: Decodable {
    var obsUrl: String?            // obs-websocket の接続先
    var obsPassword: String?       // obs-websocket のパスワード（空なら obsPasswordFile から読む）
    var obsPasswordFile: String?   // {"password": "..."} の JSON ファイル（~ は家のフォルダ）
    var dataDir: String?           // mic_select.txt・mic_gain_db.txt を置くフォルダ（歌っちゃ王パレットの dataDir と同じにする）
    var cameraFile: String?        // アバターのページが読む camera.txt
    var micName: String?           // 声のマイク（入力と出力を持つ USB マイク）の名前の一部
    var altMicUid: String?         // もう 1 本の、入力だけのマイクの UID の一部
    var monitorOutputName: String? // OBS が配信に出す音を鳴らす機器（OBS のモニター音声の出力先）の名前の一部
    static let dir = Bundle.main.bundleURL.deletingLastPathComponent()
    static func load() -> GConfig {
        (try? JSONDecoder().decode(GConfig.self, from: Data(contentsOf: dir.appendingPathComponent("config.json")))) ?? GConfig()
    }
    static func path(_ s: String) -> URL {
        let e = (s as NSString).expandingTildeInPath
        return e.hasPrefix("/") ? URL(fileURLWithPath: e) : dir.appendingPathComponent(e).standardizedFileURL
    }
}
let GCFG = GConfig.load()
let G_MIC = GCFG.micName ?? "Yeti", G_ALT = GCFG.altMicUid ?? "HORI", G_OUT = GCFG.monitorOutputName ?? "CalDigit"
let DATA_DIR = GConfig.path(GCFG.dataDir ?? "../palette")   // 公開版: 歌っちゃ王パレット（../palette）と同じフォルダに書く
let CAMERA_FILE = GConfig.path(GCFG.cameraFile ?? "../avatar/camera.txt")
let PALETTE_SIZE = NSSize(width: 1300, height: 230)
// OBS の「マイク」を、OBS のモニターで耳に届ける部屋
// 空にした（2026-11-06）: 小さな音楽教室・ボイトレ部屋のモニターは、OBS のモニター（遅れが 50〜100 ミリ秒）でなく、ボイトレ部屋パレットの直通モニター（遅れ 6〜7 ミリ秒）にした
let MIC_MONITOR_SCENES: Set<String> = []
let MIC = "マイク", MIC_MIN = -30.0, MIC_MAX = 20.0
// 声を拾うマイクの選択（yeti / hori）。歌っちゃ王パレットと共通のファイル
let OBSDIR_FILE_GAIN = DATA_DIR.appendingPathComponent("mic_gain_db.txt")   // 声の入口の大きさ（dB）。両ミキサーが読む
let MIC_FILE = DATA_DIR.appendingPathComponent("mic_select.txt")
let OBS_DIR = GConfig.dir   // 公開版: youtube/ は .app と同じフォルダ
let WATCHED_FILE = OBS_DIR.appendingPathComponent("youtube/watched.json")
let YT_TOOL = OBS_DIR.appendingPathComponent("youtube/youtube_live.py").path
let ST_HISTORY = URL(fileURLWithPath: NSHomeDirectory() + "/Library/Application Support/ShuffleTube/history.json")
let VOITORE_SCENE = "ルーム_ボイトレ部屋"
let MIC_CHOICES: [(key: String, title: String)] = [("yeti", "Yeti"), ("hori", "HORI")]

// ダブルクリックを受けるだけの透明な板（下の部品の上に重ねる）
final class DoubleClickArea: NSView {
    var action: (() -> Void)?
    override func acceptsFirstMouse(for e: NSEvent?) -> Bool { true }
    override func mouseDown(with e: NSEvent) { if e.clickCount == 2 { action?() } }
    override func resetCursorRects() { addCursorRect(bounds, cursor: .pointingHand) }
}

// Yeti 本体の入力音量（0〜1）を読むだけ。書き込みはしない
enum Yeti {
    static func allDevices() -> [AudioObjectID] {
        var a = AudioObjectPropertyAddress(mSelector: kAudioHardwarePropertyDevices, mScope: kAudioObjectPropertyScopeGlobal, mElement: kAudioObjectPropertyElementMain)
        var size: UInt32 = 0
        AudioObjectGetPropertyDataSize(AudioObjectID(kAudioObjectSystemObject), &a, 0, nil, &size)
        var ids = [AudioObjectID](repeating: 0, count: Int(size) / 4)
        AudioObjectGetPropertyData(AudioObjectID(kAudioObjectSystemObject), &a, 0, nil, &size, &ids)
        return ids
    }
    static func device() -> AudioObjectID? { allDevices().first { name($0).contains(G_MIC) && hasInput($0) } }
    // 選んでいるマイク（yeti / hori）の入力機器
    static func mic(_ key: String) -> AudioObjectID? {
        key == "hori" ? allDevices().first { uid($0).contains(G_ALT) && hasInput($0) } : device()
    }
    static func uid(_ d: AudioObjectID) -> String {
        var a = AudioObjectPropertyAddress(mSelector: kAudioDevicePropertyDeviceUID, mScope: kAudioObjectPropertyScopeGlobal, mElement: kAudioObjectPropertyElementMain)
        var u: Unmanaged<CFString>?; var s = UInt32(MemoryLayout<Unmanaged<CFString>?>.size)
        guard AudioObjectGetPropertyData(d, &a, 0, nil, &s, &u) == noErr, let v = u?.takeRetainedValue() else { return "" }
        return v as String
    }
    static func name(_ d: AudioObjectID) -> String {
        var a = AudioObjectPropertyAddress(mSelector: kAudioObjectPropertyName, mScope: kAudioObjectPropertyScopeGlobal, mElement: kAudioObjectPropertyElementMain)
        var u: Unmanaged<CFString>?; var s = UInt32(MemoryLayout<Unmanaged<CFString>?>.size)
        guard AudioObjectGetPropertyData(d, &a, 0, nil, &s, &u) == noErr, let v = u?.takeRetainedValue() else { return "" }
        return v as String
    }
    static func hasInput(_ d: AudioObjectID) -> Bool {
        var a = AudioObjectPropertyAddress(mSelector: kAudioDevicePropertyStreams, mScope: kAudioDevicePropertyScopeInput, mElement: kAudioObjectPropertyElementMain)
        var size: UInt32 = 0
        return AudioObjectGetPropertyDataSize(d, &a, 0, nil, &size) == noErr && size > 0
    }
    // 全体の音量（要素 0）がなければ、チャンネル 1・2 の平均
    static func volume(_ d: AudioObjectID) -> Float? {
        func read(_ el: UInt32) -> Float? {
            var a = AudioObjectPropertyAddress(mSelector: kAudioDevicePropertyVolumeScalar, mScope: kAudioDevicePropertyScopeInput, mElement: el)
            guard AudioObjectHasProperty(d, &a) else { return nil }
            var v: Float32 = 0; var s = UInt32(4)
            return AudioObjectGetPropertyData(d, &a, 0, nil, &s, &v) == noErr ? v : nil
        }
        if let v = read(kAudioObjectPropertyElementMain) { return v }
        let ch = [read(1), read(2)].compactMap { $0 }
        return ch.isEmpty ? nil : ch.reduce(0, +) / Float(ch.count)
    }
    // 入力音量を書く（全体の音量がなければ、チャンネル 1・2 に書く）
    static func setVolume(_ d: AudioObjectID, _ v: Float) {
        func write(_ el: UInt32) -> Bool {
            var a = AudioObjectPropertyAddress(mSelector: kAudioDevicePropertyVolumeScalar, mScope: kAudioDevicePropertyScopeInput, mElement: el)
            guard AudioObjectHasProperty(d, &a) else { return false }
            var x = Float32(v); return AudioObjectSetPropertyData(d, &a, 0, nil, 4, &x) == noErr
        }
        if !write(kAudioObjectPropertyElementMain) { _ = write(1); _ = write(2) }
    }
}

// ---- テスト録音・再生: OBS が CalDigit に出している音（＝配信に出す音。Audio Monitor プラグインのトラック 1）を録り、CalDigit でくり返し鳴らす ----
// OBS の CalDigit への出力をプロセスタップで取る。録るときは消音しない（OBS の音はそのまま CalDigit から鳴る）。
// 鳴らす間は同じタップを消音にして OBS の音を横取りし、「OBS の音 × gOrig ＋ 録った音 × gLoop」を CalDigit へ出す。
// 始めと終わりは FADE 秒かけて入れ替え（フェードアウト・フェードイン）、OBS の音に戻りきったらタップを外す
final class TestLoop {
    enum Mode { case idle, recording, playing }
    static let MAX_SEC = 300.0, FADE = 0.8
    private(set) var mode = Mode.idle
    private(set) var rate = 48000.0
    private var cap = 0
    private var recL: UnsafeMutablePointer<Float>?, recR: UnsafeMutablePointer<Float>?
    private(set) var count = 0          // 録った長さ（サンプル）
    private(set) var pos = 0            // 鳴らしている位置
    private var gOrig: Float = 1, gLoop: Float = 0, tOrig: Float = 1, tLoop: Float = 0
    private(set) var stopping = false   // 停止を押して、OBS の音に戻している途中
    private var tap = AudioObjectID(kAudioObjectUnknown), agg = AudioObjectID(kAudioObjectUnknown)
    private var proc: AudioDeviceIOProcID?
    var seconds: Double { Double(count) / rate }
    var playSeconds: Double { Double(pos) / rate }

    // CalDigit の出力（USB の位置で UID が変わるので名前で探す。出力のあるほう）
    static func caldigit() -> AudioObjectID? {
        Yeti.allDevices().first { d in
            guard Yeti.name(d).contains(G_OUT) else { return false }
            var sa = AudioObjectPropertyAddress(mSelector: kAudioDevicePropertyStreams, mScope: kAudioDevicePropertyScopeOutput, mElement: kAudioObjectPropertyElementMain)
            var ss: UInt32 = 0; AudioObjectGetPropertyDataSize(d, &sa, 0, nil, &ss); return ss > 0
        }
    }
    static func uid(_ d: AudioObjectID) -> String {
        var a = AudioObjectPropertyAddress(mSelector: kAudioDevicePropertyDeviceUID, mScope: kAudioObjectPropertyScopeGlobal, mElement: kAudioObjectPropertyElementMain)
        var u: Unmanaged<CFString>?; var s = UInt32(MemoryLayout<Unmanaged<CFString>?>.size)
        guard AudioObjectGetPropertyData(d, &a, 0, nil, &s, &u) == noErr, let v = u?.takeRetainedValue() else { return "" }
        return v as String
    }
    // OBS の音声のプロセスオブジェクト（OBS が動いていて音を扱っているときだけある）
    static func obsProcess() -> AudioObjectID? {
        guard let app = NSRunningApplication.runningApplications(withBundleIdentifier: "com.obsproject.obs-studio").first else { return nil }
        var addr = AudioObjectPropertyAddress(mSelector: kAudioHardwarePropertyTranslatePIDToProcessObject, mScope: kAudioObjectPropertyScopeGlobal, mElement: kAudioObjectPropertyElementMain)
        var p = app.processIdentifier; var obj = AudioObjectID(kAudioObjectUnknown); var size = UInt32(4)
        guard AudioObjectGetPropertyData(AudioObjectID(kAudioObjectSystemObject), &addr, 4, &p, &size, &obj) == noErr, obj != kAudioObjectUnknown else { return nil }
        return obj
    }

    // 録り始める。うまくいかなければ理由を返す
    func startRecording() -> String? {
        guard mode == .idle else { return nil }
        count = 0; mode = .recording
        if let err = open(muted: false) { mode = .idle; return err }
        return nil
    }
    func stopRecording() {
        guard mode == .recording else { return }
        close(); mode = .idle
        // 輪にしてつなぐので、頭と終わりを 10ms だけ絞って、つなぎ目のプチッという音を消す
        if let l = recL, let r = recR, count > 0 {
            let k = min(count / 2, Int(rate * 0.01))
            for i in 0..<k { let g = Float(i) / Float(k); l[i] *= g; r[i] *= g; l[count - 1 - i] *= g; r[count - 1 - i] *= g }
        }
        var peak: Float = 0
        if let l = recL, let r = recR { for i in 0..<count { peak = max(peak, abs(l[i]), abs(r[i])) } }
        log(String(format: "テスト録音: %.1f 秒録った（最大 %.1f dB）", seconds, 20 * log10(max(peak, 1e-6))))
    }
    func startPlaying() -> String? {
        guard mode == .idle, count > 0 else { return nil }
        pos = 0; gOrig = 1; gLoop = 0; tOrig = 0; tLoop = 1; stopping = false
        mode = .playing
        if let err = open(muted: true) { mode = .idle; return err }
        return nil
    }
    // 停止: OBS の音へ戻しはじめる。戻りきったら finishIfFaded() がタップを外す
    func stopPlaying() { guard mode == .playing else { return }; tOrig = 1; tLoop = 0; stopping = true }
    // 戻りきったら true（1 秒に何回か見る）
    func finishIfFaded() -> Bool {
        guard mode == .playing, stopping, gOrig >= 0.999, gLoop <= 0.001 else { return false }
        close(); mode = .idle; stopping = false
        return true
    }

    private func open(muted: Bool) -> String? {
        guard let cal = TestLoop.caldigit() else { return "CalDigit が見つかりません" }
        guard let obsObj = TestLoop.obsProcess() else { return "OBS の音が見つかりません（OBS が動いていないか、音を出していません）" }
        let calUID = TestLoop.uid(cal)
        var ra = AudioObjectPropertyAddress(mSelector: kAudioDevicePropertyNominalSampleRate, mScope: kAudioObjectPropertyScopeGlobal, mElement: kAudioObjectPropertyElementMain)
        var r: Double = 48000; var rs = UInt32(8); AudioObjectGetPropertyData(cal, &ra, 0, nil, &rs, &r); rate = r
        let need = Int(rate * TestLoop.MAX_SEC)
        if cap != need {
            recL?.deallocate(); recR?.deallocate()
            recL = .allocate(capacity: need); recR = .allocate(capacity: need); cap = need
        }
        let d = CATapDescription(__processes: [NSNumber(value: obsObj)], andDeviceUID: calUID, withStream: 0)
        d.name = "テスト録音・再生"; d.isPrivate = true; d.muteBehavior = muted ? .muted : .unmuted
        guard AudioHardwareCreateProcessTap(d, &tap) == noErr else { tap = AudioObjectID(kAudioObjectUnknown); return "OBS の音を取り込めません（システム設定 → プライバシーとセキュリティ → 画面とシステムオーディオ録音 で 汎用パレット を許可）" }
        let desc: [String: Any] = [
            kAudioAggregateDeviceNameKey: "テスト録音・再生（内部）",
            kAudioAggregateDeviceUIDKey: "jp.gridjapan.general_palette.testloop.\(getpid())",
            kAudioAggregateDeviceIsPrivateKey: true,
            kAudioAggregateDeviceMainSubDeviceKey: calUID,
            kAudioAggregateDeviceSubDeviceListKey: [[kAudioSubDeviceUIDKey: calUID]],
            kAudioAggregateDeviceTapListKey: [[kAudioSubTapUIDKey: d.uuid.uuidString, kAudioSubTapDriftCompensationKey: true]],
            kAudioAggregateDeviceTapAutoStartKey: true,
        ]
        guard AudioHardwareCreateAggregateDevice(desc as CFDictionary, &agg) == noErr else { close(); return "CalDigit とまとめた機器を作れません" }
        let st = AudioDeviceCreateIOProcIDWithBlock(&proc, agg, nil) { [unowned self] _, inData, _, outData, _ in self.render(inData, outData) }
        guard st == noErr, let p = proc, AudioDeviceStart(agg, p) == noErr else { close(); return "音を始められません" }
        log("テスト録音・再生: \(muted ? "再生" : "録音")を始めた（CalDigit \(calUID)）")
        return nil
    }
    private func close() {
        if let p = proc { AudioDeviceStop(agg, p); AudioDeviceDestroyIOProcID(agg, p); proc = nil }
        if agg != kAudioObjectUnknown { AudioHardwareDestroyAggregateDevice(agg); agg = AudioObjectID(kAudioObjectUnknown) }
        if tap != kAudioObjectUnknown { AudioHardwareDestroyProcessTap(tap); tap = AudioObjectID(kAudioObjectUnknown) }
    }

    // 入力はタップ（OBS が CalDigit に出す音）、出力は CalDigit
    private func render(_ inData: UnsafePointer<AudioBufferList>, _ outData: UnsafeMutablePointer<AudioBufferList>) {
        let ins = UnsafeMutableAudioBufferListPointer(UnsafeMutablePointer(mutating: inData))
        let outs = UnsafeMutableAudioBufferListPointer(outData)
        for o in outs { if let m = o.mData { memset(m, 0, Int(o.mDataByteSize)) } }
        guard let l = recL, let r = recR else { return }
        let tb = ins.last, tp = tb?.mData?.assumingMemoryBound(to: Float.self)
        let tch = max(1, Int(tb?.mNumberChannels ?? 2)), tn = tp == nil ? 0 : Int(tb!.mDataByteSize) / 4 / tch
        if mode == .recording {
            guard let tp else { return }
            for f in 0..<tn where count < cap { l[count] = tp[f * tch]; r[count] = tp[f * tch + min(1, tch - 1)]; count += 1 }
            return
        }
        guard mode == .playing, let ob = outs.first, let op = ob.mData?.assumingMemoryBound(to: Float.self) else { return }
        let och = max(1, Int(ob.mNumberChannels)), n = Int(ob.mDataByteSize) / 4 / och
        let step = Float(1 / (rate * TestLoop.FADE))
        for f in 0..<n {
            gOrig += max(-step, min(step, tOrig - gOrig)); gLoop += max(-step, min(step, tLoop - gLoop))
            let il: Float = (tp != nil && f < tn) ? tp![f * tch] : 0, ir: Float = (tp != nil && f < tn) ? tp![f * tch + min(1, tch - 1)] : 0
            var ll: Float = 0, lr: Float = 0
            if count > 0 { ll = l[pos]; lr = r[pos]; pos += 1; if pos >= count { pos = 0 } }
            op[f * och] = il * gOrig + ll * gLoop
            if och > 1 { op[f * och + 1] = ir * gOrig + lr * gLoop }
        }
    }
}

// ---- つまみ: 下端の左右に開いた 270 度の弧。上下にドラッグ、またはスクロールで回す ----
final class Knob: NSView {
    var value: Float = 0 { didSet { needsDisplay = true } }   // 0〜1
    var muted = false { didSet { needsDisplay = true } }
    var enabled = true { didSet { needsDisplay = true } }
    var onChange: ((Float) -> Void)?
    var onDoubleClick: (() -> Void)?
    var scrollTurns = true   // false なら、スクロールでは回さず、窓のスクロールに回す（窓をスクロールしたときに音量が勝手に変わらないように）
    private var dragStart: (y: CGFloat, v: Float)?
    private let start = CGFloat.pi * 1.25, sweep = CGFloat.pi * 1.5   // 左下(225度)から時計回りに 270 度

    override var acceptsFirstResponder: Bool { true }
    override func acceptsFirstMouse(for e: NSEvent?) -> Bool { true }   // 窓が手前でなくても 1 回目のクリックで動かす

    override func draw(_ r: NSRect) {
        let c = NSPoint(x: bounds.midX, y: bounds.midY), radius = min(bounds.width, bounds.height) / 2 - 10
        let accent: NSColor = !enabled ? .gray : muted ? .systemGray : .systemTeal
        // 目盛りの弧（下地）と、今の音量までの弧
        func arc(_ to: CGFloat, _ color: NSColor, _ w: CGFloat) {
            let p = NSBezierPath()
            p.appendArc(withCenter: c, radius: radius, startAngle: deg(start), endAngle: deg(start - sweep * to), clockwise: true)
            p.lineWidth = w; p.lineCapStyle = .round; color.setStroke(); p.stroke()
        }
        arc(1, NSColor.white.withAlphaComponent(0.12), 8)
        if value > 0.001 { arc(CGFloat(value), accent, 8) }
        // つまみの本体と、向きを示す線
        let body = NSBezierPath(ovalIn: NSRect(x: c.x - radius + 14, y: c.y - radius + 14, width: (radius - 14) * 2, height: (radius - 14) * 2))
        NSGradient(starting: NSColor(white: 0.32, alpha: 1), ending: NSColor(white: 0.14, alpha: 1))?.draw(in: body, angle: -90)
        let a = start - sweep * CGFloat(value)
        let line = NSBezierPath()
        line.move(to: NSPoint(x: c.x + cos(a) * (radius - 40), y: c.y + sin(a) * (radius - 40)))
        line.line(to: NSPoint(x: c.x + cos(a) * (radius - 20), y: c.y + sin(a) * (radius - 20)))
        line.lineWidth = 5; line.lineCapStyle = .round; accent.setStroke(); line.stroke()
        // 真ん中に音量の数字
        let text = !enabled ? "―" : muted ? "MUTE" : "\(Int((value * 100).rounded()))"
        let attrs: [NSAttributedString.Key: Any] = [.font: NSFont.monospacedDigitSystemFont(ofSize: muted ? 18 : 30, weight: .bold), .foregroundColor: NSColor.white]
        let sz = text.size(withAttributes: attrs)
        text.draw(at: NSPoint(x: c.x - sz.width / 2, y: c.y - sz.height / 2), withAttributes: attrs)
    }
    private func deg(_ rad: CGFloat) -> CGFloat { rad * 180 / .pi }

    private func set(_ v: Float) { value = min(1, max(0, v)); onChange?(value) }
    override func mouseDown(with e: NSEvent) {
        if e.clickCount == 2 { onDoubleClick?(); return }
        dragStart = (e.locationInWindow.y, value)
    }
    override func mouseDragged(with e: NSEvent) {
        guard let d = dragStart, enabled else { return }
        set(d.v + Float(e.locationInWindow.y - d.y) / 200)   // 200px で 0→100
    }
    override func mouseUp(with e: NSEvent) { dragStart = nil }
    override func scrollWheel(with e: NSEvent) {
        guard scrollTurns else { super.scrollWheel(with: e); return }
        guard enabled else { return }
        let dy = e.hasPreciseScrollingDeltas ? e.scrollingDeltaY / 300 : e.scrollingDeltaY / 50
        set(value + Float(dy))
    }
}

// ---- CalDigit の出力の音量（歌っちゃ王パレットの Audio と同じ読み書き。全体の音量がなければチャンネル 1・2）----
enum CalVol {
    static func elements(_ d: AudioObjectID) -> [UInt32] {
        var a = addr(0)
        if AudioObjectHasProperty(d, &a) { return [0] }
        return [1, 2].filter { var b = addr($0); return AudioObjectHasProperty(d, &b) }
    }
    static func addr(_ el: UInt32) -> AudioObjectPropertyAddress {
        AudioObjectPropertyAddress(mSelector: kAudioDevicePropertyVolumeScalar, mScope: kAudioDevicePropertyScopeOutput, mElement: el)
    }
    static func volume(_ d: AudioObjectID) -> Float? {
        guard let el = elements(d).first else { return nil }
        var a = addr(el); var v: Float32 = 0; var s = UInt32(4)
        return AudioObjectGetPropertyData(d, &a, 0, nil, &s, &v) == noErr ? v : nil
    }
    static func setVolume(_ d: AudioObjectID, _ v: Float) {
        for el in elements(d) { var a = addr(el); var x = Float32(min(1, max(0, v))); AudioObjectSetPropertyData(d, &a, 0, nil, 4, &x) }
    }
}

func log(_ s: String) {
    let line = "\(Date()) \(s)\n", url = URL(fileURLWithPath: NSHomeDirectory() + "/Library/Logs/general_palette.log")
    if let h = try? FileHandle(forWritingTo: url) { h.seekToEndOfFile(); h.write(Data(line.utf8)); try? h.close() }
    else { try? line.write(to: url, atomically: true, encoding: .utf8) }
}

final class OBS: NSObject, URLSessionWebSocketDelegate {
    private var task: URLSessionWebSocketTask?
    private var pending: [String: ([String: Any]) -> Void] = [:]
    private var seq = 0
    var onState: ((String) -> Void)?
    var onEvent: (([String: Any]) -> Void)?
    var onMeters: (([[String: Any]]) -> Void)?   // InputVolumeMeters（約 50 ms ごと）   // CustomEvent の中身
    var onScene: ((String) -> Void)?          // 配信に出ているシーンが変わったとき（つないだ直後にも 1 回）
    private(set) var ready = false
    func connect() {
        ready = false; onState?("OBS に接続中…")
        task = URLSession(configuration: .default, delegate: self, delegateQueue: .main).webSocketTask(with: URL(string: GCFG.obsUrl ?? "ws://127.0.0.1:4455")!)
        task?.resume(); receive()
    }
    private func receive() {
        task?.receive { [weak self] r in
            guard let self else { return }
            switch r {
            case .success(.string(let s)):
                if let m = try? JSONSerialization.jsonObject(with: Data(s.utf8)) as? [String: Any] { self.handle(m) }
                self.receive()
            case .success: self.receive()
            case .failure: self.lost()
            }
        }
    }
    private func lost() {
        ready = false; pending.removeAll(); onState?("OBS 未接続（再接続します）")
        DispatchQueue.main.asyncAfter(deadline: .now() + 3) { [weak self] in self?.connect() }
    }
    private func send(_ m: [String: Any]) {
        let d = try! JSONSerialization.data(withJSONObject: m)
        task?.send(.string(String(decoding: d, as: UTF8.self))) { _ in }
    }
    private func b64sha(_ s: String) -> String { Data(SHA256.hash(data: Data(s.utf8))).base64EncodedString() }
    private func handle(_ m: [String: Any]) {
        let d = m["d"] as? [String: Any] ?? [:]
        switch m["op"] as? Int {
        case 0:   // Hello → Identify（General と Scenes と InputVolumeMeters を購読。CustomEvent・シーンの切り替え・音量メーターが入る）
            var ident: [String: Any] = ["rpcVersion": 1, "eventSubscriptions": 1 | 4 | (1 << 16)]
            if let a = d["authentication"] as? [String: String], let ch = a["challenge"], let salt = a["salt"] {
                let cred = GConfig.path(GCFG.obsPasswordFile ?? "~/.config/obs-studio-mcp/credentials.json")
                let pw = GCFG.obsPassword.flatMap { $0.isEmpty ? nil : $0 } ?? ((try? JSONSerialization.jsonObject(with: Data(contentsOf: cred))) as? [String: Any])?["password"] as? String ?? ""
                ident["authentication"] = b64sha(b64sha(pw + salt) + ch)
            }
            send(["op": 1, "d": ident])
        case 2:
            ready = true; onState?("")
            request("GetCurrentProgramScene") { [weak self] r in
                if let n = (r["responseData"] as? [String: Any])?["currentProgramSceneName"] as? String { self?.onScene?(n) }
            }
        case 5:
            if d["eventType"] as? String == "CustomEvent", let e = d["eventData"] as? [String: Any] { onEvent?(e) }
            if d["eventType"] as? String == "InputVolumeMeters", let a = (d["eventData"] as? [String: Any])?["inputs"] as? [[String: Any]] { onMeters?(a) }
            if d["eventType"] as? String == "CurrentProgramSceneChanged", let n = (d["eventData"] as? [String: Any])?["sceneName"] as? String { onScene?(n) }
        case 7:
            if let id = d["requestId"] as? String, let cb = pending.removeValue(forKey: id) { cb(d) }
        default: break
        }
    }
    func request(_ type: String, _ data: [String: Any] = [:], _ cb: @escaping ([String: Any]) -> Void = { _ in }) {
        guard ready else { return }
        seq += 1; let id = "r\(seq)"; pending[id] = cb
        send(["op": 6, "d": ["requestType": type, "requestId": id, "requestData": data]])
    }
    func broadcast(_ data: [String: Any]) { request("BroadcastCustomEvent", ["eventData": data]) }
}

// ---- 動かせる枠（歌っちゃ王パレットの utachaoh_palette/palette.swift と同じもの） ----
final class DragBox: NSBox {
    var key = ""                       // 位置を覚えるための名前（見出し）
    var resizableX = false             // 右の端をドラッグして幅を変えられるか
    var resizableY = false             // 下の端をドラッグして高さを変えられるか（上の端は動かさない）
    var minWidth: CGFloat = 200, minHeight: CGFloat = 100
    var onResize: (() -> Void)?        // 大きさが変わったとき（中身の並びを合わせる）
    var onChange: (() -> Void)?        // 動かしたり幅を変えたりしたとき（パレットの中身の大きさを合わせる）
    private var grab: NSPoint?         // つかんだ点（枠の左下から）
    private var sizing: (x: CGFloat, w: CGFloat)?   // 幅を変えはじめた点と、そのときの幅
    private var sizingY: (y: CGFloat, h: CGFloat, top: CGFloat)?   // 高さを変えはじめた点と、そのときの高さと上の端
    override func acceptsFirstMouse(for e: NSEvent?) -> Bool { true }
    override func mouseDown(with e: NSEvent) {
        let p = convert(e.locationInWindow, from: nil)
        if resizableX && p.x > bounds.width - 8 { sizing = (superview!.convert(e.locationInWindow, from: nil).x, frame.width); return }   // 右の端
        if resizableY && p.y < 8 { sizingY = (superview!.convert(e.locationInWindow, from: nil).y, frame.height, frame.maxY); return }   // 下の端
        // 見出しの帯と、枠の一番下の帯でつかむ（下の帯は、ボタンやスライダーの無いところ）
        guard p.y > bounds.height - 26 || p.y < 26 else { super.mouseDown(with: e); return }
        grab = p
        superview?.addSubview(self, positioned: .above, relativeTo: nil)          // つかんだ枠をいちばん手前に
        NSCursor.closedHand.push()
    }
    override func mouseDragged(with e: NSEvent) {
        if let z = sizing, let sv = superview {
            let x = sv.convert(e.locationInWindow, from: nil).x
            setFrameSize(NSSize(width: max(minWidth, z.w + x - z.x), height: frame.height))   // 幅の上限はなし
            onResize?(); onChange?()
            return
        }
        if let z = sizingY, let sv = superview {
            let h = max(minHeight, z.h + z.y - sv.convert(e.locationInWindow, from: nil).y)   // 高さの上限はなし
            frame = NSRect(x: frame.minX, y: z.top - h, width: frame.width, height: h)
            onResize?(); onChange?()
            return
        }
        guard let g = grab, let sv = superview else { return }
        let p = sv.convert(e.locationInWindow, from: nil)
        var o = NSPoint(x: p.x - g.x, y: p.y - g.y)
        o.x = max(0, o.x)                                                          // 左と上はパレットの外に出さない。右はどこまでも
        o.y = min(o.y, PALETTE_SIZE.height - frame.height)                         // 上はパレットの上の端まで
        o.y = max(o.y, -2000)                                                      // 下はどこまでも（はみ出した分はパレットの中身を下に広げる。fitDoc）
        setFrameOrigin(o)
        onChange?()
    }
    override func mouseUp(with e: NSEvent) {
        if sizing != nil { sizing = nil; UserDefaults.standard.set(Double(frame.width), forKey: "boxw." + key); window?.invalidateCursorRects(for: self); return }
        if sizingY != nil {
            sizingY = nil; UserDefaults.standard.set(Double(frame.height), forKey: "boxh." + key)
            UserDefaults.standard.set([frame.origin.x, frame.origin.y], forKey: "box." + key)
            window?.invalidateCursorRects(for: self); return
        }
        guard grab != nil else { super.mouseUp(with: e); return }
        grab = nil; NSCursor.pop()
        UserDefaults.standard.set([frame.origin.x, frame.origin.y], forKey: "box." + key)
    }
    override func resetCursorRects() {
        addCursorRect(NSRect(x: 0, y: bounds.height - 26, width: bounds.width, height: 26), cursor: .openHand)
        addCursorRect(NSRect(x: 0, y: resizableY ? 8 : 0, width: bounds.width, height: resizableY ? 18 : 26), cursor: .openHand)
        if resizableX { addCursorRect(NSRect(x: bounds.width - 8, y: 0, width: 8, height: bounds.height), cursor: .resizeLeftRight) }
        if resizableY { addCursorRect(NSRect(x: 0, y: 0, width: bounds.width - (resizableX ? 8 : 0), height: 8), cursor: .resizeUpDown) }
    }
}

func makeBox(_ parent: NSView, _ title: String, _ color: NSColor, _ frame: NSRect, resizableX: Bool = false, resizableY: Bool = false) -> NSView {
    let box = DragBox(frame: frame)
    box.key = title; box.resizableX = resizableX; box.resizableY = resizableY; box.minWidth = frame.width
    box.minHeight = 30   // 見出しの帯だけまで縮められる（中身は隠れる）
    box.boxType = .custom; box.titlePosition = .noTitle
    box.borderColor = color; box.borderWidth = 2; box.cornerRadius = 10
    box.fillColor = NSColor(white: 0.13, alpha: 1).blended(withFraction: 0.08, of: color) ?? .windowBackgroundColor   // 重なっても下が透けないよう不透明に
    box.contentViewMargins = .zero
    box.clipsToBounds = true          // 縮めたとき、中身が枠からはみ出して見えないように
    // 前に動かした位置。枠の高さを後から変えても上がはみ出さないよう、パレットの上の端までに収める
    if let o = UserDefaults.standard.array(forKey: "box." + title) as? [Double], o.count == 2 {
        box.setFrameOrigin(NSPoint(x: max(0, o[0]), y: min(o[1], PALETTE_SIZE.height - box.frame.height)))
    }
    parent.addSubview(box)
    let v = box.contentView!
    v.autoresizingMask = [.width, .height]
    let l = NSTextField(labelWithString: title + "　⠿")
    l.font = .boldSystemFont(ofSize: 13); l.textColor = color
    l.frame = NSRect(x: 10, y: frame.height - 24, width: frame.width - 20, height: 18); l.autoresizingMask = [.width, .minYMargin]   // 高さを変えても上に付いたまま
    v.addSubview(l)
    return v
}

// 上を原点にする入れ物。パレットの窓を大きくしても、中身が左上に寄ったままになるように使う
final class FlippedView: NSView { override var isFlipped: Bool { true } }


final class App: NSObject, NSApplicationDelegate {
    let obs = OBS()
    let defaults = UserDefaults.standard
    var panel: NSPanel!, paletteRoot: NSView!, paletteDoc: NSView!
    // カメラ
    var camPopup: NSPopUpButton!, camStatus: NSTextField!
    var cams: [String] = []
    var lastTrack = Date.distantPast
    // ECHO
    var echoButton: NSButton!, echoSlider: NSSlider!, echoLabel: NSTextField!, echoNote: NSTextField!
    var lastSlide = Date.distantPast
    var echoOn: Bool? { didSet { redrawEcho() } }

    func applicationDidFinishLaunching(_ n: Notification) {
        panel = NSPanel(contentRect: NSRect(origin: .zero, size: PALETTE_SIZE),
                        styleMask: [.titled, .closable, .resizable, .utilityWindow, .nonactivatingPanel], backing: .buffered, defer: false)
        panel.title = "汎用パレット"
        panel.level = .normal   // いつも手前にはしない（OBS が前に出たときだけ上に出す）
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        panel.hidesOnDeactivate = false
        panel.isReleasedWhenClosed = false
        panel.minSize = NSSize(width: 240, height: 160)
        let scroll = NSScrollView(frame: NSRect(origin: .zero, size: PALETTE_SIZE))
        scroll.hasVerticalScroller = true; scroll.hasHorizontalScroller = true; scroll.autohidesScrollers = true
        scroll.drawsBackground = false; scroll.autoresizingMask = [.width, .height]
        let doc = FlippedView(frame: NSRect(origin: .zero, size: PALETTE_SIZE))
        let root = NSView(frame: NSRect(origin: .zero, size: PALETTE_SIZE))
        doc.addSubview(root); scroll.documentView = doc; panel.contentView = scroll
        paletteRoot = root; paletteDoc = doc
        // どの枠も、下の端をドラッグして高さを変えられる（見出しの帯だけまで縮められる。中身の大きさは変えず、上に付いたまま）
        for (title, color, frame, build) in [
            ("カメラ モーションキャプチャ", NSColor.systemCyan, NSRect(x: 10, y: 10, width: 270, height: 210), buildCamera),
            ("ECHO", NSColor.systemRed, NSRect(x: 290, y: 10, width: 180, height: 210), buildEcho),
            ("マイク", NSColor.systemGreen, NSRect(x: 480, y: 10, width: 180, height: 210), buildMic),
            ("配信", NSColor.systemOrange, NSRect(x: 670, y: 10, width: 170, height: 210), buildLive),
            ("テスト録音・再生", NSColor.systemPink, NSRect(x: 850, y: 10, width: 230, height: 210), buildTest),
            ("OBS出力モニタ", NSColor.systemIndigo, NSRect(x: 1090, y: 10, width: 200, height: 210), buildOutMonitor),
            ("ボイトレで見た動画", NSColor.systemTeal, NSRect(x: 1300, y: 10, width: 350, height: 210), buildWatched),
            ("YouTube Data API", NSColor.systemPurple, NSRect(x: 1870, y: 10, width: 300, height: 210), buildYouTube),
        ] as [(String, NSColor, NSRect, (NSView) -> Void)] {
            let v = makeBox(root, title, color, frame, resizableY: true)
            build(v)
            for c in v.subviews { c.autoresizingMask.insert(.minYMargin) }
        }
        for case let b as DragBox in root.subviews { b.onChange = { [weak self] in self?.fitDoc() } }
        NSEvent.addLocalMonitorForEvents(matching: .leftMouseDown) { [weak self] e in   // 枠の中のどこをクリックしても、その枠を手前に出す
            guard let self, e.window === self.panel, let cv = self.panel.contentView,
                  var v = cv.hitTest(cv.superview?.convert(e.locationInWindow, from: nil) ?? e.locationInWindow) else { return e }
            while !(v is DragBox), let sv = v.superview { v = sv }
            if let box = v as? DragBox, let sv = box.superview, sv.subviews.last !== box { sv.addSubview(box, positioned: .above, relativeTo: nil) }
            return e
        }
        fitDoc()
        panel.center()
        if let f = defaults.array(forKey: "frame") as? [Double], f.count == 4 { panel.setFrame(NSRect(x: f[0], y: f[1], width: f[2], height: f[3]), display: false) }
        for name in [NSWindow.didMoveNotification, NSWindow.didResizeNotification] {
            NotificationCenter.default.addObserver(forName: name, object: panel, queue: .main) { [weak self] _ in
                guard let f = self?.panel.frame else { return }
                self?.defaults.set([f.origin.x, f.origin.y, f.width, f.height], forKey: "frame")
            }
        }
        panel.orderFrontRegardless()
        // OBS が前に出たら（OBS の窓をクリックしたら）、このパレットも OBS の上に出す。ほかのアプリが前のときは、その下に隠れる（いつも手前ではない）
        // OBS が終わったら（閉じた・落ちた）、このパレットも終わる。OBS がない間に残っていても使えないため（2026-11-05）。
        // 次は start_obs.command が OBS と一緒に起動する
        NSWorkspace.shared.notificationCenter.addObserver(forName: NSWorkspace.didTerminateApplicationNotification, object: nil, queue: .main) { n in
            guard (n.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication)?.bundleIdentifier == "com.obsproject.obs-studio" else { return }
            log("OBS が終わったので、パレットも終わる")
            RunLoop.main.perform(inModes: [.common]) { NSApp.terminate(nil) }   // 知らせの中で直接呼ばない（終わる前の後始末の待ちが回らず固まるため）
        }
        NSWorkspace.shared.notificationCenter.addObserver(forName: NSWorkspace.didActivateApplicationNotification, object: nil, queue: .main) { [weak self] n in
            guard (n.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication)?.bundleIdentifier == "com.obsproject.obs-studio" else { return }
            // × で閉じて隠れていても、OBS を前に出したら戻ってくる
            // OBS の窓は知らせのあとで前に出てくるので、少しずつ遅らせて何回か前に出す
            for d in [0.05, 0.3, 0.8] { DispatchQueue.main.asyncAfter(deadline: .now() + d) { self?.panel.orderFrontRegardless() } }
        }
        obs.onState = { [weak self] s in self?.echoNote.stringValue = s; if !s.isEmpty { self?.echoOn = nil } }
        obs.onEvent = { [weak self] e in self?.onEvent(e) }
        obs.onScene = { [weak self] n in self?.programScene = n; self?.sceneChanged(n); self?.applyMicToOBS() }
        obs.connect()
        NotificationCenter.default.addObserver(forName: AVCaptureDevice.wasConnectedNotification, object: nil, queue: .main) { [weak self] _ in self?.reloadCameras() }
        NotificationCenter.default.addObserver(forName: AVCaptureDevice.wasDisconnectedNotification, object: nil, queue: .main) { [weak self] _ in self?.reloadCameras() }
        Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] _ in self?.refreshEcho(); self?.checkTrack(); self?.refreshMic(); self?.refreshOutMonitor(); self?.recordWatched(); self?.showQuota() }
        Timer.scheduledTimer(withTimeInterval: 0.1, repeats: true) { [weak self] _ in self?.refreshTest() }
        Timer.scheduledTimer(withTimeInterval: 2, repeats: true) { [weak self] _ in self?.sendLive() }
    }
    // × で閉じても隠れるだけで、アプリは終わらない（OBS を前に出すとまた出る）。前は閉じるとアプリごと終わり、OBS をクリックしても戻らなかった（2026-11-05）
    func applicationShouldTerminateAfterLastWindowClosed(_ s: NSApplication) -> Bool { false }
    func fitDoc() {
        let w = max(PALETTE_SIZE.width, (paletteRoot.subviews.map(\.frame.maxX).max() ?? 0) + 10)
        let below = max(0, 10 - (paletteRoot.subviews.map(\.frame.minY).min() ?? 10))
        let size = NSSize(width: w, height: PALETTE_SIZE.height + below)
        guard size != paletteRoot.frame.size || paletteRoot.bounds.minY != -below else { return }
        paletteRoot.setFrameSize(size); paletteRoot.setBoundsOrigin(NSPoint(x: 0, y: -below)); paletteDoc.setFrameSize(size)
    }
    func label(_ v: NSView, _ text: String, _ frame: NSRect, size: CGFloat = 12) -> NSTextField {
        let l = NSTextField(wrappingLabelWithString: text); l.frame = frame; l.font = .systemFont(ofSize: size); v.addSubview(l); return l
    }

    // ==== カメラ モーションキャプチャ ====
    func buildCamera(_ v: NSView) {
        _ = label(v, "部長の顔を追うカメラ", NSRect(x: 10, y: 162, width: 250, height: 16), size: 11)
        camPopup = NSPopUpButton(frame: NSRect(x: 8, y: 132, width: 254, height: 26), pullsDown: false)
        camPopup.target = self; camPopup.action = #selector(camChosen)
        v.addSubview(camPopup)
        let reset = NSButton(title: "リセット（正面を測り直す）", target: self, action: #selector(camReset))
        reset.bezelStyle = .rounded; reset.frame = NSRect(x: 8, y: 98, width: 254, height: 28)
        reset.toolTip = "首が傾いたままになるなど、動きがおかしいときに押す。押したら約 2 秒、カメラに向かってまっすぐ正面を向く"
        v.addSubview(reset)
        camStatus = label(v, "", NSRect(x: 10, y: 8, width: 250, height: 84), size: 11)
        camStatus.textColor = .secondaryLabelColor
        reloadCameras()
    }
    func reloadCameras() {
        var types: [AVCaptureDevice.DeviceType] = [.builtInWideAngleCamera]
        if #available(macOS 14.0, *) { types += [.external, .continuityCamera] } else { types.append(.externalUnknown) }
        cams = AVCaptureDevice.DiscoverySession(deviceTypes: types, mediaType: .video, position: .unspecified).devices.map(\.localizedName)
        let chosen = (try? String(contentsOf: CAMERA_FILE, encoding: .utf8))?.trimmingCharacters(in: .whitespacesAndNewlines) ?? "eMeet"
        camPopup.removeAllItems(); camPopup.addItems(withTitles: cams)
        if let i = cams.firstIndex(where: { $0.localizedCaseInsensitiveContains(chosen) || chosen.localizedCaseInsensitiveContains($0) }) { camPopup.selectItem(at: i) }
        else if !chosen.isEmpty { camPopup.addItem(withTitle: chosen + "（つながっていません）"); camPopup.selectItem(at: camPopup.numberOfItems - 1) }
    }
    @objc func camChosen() {
        guard camPopup.indexOfSelectedItem < cams.count else { return }
        let name = cams[camPopup.indexOfSelectedItem]
        try? name.write(to: CAMERA_FILE, atomically: true, encoding: .utf8)
        obs.broadcast(["to": "bucho", "cmd": "camera", "name": name])
        camStatus.stringValue = "「\(name)」に切り替えています…"
        log("カメラ: \(name)")
    }
    @objc func camReset() {
        obs.broadcast(["to": "bucho", "cmd": "reset"])
        camStatus.stringValue = "リセットしました。約 2 秒、カメラに向かってまっすぐ正面を向いてください"
        resetShownAt = Date(); log("カメラ: リセット")
    }
    var resetShownAt = Date.distantPast
    func onEvent(_ e: [String: Any]) {
        // テスト録音・再生は、OBS 経由の合図 {to: "general_palette", cmd: "test", op: "rec" | "stop" | "play"} でも押せる
        if e["to"] as? String == "general_palette", e["cmd"] as? String == "test", let op = e["op"] as? String {
            switch op { case "rec": testRecPressed(); case "stop": testStopPressed(); case "play": testPlayPressed(); default: break }
            return
        }
        guard e["from"] as? String == "bucho_track" else { return }
        lastTrack = Date()
        if Date().timeIntervalSince(resetShownAt) < 3 { return }   // リセットの案内をしばらく見せる
        let cam = e["cam"] as? String ?? "", err = e["error"] as? String ?? "", faces = e["faces"] as? Int ?? 0
        camStatus.stringValue = err.isEmpty ? "使っているカメラ: \(cam.isEmpty ? "（開いていません）" : cam)\n顔を捉えた回数: \(faces)" : "エラー: \(err)"
    }
    func checkTrack() {
        if Date().timeIntervalSince(lastTrack) > 5 { camStatus.stringValue = "部長が表示されていません（表示されているシーンの部長だけが顔を追います）" }
    }

    // ==== 離席中・Now Loading では Yeti を消音 ====
    // Yeti の声は OBS の「マイク」と「モニタリングミックス」（歌っちゃ王パレットが配信へ渡す声と伴奏）の 2 つから配信に入る。
    // この 2 つのシーンに入ったら両方を消音し、ほかのシーンに入ったら必ず消音を外す。OBS の消音なので、イヤホンのモニタリングは変わらない。
    // 前は「入る前の消音の状態」を覚えて戻していたが、離席中のまま OBS が落ちて消音のまま起動したとき、消音を「元の状態」として覚え込み、
    // 歌っちゃ王の部屋に戻っても声が配信に乗らなかった（2026-11-05）。なので覚えずに、シーンだけで決める
    let AFK_SCENES: Set<String> = ["シーン_離席中", "シーン_Now_Loading", "ルーム_メンテナンス中"]   // 2026-11-06 にメンテナンス中を足した
    let AFK_INPUTS = ["マイク", "モニタリングミックス"]
    func sceneChanged(_ name: String) {
        defaults.removeObject(forKey: "afkMuteSaved")   // 前の作りで覚えた状態は使わない
        // モニタリングミキサーがない部屋では、OBS の「マイク」をそのまま耳に届ける（OBS のモニター。ミキサーも、フィルタも、響きも通さない。2026-11-06）。
        // ほかの部屋（ミキサーがある歌っちゃ王・JOYSOUND の部屋など）では、モニターしない（ミキサーが耳に届けるので、二重になる）
        let mon = MIC_MONITOR_SCENES.contains(name) ? "OBS_MONITORING_TYPE_MONITOR_AND_OUTPUT" : "OBS_MONITORING_TYPE_NONE"
        obs.request("GetInputAudioMonitorType", ["inputName": MIC]) { [weak self] r in
            guard let self, let cur = (r["responseData"] as? [String: Any])?["monitorType"] as? String, cur != mon else { return }
            self.obs.request("SetInputAudioMonitorType", ["inputName": MIC, "monitorType": mon])
            log("シーン「\(name)」: マイクのモニターを\(mon.hasSuffix("NONE") ? "切った" : "入れた（そのまま耳へ）")")
        }
        let afk = AFK_SCENES.contains(name)
        for input in AFK_INPUTS {
            obs.request("GetInputMute", ["inputName": input]) { [weak self] r in
                guard let self, let m = (r["responseData"] as? [String: Any])?["inputMuted"] as? Bool, m != afk else { return }
                self.obs.request("SetInputMute", ["inputName": input, "inputMuted": afk])
                log("シーン「\(name)」: \(input) を\(afk ? "消音" : "消音を外した")")
            }
        }
    }

    // ==== ボイトレで見た動画 ====
    var programScene = "", lastWatchedID = ""
    var watchedText: NSTextView!, watchedNote: NSTextField!, ytButtons: [NSButton] = []
    func buildWatched(_ v: NSView) {
        let sc = NSScrollView(frame: NSRect(x: 10, y: 40, width: 330, height: 142))
        sc.hasVerticalScroller = true; sc.borderType = .bezelBorder; sc.autoresizingMask = [.width]
        watchedText = NSTextView(frame: sc.bounds); watchedText.isEditable = false; watchedText.isSelectable = true
        watchedText.font = .systemFont(ofSize: 12); watchedText.textContainerInset = NSSize(width: 4, height: 4)
        watchedText.autoresizingMask = [.width]; sc.documentView = watchedText
        v.addSubview(sc)
        let b = NSButton(title: "一覧を空にする", target: self, action: #selector(watchedClear)); b.bezelStyle = .rounded
        b.frame = NSRect(x: 10, y: 6, width: 130, height: 28); v.addSubview(b)
        showWatched()
    }
    // ==== YouTube Data API ====
    // いま配信中の動画の概要欄に「ボイトレで見た動画」を書き込む・サムネを差し替える・最初の接続（OAuth の許可）。今日の残りユニットを出す
    // 残りは YouTube に問い合わせられないので、youtube_live.py が使った分（~/.config/gridvtuber-youtube/usage.json）を上限 10,000 から引く
    var quotaLabel: NSTextField!, quotaSub: NSTextField!
    let USAGE_FILE = NSHomeDirectory() + "/.config/gridvtuber-youtube/usage.json"
    func buildYouTube(_ v: NSView) {
        watchedNote = label(v, "", NSRect(x: 10, y: 150, width: 280, height: 34), size: 11); watchedNote.textColor = .secondaryLabelColor
        watchedNote.maximumNumberOfLines = 2; watchedNote.lineBreakMode = .byTruncatingTail
        quotaLabel = label(v, "", NSRect(x: 10, y: 116, width: 280, height: 30), size: 20); quotaLabel.font = .boldSystemFont(ofSize: 20)
        quotaSub = label(v, "", NSRect(x: 10, y: 94, width: 280, height: 20), size: 10); quotaSub.textColor = .secondaryLabelColor
        for (t, sel, f) in [("概要欄に書き込む", #selector(ytDescribe), NSRect(x: 10, y: 52, width: 140, height: 28)),
                            ("サムネを変更…", #selector(ytThumb), NSRect(x: 155, y: 52, width: 135, height: 28)),
                            ("YouTube に接続", #selector(ytAuth), NSRect(x: 10, y: 14, width: 140, height: 28))] {
            let b = NSButton(title: t, target: self, action: sel); b.bezelStyle = .rounded; b.frame = f
            v.addSubview(b); ytButtons.append(b)
        }
        showQuota()
        if FileManager.default.fileExists(atPath: NSHomeDirectory() + "/.config/gridvtuber-youtube/token.json") { ytRun(["status"]) }
        else { watchedNote.stringValue = "未接続です（「YouTube に接続」で、配信しているチャンネルのアカウントで許可する）" }
    }
    // 太平洋時間の日付（YouTube の割り当てが戻る区切り。夏時間は 3 月第 2 日曜〜11 月第 1 日曜）
    func pacificDay() -> String {
        let f = DateFormatter(); f.dateFormat = "yyyy-MM-dd"; f.timeZone = TimeZone(identifier: "America/Los_Angeles")
        return f.string(from: Date())
    }
    func showQuota() {
        var used = 0
        if let d = try? Data(contentsOf: URL(fileURLWithPath: USAGE_FILE)), let j = try? JSONSerialization.jsonObject(with: d) as? [String: Any],
           j["day"] as? String == pacificDay() { used = j["used"] as? Int ?? 0 }
        let left = max(0, 10000 - used)
        let nf = NumberFormatter(); nf.numberStyle = .decimal
        quotaLabel.stringValue = "今日の残り \(nf.string(from: NSNumber(value: left)) ?? "\(left)")"
        quotaLabel.textColor = left < 500 ? .systemRed : .labelColor
        // 日本時間で何時に戻るか（太平洋時間の 0 時）
        var cal = Calendar(identifier: .gregorian); cal.timeZone = TimeZone(identifier: "America/Los_Angeles")!
        let next = cal.nextDate(after: Date(), matching: DateComponents(hour: 0, minute: 0), matchingPolicy: .nextTime) ?? Date()
        let jf = DateFormatter(); jf.dateFormat = "H 時"; jf.timeZone = TimeZone(identifier: "Asia/Tokyo")
        quotaSub.stringValue = "使った \(used) / 10,000 ユニット・書き換え 1 回 50（あと約 \(left / 50) 回）・日本時間 \(jf.string(from: next))に戻る"
    }
    func loadWatched() -> [[String: Any]] {
        guard let d = try? Data(contentsOf: WATCHED_FILE), let j = try? JSONSerialization.jsonObject(with: d) as? [String: Any] else { return [] }
        return j["entries"] as? [[String: Any]] ?? []
    }
    func saveWatched(_ e: [[String: Any]]) {
        try? FileManager.default.createDirectory(at: WATCHED_FILE.deletingLastPathComponent(), withIntermediateDirectories: true)
        if let d = try? JSONSerialization.data(withJSONObject: ["entries": e], options: [.prettyPrinted]) { try? d.write(to: WATCHED_FILE, options: .atomic) }
    }
    func showWatched() {
        let e = loadWatched()
        watchedText.string = e.isEmpty ? "（まだありません。ボイトレ部屋で ShuffleTube を映すと、ここに足されます）" : e.map {
            "\($0["at"] as? String ?? "")  \($0["title"] as? String ?? "")（\($0["author"] as? String ?? "")）\n    \($0["url"] as? String ?? "")"
        }.joined(separator: "\n")
        watchedText.scrollToEndOfDocument(nil)
    }
    // ボイトレ部屋を配信に出していて、ShuffleTube を映しているときだけ記録する（ボイトレ部屋パレットの「ShuffleTube を表示」が OFF なら記録しない）
    func recordWatched() {
        guard programScene == VOITORE_SCENE,
              (UserDefaults(suiteName: "jp.gridjapan.voitore_palette")?.object(forKey: "recShowST") as? Bool) != false,
              NSWorkspace.shared.runningApplications.contains(where: { $0.localizedName == "ShuffleTube" }),
              let d = try? Data(contentsOf: ST_HISTORY), let j = try? JSONSerialization.jsonObject(with: d) as? [String: Any],
              let top = (j["entries"] as? [[String: Any]])?.first, let vid = top["videoId"] as? String, vid != lastWatchedID else { return }
        lastWatchedID = vid
        var e = loadWatched()
        guard !e.contains(where: { $0["videoId"] as? String == vid }) else { return }
        let f = DateFormatter(); f.dateFormat = "MM/dd HH:mm"
        e.append(["videoId": vid, "title": top["title"] as? String ?? "", "author": top["author"] as? String ?? "",
                  "url": "https://youtu.be/\(vid)", "at": f.string(from: Date())])
        saveWatched(e); showWatched()
        log("ボイトレで見た動画: \(top["title"] as? String ?? vid)")
    }
    // youtube_live.py を裏で動かし、1 行の JSON の結果を出す
    func ytRun(_ args: [String], _ done: (() -> Void)? = nil) {
        ytButtons.forEach { $0.isEnabled = false }
        watchedNote.stringValue = "YouTube とやりとりしています…"
        DispatchQueue.global().async {
            let p = Process(); p.executableURL = URL(fileURLWithPath: "/usr/bin/python3"); p.arguments = [YT_TOOL] + args
            let pipe = Pipe(); p.standardOutput = pipe; p.standardError = Pipe()
            var msg = "道具を動かせませんでした"
            if (try? p.run()) != nil {
                let data = pipe.fileHandleForReading.readDataToEndOfFile(); p.waitUntilExit()
                let line = String(data: data, encoding: .utf8)?.split(separator: "\n").last.map(String.init) ?? ""
                if let j = try? JSONSerialization.jsonObject(with: Data(line.utf8)) as? [String: Any] {
                    if let err = j["error"] as? String { msg = "⚠️ " + err }
                    else if let m = j["message"] as? String { msg = m }
                    else if args.first == "status" {
                        msg = "接続中: \(j["channel"] as? String ?? "")　" + ((j["live"] as? Bool) == true ? "配信中「\(j["title"] as? String ?? "")」" : "いまは配信していません")
                    }
                } else { msg = "⚠️ 結果を読めませんでした" }
            }
            DispatchQueue.main.async { [weak self] in
                self?.watchedNote.stringValue = msg; self?.ytButtons.forEach { $0.isEnabled = true }; self?.showQuota()
                log("YouTube \(args.first ?? ""): \(msg)"); done?()
            }
        }
    }
    func confirm(_ text: String, _ ok: String) -> Bool {
        NSApp.activate(ignoringOtherApps: true)
        let a = NSAlert(); a.messageText = text; a.addButton(withTitle: ok); a.addButton(withTitle: "やめる")
        return a.runModal() == .alertFirstButtonReturn
    }
    @objc func ytDescribe() {
        let n = loadWatched().count
        guard n > 0 else { watchedNote.stringValue = "⚠️ まだ記録された動画がありません"; return }
        guard confirm("いま配信中の動画の概要欄に、見た動画 \(n) 本を書き込みます（自分で書いた部分は残し、「ボイトレ部屋で見た動画」の部分だけを書き換えます）", "書き込む") else { return }
        ytRun(["describe"])
    }
    @objc func ytThumb() {
        NSApp.activate(ignoringOtherApps: true)
        let op = NSOpenPanel(); op.allowedContentTypes = [.png, .jpeg, .image]; op.message = "配信中の動画のサムネにする画像を選んでください（16:9、1280x720 以上がよい）"
        guard op.runModal() == .OK, let url = op.url else { return }
        guard confirm("いま配信中の動画のサムネを「\(url.lastPathComponent)」に差し替えます", "差し替える") else { return }
        ytRun(["thumb", url.path])
    }
    @objc func ytAuth() { ytRun(["auth"]) { [weak self] in self?.ytRun(["status"]) } }
    @objc func watchedClear() {
        guard confirm("見た動画の一覧を空にします（概要欄はそのまま）", "空にする") else { return }
        saveWatched([]); lastWatchedID = ""; showWatched()
    }

    // ==== 配信 ====
    // 「配信中」は手で切り替えるだけ（OBS の配信の状態では変わらない）。ON の間は歌っちゃ王パレットのキーを原曲に固定する
    var liveButton: NSButton!, liveNote: NSTextField!
    var live = false
    func buildLive(_ v: NSView) {
        liveButton = NSButton(title: "", target: self, action: #selector(toggleLive))
        liveButton.frame = NSRect(x: 10, y: 96, width: 150, height: 76)
        liveButton.bezelStyle = .regularSquare; liveButton.isBordered = false; liveButton.wantsLayer = true; liveButton.layer?.cornerRadius = 10
        v.addSubview(liveButton)
        liveNote = label(v, "", NSRect(x: 10, y: 6, width: 150, height: 84), size: 10)
        liveNote.textColor = .secondaryLabelColor
        redrawLive()   // 起動したときは必ず「配信していない」（手の切り替えは覚えない）
    }
    func sendLive() { obs.broadcast(["from": "general_palette", "live": live]) }
    @objc func toggleLive() {
        live.toggle()
        redrawLive(); sendLive()
    }
    func redrawLive() {
        liveButton.attributedTitle = NSAttributedString(string: live ? "配信中" : "配信していない",
            attributes: [.foregroundColor: NSColor.white, .font: NSFont.boldSystemFont(ofSize: live ? 26 : 17)])
        liveButton.layer?.backgroundColor = (live ? NSColor.systemRed : NSColor.darkGray).cgColor
        liveNote.stringValue = !live ? "" : "配信中は、歌っちゃ王のキーを原曲から変えられません"
    }

    // ==== OBS出力モニタ ====
    // CalDigit（OBS が配信に出す音を鳴らす機器）の音量。機器の側でかかる音量なので、配信の音は変わらない。ダブルクリックでミュート（音量 0。戻すと前の音量）
    var outKnob: Knob!, outTouch = Date.distantPast, outBeforeMute: Float = 0.4
    func buildOutMonitor(_ v: NSView) {
        outKnob = Knob(frame: NSRect(x: 25, y: 46, width: 150, height: 140))
        outKnob.onChange = { [weak self] val in
            guard let self, let d = TestLoop.caldigit() else { return }
            self.outTouch = Date(); self.outKnob.muted = false; CalVol.setVolume(d, val)
        }
        outKnob.onDoubleClick = { [weak self] in self?.outToggleMute() }
        outKnob.scrollTurns = false   // 汎用パレットは窓をスクロールして使うので、つまみの上でスクロールしても音量を変えない（2026-11-05、スクロールで CalDigit が 0% になった）
        v.addSubview(outKnob)
        refreshOutMonitor()
    }
    func refreshOutMonitor() {
        guard let d = TestLoop.caldigit(), let v = CalVol.volume(d) else { outKnob.enabled = false; return }
        outKnob.enabled = true
        guard Date().timeIntervalSince(outTouch) > 1 else { return }   // 回している間は、読み直した値で動かさない
        if outKnob.muted && v > 0.001 { outKnob.muted = false }
        if !outKnob.muted { outKnob.value = v }
    }
    func outToggleMute() {
        guard let d = TestLoop.caldigit() else { return }
        if outKnob.muted { outKnob.muted = false; outKnob.value = outBeforeMute; CalVol.setVolume(d, outBeforeMute) }
        else { outBeforeMute = max(outKnob.value, 0.05); outKnob.muted = true; CalVol.setVolume(d, 0) }
        outTouch = Date()
    }

    // ==== テスト録音・再生 ====
    // ● 録音 で OBS が配信に出す音（CalDigit に出ている音）を録り、■ 停止 で止める。▶ 再生 で CalDigit からくり返し鳴らし、■ 停止 で OBS の音へ戻す（入れ替えはフェード）
    let testLoop = TestLoop()
    var testRec: NSButton!, testStop: NSButton!, testPlay: NSButton!, testStatus: NSTextField!, testError = ""
    func buildTest(_ v: NSView) {
        func colored(_ title: String, _ action: Selector, _ frame: NSRect, _ c: NSColor) -> NSButton {
            let b = NSButton(title: title, target: self, action: action); b.frame = frame
            b.isBordered = false; b.wantsLayer = true; b.layer?.cornerRadius = 8; b.layer?.backgroundColor = c.cgColor
            b.attributedTitle = NSAttributedString(string: title, attributes: [.foregroundColor: NSColor.white, .font: NSFont.boldSystemFont(ofSize: 14)])
            v.addSubview(b); return b
        }
        testRec = colored("● 録音", #selector(testRecPressed), NSRect(x: 10, y: 132, width: 66, height: 40), .systemRed)
        testStop = colored("■ 停止", #selector(testStopPressed), NSRect(x: 82, y: 132, width: 66, height: 40), .darkGray)
        testPlay = colored("▶ 再生", #selector(testPlayPressed), NSRect(x: 154, y: 132, width: 66, height: 40), .systemGreen)
        testStatus = label(v, "", NSRect(x: 10, y: 66, width: 210, height: 60), size: 12)
        redrawTest()
    }
    @objc func testRecPressed() { testError = testLoop.startRecording() ?? ""; redrawTest() }
    @objc func testStopPressed() {
        switch testLoop.mode {
        case .recording: testLoop.stopRecording()
        case .playing: testLoop.stopPlaying()
        case .idle: break
        }
        redrawTest()
    }
    @objc func testPlayPressed() { testError = testLoop.startPlaying() ?? ""; redrawTest() }
    func refreshTest() {
        if testLoop.mode == .recording && testLoop.seconds >= TestLoop.MAX_SEC - 0.1 { testLoop.stopRecording() }   // 最長まで録ったら止める
        _ = testLoop.finishIfFaded()
        redrawTest()
    }
    func redrawTest() {
        let m = testLoop.mode, has = testLoop.count > 0
        func enable(_ b: NSButton, _ on: Bool) { b.isEnabled = on; b.alphaValue = on ? 1 : 0.35 }
        enable(testRec, m == .idle); enable(testPlay, m == .idle && has); enable(testStop, m != .idle && !testLoop.stopping)
        testStatus.textColor = testError.isEmpty ? .labelColor : .systemRed
        let text: String = switch m {
        case .recording: String(format: "● 録音中 %.1f 秒", testLoop.seconds)
        case .playing: testLoop.stopping ? "OBS の音に戻しています…" : String(format: "▶ CalDigit で再生中（くり返し）\n%.1f / %.1f 秒", testLoop.playSeconds, testLoop.seconds)
        case .idle: has ? String(format: "録った音 %.1f 秒。▶ 再生 で鳴らせます", testLoop.seconds) : "まだ録っていません"
        }
        testStatus.stringValue = testError.isEmpty ? text : testError
    }

    // ==== マイク ====
    var yetiBar: NSLevelIndicator!, yetiLabel: NSTextField!, micSlider: NSSlider!, micLabel: NSTextField!, micSelect: NSSegmentedControl!
    var micMeter: NSLevelIndicator!, micPeak = 0.0   // OBS の「マイク」に入っている音（フェーダーの後の値。-60〜0 dB を 0〜100 に）
    var micSeen: [String: AudioObjectID] = [:]       // マイクごとに、最後に見た機器（差し直すと番号が変わるので、変わったら差し直したとみなす）
    var micKey: String { (try? String(contentsOf: MIC_FILE, encoding: .utf8))?.trimmingCharacters(in: .whitespacesAndNewlines) == "hori" ? "hori" : "yeti" }
    var micTitle: String { micKey == "hori" ? "HORI" : "Yeti" }
    var lastMicSlide = Date.distantPast
    func buildMic(_ v: NSView) {
        // 声を拾うマイク: Yeti ｜ HORI
        micSelect = NSSegmentedControl(labels: MIC_CHOICES.map(\.title), trackingMode: .selectOne, target: self, action: #selector(micChosen))
        micSelect.frame = NSRect(x: 10, y: 160, width: 160, height: 22); micSelect.controlSize = .small
        micSelect.selectedSegment = MIC_CHOICES.firstIndex { $0.key == micKey } ?? 0
        micSelect.toolTip = "声を拾うマイク。OBS の「マイク」「マイク エコー1〜3」と、歌っちゃ王のモニタリングミキサーの声が切り替わる（Yeti は挿したままにする）"
        v.addSubview(micSelect)
        yetiBar = NSLevelIndicator(frame: NSRect(x: 10, y: 142, width: 160, height: 14))
        yetiBar.levelIndicatorStyle = .continuousCapacity; yetiBar.maxValue = 100; yetiBar.isEnabled = false
        v.addSubview(yetiBar)
        yetiLabel = NSTextField(labelWithString: "―"); yetiLabel.frame = NSRect(x: 10, y: 122, width: 160, height: 16)
        yetiLabel.font = .monospacedDigitSystemFont(ofSize: 12, weight: .medium); yetiLabel.toolTip = "選んでいるマイク本体の入力音量（macOS のサウンド設定の「入力音量」と同じもの）。ここからは変えない"
        v.addSubview(yetiLabel)
        // ダブルクリックで macOS のサウンド設定の「入力」を開く（音量はそこで本人が変える）
        let dbl = DoubleClickArea(frame: NSRect(x: 6, y: 118, width: 168, height: 40))
        dbl.toolTip = "ダブルクリックで macOS のサウンド設定（入力）を開く"
        dbl.action = { NSWorkspace.shared.open(URL(string: "x-apple.systempreferences:com.apple.Sound-Settings.extension?input")!) }
        v.addSubview(dbl)
        _ = label(v, "OBS に入るマイクの音量", NSRect(x: 10, y: 98, width: 160, height: 16), size: 11)
        // マイクの音のメーター: OBS の「マイク」に入っている音（スライダーの後。配信に乗る声の大きさ）。-12 dB から黄、-3 dB から赤
        micMeter = NSLevelIndicator(frame: NSRect(x: 10, y: 84, width: 160, height: 12))
        micMeter.levelIndicatorStyle = .continuousCapacity; micMeter.maxValue = 100; micMeter.warningValue = 80; micMeter.criticalValue = 95
        micMeter.isEnabled = false; micMeter.toolTip = "OBS の「マイク」に入っている音の大きさ（配信に乗る声）"
        v.addSubview(micMeter)
        obs.onMeters = { [weak self] inputs in
            guard let self, let m = inputs.first(where: { $0["inputName"] as? String == MIC }) else { return }
            let peak = (m["inputLevelsMul"] as? [[Double]] ?? []).map { $0.count > 1 ? $0[1] : 0 }.max() ?? 0
            let db = peak > 0 ? 20 * log10(peak) : -100
            self.micPeak = max(min(100, max(0, (db + 60) / 60 * 100)), self.micPeak - 4)   // 上がるのはすぐ、下がるのはゆっくり
            self.micMeter.doubleValue = self.micPeak
        }
        micSlider = NSSlider(value: 0, minValue: MIC_MIN, maxValue: MIC_MAX, target: self, action: #selector(micSlid))
        micSlider.frame = NSRect(x: 10, y: 58, width: 160, height: 24); micSlider.isContinuous = true
        micSlider.toolTip = "OBS に入るマイクの音量（OBS の入力「マイク」の音量＝配信に乗る声の大きさ。マイク本体の音とイヤホンのモニタリングは変わらない）"
        v.addSubview(micSlider)
        micLabel = NSTextField(labelWithString: "―"); micLabel.frame = NSRect(x: 10, y: 38, width: 100, height: 16)
        micLabel.font = .monospacedDigitSystemFont(ofSize: 12, weight: .medium); v.addSubview(micLabel)
        let reset = NSButton(title: "0 dB", target: self, action: #selector(micReset)); reset.bezelStyle = .rounded; reset.controlSize = .small
        reset.frame = NSRect(x: 110, y: 34, width: 60, height: 22); reset.toolTip = "OBS に入るマイクの音量を 0 dB に戻す"
        v.addSubview(reset)
    }
    func refreshMic() {
        // mic_select.txt がほかから書き換えられたら（歌っちゃ王パレットや AI から）、表示と OBS をそれに合わせる
        let idx = MIC_CHOICES.firstIndex { $0.key == micKey } ?? 0
        if micSelect.selectedSegment != idx { micSelect.selectedSegment = idx; applyMicToOBS(); log("マイク: ファイルが \(micTitle) になったので合わせた") }
        followReplug()
        if let d = Yeti.mic(micKey) {
            if let vol = Yeti.volume(d) { yetiBar.doubleValue = Double(vol) * 100; yetiLabel.stringValue = String(format: "%@ 本体 %.0f%%", micTitle, vol * 100) }
            else { yetiBar.doubleValue = 0; yetiLabel.stringValue = "\(micTitle) 本体の音量は変えられない機器" }
        } else { yetiBar.doubleValue = 0; yetiLabel.stringValue = "\(micTitle) が見つかりません" }
        guard Date().timeIntervalSince(lastMicSlide) > 1.5 else { return }
        obs.request("GetInputVolume", ["inputName": MIC]) { [weak self] d in
            guard let self, Date().timeIntervalSince(self.lastMicSlide) > 1.5,
                  let db = (d["responseData"] as? [String: Any])?["inputVolumeDb"] as? Double else { return }
            self.micSlider.doubleValue = min(MIC_MAX, max(MIC_MIN, db)); self.showMic(db)
        }
    }
    // このマイク音量は、声の入口の大きさ。OBS の「マイク」のフェーダーだけでなく、歌っちゃ王パレットと JOYSOUND パレットの
    // モニタリングミキサーも、マイクの機器から入った声にいちばん先にかける（ファイル ../mic_gain_db.txt を読む。2026-11-06）。
    // ミキサーのあとの調整（マイク音量・響き）と、OBS・YouTube には、この大きさのあとの声が行く
    var lastGainDb: Double?
    func writeMicGain(_ db: Double) {
        let db = (db * 10).rounded() / 10   // 0.1 dB 刻み（浮動小数の端数を書かない）
        guard db != lastGainDb else { return }
        lastGainDb = db
        try? String(db).write(to: OBSDIR_FILE_GAIN, atomically: true, encoding: .utf8)
    }
    func showMic(_ db: Double) { writeMicGain(db); micLabel.stringValue = db <= -99 ? "−∞ dB" : String(format: "%+.1f dB", db) }
    @objc func micSlid() {
        lastMicSlide = Date()
        let db = (micSlider.doubleValue * 2).rounded() / 2   // 0.5 dB 刻み
        obs.request("SetInputVolume", ["inputName": MIC, "inputVolumeDb": db]); showMic(db)
    }
    @objc func micReset() { micSlider.doubleValue = 0; micSlid() }
    // マイクを切り替える: ファイルに覚え、OBS の「マイク」「マイク エコー1〜3」の機器を替え、歌っちゃ王パレットに知らせる
    @objc func micChosen() {
        let key = MIC_CHOICES[max(0, micSelect.selectedSegment)].key
        try? key.write(to: MIC_FILE, atomically: true, encoding: .utf8)
        applyMicToOBS()
        obs.broadcast(["from": "general_palette", "mic": key])
        log("マイク: \(micTitle) にした")
        refreshMic()
    }
    // 差し直しへの追従（2026-11-05）。USB マイクは抜き差しすると、機器の番号が変わり、本体の入力音量が初期値（HORI は 50%）に戻ることがある。
    // マイクごとに入力音量を覚えておき（defaults の micVol.<yeti|hori>。macOS のサウンド設定で変えたらその値を覚える）、
    // 現れたら（起動したときも）覚えた音量に戻す。選んでいるマイクが現れたら、OBS の「マイク」「マイク エコー1〜3」をつなぎ直す
    func followReplug() {
        for (key, _) in MIC_CHOICES {
            guard let d = Yeti.mic(key) else { if micSeen[key] != nil { log("マイク: \(key) が抜かれた") }; micSeen[key] = nil; continue }
            let arrived = micSeen[key] != d, firstLook = !micSeenOnce.contains(key)   // firstLook: パレットを起動して初めて見た
            micSeen[key] = d; micSeenOnce.insert(key)
            let saved = defaults.object(forKey: "micVol.\(key)") as? Double
            if arrived {
                if let saved, let cur = Yeti.volume(d), abs(Double(cur) - saved) > 0.005 {
                    Yeti.setVolume(d, Float(saved)); log(String(format: "マイク: %@ の入力音量を %.0f%% に戻した（%.0f%% になっていた）", key, saved * 100, cur * 100))
                }
                if key == micKey && !firstLook { applyMicToOBS(force: true); log("マイク: \(key) が差し直されたので、OBS をつなぎ直した") }
            } else if let cur = Yeti.volume(d), saved == nil || abs(Double(cur) - saved!) > 0.005 {
                defaults.set(Double(cur), forKey: "micVol.\(key)")   // 本人が変えた音量を覚える
            }
        }
    }
    var micSeenOnce = Set<String>()
    // OBS の「マイク」「マイク エコー1〜3」を、選んでいるマイクにそろえる（違うときだけ替える。つながったときにも確かめる）。
    // force のときは同じ機器でも入れ直す（OBS が差し直した機器をつかみ直すように）
    func applyMicToOBS(force: Bool = false) {
        guard let d = Yeti.mic(micKey) else { yetiLabel.stringValue = "\(micTitle) が見つかりません"; return }
        let uid = Yeti.uid(d)
        for name in [MIC] + ECHOES {
            obs.request("GetInputSettings", ["inputName": name]) { [weak self] r in
                guard let self, let cur = ((r["responseData"] as? [String: Any])?["inputSettings"] as? [String: Any])?["device_id"] as? String, cur != uid || force else { return }
                self.obs.request("SetInputSettings", ["inputName": name, "inputSettings": ["device_id": uid], "overlay": true])
                log("OBS の「\(name)」を \(self.micTitle) にした")
            }
        }
    }

    // ==== ECHO ====
    func buildEcho(_ v: NSView) {
        echoButton = NSButton(title: "ECHO", target: self, action: #selector(toggleEcho))
        echoButton.frame = NSRect(x: 10, y: 96, width: 160, height: 76)
        echoButton.bezelStyle = .regularSquare; echoButton.isBordered = false; echoButton.wantsLayer = true; echoButton.layer?.cornerRadius = 10
        v.addSubview(echoButton)
        echoLabel = NSTextField(labelWithString: "エコー 0 dB"); echoLabel.frame = NSRect(x: 10, y: 70, width: 160, height: 18); echoLabel.alignment = .center
        echoLabel.font = .monospacedDigitSystemFont(ofSize: 13, weight: .medium); v.addSubview(echoLabel)
        echoSlider = NSSlider(value: 0, minValue: LEVEL_MIN, maxValue: LEVEL_MAX, target: self, action: #selector(slideEcho))
        echoSlider.frame = NSRect(x: 10, y: 46, width: 160, height: 24); echoSlider.isContinuous = true; v.addSubview(echoSlider)
        echoSlider.doubleValue = defaults.object(forKey: "echoLevel") as? Double ?? 0; showLevel()
        echoNote = label(v, "", NSRect(x: 10, y: 6, width: 160, height: 36), size: 11); echoNote.alignment = .center; echoNote.textColor = .secondaryLabelColor
        redrawEcho()
    }
    // OBS のエコー 1 の音量で ON/OFF を読む（-90dB より小さければ OFF）
    func refreshEcho() {
        obs.request("GetInputVolume", ["inputName": ECHOES[0]]) { [weak self] d in
            guard let self else { return }
            let ok = (d["requestStatus"] as? [String: Any])?["result"] as? Bool ?? false
            guard ok, let db = (d["responseData"] as? [String: Any])?["inputVolumeDb"] as? Double else { self.echoOn = nil; self.echoNote.stringValue = "エコー用の入力がありません"; return }
            self.echoNote.stringValue = ""
            self.echoOn = db > -90
            if db > -90, Date().timeIntervalSince(self.lastSlide) > 1.5 { self.echoSlider.doubleValue = min(LEVEL_MAX, max(LEVEL_MIN, db - BASE_DB[0])); self.showLevel() }
        }
    }
    func showLevel() { echoLabel.stringValue = String(format: "エコー %+d dB", Int(echoSlider.doubleValue.rounded())) }
    func applyEcho(_ on: Bool) {
        let off = echoSlider.doubleValue.rounded()
        for (name, base) in zip(ECHOES, BASE_DB) { obs.request("SetInputVolume", ["inputName": name, "inputVolumeDb": on ? base + off : OFF_DB]) }
    }
    @objc func slideEcho() {
        lastSlide = Date(); showLevel(); defaults.set(echoSlider.doubleValue.rounded(), forKey: "echoLevel")
        if echoOn == true { applyEcho(true) }
    }
    @objc func toggleEcho() {
        guard let on = echoOn else { return }
        applyEcho(!on); echoOn = !on
    }
    func redrawEcho() {
        let (title, color): (String, NSColor) = switch echoOn {
        case .some(true): ("ECHO ON", .systemRed)
        case .some(false): ("ECHO OFF", .darkGray)
        case .none: ("ECHO ―", .gray)
        }
        echoButton.attributedTitle = NSAttributedString(string: title, attributes: [.foregroundColor: NSColor.white, .font: NSFont.boldSystemFont(ofSize: 24)])
        echoButton.layer?.backgroundColor = color.cgColor
    }
}

let app = NSApplication.shared
let delegate = App()
app.delegate = delegate
app.setActivationPolicy(.accessory)   // Dock には出さない
app.run()
