// ==== 公開版について（gObsDevKitForVTuber。2026-11-30） ====
// GridJapan の環境（GRID-VTuber の OBS/utachaoh_palette/palette.swift）で動いているパレットの写し。中身は同じで、
// GridJapan の環境に合わせた値（OBS の場面・ソースの名前、WebSocket の接続先とパスワード、機器の名前、ファイルの置き場）だけを、
// パレットと同じフォルダの config.json で変えられるようにした（config.example.json を写して書き換える。ない項目は初期値）。
// 下の説明に出てくる「Yeti」「HORI」「CalDigit」「汎用パレット」は、GridJapan の環境の機器・アプリ。読み替えること。
// 歌っちゃ王パレット: ルーム_歌っちゃ王練習部屋 で歌うための道具を 1 つにまとめた小窓。OBS とは別の窓で、普通の窓の重なり（OBS を前に出したときは OBS の上に出る）。押しても他の窓のフォーカスを奪わない。
//   停止中BGM（茶）   : カラオケを止めている間（選曲画面）に小さく流す BGM（OBS のソース「BGM 歌っちゃ王」、../bgm_utachaoh/）の大きさのスライダー（そのソースのフェーダー）と、流れている曲名。
//                      「BGM 再生」（既定は ON。覚える）を外すと、選曲画面でも流さない。BGM のページへ {to: "utachaoh_bgm", cmd: "enable", on} を、問い合わせのたび（約 1 秒ごと）に送る
// 窓は OBS で ルーム_歌っちゃ王練習部屋 を表示している間だけ出し、ほかのシーンでは隠す（アプリは動いたまま。ただしミキサーはこの部屋の間だけ動かす。2026-11-06 に変えた。前は部屋の外でも声を耳に届けていた）。OBS の start_obs.command で一緒に起動する。
// 枠ごとにふちの色を変えている:
//   曲を選ぶ（桃）    : 歌っちゃ王の Vaundy の曲の一覧（../bg_utachaoh/songs.json）。クリックでテレビのカーソルが動き、ダブルクリックで流す
//   操作（橙）        : 再生・一時停止・停止、ガイドメロのあり・なし、この部屋を表示、動画の URL をコピー
//   再生位置（黄緑）  : 流している曲の再生位置のスライダー
//   モニタリングミキサー（青緑）: 伴奏＋声＋響き（カラオケエコーかリバーブ）を、選んだ機器（本体スピーカー・本体イヤホン・CalDigit）にすぐ出す。音量は「マイク音量」「カラオケ音量」（2026-11-05 に「モニタリング音声」「伴奏の大きさ」から改名。メーターも「マイク」「カラオケ」）。OBS の歌っちゃ王の部屋にも、カラオケ中だけ小さく出す（../bg_utachaoh/ の #mix）。声はいつも耳に届ける（声 ON/OFF のボタンは 2026-11-05 に廃止）。
//                       「モニタリングミキサーの調整で配信する」（旧名: 配信モード）が ON なら、配信用の音を「モニタリングミックス」として OBS に渡す（声と伴奏のバランスは耳と同じ）
//   カラオケモニタ出力（紫）: OBS のモニター音声の出力先と、その機器の音量（つまみ）
//   キー（黄）        : 伴奏の高さを半音ずつ -6〜+6 で変える（モニタリングミキサーの中で AUNewTimePitch を使う。配信モードのモニタリングと配信に効く）。曲を流し始めるたびに原曲キーに戻る
//   多重録音（赤）    : 録音は曲を再生している間だけ。トラックの操作は、止めていても「曲を選ぶ」で選んでいる曲についてできる。OBS の画面にも簡単な形で出す。Cubase のように 8 トラックのレーンを並べ、録った部分（クリップ）を曲の位置どおりに波形付きで描く。
//                       「● 録音」を押した位置から、もう一度押す（「■ 録音を止める」に変わる）までを、選んだトラックに新しいクリップとして録る（同じトラックに何回でも重ねて録れる）。
//                       曲を流すとクリップが同じ位置で鳴る（耳にも配信にも入る）。クリップを長押しすると試し聴き（鳴らし終えた部分が明るくなり、今の位置に黄色い縦線）。トラックごとに音量・ミュート・並べ替え（名前の札を上下にドラッグ）・空にする、クリップごとに音量・再生 ON/OFF・消す。
//                       時間の長さは選んでいる曲の長さ（少し長めに表示し、曲の終わりより後ろは濃い黒）。レーンと目盛りの上でホイールを回すと拡大（2 秒まで）・縮小（曲の全体まで）、拡大したらレーンの下の横スクロールバーで左右に動かす。枠は右の端で幅を変えられる。曲ごとに ~/Library/Application Support/utachaoh/tracks/<曲名>/ に保存する
// テレビとは obs-websocket の BroadcastCustomEvent でやりとりする（{to: "utachaoh", cmd} を送り、{from: "utachaoh_tv"} を受ける）。
// モニターの出力先は ../monitor_output/target.txt に書き、OBS の Lua スクリプト（monitor_device.lua）が反映する。
// もとは別々の小窓（utachaoh_remote・earmix・monitor_output）だった。macOS の録音・マイクの許可を引き継ぐため、識別名はモニタリングミキサーと同じ jp.gridjapan.earmix にしている。
//
// モニタリングミキサーのしくみ（遅れは数 ms〜十数 ms）:
//   1. 伴奏: OBS の「背景 歌っちゃ王練習部屋」の音だけを取り込む。OBS ではこのソースに Audio Monitor のフィルタ「モニタリングへ」を付けて音を Yeti Nano の出力
//      （何もつないでいないイヤホン端子）へ送り、それを「OBS から Yeti へ出る音」だけを拾うプロセスタップで取り込む（Yeti からは鳴らさない）。
//      JOYSOUND・ブラウザの YouTube などは入れない。Mac 全体の設定には触れない
//      声を拾うマイクは、汎用パレットで選ぶ Yeti か HORI（../mic_select.txt。2026-11-05）。HORI は入力しかないので、上の通り道と下の配信用の音の通り道には、
//      どちらのときも Yeti の出力を使う（HORI のときも Yeti は挿したままにする）
//   2. 声: 「マイクフィルタ」（既定は OFF）を入れると、声に響きをかける。種類はカラオケエコー（既定）・リバーブ（Freeverb）。量は dB、長さは秒で出す。歌っちゃ王の部屋の外では、選んだ種類はそのままで効かせない（2026-11-05）
//   3. 1 と 2 を混ぜて、聞く機器（Mac 本体スピーカー・Mac 本体イヤホン・CalDigit。枠の一番上のポップアップで選ぶ）へ出す。
//      本体スピーカーはオープンマイク（イヤホンなしでスピーカーで鳴らす）の実験用（2026-11-05）。ハウリングに気をつける。Yeti・イヤホン・伴奏のタップをまとめた集約機器（アプリの中だけで使う）を作り、32 サンプル（0.67ms）ずつ処理する（2026-11-04 に 64 から縮めた）
//   4. 配信用の音は耳の音とは別に混ぜ（声＝OBS の「マイク」のフェーダー、伴奏＝「背景 歌っちゃ王練習部屋」のフェーダー。リバーブとクリップは耳と同じ。試し聴きは耳だけ）、
//      集約機器の中の Yeti の出力（何もつないでいない端子）へ書く。それだけをプロセスタップで取り出し、入力機器「モニタリングミックス」として OBS に見せる。
//      タップは必ず「消音しない」で作る（消音で作ると、Yeti の出力だけに絞っても、このアプリの音がイヤホンから出なくなる）。
//      耳へ出す音は取らないので、モニタリングの音量は配信に効かない（2026-11-05 に分けた。それまでは耳の音をそのまま配信していた）。起動時に古いタップを掃除し、終了の合図を受けたら消す
//   5. 配信モードの間は OBS を切り替える（ミュートは使わず、トラック 1 のオン・オフで）: 「マイク」と「マイク エコー1〜3」は配信に乗せない（口パク用にメーターは残す）、
//      「背景 歌っちゃ王練習部屋」は配信に直接乗せず（トラック 1 を外し、モニターなし、同期オフセット 0、フィルタ「モニタリングへ」を有効）、「モニタリングミックス」を配信に乗せる（トラック 1）。
//      終了すると元に戻す。MacBook 本体イヤホンが挿されていないときは止め、配信モードも切る（スピーカーから鳴らすとハウリングするため）
import Accelerate
import AppKit
import AudioToolbox
import CoreAudio
import CryptoKit

// 動きの記録（~/Library/Logs/earmix.log）
func log(_ s: String) {
    let line = "\(Date()) \(s)\n", url = URL(fileURLWithPath: NSHomeDirectory() + "/Library/Logs/earmix.log")
    if let h = try? FileHandle(forWritingTo: url) { h.seekToEndOfFile(); h.write(Data(line.utf8)); try? h.close() }
    else { try? line.write(to: url, atomically: true, encoding: .utf8) }
}

let RATE = 48000.0
let FRAMES: UInt32 = 32    // 1 回に処理するサンプル数（小さいほど遅れが少ない。音質は変わらず、間に合わないと途切れる）
let MIX_UID = "jp.gridjapan.earmix.mix"   // OBS に見せる入力機器「モニタリングミックス」の UID（毎回同じなので OBS は自動でつなぎ直す）
let MIX_NAME = "モニタリングミックス"
let MIX_DEVICE_NAME = "モニタリングミックス（OBS 専用）"   // ブラウザや Meet のマイクの一覧にも出るので、選び間違えないよう名前に書く
// ---- 設定（公開版で足した）: パレットの .app と同じフォルダの config.json。ない項目は、GridJapan の環境の値（右の初期値） ----
struct Config: Decodable {
    var obsUrl: String?            // obs-websocket の接続先
    var obsPassword: String?       // obs-websocket のパスワード（空なら obsPasswordFile から読む）
    var obsPasswordFile: String?   // {"password": "..."} の JSON ファイル（~ は家のフォルダ）
    var scene: String?             // 歌っちゃ王の部屋の場面
    var backingSource: String?     // 伴奏のソース（部屋の背景ページのブラウザソース）
    var backingFilter: String?     // 伴奏のソースに付ける「音声モニター」フィルター（通り道の機器へ出す）
    var bgmSource: String?         // 止めている間に流す BGM のソース
    var echoSources: [String]?     // マイクのエコー用のソース
    var micName: String?           // 声のマイク兼「通り道」の機器の名前の一部（入力と出力を持つ USB マイク）
    var altMicUid: String?         // もう 1 本の、入力だけのマイクの UID の一部（mic_select.txt が alt のとき使う）
    var dockOutputName: String?    // 聞く機器の 3 つ目（ドックなど）の名前の一部。モニター出力の候補からは外す
    var dataDir: String?           // mic_select.txt・mic_gain_db.txt・monitor_output/ を置くフォルダ（初期値は .app と同じフォルダ）
    var songsJson: String?         // 曲の一覧（初期値は ../room/songs.json）
    static let dir = Bundle.main.bundleURL.deletingLastPathComponent()
    static func load() -> Config {
        (try? JSONDecoder().decode(Config.self, from: Data(contentsOf: dir.appendingPathComponent("config.json")))) ?? Config()
    }
    static func path(_ s: String) -> URL {
        let e = (s as NSString).expandingTildeInPath
        return e.hasPrefix("/") ? URL(fileURLWithPath: e) : dir.appendingPathComponent(e).standardizedFileURL
    }
}
let CFG = Config.load()
let MIC_NAME = CFG.micName ?? "Yeti", ALT_MIC_UID = CFG.altMicUid ?? "HORI", DOCK_NAME = CFG.dockOutputName ?? "CalDigit"
let BACKING = CFG.backingSource ?? "背景 歌っちゃ王練習部屋", BACKING_FILTER = CFG.backingFilter ?? "モニタリングへ"
let BGM = CFG.bgmSource ?? "BGM 歌っちゃ王"   // カラオケを止めている間に流す BGM のソース（../obs_add_bgm_utachaoh.py）
let BACKING_OFFSET = 110   // 配信モードを切ったときに戻す同期オフセット（ms）
let BACKING_MONITOR_OFF = "OBS_MONITORING_TYPE_MONITOR_AND_OUTPUT"   // 配信モードを切ったときに戻す伴奏のモニター（JOYSOUND パレットは NONE。ほかのコードは両パレットで同一）
let ECHOES = CFG.echoSources ?? ["マイク エコー1", "マイク エコー2", "マイク エコー3"]
let SCENE = CFG.scene ?? "ルーム_歌っちゃ王練習部屋"
let OBSDIR = CFG.dataDir.map(Config.path) ?? Config.dir   // 公開版: GridJapan の環境では GRID-VTuber/OBS
let SONGS_URL = Config.path(CFG.songsJson ?? "../room/songs.json")
// モニタリングミキサーの聞く機器（defaults の ear に key を覚える。macbook と caldigit は前の版と同じ値）
let EARS: [(key: String, title: String, missing: String)] = [
    ("speaker", "Mac 本体スピーカー", "Mac 本体スピーカーが使えません（イヤホンが挿さっていると使えない Mac があります）"),
    ("macbook", "Mac 本体イヤホン", "Mac 本体イヤホンが挿されていません"),
    ("caldigit", DOCK_NAME, "\(DOCK_NAME) が見つかりません"),   // 公開版: 名前は config.json の dockOutputName
]
// モニタリングの声にかける響きの種類（defaults の fx に key を覚える）
let FX: [(key: String, title: String)] = [("echo", "エコー"), ("reverb", "リバーブ")]
// 種類ごとの一般的な値（リセットの値。初めて使うときもこの値から）: 大きさ（dB）と長さ（秒。響きが 60 dB 下がるまで）
//   エコー: -10 dB、1.0 秒（こだまが 3〜4 回）。リバーブ: -12 dB、1.5 秒
let FX_DEFAULTS: [String: (wetDb: Double, sec: Double)] = ["echo": (-10, 1.0), "reverb": (-12, 1.5)]
// 長さ（秒）から、響きの中のくり返しの強さを決める。60 dB 下がるまでの時間 = 1 回の遅れ × 3 ÷ (-log10 強さ)
//   エコーは 1 回の遅れが平均 0.09 秒（2026-11-06 に 0.1525 秒から縮めた）、リバーブ（Freeverb のくし形フィルタ）は平均 約 0.03125 秒
func echoFeedback(_ sec: Double) -> Double { min(0.85, pow(10, -0.090 * 3 / max(sec, 0.1))) }   // 60 dB 下がるまでの秒数 sec。エコーの平均の遅れは 0.09 秒（80 ms と 100 ms の平均）
func reverbRoom(_ sec: Double) -> Double { min(0.97, max(0.3, pow(10, -0.03125 * 3 / max(sec, 0.1)))) }   // かけるかどうかは「マイクフィルタ」のチェック
let FALLBACKS = ["ヘッドフォン", "Headphones", "MacBook"]   // モニターの出力先に選んだ機器がないときに使う順（名前の一部）
let EXCLUDE = [DOCK_NAME]    // モニターの出力先にしない機器（CalDigit は配信の音専用）

struct Song: Decodable { let title: String; let guide: String; let noguide: String; let seconds: Double? }   // seconds は曲の長さ（make_songs.py が入れる）
struct Out: Equatable { let id: AudioObjectID; let uid: String; let name: String }

// ---- リバーブ（Freeverb: くし形フィルタ 8 本 + オールパス 4 本、左右で少しずらす） ----
final class Comb {
    let buf: UnsafeMutablePointer<Float>; let n: Int; var i = 0; var store: Float = 0
    init(_ n: Int) { self.n = n; buf = .allocate(capacity: n); buf.initialize(repeating: 0, count: n) }
    @inline(__always) func run(_ x: Float, _ fb: Float, _ damp: Float) -> Float {
        let y = buf[i]; store = y * (1 - damp) + store * damp
        buf[i] = x + store * fb; i += 1; if i == n { i = 0 }
        return y
    }
}
final class Allpass {
    let buf: UnsafeMutablePointer<Float>; let n: Int; var i = 0
    init(_ n: Int) { self.n = n; buf = .allocate(capacity: n); buf.initialize(repeating: 0, count: n) }
    @inline(__always) func run(_ x: Float) -> Float {
        let b = buf[i]; buf[i] = x + b * 0.5; i += 1; if i == n { i = 0 }
        return b - x
    }
}
final class Reverb {
    var combs: [[Comb]] = [], alls: [[Allpass]] = []
    var room: Float = 0.82, damp: Float = 0.3
    init() {
        let k = RATE / 44100
        for spread in [0, 23] {
            combs.append([1116, 1188, 1277, 1356, 1422, 1491, 1557, 1617].map { Comb(Int(Double($0 + spread) * k)) })
            alls.append([556, 441, 341, 225].map { Allpass(Int(Double($0 + spread) * k)) })
        }
    }
    @inline(__always) func run(_ x: Float, _ ch: Int) -> Float {
        let inp = x * 0.015
        var s: Float = 0
        for c in combs[ch] { s += c.run(inp, room, damp) }
        for a in alls[ch] { s = a.run(s) }
        return s
    }
}

// ---- 配信の音の周波数分析（タブレットの棒用。2026-11-06） ----
// 配信に渡す音（モニタリングミックス）の直近 1024 サンプルを FFT し、60 Hz〜12 kHz を対数で 18 本の帯に分けて、各帯の大きさ（0〜1）を求める。
// 0 dBFS のサイン波が 57.8 dB になる（試験で測った値）ので、そこを 0 dB とし、-60〜-10 dB を 0〜1 に割り当てる
final class Spectrum {
    static let N = 1024, BANDS = 18
    private let setup = vDSP_create_fftsetup(10, FFTRadix(kFFTRadix2))!
    private var window = [Float](repeating: 0, count: N)
    private var x = [Float](repeating: 0, count: N), re = [Float](repeating: 0, count: N / 2), im = [Float](repeating: 0, count: N / 2), mags = [Float](repeating: 0, count: N / 2)
    private let edges: [Int]
    init() {
        vDSP_hann_window(&window, vDSP_Length(Spectrum.N), Int32(vDSP_HANN_NORM))
        let binHz = RATE / Double(Spectrum.N)
        edges = (0...Spectrum.BANDS).map { Int((60 * pow(200, Double($0) / Double(Spectrum.BANDS))) / binHz) }
    }
    func bands(_ ring: UnsafePointer<Float>, _ ringSize: Int, _ pos: Int) -> [Double] {
        let n = Spectrum.N
        for i in 0..<n { x[i] = ring[(pos - n + i) & (ringSize - 1)] * window[i] }
        re.withUnsafeMutableBufferPointer { rp in im.withUnsafeMutableBufferPointer { ip in
            var sc = DSPSplitComplex(realp: rp.baseAddress!, imagp: ip.baseAddress!)
            x.withUnsafeBufferPointer { $0.baseAddress!.withMemoryRebound(to: DSPComplex.self, capacity: n / 2) { vDSP_ctoz($0, 2, &sc, 1, vDSP_Length(n / 2)) } }
            vDSP_fft_zrip(setup, &sc, 1, 10, FFTDirection(FFT_FORWARD))
            vDSP_zvmags(&sc, 1, &mags, 1, vDSP_Length(n / 2))
        }}
        return (0..<Spectrum.BANDS).map { b in
            let lo = max(1, edges[b]), hi = min(n / 2 - 1, max(lo, edges[b + 1] - 1))
            var m: Float = 0; for k in lo...hi { m = max(m, mags[k]) }
            let db = 10 * log10(Double(m) + 1e-12) - 57.8
            return ((min(1, max(0, (db + 60) / 50))) * 100).rounded() / 100
        }
    }
}

// ---- 声の高さ（OBS の音の高さの表示用。2026-11-06） ----
// マイクの生の声（響きや音量をかける前）の直近 2048 サンプルから、YIN で基本の周波数を求め、MIDI の音の番号（69 = A4 = 440 Hz）で出す。
// 70〜1000 Hz を探す。声が小さい（-45 dBFS より下）か、はっきりした高さがないときは nil
final class PitchDetector {
    static let W = 1024, MIN_TAU = Int(RATE / 1000), MAX_TAU = Int(RATE / 70)
    private var x = [Float](repeating: 0, count: W + MAX_TAU), d = [Float](repeating: 0, count: MAX_TAU + 1)
    func midi(_ ring: UnsafePointer<Float>, _ ringSize: Int, _ pos: Int) -> Double? {
        let n = PitchDetector.W + PitchDetector.MAX_TAU
        for i in 0..<n { x[i] = ring[(pos - n + i) & (ringSize - 1)] }
        var e: Float = 0; for i in 0..<PitchDetector.W { e += x[i] * x[i] }
        guard 10 * log10(Double(e) / Double(PitchDetector.W) + 1e-12) > -45 else { return nil }
        // 差の関数と、累積平均で割った値
        d[0] = 1; var sum: Float = 0
        for tau in 1...PitchDetector.MAX_TAU {
            var acc: Float = 0
            x.withUnsafeBufferPointer { p in
                var j = 0; let w = PitchDetector.W
                while j < w { let v = p[j] - p[j + tau]; acc += v * v; j += 1 }
            }
            sum += acc; d[tau] = sum > 0 ? acc * Float(tau) / sum : 1
        }
        // しきい値 0.15 を下回った最初の谷
        var tau = PitchDetector.MIN_TAU
        while tau < PitchDetector.MAX_TAU {
            if d[tau] < 0.15 { while tau + 1 < PitchDetector.MAX_TAU && d[tau + 1] < d[tau] { tau += 1 }; break }
            tau += 1
        }
        guard tau < PitchDetector.MAX_TAU else { return nil }
        // 前後の値で、谷の位置をなめらかに補う
        let a = d[tau - 1], b = d[tau], c = d[tau + 1], den = a - 2 * b + c
        let t = Double(tau) + (den != 0 ? Double((a - c) / (2 * den)) : 0)
        return 69 + 12 * log2(RATE / t / 440)
    }
}

// ---- カラオケエコー（2026-11-05） ----
// カラオケの「エコー」: 少し遅れた声（左 80 ms・右 100 ms）が、だんだん小さく、こもりながら何回か聞こえる（こだま）。
// 2026-11-06 に、遅れを 140/165 ms から 80/100 ms に縮めた（1 回目のこだまが遅くて、エコーの開始が遅く聞こえた。echoFeedback の平均の遅れも 0.09 秒に合わせた）。
// 重ねる音は、高い音を 3.5 kHz あたりから、低い音を 150 Hz あたりから削って、くり返すたびに丸くする（Freeverb のリバーブはざらざらに聞こえたため）。
// fb はくり返しの強さ（0.15〜0.6。「響きの長さ」のスライダーで決める）
final class Echo {
    let n: Int, bufL: UnsafeMutablePointer<Float>, bufR: UnsafeMutablePointer<Float>
    var iL = 0, iR = 0, dL: Int, dR: Int
    var lpL: Float = 0, lpR: Float = 0, loL: Float = 0, loR: Float = 0
    var fb: Float = 0.4
    let a: Float = 1 - expf(-2 * .pi * 3500 / Float(RATE)), b: Float = 1 - expf(-2 * .pi * 150 / Float(RATE))
    init() {
        dL = Int(0.080 * RATE); dR = Int(0.100 * RATE); n = max(dL, dR) + 1
        bufL = .allocate(capacity: n); bufL.initialize(repeating: 0, count: n)
        bufR = .allocate(capacity: n); bufR.initialize(repeating: 0, count: n)
    }
    @inline(__always) private func tone(_ y: Float, _ lp: inout Float, _ lo: inout Float) -> Float {
        lp += a * (y - lp); lo += b * (lp - lo); return lp - lo
    }
    // 左右を同時に回す（左のこだまを少し右にも混ぜて、広がりを出す）
    @inline(__always) func run(_ xl: Float, _ xr: Float) -> (Float, Float) {
        let yl = tone(bufL[(iL + n - dL) % n], &lpL, &loL), yr = tone(bufR[(iR + n - dR) % n], &lpR, &loR)
        bufL[iL] = xl + yl * fb; bufR[iR] = xr + (yr * 0.8 + yl * 0.2) * fb
        iL += 1; if iL == n { iL = 0 }; iR += 1; if iR == n { iR = 0 }
        return (yl, yr)
    }
}

// ---- CoreAudio ----
enum CA {
    static func str(_ d: AudioObjectID, _ sel: AudioObjectPropertySelector) -> String {
        var a = AudioObjectPropertyAddress(mSelector: sel, mScope: kAudioObjectPropertyScopeGlobal, mElement: kAudioObjectPropertyElementMain)
        var u: Unmanaged<CFString>?; var s = UInt32(MemoryLayout<Unmanaged<CFString>?>.size)
        guard AudioObjectGetPropertyData(d, &a, 0, nil, &s, &u) == noErr, let v = u?.takeRetainedValue() else { return "" }
        return v as String
    }
    static func devices() -> [AudioObjectID] {
        var addr = AudioObjectPropertyAddress(mSelector: kAudioHardwarePropertyDevices, mScope: kAudioObjectPropertyScopeGlobal, mElement: kAudioObjectPropertyElementMain)
        var size: UInt32 = 0
        AudioObjectGetPropertyDataSize(AudioObjectID(kAudioObjectSystemObject), &addr, 0, nil, &size)
        var ids = [AudioObjectID](repeating: 0, count: Int(size) / 4)
        AudioObjectGetPropertyData(AudioObjectID(kAudioObjectSystemObject), &addr, 0, nil, &size, &ids)
        return ids
    }
    static func dataSource(_ d: AudioObjectID) -> String {
        var a = AudioObjectPropertyAddress(mSelector: kAudioDevicePropertyDataSource, mScope: kAudioDevicePropertyScopeOutput, mElement: kAudioObjectPropertyElementMain)
        var v: UInt32 = 0; var s = UInt32(4)
        guard AudioObjectGetPropertyData(d, &a, 0, nil, &s, &v) == noErr else { return "" }
        return String(bytes: withUnsafeBytes(of: v.bigEndian, Array.init), encoding: .ascii) ?? ""
    }
    // 声を拾うマイク: 汎用パレットが ../mic_select.txt に書く yeti / hori。HORI は Nintendo Switch で使っていた USB マイク（UID に HORI が入る）
    static func micKey() -> String { (try? String(contentsOf: OBSDIR.appendingPathComponent("mic_select.txt"), encoding: .utf8))?.trimmingCharacters(in: .whitespacesAndNewlines) == "hori" ? "hori" : "yeti" }
    static func voiceMic() -> AudioObjectID? {
        micKey() == "hori" ? devices().first { str($0, kAudioDevicePropertyDeviceUID).contains(ALT_MIC_UID) } : yeti()
    }
    // Yeti（声の入力と、伴奏・配信用の音の通り道にする出力）
    static func yeti() -> AudioObjectID? { devices().first { str($0, kAudioObjectPropertyName).contains(MIC_NAME) && str($0, kAudioDevicePropertyDeviceUID).hasPrefix("AppleUSB") } }
    // MacBook 本体イヤホン: Mac 本体のジャックに挿すと現れる機器（macOS の名前は「外部ヘッドフォン」）。古い作りの Mac のため、スピーカーのデータソースがヘッドフォン（hdpn）の場合も見る
    static func earphone() -> AudioObjectID? {
        if let d = device(uid: "BuiltInHeadphoneOutputDevice") { return d }
        if let d = device(uid: "BuiltInSpeakerDevice"), dataSource(d) == "hdpn" { return d }
        return nil
    }
    // CalDigit の出力（USB の位置で UID が変わるので名前で探す。出力のあるほう）
    static func caldigit() -> AudioObjectID? {
        devices().first { d in
            guard str(d, kAudioObjectPropertyName).contains(DOCK_NAME) else { return false }
            var sa = AudioObjectPropertyAddress(mSelector: kAudioDevicePropertyStreams, mScope: kAudioDevicePropertyScopeOutput, mElement: kAudioObjectPropertyElementMain)
            var ss: UInt32 = 0; AudioObjectGetPropertyDataSize(d, &sa, 0, nil, &ss); return ss > 0
        }
    }
    // Mac 本体のスピーカー（オープンマイクの実験用）。古い作りの Mac でイヤホンが挿さっていると、同じ機器がヘッドフォンに切り替わるので、そのときは無いとみなす
    static func speaker() -> AudioObjectID? {
        guard let d = device(uid: "BuiltInSpeakerDevice"), dataSource(d) != "hdpn" else { return nil }
        return d
    }

    static func u32(_ d: AudioObjectID, _ sel: AudioObjectPropertySelector, _ sc: AudioObjectPropertyScope = kAudioObjectPropertyScopeGlobal) -> UInt32? {
        var a = AudioObjectPropertyAddress(mSelector: sel, mScope: sc, mElement: kAudioObjectPropertyElementMain)
        var v: UInt32 = 0; var s = UInt32(4)
        return AudioObjectGetPropertyData(d, &a, 0, nil, &s, &v) == noErr ? v : nil
    }
    // PID から音声のプロセスオブジェクトを得る（そのプロセスが音を扱っていないときは無い）
    static func processObject(_ pid: pid_t) -> AudioObjectID? {
        var addr = AudioObjectPropertyAddress(mSelector: kAudioHardwarePropertyTranslatePIDToProcessObject, mScope: kAudioObjectPropertyScopeGlobal, mElement: kAudioObjectPropertyElementMain)
        var p = pid; var obj = AudioObjectID(kAudioObjectUnknown); var size = UInt32(4)
        guard AudioObjectGetPropertyData(AudioObjectID(kAudioObjectSystemObject), &addr, 4, &p, &size, &obj) == noErr, obj != kAudioObjectUnknown else { return nil }
        return obj
    }
    static func obsPID() -> pid_t? {
        let p = Process(); p.executableURL = URL(fileURLWithPath: "/usr/bin/pgrep"); p.arguments = ["-x", "OBS"]
        let pipe = Pipe(); p.standardOutput = pipe
        guard (try? p.run()) != nil else { return nil }
        p.waitUntilExit()
        return pid_t(String(decoding: pipe.fileHandleForReading.readDataToEndOfFile(), as: UTF8.self).split(separator: "\n").first ?? "")
    }
    static func device(uid: String) -> AudioObjectID? { devices().first { str($0, kAudioDevicePropertyDeviceUID) == uid } }
}

// ---- obs-websocket（../echo_button/echo_button.swift と同じつなぎ方。General のイベント＝CustomEvent も受け取る） ----
final class OBS: NSObject, URLSessionWebSocketDelegate {
    private var task: URLSessionWebSocketTask?
    private var pending: [String: ([String: Any]) -> Void] = [:]
    private var seq = 0
    var onState: ((String) -> Void)?   // "接続中…" "未接続" などの表示
    var onEvent: (([String: Any]) -> Void)?   // CustomEvent の中身（テレビの状態）
    var onScene: ((String) -> Void)?           // 表示中のシーンが変わったとき（シーン名）
    var onOutput: ((Bool) -> Void)?            // 公開版: OBS が配信か録画をしているか（変わったとき）
    private var streaming = false, recording = false
    private func output(stream: Bool? = nil, record: Bool? = nil) {
        if let s = stream { streaming = s }; if let r = record { recording = r }
        onOutput?(streaming || recording)
    }
    private(set) var ready = false

    func connect() {
        ready = false
        onState?("OBS に接続中…")
        task = URLSession(configuration: .default, delegate: self, delegateQueue: .main)
            .webSocketTask(with: URL(string: CFG.obsUrl ?? "ws://127.0.0.1:4455")!)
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
        case 0:   // Hello: パスワードがあれば認証を付けて Identify
            var ident: [String: Any] = ["rpcVersion": 1, "eventSubscriptions": 1 | 4 | 64]   // General（CustomEvent）と Scenes（シーンの切り替え）と Outputs（公開版: 配信・録画の開始と終了）
            if let a = d["authentication"] as? [String: String], let ch = a["challenge"], let salt = a["salt"] {
                let cred = Config.path(CFG.obsPasswordFile ?? "~/.config/obs-studio-mcp/credentials.json")
                let pw = CFG.obsPassword.flatMap { $0.isEmpty ? nil : $0 } ?? ((try? JSONSerialization.jsonObject(with: Data(contentsOf: cred))) as? [String: Any])?["password"] as? String ?? ""
                ident["authentication"] = b64sha(b64sha(pw + salt) + ch)
            }
            send(["op": 1, "d": ident])
        case 2: ready = true; onState?(""); request("GetCurrentProgramScene") { [weak self] r in
                if let n = (r["responseData"] as? [String: Any])?["currentProgramSceneName"] as? String { self?.onScene?(n) } }
            // 公開版: 接続したときに、配信・録画をしているかを聞く
            request("GetStreamStatus") { [weak self] r in self?.output(stream: (r["responseData"] as? [String: Any])?["outputActive"] as? Bool ?? false) }
            request("GetRecordStatus") { [weak self] r in self?.output(record: (r["responseData"] as? [String: Any])?["outputActive"] as? Bool ?? false) }
        case 5:
            if d["eventType"] as? String == "CustomEvent", let e = d["eventData"] as? [String: Any] { onEvent?(e) }
            if d["eventType"] as? String == "CurrentProgramSceneChanged", let n = (d["eventData"] as? [String: Any])?["sceneName"] as? String { onScene?(n) }
            if d["eventType"] as? String == "StreamStateChanged", let a = (d["eventData"] as? [String: Any])?["outputActive"] as? Bool { output(stream: a) }
            if d["eventType"] as? String == "RecordStateChanged", let a = (d["eventData"] as? [String: Any])?["outputActive"] as? Bool { output(record: a) }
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
}
extension OBS {
    func tv(_ data: [String: Any]) {   // テレビ（bg_utachaoh/index.html）への命令
        var e = data; e["to"] = "utachaoh"
        request("BroadcastCustomEvent", ["eventData": e])
    }
}

// ---- 多重録音: トラック（8 本）と、その上のクリップ（録った部分。曲の中の開始位置と、48kHz のモノラルの声） ----
final class Clip {
    let id: String
    let start: Double              // 曲の中の開始位置（秒）
    let cap: Int                   // 録れる最大のサンプル数
    let buf: UnsafeMutablePointer<Float>
    var count = 0                  // 録れたサンプル数
    var enabled = true             // 再生 ON/OFF
    var gain: Float = 1            // クリップの音量（0〜2）
    var mix: Float = 1             // 鳴らすときの音量（トラックの音量 × クリップの音量。pushClips で決める）
    var panL: Float = 1, panR: Float = 1   // 鳴らすときの左右の音量（トラックのパン。pushClips で決める。センターは左右とも 1）
    init(id: String = UUID().uuidString, start: Double, seconds: Double) {
        self.id = id; self.start = start
        cap = max(1, Int(seconds * RATE))
        buf = .allocate(capacity: cap); buf.initialize(repeating: 0, count: cap)
    }
    deinit { buf.deallocate() }
    var length: Double { Double(count) / RATE }
    // 録り終えたら、録れた長さだけの入れ物に詰め直す（曲の終わりまでの分を取っておかない）
    func trimmed() -> Clip {
        let c = Clip(id: id, start: start, seconds: max(Double(count), 1) / RATE)
        c.buf.update(from: buf, count: min(count, c.cap)); c.count = min(count, c.cap); c.enabled = enabled; c.gain = gain
        return c
    }
}
final class Track {
    let id: String
    var name: String
    var muted = false
    var volume: Float = 1          // トラックの音量（0〜2）
    var pan = 0                    // パン（-10 で左いっぱい、0 でセンター、+10 で右いっぱい。21 段階）
    var clips: [Clip] = []
    init(id: String, name: String) { self.id = id; self.name = name }
}

// ---- キー: 伴奏の音の高さを半音単位で変える（macOS の AUNewTimePitch。速さは変えない） ----
// 届いた伴奏をリングバッファにため、AUNewTimePitch がそこから引き出して高さを変える。AU の中で約 85ms 遅れる（→ latency）。
// 引き出す量が一度に多いときのために、切り替えたときに PREFILL サンプル分の無音を先に入れられる（既定は 0）
final class KeyShifter {
    static let CAP = 16384, MAXN = 4096
    static let PREFILL = UserDefaults.standard.object(forKey: "keyPrefill") as? Int ?? 0   // 測ると AU は処理単位と同じ数ずつ引き出し（64・32・16 で確かめた）、ためなくても足りた（2026-11-04）
    private var au: AudioUnit?
    private let ringL = UnsafeMutablePointer<Float>.allocate(capacity: CAP), ringR = UnsafeMutablePointer<Float>.allocate(capacity: CAP)
    private var rd = 0, wr = 0
    private let outL = UnsafeMutablePointer<Float>.allocate(capacity: MAXN), outR = UnsafeMutablePointer<Float>.allocate(capacity: MAXN)
    private let abl = AudioBufferList.allocate(maximumBuffers: 2)
    private var sampleTime: Double = 0
    private(set) var latency: Double = 0       // 伴奏が遅れる時間（秒）
    var semis = 0 { didSet { if let au { AudioUnitSetParameter(au, 1 /* kNewTimePitchParam_Pitch */, kAudioUnitScope_Global, 0, Float(semis * 100), 0) } } }
    init() {
        var d = AudioComponentDescription(componentType: kAudioUnitType_FormatConverter, componentSubType: kAudioUnitSubType_NewTimePitch,
                                          componentManufacturer: kAudioUnitManufacturer_Apple, componentFlags: 0, componentFlagsMask: 0)
        guard let c = AudioComponentFindNext(nil, &d) else { log("AUNewTimePitch が見つからない"); return }
        var u: AudioUnit?
        guard AudioComponentInstanceNew(c, &u) == noErr, let u else { return }
        var f = AudioStreamBasicDescription(mSampleRate: RATE, mFormatID: kAudioFormatLinearPCM,
                                            mFormatFlags: kAudioFormatFlagIsFloat | kAudioFormatFlagIsPacked | kAudioFormatFlagIsNonInterleaved,
                                            mBytesPerPacket: 4, mFramesPerPacket: 1, mBytesPerFrame: 4, mChannelsPerFrame: 2, mBitsPerChannel: 32, mReserved: 0)
        let fs = UInt32(MemoryLayout<AudioStreamBasicDescription>.size)
        AudioUnitSetProperty(u, kAudioUnitProperty_StreamFormat, kAudioUnitScope_Input, 0, &f, fs)
        AudioUnitSetProperty(u, kAudioUnitProperty_StreamFormat, kAudioUnitScope_Output, 0, &f, fs)
        var mx = UInt32(KeyShifter.MAXN)
        AudioUnitSetProperty(u, kAudioUnitProperty_MaximumFramesPerSlice, kAudioUnitScope_Global, 0, &mx, 4)
        var cb = AURenderCallbackStruct(inputProc: { ref, _, _, _, frames, io in
            Unmanaged<KeyShifter>.fromOpaque(ref).takeUnretainedValue().pull(Int(frames), io!); return noErr
        }, inputProcRefCon: Unmanaged.passUnretained(self).toOpaque())
        AudioUnitSetProperty(u, kAudioUnitProperty_SetRenderCallback, kAudioUnitScope_Input, 0, &cb, UInt32(MemoryLayout<AURenderCallbackStruct>.size))
        guard AudioUnitInitialize(u) == noErr else { log("AUNewTimePitch を始められない"); return }
        au = u
        var lat: Float64 = 0; var ls = UInt32(8)
        AudioUnitGetProperty(u, kAudioUnitProperty_Latency, kAudioUnitScope_Global, 0, &lat, &ls)
        latency = Double(KeyShifter.PREFILL) / RATE + lat
        log(String(format: "キー: AUNewTimePitch の遅れ %.0f ms（ため込み込みで %.0f ms）", lat * 1000, latency * 1000))
        reset()
    }
    // 切り替えたとき: AU の中を空にし、リングに無音を PREFILL 分入れる
    func reset() {
        if let au { AudioUnitReset(au, kAudioUnitScope_Global, 0) }
        rd = 0; wr = KeyShifter.PREFILL
        ringL.update(repeating: 0, count: KeyShifter.CAP); ringR.update(repeating: 0, count: KeyShifter.CAP)
    }
    // AU が伴奏を引き出す（足りない分は無音）
    private func pull(_ n: Int, _ io: UnsafeMutablePointer<AudioBufferList>) {
        let b = UnsafeMutableAudioBufferListPointer(io)
        guard b.count >= 2, let l = b[0].mData?.assumingMemoryBound(to: Float.self), let r = b[1].mData?.assumingMemoryBound(to: Float.self) else { return }
        for i in 0..<n {
            if rd < wr { let k = rd % KeyShifter.CAP; l[i] = ringL[k]; r[i] = ringR[k]; rd += 1 } else { l[i] = 0; r[i] = 0 }
        }
    }
    // l・r の n サンプルを、その場で高さを変えた音に置き換える
    func process(_ l: UnsafeMutablePointer<Float>, _ r: UnsafeMutablePointer<Float>, _ n: Int) {
        guard let au, n <= KeyShifter.MAXN else { return }
        for i in 0..<n { let k = wr % KeyShifter.CAP; ringL[k] = l[i]; ringR[k] = r[i]; wr += 1 }
        if wr - rd > KeyShifter.CAP { rd = wr - KeyShifter.CAP }   // あふれたら古い分を捨てる
        abl[0] = AudioBuffer(mNumberChannels: 1, mDataByteSize: UInt32(n * 4), mData: outL)
        abl[1] = AudioBuffer(mNumberChannels: 1, mDataByteSize: UInt32(n * 4), mData: outR)
        var flags = AudioUnitRenderActionFlags()
        var ts = AudioTimeStamp(); ts.mSampleTime = sampleTime; ts.mFlags = .sampleTimeValid
        sampleTime += Double(n)
        guard AudioUnitRender(au, &flags, &ts, 0, UInt32(n), abl.unsafeMutablePointer) == noErr else { return }
        l.update(from: outL, count: n); r.update(from: outR, count: n)
    }
}

// ミキサー本体の 1 回分の組み立て（集約機器・伴奏のタップ・音の処理）。作り直すときは、今のエンジンを鳴らしたまま新しいエンジンを作り、
// 新しいほうが動き出してから切り替える（先に作ってから切り替える。消してから作ると、その間はモニタリングも配信の声も途切れた。2026-11-05、曲の頭で一瞬無音）
final class Engine {
    let id: Int, born = Date()
    var agg = AudioObjectID(kAudioObjectUnknown), tap = AudioObjectID(kAudioObjectUnknown), proc: AudioDeviceIOProcID?
    var hasBacking = false, latencyMs = 0.0
    var renders = 0          // 音の処理を呼ばれた回数（動き出したか・止まっていないかの見張りに使う）
    init(_ id: Int) { self.id = id }
    func destroy() {
        if let p = proc { AudioDeviceStop(agg, p); AudioDeviceDestroyIOProcID(agg, p); proc = nil }
        if agg != kAudioObjectUnknown { AudioHardwareDestroyAggregateDevice(agg); agg = AudioObjectID(kAudioObjectUnknown) }
        if tap != kAudioObjectUnknown { AudioHardwareDestroyProcessTap(tap); tap = AudioObjectID(kAudioObjectUnknown) }
    }
}

final class Mixer {
    private(set) var active: Engine?, pending: Engine?   // 鳴らしているエンジンと、切り替え待ちのエンジン
    private var activeID = -1                             // 音の処理をしてよいエンジン（ほかのエンジンは無音を出すだけ）
    // 切り替えのつなぎ目: 今のエンジンを 10 ms で小さくし、0 になったところで音の処理の中から新しいエンジンへ渡し、新しいほうを 10 ms で大きくする。
    // いきなり切り替えると、波の途中で音が飛び、プチッというノイズになった（2026-11-05、曲の頭）
    private var handoffTo = -1, fade: Float = 1, fadeTarget: Float = 1
    private let FADE_STEP: Float = 1 / 480
    var mixAgg = AudioObjectID(kAudioObjectUnknown), mixTap = AudioObjectID(kAudioObjectUnknown)
    var gain: Float = 1.0      // 声の大きさ（倍率。パレットでは -20〜+20 dB で決める）
    var wet: Float = 0.4       // 響きの大きさ（足す響きの倍率。画面では「大きさ」の dB。元の声は小さくしない）
    var reverbOn = true        // 響きの ON/OFF（OFF のときは量のスライダーの値を残したまま、響きをかけない）
    var echoMode = true        // 響きの種類: true でカラオケエコー、false でリバーブ
    var backGain: Float = 1.0  // 伴奏の大きさ（0〜2）
    var on = true              // 声を出すか
    var key = 0                // 伴奏のキー（半音、-6〜+6。0 は原曲キー）
    let shifter = KeyShifter()
    private var keyActive = false
    private let backL = UnsafeMutablePointer<Float>.allocate(capacity: KeyShifter.MAXN), backR = UnsafeMutablePointer<Float>.allocate(capacity: KeyShifter.MAXN)
    // 多重録音: 曲の再生位置（秒。テレビから届く位置にサンプルの数で合わせて進める）、鳴らすトラック、録音中のトラック
    var songPos: Double = 0, songPlaying = false
    var playClips: [Clip] = []     // 鳴らすクリップ（ミュートしていないトラックの、ON のクリップ）
    var recClip: Clip?             // 録音中のクリップ
    var preview: Clip?, previewIdx = 0   // 試し聴き中のクリップと、次に鳴らすサンプル（長押しの間だけ。曲を止めていても鳴る）
    var recComp: Double = 0.008    // 録音のずれ補正（秒）。耳に届くまでの遅れと、声が入るまでの遅れの分だけ前にずらして録る（latencyMs から自動で決める）
    let lock = NSLock()            // playClips と recClip を入れ替えるとき（音の処理はロックが取れなければクリップを飛ばす）
    let reverb = Reverb()
    // 配信用の音（モニタリングミックス）は、耳の音とは別のバッファに混ぜる。声と伴奏の大きさ・響き・クリップは耳と同じ（試し聴きだけは耳だけ）
    // 配信用の声と伴奏の大きさ。モニタリングと同じ「モニタリング音声」「伴奏の大きさ」の値を入れる（耳で聞いたバランスのまま配信に出す）。
    // 2026-11-05 の昼は OBS のフェーダーから読んで耳と配信を分けていたが、「モニタリングミキサーの調整で配信する」という名前と食い違うので、同じにした
    var streamVoice: Float = 1.0
    // 声の入口の大きさ。汎用パレットの「OBSに入るマイクの音量」（../mic_gain_db.txt）。マイクの機器から入った声に、いちばん先にかける（2026-11-06）。
    // 耳・配信・録音・響きの全部が、このあとの声を使う。ミキサー自身の「マイク音量」は、この後ろでかかる
    var rootGain: Float = 1.0
    var streamBack: Float = 1.0
    let streamReverb = Reverb()
    let echo = Echo(), streamEcho = Echo()
    private(set) var yetiUID = ""
    var peak: Float = 0, backPeak: Float = 0
    // 配信に渡す音の直近 2048 サンプル（周波数分析用。音の処理の中で書き、表示の側で読む）
    static let SPEC_RING = 2048
    let specRing: UnsafeMutablePointer<Float> = { let p = UnsafeMutablePointer<Float>.allocate(capacity: Mixer.SPEC_RING); p.initialize(repeating: 0, count: Mixer.SPEC_RING); return p }()
    var specPos = 0
    // マイクの生の声の直近 2048 サンプル（声の高さ用）
    let voiceRing: UnsafeMutablePointer<Float> = { let p = UnsafeMutablePointer<Float>.allocate(capacity: Mixer.SPEC_RING); p.initialize(repeating: 0, count: Mixer.SPEC_RING); return p }()
    var voicePos = 0
    var latencyMs: Double { active?.latencyMs ?? 0 }
    private(set) var overloads = 0          // 処理が間に合わなかった回数（起動してから）
    var renders: Int { active?.renders ?? 0 }   // 鳴らしているエンジンの、音の処理を呼ばれた回数
    private var aggSeq = 0                  // 集約機器の ID の通し番号（作り直すたびに新しい ID にする）
    private var publishedFor = ""           // モニタリングミックスを作ったときの通り道（Yeti）の UID
    private var overloadLogged = Date.distantPast
    var hasBacking: Bool { active?.hasBacking ?? false }
    var running: Bool { active != nil }

    // 伴奏のタップ（OBS から Yeti の出力へ出る音＝フィルタ「モニタリングへ」の音。Yeti からは鳴らさない）と、Yeti と Mac 本体の出力をまとめて始める
    // input: 声を拾うマイク（Yeti か HORI）、sink: 通り道にする Yeti（出力を使う）。同じなら 1 つとして入れる
    // obs: 伴奏を拾う OBS のプロセス。nil なら伴奏のタップを入れない（声だけで動く）。
    // タップは「OBS が Yeti に出している音」を拾うので、OBS が Yeti に何も出していないと、集約機器ごと止まる（2026-11-05）。呼ぶ側で、出しているときだけ渡す
    // 動いていなければすぐ鳴らす。動いていれば、切り替え待ち（pending）として作り、promote() で切り替える
    func start(input: AudioObjectID, sink: AudioObjectID, output: AudioObjectID, obs: AudioObjectID?) -> String? {
        aggSeq += 1
        let e = Engine(aggSeq)
        if let err = build(e, input: input, sink: sink, output: output, obs: obs) { e.destroy(); return err }
        if active == nil { activeID = e.id; active = e } else { pending?.destroy(); pending = e }
        return nil
    }
    // 切り替え待ちのエンジンが動き出していれば、つなぎ目を始める（今のエンジンを小さくする）。音の処理の中で新しいエンジンへ渡し終えたら、
    // 今のエンジンを片付けて、結果を true にする。渡すのは音の処理の中だけなので、2 つが同時に中身を進めることはない
    func promote() -> Bool {
        guard let p = pending, p.renders > 0 else { return false }
        if activeID == p.id {
            let old = active; active = p; pending = nil
            old?.destroy()
            return true
        }
        if handoffTo == -1 { handoffTo = p.id; fadeTarget = 0 }
        return false
    }
    func dropPending() { handoffTo = -1; fadeTarget = 1; pending?.destroy(); pending = nil }
    private func build(_ e: Engine, input: AudioObjectID, sink: AudioObjectID, output: AudioObjectID, obs: AudioObjectID?) -> String? {
        let inUID = CA.str(input, kAudioDevicePropertyDeviceUID), outUID = CA.str(output, kAudioDevicePropertyDeviceUID)
        let sinkUID = CA.str(sink, kAudioDevicePropertyDeviceUID)
        yetiUID = sinkUID
        var taps: [[String: Any]] = []
        if let o = obs {
            let d = CATapDescription(__processes: [NSNumber(value: o)], andDeviceUID: sinkUID, withStream: 0)
            d.name = "モニタリング 伴奏"; d.isPrivate = true; d.muteBehavior = .muted
            if AudioHardwareCreateProcessTap(d, &e.tap) == noErr {
                taps.append([kAudioSubTapUIDKey: d.uuid.uuidString, kAudioSubTapDriftCompensationKey: true])
            }
        }
        e.hasBacking = !taps.isEmpty
        let desc: [String: Any] = [
            kAudioAggregateDeviceNameKey: "モニタリングミキサー（内部）",
            // ID は作り直すたびに変える。同じ ID で消してすぐ作ると、作れたように見えて音の処理が始まらないことがあった（2026-11-05、マイクを続けて切り替えたとき）
            kAudioAggregateDeviceUIDKey: "jp.gridjapan.earmix.\(getpid()).\(aggSeq)",
            kAudioAggregateDeviceIsPrivateKey: true,
            kAudioAggregateDeviceMainSubDeviceKey: outUID,
            // 並び順が入力の並び順になる: [声のマイク, (Yeti), 伴奏のタップ]。出力は [聞く機器, Yeti]（HORI には出力がない）
            kAudioAggregateDeviceSubDeviceListKey: [
                [kAudioSubDeviceUIDKey: outUID],
                [kAudioSubDeviceUIDKey: inUID, kAudioSubDeviceDriftCompensationKey: 1],
            ] + (sinkUID == inUID ? [] : [[kAudioSubDeviceUIDKey: sinkUID, kAudioSubDeviceDriftCompensationKey: 1]]),
            kAudioAggregateDeviceTapListKey: taps,
            kAudioAggregateDeviceTapAutoStartKey: true,
        ]
        guard AudioHardwareCreateAggregateDevice(desc as CFDictionary, &e.agg) == noErr else { return "集約機器を作れません" }
        var frames = FRAMES
        var fa = AudioObjectPropertyAddress(mSelector: kAudioDevicePropertyBufferFrameSize, mScope: kAudioObjectPropertyScopeGlobal, mElement: kAudioObjectPropertyElementMain)
        AudioObjectSetPropertyData(e.agg, &fa, 0, nil, 4, &frames)
        var got: UInt32 = 0; var gs = UInt32(4)
        AudioObjectGetPropertyData(e.agg, &fa, 0, nil, &gs, &got)
        e.latencyMs = estimateLatency(input, output)
        log(String(format: "モニタリング: 処理単位 %d サンプル（頼んだのは %d）、声の遅れの計算値 %.1f ms", got, FRAMES, e.latencyMs))
        // 処理が間に合わなかった（音が途切れた）ときに記録する。続けて起きたときは 1 秒にまとめて 1 行
        var oa = AudioObjectPropertyAddress(mSelector: kAudioDeviceProcessorOverload, mScope: kAudioObjectPropertyScopeGlobal, mElement: kAudioObjectPropertyElementMain)
        AudioObjectAddPropertyListenerBlock(e.agg, &oa, DispatchQueue.main) { [weak self] _, _ in
            guard let self else { return }
            self.overloads += 1
            if Date().timeIntervalSince(self.overloadLogged) >= 1 { log("モニタリング: 処理が間に合わなかった（途切れ）累計 \(self.overloads) 回"); self.overloadLogged = Date() }
        }
        let st = AudioDeviceCreateIOProcIDWithBlock(&e.proc, e.agg, nil) { [unowned self] _, inData, _, outData, _ in
            self.render(inData, outData, e)
        }
        guard st == noErr, AudioDeviceStart(e.agg, e.proc) == noErr else { return "音声を開始できません" }
        return nil
    }

    // 配信用の音（このアプリが Yeti の出力〔何もつないでいない端子〕へ出す音）だけをタップで取り、入力機器「モニタリングミックス」として OBS に見せる。
    // 耳で聞けるようにする音（本体イヤホンへ出す音）は取らないので、モニタリングの音量は配信に効かない。
    // タップは必ず「消音しない」で作る。Yeti の出力だけに絞っても、消音のタップがあるとこのアプリの音がイヤホンからも出なくなった（2026-11-05）
    // 通り道（Yeti）が同じで、もう作ってあれば作り直さない（作り直すと OBS の「モニタリングミックス」が機器を見失い、配信の声が消えた。2026-11-05）
    func publishMix() {
        if mixAgg != kAudioObjectUnknown && publishedFor == yetiUID { return }
        unpublishMix()
        guard let me = CA.processObject(getpid()) else { log("自分のプロセスが見つからない"); return }
        let d = CATapDescription(__processes: [NSNumber(value: me)], andDeviceUID: yetiUID, withStream: 0)
        d.name = MIX_NAME; d.isPrivate = false; d.muteBehavior = .unmuted
        guard AudioHardwareCreateProcessTap(d, &mixTap) == noErr else { log("タップを作れない"); return }
        let agg: [String: Any] = [
            kAudioAggregateDeviceNameKey: MIX_DEVICE_NAME,
            kAudioAggregateDeviceUIDKey: MIX_UID,
            kAudioAggregateDeviceIsPrivateKey: false,
            kAudioAggregateDeviceIsStackedKey: false,
            kAudioAggregateDeviceTapAutoStartKey: true,
            kAudioAggregateDeviceTapListKey: [[kAudioSubTapUIDKey: d.uuid.uuidString, kAudioSubTapDriftCompensationKey: true]],
        ]
        if AudioHardwareCreateAggregateDevice(agg as CFDictionary, &mixAgg) != noErr { log("モニタリングミックスの機器を作れない"); unpublishMix() }
        else { publishedFor = yetiUID; log("モニタリングミックスを作った（Yeti の出力へ出す配信用の音）") }
    }
    func unpublishMix() {
        if mixAgg != kAudioObjectUnknown { AudioHardwareDestroyAggregateDevice(mixAgg); mixAgg = AudioObjectID(kAudioObjectUnknown) }
        if mixTap != kAudioObjectUnknown { AudioHardwareDestroyProcessTap(mixTap); mixTap = AudioObjectID(kAudioObjectUnknown) }
    }
    // 前に動いていたこのアプリが残した「モニタリングミックス」のタップと機器を消す（強制終了されると残る）
    static func cleanup() {
        var addr = AudioObjectPropertyAddress(mSelector: kAudioHardwarePropertyTapList, mScope: kAudioObjectPropertyScopeGlobal, mElement: kAudioObjectPropertyElementMain)
        var size: UInt32 = 0
        AudioObjectGetPropertyDataSize(AudioObjectID(kAudioObjectSystemObject), &addr, 0, nil, &size)
        var ids = [AudioObjectID](repeating: 0, count: Int(size) / 4)
        AudioObjectGetPropertyData(AudioObjectID(kAudioObjectSystemObject), &addr, 0, nil, &size, &ids)
        for t in ids {
            var a = AudioObjectPropertyAddress(mSelector: kAudioTapPropertyDescription, mScope: kAudioObjectPropertyScopeGlobal, mElement: kAudioObjectPropertyElementMain)
            var d: Unmanaged<CATapDescription>?; var s = UInt32(MemoryLayout<Unmanaged<CATapDescription>?>.size)
            if AudioObjectGetPropertyData(t, &a, 0, nil, &s, &d) == noErr, let desc = d?.takeRetainedValue(), desc.name == MIX_NAME {
                log("古いタップを消す \(t)"); AudioHardwareDestroyProcessTap(t)
            }
        }
        if let dv = CA.device(uid: MIX_UID) { log("古い機器を消す \(dv)"); AudioHardwareDestroyAggregateDevice(dv) }
    }

    func stop() {
        unpublishMix(); publishedFor = ""
        stopEngine()
    }
    // ミキサー本体（エンジン。切り替え待ちも）だけを止める。モニタリングミックスは残す
    func stopEngine() {
        activeID = -1; handoffTo = -1; fade = 1; fadeTarget = 1
        pending?.destroy(); pending = nil
        active?.destroy(); active = nil
    }

    // 声が耳に届くまでのおおよその遅れ: 入力と出力それぞれの、機器の遅れ + 安全の余白 + 処理の単位
    func estimateLatency(_ i: AudioObjectID, _ o: AudioObjectID) -> Double {
        let inS = (CA.u32(i, kAudioDevicePropertyLatency, kAudioDevicePropertyScopeInput) ?? 0) + (CA.u32(i, kAudioDevicePropertySafetyOffset, kAudioDevicePropertyScopeInput) ?? 0)
        let outS = (CA.u32(o, kAudioDevicePropertyLatency, kAudioDevicePropertyScopeOutput) ?? 0) + (CA.u32(o, kAudioDevicePropertySafetyOffset, kAudioDevicePropertyScopeOutput) ?? 0)
        return Double(inS + outS + FRAMES * 2) / RATE * 1000
    }

    // 割れ止め: 絶対値 0.8 まではそのまま、超えた分だけ 1.0 に向けてなめらかに抑える（1.0 を超えない）
    @inline(__always) func softLimit(_ x: Float) -> Float {
        let a = abs(x)
        if a <= 0.8 { return x }
        let y = 0.8 + 0.2 * tanhf((a - 0.8) / 0.2)
        return x < 0 ? -y : y
    }
    // 入力は [Yeti, 伴奏のタップ] の順。Yeti の左右を混ぜた声に響き（エコーかリバーブ）を足し、伴奏を重ねて、出力の最初のバッファ（Mac 本体）に書く
    func render(_ inData: UnsafePointer<AudioBufferList>, _ outData: UnsafeMutablePointer<AudioBufferList>, _ e: Engine) {
        e.renders &+= 1
        let ins = UnsafeMutableAudioBufferListPointer(UnsafeMutablePointer(mutating: inData))
        let outs = UnsafeMutableAudioBufferListPointer(outData)
        // 切り替え待ちのエンジンは、無音を出すだけ（音の処理の中身〔響き・キー・クリップの位置〕は、鳴らしているエンジンだけが進める）
        guard e.id == activeID else { for b in outs { if let d = b.mData { memset(d, 0, Int(b.mDataByteSize)) } }; return }
        let hasBacking = e.hasBacking
        guard let ob = outs.first, let op = ob.mData?.assumingMemoryBound(to: Float.self) else { return }
        let och = Int(ob.mNumberChannels), n = Int(ob.mDataByteSize) / 4 / max(och, 1)
        // 伴奏は最後の入力（タップ）。タップがないときに、HORI のときの Yeti の入力を伴奏と取りちがえないよう、タップがあるときだけ読む
        let vb = ins.count > 0 ? ins[0] : nil, bb = hasBacking && ins.count > 1 ? ins[ins.count - 1] : nil
        let vp = vb?.mData?.assumingMemoryBound(to: Float.self), vch = Int(vb?.mNumberChannels ?? 1)
        let bp = bb?.mData?.assumingMemoryBound(to: Float.self), bch = Int(bb?.mNumberChannels ?? 2)
        let vn = vp == nil ? 0 : Int(vb!.mDataByteSize) / 4 / max(vch, 1), bn = bp == nil ? 0 : Int(bb!.mDataByteSize) / 4 / max(bch, 1)
        let em = echoMode, g = on ? gain : 0, w = reverbOn ? wet : 0, bgain = backGain, sg = streamVoice, sbg = streamBack
        // 配信用の音は、出力の最後のバッファ（Yeti）に書く
        let sb = outs.count > 1 ? outs[outs.count - 1] : nil, sp = sb?.mData?.assumingMemoryBound(to: Float.self)
        let sch = Int(sb?.mNumberChannels ?? 2), sn = sp == nil ? 0 : Int(sb!.mDataByteSize) / 4 / max(sch, 1)
        var pk: Float = 0, bpk: Float = 0
        var list: [Clip] = [], rec: Clip? = nil
        var pv: Clip? = nil
        if lock.try() { list = playClips; rec = recClip; pv = preview; lock.unlock() }
        let playing = songPlaying, dt = 1 / RATE
        var pos = songPos
        // 伴奏を先にまとめて取り出し、キーを変えているときは高さを変える（そのぶん伴奏が遅れるので、クリップと録音の位置もその分ずらす）
        let bm = min(n, KeyShifter.MAXN)
        for f in 0..<bm {
            if let bp, f < bn { backL[f] = bp[f * bch]; backR[f] = bp[f * bch + min(1, bch - 1)] } else { backL[f] = 0; backR[f] = 0 }   // 大きさは耳と配信で別にかける
        }
        let k = key
        if k != 0 {
            if !keyActive { shifter.reset(); keyActive = true }
            if shifter.semis != k { shifter.semis = k }
            shifter.process(backL, backR, bm)
        } else { keyActive = false }
        let shift = keyActive ? shifter.latency : 0
        let fs = FADE_STEP, ft = fadeTarget, rg = rootGain
        var fd = fade
        for f in 0..<n {
            if fd != ft { fd = fd < ft ? min(ft, fd + fs) : max(ft, fd - fs) }
            var raw: Float = 0
            if let vp, f < vn { for c in 0..<vch { raw += vp[f * vch + c] }; raw /= Float(vch) }
            raw *= rg
            voiceRing[voicePos & (Mixer.SPEC_RING - 1)] = raw; voicePos &+= 1
            var xl = raw * g, xr = xl   // 生の声はセンター。クリップはトラックのパンで左右に振る
            var sl = raw * sg, sr = sl  // 配信用の声（OBS の「マイク」のフェーダー）
            if playing {
                // 録音: 補正の分だけ前の位置に書く
                if let r = rec { let i = Int((pos - recComp - shift - r.start) * RATE); if i >= 0 && i < r.cap { r.buf[i] = raw; if i >= r.count { r.count = i + 1 } } }   // モニタリングの音量に左右されないよう、そのままの声を録る
                // 録ったクリップを鳴らす（生の声と同じくリバーブをかける）
                // クリップは「マイク音量」をかける前の声で録ってあるので、鳴らすときに生の声と同じ大きさ（耳は g、配信は sg）をかける。
                // 前はかけていなかったので、マイク音量を上げているほど、クリップが小さく聞こえた（2026-11-06）
                for c in list { let i = Int((pos - shift - c.start) * RATE); if i >= 0 && i < c.count { let v = c.buf[i] * c.mix, ve = v * g, vs = v * sg; xl += ve * c.panL; xr += ve * c.panR; sl += vs * c.panL; sr += vs * c.panR } }
                pos += dt
            }
            if let pv, previewIdx < pv.count { let v = pv.buf[previewIdx] * pv.mix * g; xl += v * pv.panL; xr += v * pv.panR; previewIdx += 1 }   // 試し聴きは耳だけ（生の声と同じ大きさ）
            pk = max(pk, max(abs(xl), abs(xr)))
            let bl = f < bm ? backL[f] : 0, br = f < bm ? backR[f] : 0
            bpk = max(bpk, abs(bl * bgain))
            // 割れ止めは、声（リバーブ込み）と伴奏に別々にかけてから足し、足したものにもう一度かける。どれも 0.8 までは
            // そのまま通し、それを超えたところだけ 1.0 に向けてなめらかに抑える。前は伴奏を足してから全体に tanh をかけていたので、
            // 小さい音から少しずつ縮み、伴奏が大きいほど声が伸びなかった（2026-11-05）
            let vl: Float, vr: Float
            if em { let (el, er) = echo.run(xl, xr); vl = softLimit(xl + el * w); vr = softLimit(xr + er * w) }
            else { vl = softLimit(xl + reverb.run(xl, 0) * w * 3); vr = softLimit(xr + reverb.run(xr, 1) * w * 3) }   // Freeverb の出力は小さいので 3 倍してそろえる
            let l = softLimit(vl + softLimit(bl * bgain)), r = softLimit(vr + softLimit(br * bgain))
            for c in 0..<och { op[f * och + c] = (c % 2 == 0 ? l : r) * fd }
            if let sp, f < sn {
                let fl: Float, fr: Float
                if em { let (el, er) = streamEcho.run(sl, sr); fl = sl + el * w; fr = sr + er * w }
                else { fl = sl + streamReverb.run(sl, 0) * w * 3; fr = sr + streamReverb.run(sr, 1) * w * 3 }
                let a = softLimit(softLimit(fl) + softLimit(bl * sbg)), b = softLimit(softLimit(fr) + softLimit(br * sbg))
                for c in 0..<sch { sp[f * sch + c] = (c % 2 == 0 ? a : b) * fd }
                specRing[specPos & (Mixer.SPEC_RING - 1)] = (a + b) * 0.5 * fd; specPos &+= 1
            }
        }
        fade = fd
        // 小さくし終えたら、新しいエンジンへ渡す（次からは新しいエンジンが音の処理をし、0 から大きくしていく）
        if handoffTo != -1 && fd == 0 { fadeTarget = 1; activeID = handoffTo; handoffTo = -1 }
        peak = max(peak * 0.9, pk); backPeak = max(backPeak * 0.9, bpk)
        if playing { songPos = pos }
    }

    // テレビから届いた再生位置に合わせる。少しのずれはなめらかに寄せ、大きくずれたら（位置を動かしたときなど）その位置にする
    func syncSong(time: Double, playing: Bool) {
        if !playing { songPlaying = false; songPos = time; return }
        if !songPlaying || abs(time - songPos) > 0.25 { songPos = time } else { songPos += (time - songPos) * 0.2 }
        songPlaying = true
    }
}

// ---- CoreAudio: 出力のできる機器の一覧と、音量 ----
enum Audio {
    static func str(_ d: AudioObjectID, _ sel: AudioObjectPropertySelector) -> String {
        var a = AudioObjectPropertyAddress(mSelector: sel, mScope: kAudioObjectPropertyScopeGlobal, mElement: kAudioObjectPropertyElementMain)
        var u: Unmanaged<CFString>?; var s = UInt32(MemoryLayout<Unmanaged<CFString>?>.size)
        guard AudioObjectGetPropertyData(d, &a, 0, nil, &s, &u) == noErr, let v = u?.takeRetainedValue() else { return "" }
        return v as String
    }

    static func outputs() -> [Out] {
        var addr = AudioObjectPropertyAddress(mSelector: kAudioHardwarePropertyDevices, mScope: kAudioObjectPropertyScopeGlobal, mElement: kAudioObjectPropertyElementMain)
        var size: UInt32 = 0
        AudioObjectGetPropertyDataSize(AudioObjectID(kAudioObjectSystemObject), &addr, 0, nil, &size)
        var ids = [AudioObjectID](repeating: 0, count: Int(size) / MemoryLayout<AudioObjectID>.size)
        AudioObjectGetPropertyData(AudioObjectID(kAudioObjectSystemObject), &addr, 0, nil, &size, &ids)
        return ids.compactMap { d in
            var sa = AudioObjectPropertyAddress(mSelector: kAudioDevicePropertyStreams, mScope: kAudioDevicePropertyScopeOutput, mElement: kAudioObjectPropertyElementMain)
            var ss: UInt32 = 0
            AudioObjectGetPropertyDataSize(d, &sa, 0, nil, &ss)
            let uid = str(d, kAudioDevicePropertyDeviceUID)
            // 出力のない機器と、こちらで作った仮の機器（JOYSOUND Tap など）は除く
            let name = str(d, kAudioObjectPropertyName)
            guard ss > 0, !uid.isEmpty, !uid.hasPrefix("jp.gridjapan"), !EXCLUDE.contains(where: name.contains) else { return nil }
            return Out(id: d, uid: uid, name: name)
        }
    }

    // 音量は、まとめての音量（要素 0）があればそれ、なければ左右（要素 1・2）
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

// ---- つまみ: 下端の左右に開いた 270 度の弧。上下にドラッグ、またはスクロールで回す ----
final class Knob: NSView {
    var value: Float = 0 { didSet { needsDisplay = true } }   // 0〜1
    var muted = false { didSet { needsDisplay = true } }
    var enabled = true { didSet { needsDisplay = true } }
    var onChange: ((Float) -> Void)?
    var onDoubleClick: (() -> Void)?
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
        guard enabled else { return }
        let dy = e.hasPreciseScrollingDeltas ? e.scrollingDeltaY / 300 : e.scrollingDeltaY / 50
        set(value + Float(dy))
    }
}

// 表示用の名前。macOS は MacBook 本体のイヤホンジャックの有線イヤホンを「外部ヘッドフォン」と呼ぶが、わかりにくいので言い換える
func displayName(_ n: String) -> String {
    n == "外部ヘッドフォン" || n == "External Headphones" ? "MacBook 本体イヤホン" : n
}

// ---- パレットの枠: ふちに色を付けた箱と、その色の見出し。見出しの帯をドラッグすると、パレットの中で動かせる ----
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
        o.x = max(0, o.x)                                                          // 左と上はパレットの外に出さない。右と下はどこまでも（中身が伸びてスクロールで見える）
        o.y = min(o.y, PALETTE_SIZE.height - frame.height)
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

let PALETTE_SIZE = NSSize(width: 1140, height: 720)   // 中身の大きさ（窓の大きさを変えても変わらない）

// ---- トラック名の札: クリックでそのトラックを選び（録音先）、上下にドラッグすると並びを入れ替える ----
// パンのスライダーの帯: 音量ではないので、つまみの左だけを塗らず、帯の全体を黄色にする（2026-11-05）
final class PanSliderCell: NSSliderCell {
    override func drawBar(inside rect: NSRect, flipped: Bool) {
        let r = rect.insetBy(dx: 0, dy: max(0, (rect.height - 3) / 2))
        NSColor.systemYellow.setFill()
        NSBezierPath(roundedRect: r, xRadius: r.height / 2, yRadius: r.height / 2).fill()
    }
}

final class TrackHandle: NSView {
    weak var app: App?
    var index = 0
    private var dragging: Int?                      // ドラッグ中のトラックが今いる行
    override func acceptsFirstMouse(for e: NSEvent?) -> Bool { true }
    override func draw(_ r: NSRect) {
        guard let app, index < app.tracks.count else { return }
        let t = app.tracks[index], sel = index == app.selected
        (sel ? NSColor.systemRed.withAlphaComponent(0.55) : NSColor(white: 1, alpha: 0.08)).setFill()
        NSBezierPath(roundedRect: bounds, xRadius: 4, yRadius: 4).fill()
        let attrs: [NSAttributedString.Key: Any] = [.font: NSFont.systemFont(ofSize: 11, weight: sel ? .semibold : .regular),
                                                    .foregroundColor: t.muted ? NSColor.secondaryLabelColor : NSColor.labelColor]
        ("⠿ " + t.name).draw(at: NSPoint(x: 5, y: (bounds.height - 14) / 2), withAttributes: attrs)
    }
    override func resetCursorRects() { addCursorRect(bounds, cursor: .openHand) }
    override func mouseDown(with e: NSEvent) {
        guard let app else { return }
        // 録音中は、トラックを選び直すことも並べ替えることもできない（録っているトラックの位置が変わってしまうため。2026-11-05）
        if app.recording != nil { NSSound.beep(); return }
        app.selected = index; dragging = index
        app.refreshTrackRows(); app.sendTracks()
        NSCursor.closedHand.push()
    }
    // マウスのある行へ、ドラッグ中のトラックを動かす（1 行 rowH、上がトラック 1）
    override func mouseDragged(with e: NSEvent) {
        guard let app, let from = dragging, let sv = superview else { return }
        let y = sv.convert(e.locationInWindow, from: nil).y
        let to = min(7, max(0, 7 - Int(floor((y - 24) / app.rowH))))
        guard to != from else { return }
        app.moveTrack(from, to: to)
        dragging = to
    }
    override func mouseUp(with e: NSEvent) { if dragging != nil { NSCursor.pop() }; dragging = nil }
}

// ---- 多重録音のレーン: 1 トラック分の横長の時間の帯。クリップを曲の位置どおりの箱で描き、中に声の波形を出す ----
// 縦の赤い線が今の再生位置。クリックでそのクリップを選ぶ（何もないところはその位置へ曲を動かす）。
// クリップを長押しすると、押した位置からそのクリップだけを鳴らし（試し聴き。曲を止めていても鳴る）、離すと止める。右クリックでクリップの再生 ON/OFF
final class LaneView: NSView {
    weak var app: App?
    var index = 0
    private var hold: Timer?   // 長押しの判定（0.3 秒）
    override var isFlipped: Bool { false }
    override func acceptsFirstMouse(for e: NSEvent?) -> Bool { true }
    override func scrollWheel(with e: NSEvent) { app?.laneScroll(e, convert(e.locationInWindow, from: nil).x, bounds.width) }

    override func draw(_ r: NSRect) {
        guard let app, index < app.tracks.count else { return }
        let t = app.tracks[index], w = bounds.width, v = app.view
        let selected = index == app.selected
        (selected ? NSColor(white: 0.24, alpha: 1) : NSColor(white: 0.17, alpha: 1)).setFill()
        bounds.fill()
        // 曲の終わりより後ろは濃い黒
        let endX = app.xAt(app.laneDuration, w)
        if endX < w { NSColor(white: 0.04, alpha: 1).setFill(); NSRect(x: max(0, endX), y: 0, width: w - max(0, endX), height: bounds.height).fill() }
        // 目盛りの線（目盛りと同じ間隔）
        NSColor(white: 1, alpha: 0.07).setFill()
        let step = RulerView.step(v.len, w)
        var g = (v.start / step).rounded(.up) * step
        while g < v.start + v.len { NSRect(x: app.xAt(g, w), y: 0, width: 1, height: bounds.height).fill(); g += step }
        let secPerPx = v.len / Double(w)
        for c in t.clips {
            let x0 = app.xAt(c.start, w), x1 = app.xAt(c.start + c.length, w)
            guard x1 >= 0 && x0 <= w else { continue }   // 見えていないクリップは描かない
            let rc = NSRect(x: x0, y: 2, width: max(2, x1 - x0), height: bounds.height - 4)
            // 色はクリップの ON/OFF で決める（ON は赤、OFF は灰色）。ON でも、トラックのミュートや全ミュートで鳴らない間は薄い赤にする。
            // 前は「鳴るかどうか」だけで色を決めていたので、全ミュートの間は ON も OFF も灰色になり、見分けられなかった（2026-11-06）
            let audible = c.enabled && !t.muted && !app.allMuted
            let col: NSColor = c.enabled ? .systemRed : .systemGray
            col.withAlphaComponent(audible ? 0.45 : c.enabled ? 0.2 : 0.25).setFill()
            NSBezierPath(roundedRect: rc, xRadius: 3, yRadius: 3).fill()
            // 波形: 見えている 1 ピクセルごとに、その間の声の大きさの最大を縦線で描く
            col.withAlphaComponent(audible ? 0.95 : c.enabled ? 0.55 : 0.5).setFill()
            let mid = rc.midY, h = rc.height / 2
            var px = max(0, Int(x0)); let pe = min(Int(w), Int(x1))
            while px < pe {
                let ta = v.start + Double(px) * secPerPx - c.start
                let a = max(0, Int(ta * RATE)), b = min(c.count, Int((ta + secPerPx) * RATE) + 1)
                var m: Float = 0; var i = a; let st = max(1, (b - a) / 24)
                while i < b { m = max(m, abs(c.buf[i])); i += st }
                let hh = CGFloat(min(1, m * 1.5 * c.gain * t.volume)) * h
                NSRect(x: CGFloat(px), y: mid - hh, width: 1, height: max(1, hh * 2)).fill()
                px += 1
            }
            // 長押しの試し聴き中: 鳴らし終えた部分を明るくし、今鳴っている位置に黄色い縦線
            if app.mixer.preview === c, c.count > 0 {
                let pos = c.start + Double(min(app.mixer.previewIdx, c.count)) / RATE, px = app.xAt(pos, w)
                NSColor.white.withAlphaComponent(0.22).setFill()
                NSRect(x: rc.minX, y: rc.minY, width: max(0, min(px, rc.maxX) - rc.minX), height: rc.height).fill()
                NSColor.systemYellow.setFill()
                NSRect(x: px - 1, y: 0, width: 2.5, height: bounds.height).fill()
            }
            if app.selectedClip === c {
                NSColor.white.setStroke()
                let pth = NSBezierPath(roundedRect: rc.insetBy(dx: 0.5, dy: 0.5), xRadius: 3, yRadius: 3); pth.lineWidth = 1.5; pth.stroke()
            }
        }
        // 今の再生位置
        if app.multiEnabled {
            NSColor.systemRed.setFill()
            NSRect(x: app.xAt(app.mixer.songPos, w) - 0.5, y: 0, width: 1.5, height: bounds.height).fill()
        }
    }

    override func mouseDown(with e: NSEvent) {
        guard let app, index < app.tracks.count else { return }
        let p = convert(e.locationInWindow, from: nil)
        let time = app.timeAt(p.x, bounds.width), slack = app.view.len * 4 / Double(bounds.width)
        app.selected = index
        // 録音中のクリップは選ぶ対象にしない（その上をクリックしても、再生位置を動かす）
        if let c = app.tracks[index].clips.last(where: { $0 !== app.recording && time >= $0.start && time <= $0.start + max($0.length, slack) }) {
            app.selectedClip = c
            hold?.invalidate()
            hold = Timer.scheduledTimer(withTimeInterval: 0.3, repeats: false) { [weak app] _ in app?.startPreview(c, at: time - c.start) }
        } else {
            app.selectedClip = nil
            // 曲を動かすのは再生中だけ。録音中も動かせる（録音は曲の位置に合わせて書くので、動かした先から続けて録れる。前へ飛ぶと間は無音、戻ると上書き）
            if app.multiEnabled { app.seekTo(time) }
        }
        app.showClipVol()
        app.redrawLanes()
    }
    override func mouseUp(with e: NSEvent) { hold?.invalidate(); hold = nil; app?.stopPreview() }
    // 右クリック: 短く押すとクリップの ON/OFF、0.5 秒長押しすると、そばに「このクリップを消す」のメニューを出す（2026-11-06）。
    // メニューの一番上（カーソルの位置）には選べない見出しを置く。長押しのあと離した瞬間に、消すを選んでしまわないように
    private var rightHold: Timer?, rightClip: Clip?, rightPoint = NSPoint.zero
    override func rightMouseDown(with e: NSEvent) {
        guard let app, index < app.tracks.count else { return }
        let p = convert(e.locationInWindow, from: nil)
        let time = app.timeAt(p.x, bounds.width), slack = app.view.len * 4 / Double(bounds.width)
        guard let c = app.tracks[index].clips.last(where: { time >= $0.start && time <= $0.start + max($0.length, slack) }) else { return }
        app.selected = index; app.selectedClip = c; app.showClipVol(); needsDisplay = true
        rightClip = c; rightPoint = p
        rightHold?.invalidate()
        let t = Timer(timeInterval: 0.5, repeats: false) { [weak self] _ in self?.rightHold = nil; self?.showClipMenu() }
        RunLoop.main.add(t, forMode: .common); rightHold = t
    }
    override func rightMouseUp(with e: NSEvent) {
        guard let t = rightHold else { return }   // 長押しでメニューを出したあとは何もしない
        t.invalidate(); rightHold = nil
        app?.toggleClip(); app?.showClipVol()
    }
    private func showClipMenu() {
        guard let app, let c = rightClip, app.recording !== c else { return }
        let m = NSMenu(); m.autoenablesItems = false
        let head = NSMenuItem(title: String(format: "%@ のクリップ（%d:%02d〜）", app.tracks[index].name, Int(c.start) / 60, Int(c.start) % 60), action: nil, keyEquivalent: "")
        head.isEnabled = false; m.addItem(head); m.addItem(.separator())
        let del = NSMenuItem(title: "このクリップを消す", action: #selector(App.deleteClip), keyEquivalent: ""); del.target = app; m.addItem(del)
        m.popUp(positioning: head, at: rightPoint, in: self)
    }
}

// 時間の目盛り（分:秒）。間隔は拡大の具合に合わせて 1 秒〜1 時間から選ぶ。ここでもホイールで拡大・縮小できる
final class RulerView: NSView {
    weak var app: App?
    // 目盛りが 60px 以上あくいちばん細かい間隔（1 秒〜1 時間）
    static func step(_ len: Double, _ width: CGFloat) -> Double {
        [1.0, 2, 5, 10, 15, 30, 60, 120, 300, 600, 1800, 3600].first { CGFloat($0 / len) * width >= 60 } ?? 3600
    }
    override func scrollWheel(with e: NSEvent) { app?.laneScroll(e, convert(e.locationInWindow, from: nil).x, bounds.width) }
    override func draw(_ r: NSRect) {
        guard let app else { return }
        let v = app.view, w = bounds.width, step = RulerView.step(v.len, w)
        let attrs: [NSAttributedString.Key: Any] = [.font: NSFont.monospacedDigitSystemFont(ofSize: 9, weight: .regular), .foregroundColor: NSColor.secondaryLabelColor]
        var g = (v.start / step).rounded(.up) * step
        while g < v.start + v.len {
            let x = app.xAt(g, w)
            NSColor(white: 1, alpha: 0.25).setFill(); NSRect(x: x, y: 0, width: 1, height: 4).fill()
            app.mmss(g).draw(at: NSPoint(x: x + 2, y: 0), withAttributes: attrs)
            g += step
        }
    }
}

final class App: NSObject, NSApplicationDelegate, NSTableViewDataSource, NSTableViewDelegate {
    let obs = OBS()
    let mixer = Mixer()
    let defaults = UserDefaults.standard
    var panel: NSPanel!
    var signals: [DispatchSourceSignal] = []
    var paletteRoot: NSView!, paletteDoc: NSView!
    // 枠が右や下にはみ出したら、パレットの中身を広げる（スクロールで見られる）。下は、座標の原点を下げて 0 より下も見せる
    func fitDoc() {
        let w = max(PALETTE_SIZE.width, (paletteRoot.subviews.map(\.frame.maxX).max() ?? 0) + 10)
        let below = max(0, 10 - (paletteRoot.subviews.map(\.frame.minY).min() ?? 10))
        let size = NSSize(width: w, height: PALETTE_SIZE.height + below)
        guard size != paletteRoot.frame.size || paletteRoot.bounds.minY != -below else { return }
        paletteRoot.setFrameSize(size); paletteRoot.setBoundsOrigin(NSPoint(x: 0, y: -below))
        paletteDoc.setFrameSize(size)
    }

    // 曲・操作・再生位置
    var songs: [Song] = []
    var table: NSTableView!, guide: NSSegmentedControl!, guideCheck: NSButton!, tvStatus: NSTextField!, autoReturnCheck: NSButton!
    var seek: NSSlider!, seekLabel: NSTextField!
    var lastSeek = Date.distantPast, lastState = Date.distantPast, url = ""

    // モニタリングミキサー
    var streamMode: NSButton!, fxSelect: NSPopUpButton!, fxCheck: NSButton!, fxReset: NSButton!, earSelect: NSPopUpButton!
    var roomToolTip = ""
    var gainSlider: NSSlider!, wetSlider: NSSlider!, roomSlider: NSSlider!, backSlider: NSSlider!
    var gainLabel: NSTextField!, wetLabel: NSTextField!, roomLabel: NSTextField!, backLabel: NSTextField!
    var mixStatus: NSTextField!, meter: NSLevelIndicator!, backMeter: NSLevelIndicator!
    var key = "", streamOn = false

    // 多重録音
    var songKey = "", songDuration: Double = 0
    var tracks: [Track] = []                  // いつも 8 本。表示と保存の順
    var rowH: CGFloat = 22                    // トラック 1 行の高さ（多重録音の枠を高くすると伸びる）
    var selected = 0                          // 録音先のトラック
    var selectedClip: Clip?
    var recording: Clip?, recTrack: Track?, recTicks = 0
    var recStatus: NSTextField!, recButton: NSButton!
    var multiControls: [NSControl] = [], multiEnabled = true   // multiEnabled は「録音できるか」（曲を再生している間だけ）。トラックの操作はいつでもできる
    var tvMode = "menu"
    var laneScroller: NSScroller?
    var lanes: [LaneView] = [], ruler: RulerView!, handles: [TrackHandle] = [], muteChecks: [NSButton] = [], volSliders: [NSSlider] = [], panSliders: [NSSlider] = []
    var clipVol: NSSlider!, clipVolLabel: NSTextField!, allMuteCheck: NSButton!
    var allMuted: Bool { get { defaults.bool(forKey: "multiAllMute") } set { defaults.set(newValue, forKey: "multiAllMute") } }
    @objc func allMuteChanged() { allMuted = allMuteCheck.state == .on; pushClips(); redrawLanes(); log("多重録音: 全ミュート \(allMuted ? "ON" : "OFF")") }
    // 多重録音の時間の長さは、選んでいる曲の長さ（曲の一覧に入れてある長さ。なければテレビから届いた長さ）
    var laneDuration: Double {
        if let sec = songs.first(where: { $0.title == songKey })?.seconds, sec > 0 { return sec }
        return songDuration > 0 ? songDuration : 60
    }
    // レーン全体の長さ: 曲の長さより少し長く取る（1 割、最低 10 秒）。曲の終わりより後ろは濃い黒で描く
    var laneSpan: Double { let d = laneDuration; return d + max(10, d * 0.1) }
    // レーンに表示する時間の範囲。ホイールで拡大（2 秒まで）・縮小（全体まで）、横スクロールバーかトラックパッドの左右で動かす（全部のレーンと目盛りで共通）
    var viewStart: Double = 0, viewLen: Double = 0      // viewLen が 0 なら全体
    var view: (start: Double, len: Double) {
        let span = laneSpan, len = viewLen > 0 ? min(viewLen, span) : span
        return (min(max(0, viewStart), max(0, span - len)), len)
    }
    func timeAt(_ x: CGFloat, _ width: CGFloat) -> Double { let v = view; return v.start + Double(x / width) * v.len }
    func xAt(_ t: Double, _ width: CGFloat) -> CGFloat { let v = view; return CGFloat((t - v.start) / v.len) * width }
    // ホイール: 上下は拡大・縮小（マウスの位置を中心に）、左右は移動
    func laneScroll(_ e: NSEvent, _ x: CGFloat, _ width: CGFloat) {
        let v = view
        let dx = e.hasPreciseScrollingDeltas ? e.scrollingDeltaX : e.scrollingDeltaX * 8
        let dy = e.hasPreciseScrollingDeltas ? e.scrollingDeltaY : e.scrollingDeltaY * 8
        if abs(dx) > abs(dy) || e.modifierFlags.contains(.shift) {
            let d = abs(dx) > abs(dy) ? dx : dy
            viewStart = v.start - Double(d / width) * v.len; viewLen = v.len
        } else {
            let at = timeAt(x, width)
            let len = min(laneSpan, max(2, v.len * pow(1.01, Double(-dy))))   // 上に回すと拡大、下に回すと縮小（全体まで）
            viewStart = at - Double(x / width) * len; viewLen = len >= laneSpan ? 0 : len
        }
        viewStart = view.start
        redrawLanes(); sendTracksSoon()
    }
    // 横スクロールバー: つまみの幅は「見えている長さ ÷ 曲の長さ」、位置は表示の開始位置
    func updateScroller() {
        guard let sc = laneScroller else { return }
        let v = view, dur = laneSpan
        sc.knobProportion = CGFloat(v.len / dur)
        sc.doubleValue = dur - v.len > 0 ? v.start / (dur - v.len) : 0
        sc.isEnabled = v.len < dur - 0.01
    }
    @objc func scrolled(_ sc: NSScroller) {
        let v = view, dur = laneSpan
        switch sc.hitPart {
        case .decrementPage: viewStart = v.start - v.len * 0.9
        case .incrementPage: viewStart = v.start + v.len * 0.9
        default: viewStart = sc.doubleValue * (dur - v.len)
        }
        viewLen = v.len >= dur ? 0 : v.len
        viewStart = view.start
        redrawLanes(); sendTracksSoon()
    }

    // カラオケモニタ出力
    var popup: NSPopUpButton!, knob: Knob!, monNote: NSTextField!
    var outs: [Out] = [], current: Out?, lastTouch = Date.distantPast, beforeMute: Float = 0.5
    var preferredUID: String? { defaults.string(forKey: "preferredUID") }
    var preferredName: String? { defaults.string(forKey: "preferredName") }
    let target = OBSDIR.appendingPathComponent("monitor_output/target.txt")
    let applied = OBSDIR.appendingPathComponent("monitor_output/applied.txt")

    func applicationDidFinishLaunching(_ n: Notification) {
        songs = (try? JSONDecoder().decode([Song].self, from: Data(contentsOf: SONGS_URL))) ?? []
        panel = NSPanel(contentRect: NSRect(origin: .zero, size: PALETTE_SIZE),
                        styleMask: [.titled, .closable, .resizable, .utilityWindow, .nonactivatingPanel], backing: .buffered, defer: false)
        panel.title = "歌っちゃ王"
        panel.level = .normal   // いつも手前にはしない（OBS が前に出たときだけ上に出す）
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        panel.hidesOnDeactivate = false
        panel.isReleasedWhenClosed = false
        // 窓の大きさは変えられる。中身は決まった大きさのまま左上に置き、窓より大きい分はスクロールで見る
        panel.minSize = NSSize(width: 320, height: 200)
        let scroll = NSScrollView(frame: NSRect(origin: .zero, size: PALETTE_SIZE))
        scroll.hasVerticalScroller = true; scroll.hasHorizontalScroller = true; scroll.autohidesScrollers = true
        scroll.drawsBackground = false; scroll.autoresizingMask = [.width, .height]
        let doc = FlippedView(frame: NSRect(origin: .zero, size: PALETTE_SIZE))
        let root = NSView(frame: NSRect(origin: .zero, size: PALETTE_SIZE))   // 枠はこの中に、左下を原点にして置く
        doc.addSubview(root)
        scroll.documentView = doc
        panel.contentView = scroll
        buildSongs(makeBox(root, "曲を選ぶ", .systemPink, NSRect(x: 10, y: 544, width: 250, height: 166)))
        buildControls(makeBox(root, "操作", .systemOrange, NSRect(x: 270, y: 534, width: 330, height: 176)))
        buildSeek(makeBox(root, "再生位置", .systemGreen, NSRect(x: 270, y: 390, width: 330, height: 134), resizableX: true))
        // 2026-11-05 に名前を変えた。覚えている位置と大きさは引き継ぐ
        for p in ["box.", "boxh.", "boxw."] where defaults.object(forKey: p + "モニタリングミキサー") == nil {
            if let o = defaults.object(forKey: p + "モニタリングミキサー") { defaults.set(o, forKey: p + "モニタリングミキサー"); defaults.removeObject(forKey: p + "モニタリングミキサー") }
        }
        buildMixer(makeBox(root, "モニタリングミキサー", .systemTeal, NSRect(x: 610, y: 350, width: 310, height: 360)))
        // 枠の名前を「モニター出力」から変えた（2026-11-05）。覚えている位置と大きさは名前に付くので、新しい名前へ移す
        for p in ["box.", "boxh.", "boxw."] where defaults.object(forKey: p + "カラオケモニタ出力") == nil {
            if let o = defaults.object(forKey: p + "モニター出力") { defaults.set(o, forKey: p + "カラオケモニタ出力"); defaults.removeObject(forKey: p + "モニター出力") }
        }
        let mon = makeBox(root, "カラオケモニタ出力", .systemPurple, NSRect(x: 930, y: 420, width: 200, height: 290), resizableY: true)
        buildMonitor(mon)
        for c in mon.subviews { c.autoresizingMask = [.minYMargin] }   // 高さを変えても、中の部品は上に付いたまま大きさも変えない
        buildKey(makeBox(root, "キー", .systemYellow, NSRect(x: 930, y: 254, width: 200, height: 160)))
        buildBgm(makeBox(root, "停止中BGM", .systemBrown, NSRect(x: 803, y: 388, width: 200, height: 122)))
        watchOBSFront()
        buildMulti(makeBox(root, "多重録音（8 トラック）", .systemRed, NSRect(x: 10, y: 10, width: 860, height: 294), resizableX: true, resizableY: true))
        // 前に変えた幅に戻す（中身を作ったあとに広げて、中身も一緒に伸ばす）
        for case let b as DragBox in root.subviews where b.resizableX {
            if let w = defaults.object(forKey: "boxw." + b.key) as? Double { b.setFrameSize(NSSize(width: max(b.minWidth, w), height: b.frame.height)) }
        }
        for case let b as DragBox in root.subviews where b.resizableY {   // 前に変えた高さ（位置は保存してあるので、左下を動かさずに高さだけ戻す）
            if let h = defaults.object(forKey: "boxh." + b.key) as? Double { b.setFrameSize(NSSize(width: b.frame.width, height: max(b.minHeight, h))); b.onResize?() }
        }
        paletteRoot = root; paletteDoc = doc
        for case let b as DragBox in root.subviews { b.onChange = { [weak self] in self?.fitDoc() } }
        // 枠の中のどこをクリックしても（ボタンやスライダーの上でも）、その枠をいちばん手前に出す
        NSEvent.addLocalMonitorForEvents(matching: .leftMouseDown) { [weak self] e in
            guard let self, e.window === self.panel, let cv = self.panel.contentView,
                  var v = cv.hitTest(cv.superview?.convert(e.locationInWindow, from: nil) ?? e.locationInWindow) else { return e }
            while !(v is DragBox), let sv = v.superview { v = sv }
            if let box = v as? DragBox, let sv = box.superview, sv.subviews.last !== box { sv.addSubview(box, positioned: .above, relativeTo: nil) }
            return e
        }
        fitDoc()

        // 前回動かした位置（左下の座標）を覚えて戻す
        panel.center()
        if let p = defaults.array(forKey: "paletteOrigin") as? [Double], p.count == 2 { panel.setFrameOrigin(NSPoint(x: p[0], y: p[1])) }
        if let z = defaults.array(forKey: "paletteSize") as? [Double], z.count == 2 { panel.setContentSize(NSSize(width: z[0], height: z[1])) }
        NotificationCenter.default.addObserver(forName: NSWindow.didResizeNotification, object: panel, queue: .main) { [weak self] _ in
            guard let self, let c = self.panel.contentView else { return }
            self.defaults.set([c.frame.width, c.frame.height], forKey: "paletteSize")
            let o = self.panel.frame.origin; self.defaults.set([o.x, o.y], forKey: "paletteOrigin")
        }
        NotificationCenter.default.addObserver(forName: NSWindow.didMoveNotification, object: panel, queue: .main) { [weak self] _ in
            guard let o = self?.panel.frame.origin else { return }
            self?.defaults.set([o.x, o.y], forKey: "paletteOrigin"); self?.defaults.synchronize()
        }

        // フォーカスの枠（青い輪）は出さない。多重録音のスライダーやチェックは、0.1 秒ごとの描き直しや行の高さの変更で動くので、
        // 枠が前の位置に残骸として残っていた（2026-11-05）。キーボードで操作する部品はないので、どの部品でも枠を消す
        func noFocusRing(_ v: NSView) { v.focusRingType = .none; v.subviews.forEach(noFocusRing) }
        if let c = panel.contentView { noFocusRing(c) }

        obs.onState = { [weak self] s in if !s.isEmpty { self?.tvStatus.stringValue = s } }
        obs.onEvent = { [weak self] e in self?.tvState(e) }
        obs.onScene = { [weak self] n in self?.sceneChanged(n) }
        obs.onOutput = { [weak self] on in self?.obsOutputOn = on; self?.updateLive() }   // 公開版: OBS が配信・録画をしている間も、キーを原曲に固定する
        obs.connect()
        Mixer.cleanup()
        // 強制終了の合図（SIGTERM など）を受けたら、タップと機器を消し、OBS を元に戻してから終わる
        for sig in [SIGTERM, SIGINT, SIGHUP] {
            signal(sig, SIG_IGN)
            let src = DispatchSource.makeSignalSource(signal: sig, queue: .main)
            // terminate はメインのキューの外で呼ぶ（キューの中で呼ぶと、終了前の待ち asyncAfter が後ろに並んだまま回らず、固まる）
            src.setEventHandler { RunLoop.main.perform(inModes: [.common]) { NSApp.terminate(nil) } }
            src.resume(); signals.append(src)
        }
        // 機器がつながったり切れたりしたら、モニターの出力先の一覧を見直す
        var addr = AudioObjectPropertyAddress(mSelector: kAudioHardwarePropertyDevices, mScope: kAudioObjectPropertyScopeGlobal, mElement: kAudioObjectPropertyElementMain)
        AudioObjectAddPropertyListenerBlock(AudioObjectID(kAudioObjectSystemObject), &addr, .main) { [weak self] _, _ in
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) { self?.devicesChanged() }   // つながった直後は少し待つ
        }
        devicesChanged(force: true)
        mixCheck()
        Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] _ in self?.mixCheck() }
        Timer.scheduledTimer(withTimeInterval: 2, repeats: true) { [weak self] _ in self?.poll() }
        Timer.scheduledTimer(withTimeInterval: 0.5, repeats: true) { [weak self] _ in self?.monRefresh() }
        RunLoop.main.add(Timer(timeInterval: 0.2, repeats: true) { [weak self] _ in self?.refreshRootGain() }, forMode: .common)   // 汎用パレットのマイク音量を声の入口にかける
        // 録音の進み具合とメーターは、スライダーをドラッグしている間も動かす（.common に登録する。scheduledTimer は .default だけで、
        // ドラッグ中は止まり、モニタリング音声を動かしながら声のメーターを見られなかった。2026-11-05）
        RunLoop.main.add(Timer(timeInterval: 0.1, repeats: true) { [weak self] _ in self?.recTick() }, forMode: .common)
        RunLoop.main.add(Timer(timeInterval: 0.05, repeats: true) { [weak self] _ in
            guard let self else { return }
            self.meter.doubleValue = Double(self.mixer.peak); self.backMeter.doubleValue = Double(self.mixer.backPeak)
            // OBS の部屋の表示（カラオケ中だけ出る）へ、0.1 秒ごとに送る
            // 0.05 秒ごとに送る（タブレットの棒を、配信の音の周波数で動かすため。前は 0.1 秒ごと）
            if self.obs.ready && self.mixer.running {
                let spec = self.spectrum.bands(self.mixer.specRing, Mixer.SPEC_RING, self.mixer.specPos)
                let pitch = self.pitchDetector.midi(self.mixer.voiceRing, Mixer.SPEC_RING, self.mixer.voicePos)
                let gdb = (self.gainSlider.doubleValue * 10).rounded() / 10
                self.obs.request("BroadcastCustomEvent", ["eventData": ["to": "utachaoh_mix", "mic": Double(self.mixer.peak), "kar": Double(self.mixer.backPeak),
                    "micDb": gdb == 0 ? 0 : gdb, "karDb": (self.backSlider.doubleValue * 2).rounded() / 2, "viaMixer": self.streamMode.state == .on,
                    "fxOn": self.fxCheck.state == .on, "fxName": FX[max(0, self.fxSelect.indexOfSelectedItem)].title,
                    "fxDb": (self.wetSlider.doubleValue * 2).rounded() / 2, "fxSec": self.fxSeconds, "spec": spec,
                    "pitch": pitch.map { ($0 * 100).rounded() / 100 } ?? -1]])   // 声の高さ（MIDI の音の番号。-1 は高さなし）
            }
        }, forMode: .common)
    }

    // 窓を隠しても（× で閉じても）アプリは終わらない。モニタリングと配信モードを続け、ルーム_歌っちゃ王練習部屋 に切り替えるとまた窓を出す
    func applicationShouldTerminateAfterLastWindowClosed(_ s: NSApplication) -> Bool { false }
    func watchOBSFront() {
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
            // OBS の窓は知らせのあとで前に出てくるので、少しずつ遅らせて何回か前に出す（隠しているシーンでは出さない）
            // × で閉じて隠れていても、歌っちゃ王の部屋を表示しているなら戻ってくる（ほかのシーンでは出さない）
            for d in [0.05, 0.3, 0.8] { DispatchQueue.main.asyncAfter(deadline: .now() + d) { guard let self, self.inRoom else { return }; self.panel.orderFrontRegardless() } }
        }
    }
    // 窓は、OBS で ルーム_歌っちゃ王練習部屋 を表示している間だけ出す。ほかのシーンでは隠す（アプリは動いたまま。モニタリングと配信モードも続く）
    // 歌っちゃ王の部屋の外では、響きを効かせない（選んだ種類は変えない。部屋に戻ると、選んだとおりに戻る）
    var inRoom = false
    func sceneChanged(_ name: String) {
        if name == SCENE { panel.orderFrontRegardless() } else { panel.orderOut(nil) }
        inRoom = name == SCENE
        mixer.reverbOn = fxCheck.state == .on && inRoom
        mixCheck()   // 1 秒ごとの定期確認を待たず、すぐ動かす（部屋を出ても、最大 1 秒ミキサーが鳴り続けた。2026-11-07。JOYSOUND パレットも同じ）
    }
    func applicationShouldTerminate(_ s: NSApplication) -> NSApplication.TerminateReply {
        // 配信モードを元に戻してから終わる（OBS への送信を少し待つ）
        guard streamOn else { mixer.stop(); return .terminateNow }
        setStream(false)
        RunLoop.main.add(Timer(timeInterval: 0.8, repeats: false) { _ in self.mixer.stop(); s.reply(toApplicationShouldTerminate: true) }, forMode: .common)
        return .terminateLater
    }

    func label(_ v: NSView, _ text: String, _ frame: NSRect, size: CGFloat = 12) -> NSTextField {
        let l = NSTextField(labelWithString: text); l.frame = frame; l.font = .systemFont(ofSize: size); v.addSubview(l); return l
    }
    func button(_ v: NSView, _ title: String, _ action: Selector, _ frame: NSRect) -> NSButton {
        let b = NSButton(title: title, target: self, action: action); b.frame = frame; b.bezelStyle = .rounded; v.addSubview(b); return b
    }

    // ==== 曲を選ぶ ====
    func buildSongs(_ v: NSView) {
        table = NSTableView()
        let col = NSTableColumn(identifier: .init("t")); col.width = 176; table.addTableColumn(col)
        table.headerView = nil; table.rowHeight = 18; table.intercellSpacing = NSSize(width: 3, height: 1); table.style = .plain   // 1 行 19px。上下の余白を付けない見た目
        table.dataSource = self; table.delegate = self
        table.target = self; table.doubleAction = #selector(playSelected)
        let scroll = NSScrollView(frame: NSRect(x: 8, y: 6, width: 198, height: 133))   // テレビの曲リストと同じ 7 曲分（19px × 7）。右に ▲▼ のボタン
        scroll.contentInsets = NSEdgeInsetsZero; scroll.automaticallyAdjustsContentInsets = false
        scroll.documentView = table; scroll.hasVerticalScroller = true; scroll.borderType = .noBorder
        v.addSubview(scroll)
        // ▲▼: 1 曲ずつカーソルを動かす（パレットの一覧とテレビの選曲画面の両方がスクロールする。2026-12-01）
        let upB = button(v, "▲", #selector(songUp), NSRect(x: 210, y: 73, width: 34, height: 66)); upB.bezelStyle = .regularSquare; upB.toolTip = "1 曲上へ"
        let downB = button(v, "▼", #selector(songDown), NSRect(x: 210, y: 6, width: 34, height: 66)); downB.bezelStyle = .regularSquare; downB.toolTip = "1 曲下へ"
        // 見出しの右に「ガイドメロ あり」。操作の枠の「ガイドメロ あり／なし」と同じもの（どちらを変えても両方がそろう）
        guideCheck = NSButton(checkboxWithTitle: "ガイドメロ あり", target: self, action: #selector(guideChecked))
        guideCheck.frame = NSRect(x: 130, y: 142, width: 114, height: 18); guideCheck.controlSize = .small; guideCheck.font = .systemFont(ofSize: 11)
        guideCheck.state = .off; guideCheck.autoresizingMask = [.minYMargin]
        v.addSubview(guideCheck)
        if songs.isEmpty { tvStatusLater = "曲の一覧が読めません" }
    }
    var tvStatusLater = ""
    func numberOfRows(in t: NSTableView) -> Int { songs.count }
    func tableView(_ t: NSTableView, viewFor c: NSTableColumn?, row: Int) -> NSView? {
        let f = NSTextField(labelWithString: String(format: "%02d  ", row + 1) + songs[row].title)
        f.font = .systemFont(ofSize: 12); return f
    }
    @objc func songUp() { moveSong(-1) }
    @objc func songDown() { moveSong(1) }
    func moveSong(_ d: Int) {   // 選んでいる曲を d 曲ずらす（端で止まる）。選び直すと tableViewSelectionDidChange がテレビのカーソルを動かす
        guard !songs.isEmpty else { return }
        let r = max(0, min(songs.count - 1, (table.selectedRow < 0 ? 0 : table.selectedRow + d)))
        table.selectRowIndexes(IndexSet(integer: r), byExtendingSelection: false); table.scrollRowToVisible(r)
    }
    func tableViewSelectionDidChange(_ n: Notification) {   // クリック・上下キー・▲▼でテレビのカーソルを動かす
        guard table.selectedRow >= 0 else { return }
        obs.tv(["cmd": "select", "index": table.selectedRow, "guide": guide.selectedSegment == 0])
        if recording == nil, !mixer.songPlaying, songs[table.selectedRow].title != songKey { loadTracks(songs[table.selectedRow].title) }   // 止めていても、選んだ曲のトラックを触れる
    }

    // ==== 操作 ====
    func buildControls(_ v: NSView) {
        tvStatus = NSTextField(wrappingLabelWithString: tvStatusLater)
        tvStatus.frame = NSRect(x: 12, y: 123, width: 306, height: 30); tvStatus.font = .systemFont(ofSize: 12)
        v.addSubview(tvStatus)
        guide = NSSegmentedControl(labels: ["ガイドメロ あり", "なし"], trackingMode: .selectOne, target: self, action: #selector(guideChanged))
        guide.frame = NSRect(x: 12, y: 97, width: 306, height: 24); guide.selectedSegment = 1   // 既定は「なし」
        v.addSubview(guide)
        // 曲が終わったら選曲画面に戻るか。OFF のときは、寄ったまま最後の絵で止める（■ 停止で戻る）。選んだ方は覚える
        autoReturnCheck = NSButton(checkboxWithTitle: "曲が終了したら自動的に戻る", target: self, action: #selector(autoReturnChanged))
        autoReturnCheck.frame = NSRect(x: 12, y: 75, width: 306, height: 18); autoReturnCheck.font = .systemFont(ofSize: 12)
        autoReturnCheck.state = defaults.object(forKey: "autoReturn") as? Bool ?? true ? .on : .off
        autoReturnCheck.toolTip = "OFF のときは、曲が終わっても選曲画面に戻らず、寄ったまま止まる（■ 停止で戻る。⏯ でもう一度最初から）"
        v.addSubview(autoReturnCheck)
        _ = button(v, "▶ 最初から", #selector(playSelected), NSRect(x: 12, y: 38, width: 98, height: 34))
        _ = button(v, "⏯ 一時停止", #selector(pause), NSRect(x: 116, y: 38, width: 98, height: 34))
        _ = button(v, "■ 停止", #selector(stop), NSRect(x: 220, y: 38, width: 98, height: 34))
        _ = button(v, "この部屋を表示", #selector(showScene), NSRect(x: 12, y: 6, width: 150, height: 28))
        let copy = button(v, "動画の URL をコピー", #selector(copyURL), NSRect(x: 168, y: 6, width: 150, height: 28))
        copy.toolTip = "歌っちゃ王を無償で使うときは、配信の説明欄かコメントに使った動画の URL を書く"
    }
    // 曲を流し始めるたびに、キーは原曲に戻す（キーは流している間に変える）
    @objc func playSelected() { endRecording("最初から流した"); setKey(0); obs.tv(["cmd": "play", "index": max(0, table.selectedRow), "guide": guide.selectedSegment == 0]) }
    @objc func pause() { endRecording("一時停止した"); obs.tv(["cmd": "pause"]) }
    var multiPlay: NSButton!
    @objc func multiPlayPressed() { if tvMode == "menu" { playSelected() } else { pause() } }
    // 多重録音の再生ボタンの名前を、テレビの状態に合わせる（流している間は「一時停止」）
    func showMultiPlay() { setTitle(multiPlay, tvMode == "playing" ? "⏸ 一時停止" : "▶ 再生") }
    @objc func autoReturnChanged() {
        defaults.set(autoReturnCheck.state == .on, forKey: "autoReturn")
        obs.tv(["cmd": "autoReturn", "on": autoReturnCheck.state == .on])
    }
    @objc func stop() { endRecording("停止した"); obs.tv(["cmd": "stop"]) }
    @objc func guideChanged() {
        guideCheck.state = guide.selectedSegment == 0 ? .on : .off
        obs.tv(["cmd": "select", "index": max(0, table.selectedRow), "guide": guide.selectedSegment == 0])
    }
    @objc func guideChecked() { guide.selectedSegment = guideCheck.state == .on ? 0 : 1; guideChanged() }
    @objc func showScene() { obs.request("SetCurrentProgramScene", ["sceneName": SCENE]) }
    @objc func copyURL() {
        guard !url.isEmpty else { return }
        NSPasteboard.general.clearContents(); NSPasteboard.general.setString(url, forType: .string)
        tvStatus.stringValue = "コピーしました: \(url)"
    }

    // ==== 再生位置 ====
    func buildSeek(_ v: NSView) {
        seekLabel = NSTextField(labelWithString: "0:00 / 0:00")
        seekLabel.frame = NSRect(x: 12, y: 72, width: 306, height: 36); seekLabel.alignment = .center; seekLabel.autoresizingMask = [.width]
        seekLabel.font = .monospacedDigitSystemFont(ofSize: 30, weight: .semibold)
        v.addSubview(seekLabel)
        seek = NSSlider(value: 0, minValue: 0, maxValue: 1, target: self, action: #selector(seeked))
        seek.frame = NSRect(x: 12, y: 44, width: 306, height: 24); seek.isContinuous = false; seek.isEnabled = false; seek.autoresizingMask = [.width]
        v.addSubview(seek)
        _ = button(v, "◀ 10 秒", #selector(back10), NSRect(x: 12, y: 8, width: 100, height: 30))
        button(v, "10 秒 ▶", #selector(fwd10), NSRect(x: 218, y: 8, width: 100, height: 30)).autoresizingMask = [.minXMargin]   // 右に寄せたまま
    }
    func mmss(_ s: Double) -> String { String(format: "%d:%02d", Int(s) / 60, Int(s) % 60) }
    @objc func seeked() { endRecording("再生位置を動かした"); lastSeek = Date(); obs.tv(["cmd": "seek", "time": seek.doubleValue]); seekLabel.stringValue = "\(mmss(seek.doubleValue)) / \(mmss(seek.maxValue))" }
    @objc func back10() { guard seek.isEnabled else { return }; seek.doubleValue = max(0, seek.doubleValue - 10); seeked() }
    @objc func fwd10() { guard seek.isEnabled else { return }; seek.doubleValue = min(seek.maxValue, seek.doubleValue + 10); seeked() }

    // テレビからの状態
    func tvState(_ e: [String: Any]) {
        if e["from"] as? String == "general_palette", let on = e["live"] as? Bool { generalLive = on; updateLive(); return }   // 汎用パレットの「配信中」
        if e["from"] as? String == "utachaoh_bgm" { bgmState(e); return }

        guard e["from"] as? String == "utachaoh_tv" else { return }
        lastState = Date()
        if let u = e["url"] as? String, !u.isEmpty { url = u }
        let mode = e["mode"] as? String ?? "menu", title = e["title"] as? String ?? ""
        let t = e["time"] as? Double ?? 0, d = e["duration"] as? Double ?? 0
        tvStatus.stringValue = switch mode {
        case "playing": "再生中: \(title)"
        case "paused": "一時停止: \(title)"
        case "ended": "終わりました: \(title)（■ 停止で選曲に戻る）"
        default: "選曲中（ダブルクリックか ▶ 最初から で流す）"
        }
        mixer.syncSong(time: t, playing: mode == "playing")
        setMultiEnabled(mode != "menu")
        if mode != tvMode { tapBackoff = 2; tapBlockedUntil = .distantPast }   // テレビの状態が変わったら、伴奏のタップの待ちを 2 秒からやり直す
        tvMode = mode; tvTime = t
        if multiPlay != nil { showMultiPlay() }
        if (mode == "menu" || mode == "ended") && recording != nil { finishRecording() }
        // テレビを読み込み直したときなど、自動で戻るかの設定をそろえる
        if let ar = e["autoReturn"] as? Bool, ar != (autoReturnCheck.state == .on) { obs.tv(["cmd": "autoReturn", "on": autoReturnCheck.state == .on]) }
        songDuration = d
        if let i = e["index"] as? Int, i < songs.count, songs[i].title != songKey { loadTracks(songs[i].title) }
        seek.isEnabled = mode != "menu"
        if let tk = e["key"] as? Int, tk != mixer.key { obs.tv(["cmd": "key", "key": mixer.key]) }   // テレビを読み込み直したときなど、キーの表示をそろえる
        // ガイドメロのあり・なしは、曲を流している間（一時停止を含む）は変えられない。テレビが使っている方に合わせて見せる
        guide.isEnabled = mode == "menu"; guideCheck.isEnabled = mode == "menu"
        if mode != "menu", let g = e["guide"] as? Bool { guide.selectedSegment = g ? 0 : 1; guideCheck.state = g ? .on : .off }
        if mode == "menu" { seek.doubleValue = 0; seekLabel.stringValue = "0:00 / 0:00" }
        else if d > 0, Date().timeIntervalSince(lastSeek) > 1.5 {
            seek.maxValue = d; seek.doubleValue = t; seekLabel.stringValue = "\(mmss(t)) / \(mmss(d))"
        }
        if mode == "menu", let i = e["index"] as? Int, i != table.selectedRow, i < songs.count {
            table.selectRowIndexes([i], byExtendingSelection: false); table.scrollRowToVisible(i)
        }
    }
    // テレビ（ブラウザソース）は表示中のときだけ動く。返事がなければ知らせる
    func poll() {
        guard obs.ready else { return }
        obs.tv(["cmd": "hello"])
        obs.request("BroadcastCustomEvent", ["eventData": ["to": "utachaoh_bgm", "cmd": "enable", "on": bgmCheck.state == .on]])   // BGM のページを読み込み直しても、すぐ合う
        sendTracks()   // テレビを読み込み直したときのために、ときどき送る
        refreshBgm()
        if Date().timeIntervalSince(lastState) > 5 { tvStatus.stringValue = "テレビから返事がありません。「この部屋を表示」で \(SCENE) を出してください" }
    }

    // ==== モニタリングミキサー ====
    func buildMixer(_ v: NSView) {
        earSelect = NSPopUpButton(frame: NSRect(x: 10, y: 302, width: 290, height: 26), pullsDown: false)
        earSelect.addItems(withTitles: EARS.map(\.title)); earSelect.target = self; earSelect.action = #selector(earChanged)
        earSelect.selectItem(at: EARS.firstIndex { $0.key == defaults.string(forKey: "ear") } ?? 1)
        earSelect.toolTip = "モニタリング（伴奏＋声＋リバーブ）を聞く機器"
        v.addSubview(earSelect)
        // 2026-11-05 に「配信モード」から改名。「OFF＝配信していない」と読めてしまったため。ON のとき、配信に乗る声と伴奏を、このミキサーが混ぜた音（モニタリングミックス）から出す
        streamMode = NSButton(checkboxWithTitle: "モニタリングミキサーの調整で配信する", target: self, action: #selector(streamToggled))
        streamMode.toolTip = "ON: 配信に乗る声と伴奏を、このミキサーで混ぜた音から出す（マイク音量・カラオケ音量のバランス、響き、キー、耳で聞くタイミングのまま配信に出る。配信全体の大きさは OBS の「モニタリングミックス」のフェーダー）。OFF: OBS のマイクと伴奏を、それぞれ直接配信に出す（大きさは OBS のフェーダー）"
        streamMode.frame = NSRect(x: 10, y: 278, width: 290, height: 22)
        // 常に ON（2026-11-06）。声もカラオケも、ミキサーで設定した音量・響き・キーのまま OBS（モニタリングミックス）に渡し、YouTube の配信に使う。
        // 前は ON/OFF を選べて、JOYSOUND パレットは既定が OFF だった（OFF の間は、配信の声と伴奏がミキサーを通らず、OBS のフェーダーの音量のまま出た）。
        // チェックはグレーにして動かせない。部屋の外・聞く機器なし・マイクなしで止めたときの「配信モードを切る」処理は、これまでどおり働く
        streamMode.state = .on; streamMode.isEnabled = false
        defaults.set(true, forKey: "stream")
        v.addSubview(streamMode)
        func row(_ y: CGFloat, _ min: Double, _ max: Double, _ key: String, _ def: Double) -> (NSSlider, NSTextField) {
            let l = label(v, "", NSRect(x: 10, y: y + 22, width: 180, height: 16))
            let s = NSSlider(value: defaults.object(forKey: key) as? Double ?? def, minValue: min, maxValue: max, target: self, action: #selector(mixChanged))
            s.frame = NSRect(x: 10, y: y, width: 290, height: 22); s.isContinuous = true
            v.addSubview(s); return (s, l)
        }
        // モニタリング音声（モニタリングの声の大きさ。2026-11-05 に「声の大きさ」から改名）は dB（-20〜+20 dB。0 dB がそのまま）。前は倍率（0〜300%）だったが、耳は大きさを対数で感じるので、
        // 300%（+9.5 dB）でも 2 倍弱にしか聞こえなかった（2026-11-05）。前の倍率を覚えていれば dB に直して引き継ぐ
        if defaults.object(forKey: "gainDb") == nil, let old = defaults.object(forKey: "gain") as? Double {
            defaults.set(min(24, max(-20, 20 * log10(max(old, 0.1)))), forKey: "gainDb")
        }
        (gainSlider, gainLabel) = row(234, -20, 24, "gainDb", 0)   // 上限を +20 から +24 dB に（1.2 倍。2026-11-07。歌っちゃ王パレットも同じ）
        gainSlider.toolTip = "マイク音量: モニタリングで聞く自分の声の大きさ（dB）。「モニタリングミキサーの調整で配信する」が ON なら、配信の声もこの大きさになる。+6 dB で振幅 2 倍、+10 dB でおよそ 2 倍の大きさに聞こえ、+20 dB で振幅 10 倍"
        // 声の大きさを 0 dB に戻す
        let gainReset = NSButton(title: "リセット", target: self, action: #selector(gainResetPressed)); gainReset.bezelStyle = .rounded; gainReset.controlSize = .small
        gainReset.frame = NSRect(x: 220, y: 254, width: 80, height: 20); gainReset.toolTip = "マイク音量を 0 dB に戻す"
        v.addSubview(gainReset)
        // 並びは モニタリング音声 → 伴奏の大きさ → 声・伴奏のメーター → マイクフィルタ（種類）→ 響きの量 → 響きの長さ（2026-11-05 に並べ替えた）
        // カラオケ音量は dB（-30〜+6 dB。0 dB が原音どおり。+6 dB が前の 200%）。マイク音量とそろえた（2026-11-05）。前の倍率（back、0〜2）を覚えていれば dB に直して引き継ぐ
        if defaults.object(forKey: "backDb") == nil, let old = defaults.object(forKey: "back") as? Double {
            defaults.set(min(7.2, max(-30, 20 * log10(max(old, 0.03)))), forKey: "backDb")
        }
        (backSlider, backLabel) = row(192, -30, 7.2, "backDb", 0)   // 上限を +6 から +7.2 dB に（1.2 倍。2026-11-07。歌っちゃ王パレットも同じ）
        // マイクフィルタ: モニタリングと配信モードの声に響きをかけるか（既定は OFF。覚える）。OFF の間は、量・長さ・種類をグレーにする（動かせる）
        fxCheck = NSButton(checkboxWithTitle: "マイクフィルタ", target: self, action: #selector(mixChanged))
        fxCheck.frame = NSRect(x: 10, y: 124, width: 140, height: 20)
        fxCheck.state = defaults.object(forKey: "micFilter") as? Bool ?? false ? .on : .off
        fxCheck.toolTip = "声に響き（カラオケエコーかリバーブ）をかける。歌っちゃ王の部屋の外では、チェックが入っていても効かない"
        v.addSubview(fxCheck)
        // 響きの種類: カラオケエコー ｜ リバーブ（前の版の「響きなし」は、マイクフィルタ OFF に引き継ぐ）
        fxSelect = NSPopUpButton(frame: NSRect(x: 160, y: 122, width: 140, height: 22), pullsDown: false)
        fxSelect.addItems(withTitles: FX.map(\.title)); fxSelect.controlSize = .small; fxSelect.target = self; fxSelect.action = #selector(fxTypeChanged)
        fxSelect.selectItem(at: FX.firstIndex { $0.key == defaults.string(forKey: "fx") } ?? 0)
        fxSelect.toolTip = "声にかける響きの種類"
        v.addSubview(fxSelect)
        // 響きの量は dB（足す響きの大きさ。-30〜+6 dB）。元の声は小さくしない。前の版の割合（wet、0〜1）を覚えていれば、同じくらいの大きさに直す
        if defaults.object(forKey: "wetDb") == nil, let old = defaults.object(forKey: "wet") as? Double {
            defaults.set(min(6, max(-30, 20 * log10(max(old * 1.2, 0.03)))), forKey: "wetDb")
        }
        // 大きさと長さは、種類ごとに別々に覚える（wetDb.echo・room.echo・wetDb.reverb・room.reverb。2026-11-06）。
        // 前の版の 1 組（wetDb・room）は、今選んでいる種類の値として引き継ぐ
        let cur = FX[max(0, fxSelect.indexOfSelectedItem)].key
        for (t, d) in FX_DEFAULTS where defaults.object(forKey: "wetDb.\(t)") == nil {
            defaults.set(t == cur ? (defaults.object(forKey: "wetDb") as? Double ?? d.wetDb) : d.wetDb, forKey: "wetDb.\(t)")
        }
        // 長さは秒で覚える（sec.echo・sec.reverb。2026-11-06）。前の版は、くり返しの強さのつまみ（room.*、0.5〜0.95）をまっすぐ動かしていたので、
        // 秒が右の端ほど大きく跳ね、動きがおかしかった。今はスライダーが秒そのもの（0.3〜4 秒）をまっすぐ動かす。前のつまみの値は秒に直して引き継ぐ
        for (t, d) in FX_DEFAULTS where defaults.object(forKey: "sec.\(t)") == nil {
            var sec = d.sec
            if let r = defaults.object(forKey: "room.\(t)") as? Double ?? (t == cur ? defaults.object(forKey: "room") as? Double : nil) {
                sec = t == "echo" ? 0.1525 * 3 / -log10(0.15 + (r - 0.5) / 0.45 * 0.45) : 0.03125 * 3 / -log10(r)
            }
            defaults.set(min(4, max(0.3, (sec * 10).rounded() / 10)), forKey: "sec.\(t)")
        }
        (wetSlider, wetLabel) = row(82, -30, 6, "wetDb.\(cur)", -10)
        wetSlider.toolTip = "声に足す響きの大きさ（dB）。元の声の大きさは変わらない"
        roomToolTip = "響きが聞こえなくなるまでの時間（秒。60 dB 下がるまで）。エコーはこだまの回数、リバーブは部屋の広さで決まる"
        (roomSlider, roomLabel) = row(40, 0.3, 4, "sec.\(cur)", 1.0)
        // 響きの量と長さと種類を、元の値に戻す（マイクフィルタのチェックは変えない）
        fxReset = NSButton(title: "リセット", target: self, action: #selector(reverbReset)); fxReset.bezelStyle = .rounded; fxReset.controlSize = .small
        fxReset.frame = NSRect(x: 220, y: 60, width: 80, height: 20); fxReset.toolTip = "選んでいる種類の一般的な値に戻す。エコー: 大きさ -10 dB・長さ 約 1.0 秒。リバーブ: 大きさ -12 dB・長さ 約 1.5 秒"
        v.addSubview(fxReset)
        roomSlider.toolTip = roomToolTip
        func lv(_ y: CGFloat, _ title: String) -> NSLevelIndicator {
            _ = label(v, title, NSRect(x: 10, y: y - 2, width: 60, height: 16), size: 11)
            let m = NSLevelIndicator(frame: NSRect(x: 70, y: y, width: 230, height: 12))
            m.levelIndicatorStyle = .continuousCapacity; m.maxValue = 1; m.warningValue = 0.7; m.criticalValue = 0.9
            v.addSubview(m); return m
        }
        meter = lv(174, "マイク"); backMeter = lv(158, "カラオケ")
        // 音量とメーターの組と、マイクフィルタの組の間の区切りの線（2026-11-05。詰まって見えたので、間を広げて線を引いた）
        let sep = NSBox(frame: NSRect(x: 10, y: 150, width: 290, height: 1)); sep.boxType = .separator
        v.addSubview(sep)
        mixStatus = NSTextField(wrappingLabelWithString: ""); mixStatus.frame = NSRect(x: 10, y: 2, width: 290, height: 36); mixStatus.font = .systemFont(ofSize: 10)
        v.addSubview(mixStatus)
        mixChanged()
    }

    var pendingKey = "", fxSeconds = 0.0
    let spectrum = Spectrum(), pitchDetector = PitchDetector()
    // 切り替え待ちのエンジンが動き出したら切り替える。0.02 秒ごとに 150 回（3 秒）まで確かめる（動かなければ、mixCheck が捨てる）
    func tryPromote(_ n: Int) {
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.02) { [weak self] in
            guard let self, self.mixer.pending != nil else { return }
            if self.mixer.promote() {
                self.key = self.pendingKey; self.pendingKey = ""; self.lastRenders = -1
                self.mixer.publishMix(); self.mixer.recComp = self.mixer.latencyMs / 1000
                log("モニタリング: 新しい組み立てに切り替えた key=\(self.key)")
            } else if n < 150 { self.tryPromote(n + 1) }
        }
    }
    var lastRenders = -1, tapBlockedUntil = Date.distantPast, tapBackoff = 2.0, tvTime = 0.0
    // 汎用パレットの「OBSに入るマイクの音量」（dB）を、声の入口の大きさとして読む。ファイルが無い・読めないときは 0 dB（かけない）
    var rootDb = 0.0
    func refreshRootGain() {
        let url = OBSDIR.appendingPathComponent("mic_gain_db.txt")
        let db = ((try? String(contentsOf: url, encoding: .utf8)).flatMap { Double($0.trimmingCharacters(in: .whitespacesAndNewlines)) }) ?? 0
        let c = min(30, max(-60, db))
        guard c != rootDb else { return }
        rootDb = c; mixer.rootGain = Float(pow(10, c / 20))
        log("声の入口の大きさ（汎用パレットのマイク音量）: \(c) dB")
    }
    func mixCheck() {
        // 歌っちゃ王の部屋の外では、ミキサーを止める（2026-11-06）。JOYSOUNDパレット（../joysound_palette/。これのコピーで、部品は共用しない）の
        // ミキサーと、どちらも声を耳に届けて二重に聞こえるのを避けるため。配信モードを入れていたら、OBS の設定を元に戻す。部屋に戻ると、下の続きで組み立て直し、配信モードも入れ直す
        guard inRoom else {
            if mixer.running || mixer.pending != nil || key != "" { log("歌っちゃ王の部屋の外なので、ミキサーを止める"); mixer.stop(); key = ""; pendingKey = "" }
            if streamOn { setStream(false) }
            mixStatus.stringValue = "歌っちゃ王の部屋の外では、ミキサーを止めています"
            return
        }
        let micName = CA.micKey() == "hori" ? "\(ALT_MIC_UID) のマイク" : MIC_NAME
        guard let i = CA.voiceMic() else { mixer.stop(); key = ""; mixStatus.stringValue = "\(micName) が見つかりません"; return }
        guard let sink = CA.yeti() else { mixer.stop(); key = ""; mixStatus.stringValue = "\(MIC_NAME) が見つかりません（声が \(ALT_MIC_UID) のときも、\(MIC_NAME) の出力を通り道に使うので挿したままにしてください）"; return }
        let ear = EARS[max(0, earSelect.indexOfSelectedItem)]
        let found: AudioObjectID? = switch ear.key { case "caldigit": CA.caldigit(); case "speaker": CA.speaker(); default: CA.earphone() }
        guard let o = found else {
            if mixer.running || key != "" { log("聞く機器なし。止める"); mixer.stop(); key = "" }
            if streamOn { setStream(false) }
            mixStatus.stringValue = "\(ear.missing)。止めています（配信の声は OBS のマイクに戻しました）"
            return
        }
        if mixer.pending == nil { pendingKey = "" }   // 止めたときなどに、切り替え待ちの名残を残さない
        // 切り替え待ちのエンジンが、3 秒たっても動き出さなかったら（待つ間も今のエンジンが鳴るので、急がない）捨てて、今のエンジンを使い続ける（伴奏のタップのせいなら、しばらく入れない）
        if let p = mixer.pending, Date().timeIntervalSince(p.born) >= 3 {
            if p.hasBacking {
                tapBlockedUntil = Date().addingTimeInterval(tapBackoff)
                log(String(format: "モニタリング: 新しい組み立て（伴奏のタップ入り）が動かなかったので、前のまま続ける（%.0f 秒はタップを入れない）", tapBackoff))
                tapBackoff = min(15, tapBackoff * 2)
            } else { log("モニタリング: 新しい組み立てが動かなかったので、前のまま続ける") }
            mixer.dropPending(); pendingKey = ""
        }
        let pid = CA.obsPID(), obsObj = pid.flatMap { CA.processObject($0) }
        // 伴奏のタップを入れるのは、OBS が Yeti に伴奏を出しているとき（配信モードで「モニタリングへ」が ON、かつテレビで曲を出している）だけ。
        // 選曲画面では、テレビのページを読み込み直したあとなどに YouTube のプレーヤーがなく、OBS から Yeti へ何も出ないので、タップを入れると止まる
        // 再生中は、再生位置が進み出してから（YouTube が実際に鳴り出してから）入れる。流し始めた直後は、まだ OBS から Yeti に何も出ていないので、入れると止まる（2026-11-05、伴奏が 17 秒入らなかった）
        let wantTap = obsObj != nil && streamMode.state == .on && tvMode != "menu" && (tvMode != "playing" || tvTime > 0.3 || mixer.hasBacking) && (Date() >= tapBlockedUntil || mixer.hasBacking)
        let k = "\(i)/\(sink)/\(o)/\(wantTap ? obsObj! : 0)"
        // 見張り: 動いているはずなのに、前に見たとき（約 1 秒前）から音の処理が 1 回も呼ばれていなければ、止まっているので作り直す。
        // タップを入れていたら、タップのせいなので、外して作り直し、15 秒は入れない（声のモニタリングを止めない）
        if mixer.running && key == k && mixer.renders == lastRenders {
            // 入れない時間は 2・4・8・15 秒と延ばす（OBS が Yeti に出していない間、何度も止めて声のモニタリングを途切れさせないため）
            if mixer.hasBacking {
                tapBlockedUntil = Date().addingTimeInterval(tapBackoff)
                log(String(format: "モニタリング: 音の処理が止まっていた。伴奏のタップを外して作り直す（%.0f 秒）", tapBackoff))
                tapBackoff = min(15, tapBackoff * 2)
            }
            else { log("モニタリング: 音の処理が止まっていたので作り直す") }
            mixer.stopEngine(); pendingKey = ""   // 鳴っていないので、先に作る必要はない。止めてから作り直す
            key = ""; mixCheck(); return
        }
        if mixer.running && mixer.hasBacking && mixer.renders != lastRenders { tapBackoff = 2 }   // タップ入りで動いていれば、待ちを元に戻す
        lastRenders = mixer.renders
        if !mixer.running {
            log("作り直す key=\(k)")
            if let err = mixer.start(input: i, sink: sink, output: o, obs: wantTap ? obsObj : nil) { mixStatus.stringValue = err; key = ""; return }
            mixer.publishMix()
            mixer.recComp = mixer.latencyMs / 1000   // 録音のずれ補正は、耳に届くまでと声が入るまでの遅れ（計算値）
            key = k
        } else if k != key && k != pendingKey {
            // 鳴らしたまま、新しいエンジンを作る。動き出したら切り替える（0.1 秒ごとに確かめる）
            log("作り直す（先に作ってから切り替える） key=\(k)")
            if let err = mixer.start(input: i, sink: sink, output: o, obs: wantTap ? obsObj : nil) { log("モニタリング: 新しい組み立てを作れない: \(err)"); return }
            pendingKey = k; tryPromote(0)
        }
        if obs.ready && streamMode.state == .on && !streamOn { setStream(true) }
        let ears = String(format: "%@で聞いています（声は %@、声の遅れ 約 %.0f ms）", ear.title, micName, mixer.latencyMs)
        let back = mixer.hasBacking ? "伴奏: 歌っちゃ王（OBS）の音を取り込み中" : (pid == nil ? "伴奏: OBS が起動していません" : (tvMode == "menu" ? "伴奏: 曲を流すと取り込みます" : "伴奏: 取り込めていません（声だけ聞こえています）"))
        let st = !obs.ready ? "OBS: 未接続" : (streamOn ? "OBS: ミキサーの音で配信中（声と伴奏のバランスは耳と同じ）" : "OBS: マイクと伴奏を直接配信中")
        mixStatus.stringValue = "\(ears)\n\(back)\n\(st)"
    }

    // 配信モード: OBS の設定を切り替える。切るときは元に戻す。
    // ミュートの要求は使わず、トラック 1（配信に乗せるか）のオン・オフだけで切り替える。Audio Monitor プラグインが
    // ミュートの切り替えに合わせて自分の画面を書き換える仕組みと、ミュートの要求がぶつかると、OBS の画面が固まる（2026-11-04 に起きた）ため
    func setStream(_ on: Bool) {
        guard obs.ready else { return }
        streamOn = on
        obs.request("SetInputAudioTracks", ["inputName": "マイク", "inputAudioTracks": ["1": !on]])
        for e in ECHOES { obs.request("SetInputAudioTracks", ["inputName": e, "inputAudioTracks": ["1": !on]]) }
        obs.request("SetInputAudioTracks", ["inputName": BACKING, "inputAudioTracks": ["1": !on]])
        obs.request("SetInputAudioMonitorType", ["inputName": BACKING, "monitorType": on ? "OBS_MONITORING_TYPE_NONE" : BACKING_MONITOR_OFF])
        obs.request("SetInputAudioSyncOffset", ["inputName": BACKING, "inputAudioSyncOffset": on ? 0 : BACKING_OFFSET])
        if !BACKING_FILTER.isEmpty { obs.request("SetSourceFilterEnabled", ["sourceName": BACKING, "filterName": BACKING_FILTER, "filterEnabled": on]) }   // 「モニタリングへ」のフィルターがある伴奏だけ（JOYSOUND にはない）
        obs.request("SetInputAudioTracks", ["inputName": MIX_NAME, "inputAudioTracks": ["1": on]])
    }
    @objc func earChanged() { defaults.set(EARS[max(0, earSelect.indexOfSelectedItem)].key, forKey: "ear"); key = ""; mixCheck() }   // 作り直す
    @objc func streamToggled() { defaults.set(streamMode.state == .on, forKey: "stream"); setStream(streamMode.state == .on); mixCheck(); mixChanged() }
    @objc func gainResetPressed() { gainSlider.doubleValue = 0; mixChanged() }
    // 種類を切り替えたら、その種類で前に使っていた大きさと長さに戻す
    @objc func fxTypeChanged() {
        let t = FX[max(0, fxSelect.indexOfSelectedItem)].key, d = FX_DEFAULTS[t]!
        wetSlider.doubleValue = defaults.object(forKey: "wetDb.\(t)") as? Double ?? d.wetDb
        roomSlider.doubleValue = defaults.object(forKey: "sec.\(t)") as? Double ?? d.sec
        mixChanged()
    }
    @objc func reverbReset() {
        // 選んでいる種類の、一般的な値に戻す（種類は変えない。2026-11-05）
        //   エコー: 大きさ -10 dB、くり返しの強さ 35%（長さ 約 1.0 秒。こだまが 3〜4 回聞こえる、カラオケ店のエコーくらい）
        //   リバーブ: 大きさ -12 dB、長さ 約 1.5 秒（歌の録音でよく使う、少し広めの部屋の残響くらい。長く広がるので、エコーより少し小さく）
        let d = FX_DEFAULTS[FX[max(0, fxSelect.indexOfSelectedItem)].key]!
        wetSlider.doubleValue = d.wetDb; roomSlider.doubleValue = d.sec
        mixChanged()
    }
    @objc func mixChanged() {
        mixer.gain = Float(pow(10, gainSlider.doubleValue / 20)); mixer.wet = Float(pow(10, wetSlider.doubleValue / 20))
        let back = Float(pow(10, backSlider.doubleValue / 20))
        mixer.streamVoice = mixer.gain; mixer.streamBack = back   // 配信も耳と同じバランス
        let sec = (roomSlider.doubleValue * 10).rounded() / 10   // 長さ（秒、0.1 秒刻み）
        mixer.reverb.room = Float(reverbRoom(sec)); mixer.streamReverb.room = mixer.reverb.room; mixer.backGain = back
        let fx = FX[max(0, fxSelect.indexOfSelectedItem)].key
        mixer.echoMode = fx == "echo"
        mixer.echo.fb = Float(echoFeedback(sec)); mixer.streamEcho.fb = mixer.echo.fb
        let on = fxCheck.state == .on
        mixer.reverbOn = on && inRoom   // 部屋の外では効かせない（チェックはそのまま）
        // OFF の間は、量・長さ・種類をグレーにする。動かすことはできる（値を決めておいて、チェックで入れる）
        for view in [wetSlider!, wetLabel!, roomSlider!, roomLabel!, fxSelect!, fxReset!] as [NSView] { view.alphaValue = on ? 1 : 0.4 }
        // 「モニタリングミキサーの調整で配信する」は常に ON（2026-11-06）なので、カラオケ音量は耳にも配信にも効く（両パレットで同一のコード）
        for view in [backSlider!, backLabel!, backMeter!] as [NSView] { view.alphaValue = 1 }
        backSlider.toolTip = "カラオケ音量: 伴奏の大きさ。モニタリングと配信の両方に効く"
        let gdb = (gainSlider.doubleValue * 10).rounded() / 10   // 「-0.0 dB」と出さない
        gainLabel.stringValue = String(format: "マイク音量 %+.1f dB", gdb == 0 ? 0 : gdb)
        let wdb = (wetSlider.doubleValue * 2).rounded() / 2
        wetLabel.stringValue = String(format: "大きさ %+.1f dB", wdb == 0 ? 0 : wdb)   // 2026-11-05 に「響きの量」から改名（dB は量ではなく大きさ）
        // 響きの長さ: 60 dB 下がるまでの秒数。エコーは遅れ（平均 0.15 秒）ごとに fb 倍、リバーブはくし形フィルタ（平均 約 31 ms）ごとに room 倍になる
        roomLabel.stringValue = String(format: "長さ %.1f 秒", sec); fxSeconds = (sec * 10).rounded() / 10
        let bdb = (backSlider.doubleValue * 2).rounded() / 2
        backLabel.stringValue = String(format: "カラオケ音量 %+.1f dB", bdb == 0 ? 0 : bdb)
        for (k, s) in [("gainDb", gainSlider!), ("wetDb.\(fx)", wetSlider!), ("sec.\(fx)", roomSlider!), ("backDb", backSlider!)] { defaults.set(s.doubleValue, forKey: k) }   // 大きさと長さは、今の種類の値として覚える
        defaults.set(fx, forKey: "fx"); defaults.set(on, forKey: "micFilter")   // 覚えるのは種類とチェック（部屋の外で効かせていないことは覚えない）
    }


    // ==== キー ====
    // 伴奏の高さを半音ずつ -6〜+6 で変える（モニタリングミキサーの中で変えるので、効くのは配信モードのモニタリングと配信の音）。OBS の画面にも、曲を流している間だけ出す。
    // DAM のように、元動画のキー（歌っちゃ王の動画はどれも原曲キー）と、今いくつ変えているかを並べて出す。
    // 曲を選んで流し始めるたびに原曲キーに戻る。キーを変えている間は、伴奏が約 85ms 遅れる（その分、クリップと録音の位置もずらす）。
    // 汎用パレットが「配信中」の間は、原曲キーに固定して変えられなくする（歌っちゃ王はキーを変えての配信を禁じているため）
    var keyLabel: NSTextField!, keyFrom: NSTextField!, keyDiff: NSTextField!, keyNote: NSTextField!
    var keyButtons: [NSButton] = []
    var liveOn = false
    var generalLive = false, obsOutputOn = false   // 公開版: 汎用パレットの「配信中」と、OBS の配信・録画。どちらかなら liveOn
    func updateLive() { setLive(generalLive || obsOutputOn) }
    func buildKey(_ v: NSView) {
        keyFrom = label(v, "元動画: 原曲キー（歌っちゃ王）", NSRect(x: 8, y: 112, width: 184, height: 14), size: 10)
        keyFrom.alignment = .center; keyFrom.textColor = .secondaryLabelColor
        keyLabel = NSTextField(labelWithString: ""); keyLabel.alignment = .center; keyLabel.font = .boldSystemFont(ofSize: 26)
        keyLabel.frame = NSRect(x: 10, y: 72, width: 180, height: 34); v.addSubview(keyLabel)
        keyDiff = label(v, "", NSRect(x: 8, y: 54, width: 184, height: 14), size: 10)
        keyDiff.alignment = .center; keyDiff.textColor = .secondaryLabelColor
        keyButtons = [button(v, "♭ −1", #selector(keyDown), NSRect(x: 8, y: 24, width: 58, height: 26)),
                      button(v, "原曲", #selector(keyReset), NSRect(x: 71, y: 24, width: 58, height: 26)),
                      button(v, "♯ +1", #selector(keyUp), NSRect(x: 134, y: 24, width: 58, height: 26))]
        keyNote = label(v, "", NSRect(x: 6, y: 4, width: 188, height: 16), size: 9)
        keyNote.alignment = .center; keyNote.textColor = .secondaryLabelColor
        setKey(0)   // 起動したときも原曲キー
    }
    func setKey(_ k: Int) {
        let k = liveOn ? 0 : max(-6, min(6, k))
        mixer.key = k
        keyLabel.stringValue = k == 0 ? "原曲キー" : String(format: "%@%d", k > 0 ? "♯" : "♭", abs(k))
        keyLabel.textColor = k == 0 ? .labelColor : (k > 0 ? .systemOrange : .systemCyan)
        keyDiff.stringValue = k == 0 ? "元動画のまま" : String(format: "原曲キーから %@%d 半音", k > 0 ? "+" : "−", abs(k))
        keyNote.stringValue = liveOn ? "配信・録画中は変えられません（歌っちゃ王の規約）" : ""
        for b in keyButtons { b.isEnabled = !liveOn }
        obs.tv(["cmd": "key", "key": k])
    }
    // 汎用パレットの「配信中」に合わせる
    func setLive(_ on: Bool) {
        guard on != liveOn else { return }
        liveOn = on
        setKey(on ? 0 : mixer.key)
    }
    @objc func keyDown() { setKey(mixer.key - 1) }
    @objc func keyUp() { setKey(mixer.key + 1) }
    @objc func keyReset() { setKey(0) }

    // ==== 停止中BGM ====
    // OBS のソース「BGM 歌っちゃ王」のフェーダー（配信にもモニターにも効く）。流れている曲名は、BGM のページが送る {from: "utachaoh_bgm", title, on} から
    var bgmSlider: NSSlider!, bgmLabel: NSTextField!, bgmNow: NSTextField!, bgmCheck: NSButton!, lastBgmSlide = Date.distantPast, lastBgmState = Date.distantPast
    func buildBgm(_ v: NSView) {
        bgmLabel = label(v, "BGM の大きさ ―", NSRect(x: 10, y: 76, width: 120, height: 16), size: 11)
        let reset = NSButton(title: "0 dB", target: self, action: #selector(bgmReset)); reset.bezelStyle = .rounded; reset.controlSize = .small
        reset.frame = NSRect(x: 136, y: 72, width: 56, height: 22); reset.toolTip = "BGM の大きさを 0 dB（ページでそろえた大きさ）に戻す"
        v.addSubview(reset)
        bgmSlider = NSSlider(value: 0, minValue: -40, maxValue: 10, target: self, action: #selector(bgmSlid))
        bgmSlider.frame = NSRect(x: 10, y: 50, width: 180, height: 22); bgmSlider.isContinuous = true
        bgmSlider.toolTip = "カラオケを止めている間に流す BGM の大きさ（OBS のソース「BGM 歌っちゃ王」のフェーダー。配信にもモニターにも効く）"
        v.addSubview(bgmSlider)
        bgmNow = label(v, "", NSRect(x: 10, y: 6, width: 180, height: 40), size: 10)
        bgmNow.textColor = .secondaryLabelColor
        // BGM 再生: 外すと、選曲画面でも BGM を流さない（既定は ON。覚える）。見出しの帯の右に置く
        bgmCheck = NSButton(checkboxWithTitle: "BGM 再生", target: self, action: #selector(bgmChecked))
        bgmCheck.frame = NSRect(x: 104, y: v.bounds.height - 24, width: 90, height: 18); bgmCheck.autoresizingMask = [.minYMargin]
        bgmCheck.state = defaults.object(forKey: "bgmOn") as? Bool ?? true ? .on : .off
        bgmCheck.toolTip = "カラオケを止めている間に BGM を流す"
        v.addSubview(bgmCheck)
    }
    @objc func bgmChecked() {
        defaults.set(bgmCheck.state == .on, forKey: "bgmOn")
        obs.request("BroadcastCustomEvent", ["eventData": ["to": "utachaoh_bgm", "cmd": "enable", "on": bgmCheck.state == .on]])
        log("停止中BGM: \(bgmCheck.state == .on ? "流す" : "流さない")")
    }
    @objc func bgmSlid() {
        lastBgmSlide = Date()
        let db = (bgmSlider.doubleValue * 2).rounded() / 2   // 0.5 dB 刻み
        obs.request("SetInputVolume", ["inputName": BGM, "inputVolumeDb": db]); showBgm(db)
    }
    @objc func bgmReset() { bgmSlider.doubleValue = 0; bgmSlid() }
    func showBgm(_ db: Double) { bgmLabel.stringValue = db <= -99 ? "BGM の大きさ −∞" : String(format: "BGM の大きさ %+.1f dB", db) }
    // OBS のフェーダーを読み直す（動かしている間は読まない）。BGM のページから返事がなければ、そう出す
    func refreshBgm() {
        if Date().timeIntervalSince(lastBgmState) > 5 { bgmNow.stringValue = "BGM のソースから返事がありません（\(SCENE) を表示している間だけ動きます）" }
        guard Date().timeIntervalSince(lastBgmSlide) > 1.5 else { return }
        obs.request("GetInputVolume", ["inputName": BGM]) { [weak self] d in
            guard let self, Date().timeIntervalSince(self.lastBgmSlide) > 1.5,
                  let db = (d["responseData"] as? [String: Any])?["inputVolumeDb"] as? Double else { return }
            self.bgmSlider.doubleValue = min(10, max(-40, db)); self.showBgm(db)
        }
    }
    func bgmState(_ e: [String: Any]) {
        lastBgmState = Date()
        let title = e["title"] as? String ?? "", on = e["on"] as? Bool ?? false
        bgmNow.stringValue = e["enabled"] as? Bool == false ? "BGM 再生を外しているので流していません"
            : on ? "流れている曲: \(title)" : "曲を流している間は止めています（次は \(title.isEmpty ? "―" : title)）"
    }

    // ==== 多重録音 ====
    // 上に操作のボタンと状態、その下に時間の目盛りと 8 本のレーン。左にトラックの名前の札（クリックで録音先に選ぶ、上下にドラッグで並べ替え）・ミュート・音量
    func buildMulti(_ v: NSView) {
        // 録音は 1 つのボタンで始めて止める。どのボタンも少し大きく、色で見分けられるようにする
        // bezelColor は窓が前にないと色が出ないので、角丸の板を塗って白い太字を載せる
        func colored(_ b: NSButton, _ c: NSColor) -> NSButton {
            b.isBordered = false; b.wantsLayer = true; b.layer?.cornerRadius = 7; b.layer?.backgroundColor = c.cgColor
            setTitle(b, b.title); return b
        }
        recButton = colored(button(v, "● 録音", #selector(recToggle), NSRect(x: 10, y: 235, width: 120, height: 33)), .systemRed)
        // 再生: 曲を今の位置から流す（流している間は「一時停止」。選曲画面なら、選んでいる曲を最初から）。録音中に押すと、録音はそこで止める（2026-11-06）
        multiPlay = colored(button(v, "▶ 再生", #selector(multiPlayPressed), NSRect(x: 136, y: 235, width: 120, height: 33)), .systemGreen)
        // 再生とクリップ ON/OFF の間は、押しまちがえないよう、すき間を空ける
        multiControls = [recButton,
            colored(button(v, "クリップ ON/OFF", #selector(toggleClip), NSRect(x: 282, y: 235, width: 134, height: 33)), .systemTeal),
            colored(button(v, "クリップを消す", #selector(deleteClip), NSRect(x: 432, y: 235, width: 122, height: 33)), .systemOrange),
            colored(button(v, "トラックを空にする", #selector(clearTrack), NSRect(x: 578, y: 235, width: 150, height: 33)), .systemBrown)]   // 空にするは前を広めに空けて、押しまちがえにくく
        // 全ミュート: ON の間は 8 トラックすべてのクリップを鳴らさない（録音はできる。トラックごとのミュートのチェックは変えない。状態は覚える）
        allMuteCheck = NSButton(checkboxWithTitle: "全ミュート", target: self, action: #selector(allMuteChanged))
        allMuteCheck.frame = NSRect(x: 744, y: 241, width: 96, height: 20); allMuteCheck.state = allMuted ? .on : .off
        allMuteCheck.toolTip = "ON の間は、すべてのトラックのクリップを鳴らさない（トラックごとのミュートは変えない）"
        v.addSubview(allMuteCheck)
        // クリップの音量: クリックして選んだクリップ 1 つだけの音量（0〜200%）。鳴る大きさは「トラックの音量 × クリップの音量」
        clipVolLabel = label(v, "クリップの音量 ―", NSRect(x: 850, y: 252, width: 150, height: 14), size: 10)
        clipVol = NSSlider(value: 1, minValue: 0, maxValue: 2, target: self, action: #selector(clipVolChanged))
        clipVol.frame = NSRect(x: 850, y: 236, width: 150, height: 16); clipVol.controlSize = .small; clipVol.isContinuous = true
        clipVol.toolTip = "クリックして選んだクリップ 1 つだけの音量（0〜200%）。鳴る大きさは、トラックの音量 × クリップの音量"
        v.addSubview(clipVol); multiControls.append(clipVol)
        recStatus = label(v, "", NSRect(x: 10, y: 217, width: 700, height: 16), size: 11)
        recStatus.autoresizingMask = [.width]
        let laneX: CGFloat = 296, laneW = v.bounds.width - laneX - 10
        ruler = RulerView(frame: NSRect(x: laneX, y: 202, width: laneW, height: 14)); ruler.app = self; ruler.autoresizingMask = [.width]
        v.addSubview(ruler)
        for c in v.subviews { c.autoresizingMask.insert(.minYMargin) }   // ここまで（ボタン・状態・目盛り）は、高さを変えても上に付いたまま
        for i in 0..<8 {
            let y = CGFloat(24 + (7 - i) * 22)
            let name = TrackHandle(frame: NSRect(x: 10, y: y + 1, width: 84, height: 19)); name.app = self; name.index = i
            let mute = NSButton(checkboxWithTitle: "ミュート", target: self, action: #selector(trackMute(_:)))
            mute.frame = NSRect(x: 98, y: y + 2, width: 66, height: 18); mute.controlSize = .small; mute.font = .systemFont(ofSize: 10); mute.tag = i
            let vol = NSSlider(value: 1, minValue: 0, maxValue: 2, target: self, action: #selector(trackVol(_:)))
            vol.frame = NSRect(x: 164, y: y + 3, width: 70, height: 16); vol.controlSize = .mini; vol.tag = i; vol.isContinuous = true
            vol.toolTip = "トラックの音量"
            // パン: 左 10 段階・センター・右 10 段階の 21 段階（目盛りの位置だけに止まる）
            let pan = NSSlider(value: 0, minValue: -10, maxValue: 10, target: self, action: #selector(trackPan(_:)))
            pan.cell = PanSliderCell(); pan.minValue = -10; pan.maxValue = 10; pan.doubleValue = 0; pan.target = self; pan.action = #selector(trackPan(_:))
            pan.frame = NSRect(x: 238, y: y + 3, width: 54, height: 16); pan.controlSize = .mini; pan.tag = i; pan.isContinuous = true
            pan.numberOfTickMarks = 21; pan.allowsTickMarkValuesOnly = true; pan.tickMarkPosition = .below
            v.addSubview(pan); panSliders.append(pan); multiControls.append(pan)
            let lane = LaneView(frame: NSRect(x: laneX, y: y, width: laneW, height: 21)); lane.app = self; lane.index = i; lane.autoresizingMask = [.width]
            [name, mute, vol, lane].forEach { v.addSubview($0) }
            handles.append(name); muteChecks.append(mute); volSliders.append(vol); lanes.append(lane)
            multiControls += [mute, vol]
        }
        let sc = NSScroller(frame: NSRect(x: laneX, y: 6, width: laneW, height: 14))
        sc.scrollerStyle = .legacy; sc.controlSize = .small; sc.autoresizingMask = [.width]
        sc.target = self; sc.action = #selector(scrolled(_:))
        v.addSubview(sc); laneScroller = sc
        tracks = defaultTracks()
        refreshTrackRows(); setMultiEnabled(false); setRecEnabled(false)
        (v.superview as? DragBox)?.onResize = { [weak self] in self?.layoutTrackRows() }
    }
    // 枠の高さに合わせて、トラック 1〜8 の行の高さだけを変える（上のボタンと目盛り、下のスクロールバーはそのまま）
    func layoutTrackRows() {
        guard let v = lanes.first?.superview else { return }
        rowH = max(22, (v.bounds.height - 294) / 8 + 22)
        for i in 0..<8 {
            let y = 24 + CGFloat(7 - i) * rowH, mid = y + rowH / 2
            handles[i].frame = NSRect(x: 10, y: y + 1, width: 84, height: rowH - 3)
            muteChecks[i].frame.origin.y = mid - 9; volSliders[i].frame.origin.y = mid - 8; panSliders[i].frame.origin.y = mid - 8
            lanes[i].frame = NSRect(x: lanes[i].frame.minX, y: y, width: lanes[i].frame.width, height: rowH - 1)
        }
        redrawLanes()
    }
    func defaultTracks() -> [Track] { (1...8).map { Track(id: UUID().uuidString, name: "トラック \($0)") } }

    // 名前・選択・ミュートを表示に合わせ、レーンを描き直す
    func refreshTrackRows() {
        for (i, t) in tracks.enumerated() where i < 8 {
            handles[i].needsDisplay = true
            muteChecks[i].state = t.muted ? .on : .off
            volSliders[i].doubleValue = Double(t.volume)
            volSliders[i].toolTip = String(format: "トラックの音量 %.0f%%", t.volume * 100)
            panSliders[i].integerValue = t.pan; panSliders[i].toolTip = "パン " + panText(t.pan)
        }
        showClipVol()
        redrawLanes()
    }
    func redrawLanes() { lanes.forEach { $0.needsDisplay = true }; handles.forEach { $0.needsDisplay = true }; ruler?.needsDisplay = true; updateScroller() }

    // 録音は、曲を再生している（一時停止を含む）間だけできる。トラックとクリップの操作は、止めていても、選んでいる曲についてできる
    func setTitle(_ b: NSButton, _ t: String) {
        b.attributedTitle = NSAttributedString(string: t, attributes: [.foregroundColor: NSColor.white, .font: NSFont.boldSystemFont(ofSize: 13)])
    }
    // 押せないときは薄くするだけ（isEnabled を切ると文字まで灰色になって読めないため。押しても recPressed が何もしない）
    func setRecEnabled(_ on: Bool) { recButton.alphaValue = on ? 1 : 0.45 }
    func setMultiEnabled(_ on: Bool) {
        guard on != multiEnabled else { return }
        multiEnabled = on
        setRecEnabled(on || recording != nil)   // 録音中は、何があっても止められるように
        redrawLanes()
        if recording == nil { recStatus.stringValue = "" }   // 曲名・クリップの数・使い方の説明は出さない（状態欄は操作の結果と録音中の表示だけ）
    }

    @objc func trackMute(_ b: NSButton) { tracks[b.tag].muted = b.state == .on; pushClips(); saveTracks(); redrawLanes() }
    func panText(_ p: Int) -> String { p == 0 ? "センター" : (p < 0 ? "L\(-p)" : "R\(p)") }
    @objc func trackPan(_ s: NSSlider) {
        let p = Int(s.doubleValue.rounded()); tracks[s.tag].pan = p; s.toolTip = "パン " + panText(p)
        recStatus.stringValue = "\(tracks[s.tag].name) のパン \(panText(p))"
        pushClips(); saveTracks(); redrawLanes()
    }
    @objc func trackVol(_ s: NSSlider) {
        tracks[s.tag].volume = Float(s.doubleValue); s.toolTip = String(format: "トラックの音量 %.0f%%", s.doubleValue * 100)
        recStatus.stringValue = String(format: "\(tracks[s.tag].name) の音量 %.0f%%", s.doubleValue * 100)
        pushClips(); saveTracks(); redrawLanes()
    }
    // 選んだクリップの音量を、上のスライダーに出す
    func showClipVol() {
        if let c = selectedClip { clipVol.doubleValue = Double(c.gain); clipVolLabel.stringValue = String(format: "クリップの音量 %.0f%%", c.gain * 100) }
        else { clipVolLabel.stringValue = "クリップの音量 ―" }
    }
    @objc func clipVolChanged() {
        guard let c = selectedClip else { showClipVol(); return }
        c.gain = Float(clipVol.doubleValue); showClipVol(); pushClips(); saveTracks(); redrawLanes()
    }
    // トラックを from の行から to の行へ動かす（間のトラックは 1 行ずつずれる）。選んでいるトラックはそのまま付いていく
    func moveTrack(_ from: Int, to: Int) {
        guard recording == nil else { return }
        guard from != to, from < tracks.count, to < tracks.count else { return }
        let sel = tracks[selected]
        tracks.insert(tracks.remove(at: from), at: to)
        selected = tracks.firstIndex { $0 === sel } ?? to
        saveTracks(); refreshTrackRows(); sendTracks()
    }
    // 長押しの試し聴き
    func startPreview(_ c: Clip, at offset: Double) {
        mixer.lock.lock(); mixer.previewIdx = max(0, min(c.count, Int(offset * RATE))); mixer.preview = c; mixer.lock.unlock()
        recStatus.stringValue = "試し聴き中（離すと止まります）"
    }
    func stopPreview() {
        guard mixer.preview != nil else { return }
        mixer.lock.lock(); mixer.preview = nil; mixer.lock.unlock()
        recStatus.stringValue = "試し聴きを止めました"
    }
    @objc func toggleClip() {
        guard let c = selectedClip else { recStatus.stringValue = "クリップをクリックして選んでください"; return }
        c.enabled.toggle(); pushClips(); saveTracks(); redrawLanes()
        recStatus.stringValue = "クリップ（\(mmss(c.start)) から \(String(format: "%.1f", c.length)) 秒）の再生を \(c.enabled ? "ON" : "OFF") にしました"
    }
    @objc func deleteClip() {
        guard let c = selectedClip, recording !== c else { recStatus.stringValue = "クリップをクリックして選んでください"; return }
        for t in tracks { t.clips.removeAll { $0 === c } }
        try? FileManager.default.removeItem(at: trackDir().appendingPathComponent(c.id + ".f32"))
        selectedClip = nil; pushClips(); saveTracks(); redrawLanes()
    }
    // 空にする前に確かめる（元に戻せないため）。既定のボタンは「やめる」
    @objc func clearTrack() {
        guard recording == nil else { return }
        let t = tracks[selected]
        guard !t.clips.isEmpty else { recStatus.stringValue = "\(t.name) は空です"; return }
        let alert = NSAlert()
        alert.messageText = "本当に消していいですか？"
        alert.informativeText = "「\(t.name)」のクリップ \(t.clips.count) 個をすべて消します。元に戻せません。"
        alert.alertStyle = .warning
        alert.addButton(withTitle: "やめる")
        alert.addButton(withTitle: "空にする").hasDestructiveAction = true
        NSApp.activate(ignoringOtherApps: true)
        guard alert.runModal() == .alertSecondButtonReturn, recording == nil else { return }
        for c in t.clips { try? FileManager.default.removeItem(at: trackDir().appendingPathComponent(c.id + ".f32")) }
        t.clips = []; selectedClip = nil; pushClips(); saveTracks(); redrawLanes()
    }
    func seekTo(_ time: Double) { endRecording("再生位置を動かした"); obs.tv(["cmd": "seek", "time": max(0, time)]); lastSeek = Date() }

    // テレビ（OBS の画面）に、トラックの並びを送る。テレビは曲を流している間、画面の下に簡単な形で描く
    func sendTracks() {
        guard obs.ready, !songKey.isEmpty else { return }
        let list: [[String: Any]] = tracks.map { t in
            ["name": t.name, "muted": t.muted, "volume": t.volume,
             "clips": t.clips.map { ["start": $0.start, "len": $0.length, "on": $0.enabled, "gain": $0.gain, "rec": $0 === recording] as [String: Any] }]
        }
        // 表示範囲（拡大・縮小とスクロール）も送り、OBS 側もパレットと同じ範囲で描く（2026-11-06）
        let v = view
        obs.tv(["cmd": "tracks", "song": songKey, "selected": selected, "tracks": list, "viewStart": v.start, "viewLen": v.len, "zoomed": viewLen > 0])
        lastTracksSent = Date()
    }
    // 拡大・縮小やスクロールのたびに送る。送りすぎないよう 0.1 秒に 1 回まで（最後の動きは少し遅れて送る）
    var lastTracksSent = Date.distantPast, tracksSendQueued = false
    func sendTracksSoon() {
        guard !tracksSendQueued else { return }
        let wait = max(0, 0.1 - Date().timeIntervalSince(lastTracksSent))
        tracksSendQueued = true
        DispatchQueue.main.asyncAfter(deadline: .now() + wait) { [weak self] in self?.tracksSendQueued = false; self?.sendTracks() }
    }

    // ミキサーに鳴らすクリップを渡す（ミュートしていないトラックの、ON のクリップ。録音中のものは除く）。テレビにも並びを送る
    func pushClips() {
        defer { sendTracks() }
        for t in tracks {
            let p = Float(t.pan) / 10   // センターは左右とも 1 のまま、片側に振るほど反対側を下げる
            for c in t.clips { c.mix = t.volume * c.gain; c.panL = min(1, 1 - p); c.panR = min(1, 1 + p) }
        }
        // 全ミュートの間は、どのクリップも鳴らさない（トラックごとのミュートは変えない）
        let list = allMuted ? [] : tracks.filter { !$0.muted }.flatMap(\.clips).filter { $0.enabled && $0.count > 0 && $0 !== recording }
        mixer.lock.lock(); mixer.playClips = list; mixer.lock.unlock()
    }

    // ● 録音: 押した時点の再生位置から、もう一度押すまで（または曲の終わりまで）、選んだトラックに新しいクリップとして録る
    // 「■ 録音を止める」を押したときは、録音と一緒に曲も一時停止する（曲の終わりで止まったときは、テレビの側が止める）
    @objc func recToggle() {
        if recording == nil { recPressed(); return }
        finishRecording()
        if mixer.songPlaying { obs.tv(["cmd": "pause"]) }
    }
    func recPressed() {
        guard recording == nil, multiEnabled else { return }
        let start = mixer.songPos - mixer.recComp   // 押した瞬間の声が先頭に来るように（録るときは補正の分だけ前の位置に書くため）
        let seconds = max(5, (songDuration > 0 ? songDuration - start : 600) + 2)   // 曲の終わりまで録れるだけの長さを用意する
        let c = Clip(start: start, seconds: seconds), t = tracks[selected]
        t.clips.append(c)
        recording = c; recTrack = t; selectedClip = c
        pushClips()
        mixer.lock.lock(); mixer.recClip = c; mixer.lock.unlock()
        if !mixer.songPlaying { obs.tv(["cmd": "pause"]) }   // 一時停止中なら再開する
        setTitle(recButton, "■ 録音を止める")
    }
    func recTick() {
        if multiEnabled || mixer.preview != nil { redrawLanes() }   // 再生位置の線と、録っている途中の波形と、試し聴きの位置
        if let pv = mixer.preview, recording == nil {
            let at = Double(min(mixer.previewIdx, pv.count)) / RATE
            recStatus.stringValue = String(format: "試し聴き中 %d:%04.1f / %d:%04.1f（離すと止まります）", Int(at) / 60, at.truncatingRemainder(dividingBy: 60), Int(pv.length) / 60, pv.length.truncatingRemainder(dividingBy: 60))
        }
        guard let c = recording, let t = recTrack else { return }
        recStatus.stringValue = "● 録音中 \(t.name)  \(mmss(c.start)) 〜 \(mmss(mixer.songPos))。もう一度押すと止めます"
        recTicks += 1; if recTicks % 5 == 0 { sendTracks() }   // 録っている途中のクリップも 0.5 秒ごとにテレビへ
        if c.count >= c.cap { finishRecording() }
    }
    // 録音中に曲の位置や流れを変える操作（再生位置のスライダー・±10 秒・レーンのクリック・一時停止・停止・最初から）をしたら、
    // そこで録音を止める。前は録音したまま位置だけ動き、録った声と曲の位置がずれていた（2026-11-05）
    func endRecording(_ why: String) {
        guard recording != nil else { return }
        finishRecording()
        recStatus.stringValue = "\(why)ので録音を止めました。" + recStatus.stringValue
    }
    func finishRecording() {
        guard let c = recording, let t = recTrack else { return }
        mixer.lock.lock(); mixer.recClip = nil; mixer.lock.unlock()
        recording = nil; recTrack = nil
        setTitle(recButton, "● 録音"); setRecEnabled(multiEnabled)
        if c.count == 0 {
            t.clips.removeAll { $0 === c }; selectedClip = nil
            recStatus.stringValue = "何も録れませんでした（曲が流れていたか確かめてください）"
        } else {
            let tc = c.trimmed()
            if let i = t.clips.firstIndex(where: { $0 === c }) { t.clips[i] = tc }
            selectedClip = tc
            recStatus.stringValue = "\(t.name) に \(mmss(tc.start)) から \(String(format: "%.1f", tc.length)) 秒録りました"
        }
        pushClips(); saveTracks(); redrawLanes()
    }

    // ---- 保存: 曲ごとのフォルダに、トラックとクリップの並び（meta.json）と声（<クリップの id>.f32、32 ビット浮動小数のモノラル 48kHz）----
    func trackDir() -> URL {
        let safe = songKey.replacingOccurrences(of: "/", with: "／")
        let d = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0].appendingPathComponent("utachaoh/tracks/\(safe)")
        try? FileManager.default.createDirectory(at: d, withIntermediateDirectories: true)
        return d
    }
    func saveTracks() {
        guard !songKey.isEmpty else { return }
        let d = trackDir()
        let meta: [[String: Any]] = tracks.map { t in
            ["id": t.id, "name": t.name, "muted": t.muted, "volume": t.volume, "pan": t.pan,
             "clips": t.clips.filter { $0 !== recording && $0.count > 0 }.map { ["id": $0.id, "start": $0.start, "count": $0.count, "enabled": $0.enabled, "gain": $0.gain] as [String: Any] }]
        }
        try? JSONSerialization.data(withJSONObject: meta, options: .prettyPrinted).write(to: d.appendingPathComponent("meta.json"))
        for c in tracks.flatMap(\.clips) where c !== recording && c.count > 0 {
            let f = d.appendingPathComponent(c.id + ".f32")
            if !FileManager.default.fileExists(atPath: f.path) { try? Data(bytes: c.buf, count: c.count * 4).write(to: f) }   // 録ったあとは中身が変わらない
        }
    }
    func loadTracks(_ key: String) {
        if recording != nil { finishRecording() }
        songKey = key
        tracks = defaultTracks(); selected = 0; selectedClip = nil; viewStart = 0; viewLen = 0
        let d = trackDir()
        if let data = try? Data(contentsOf: d.appendingPathComponent("meta.json")),
           let meta = try? JSONSerialization.jsonObject(with: data) as? [[String: Any]] {
            for (i, m) in meta.prefix(8).enumerated() where m["clips"] != nil {   // 前の形式（clips なし）は読まない
                let t = Track(id: m["id"] as? String ?? UUID().uuidString, name: m["name"] as? String ?? "トラック \(i + 1)")
                t.muted = m["muted"] as? Bool ?? false
                t.volume = (m["volume"] as? Double).map(Float.init) ?? 1
                t.pan = max(-10, min(10, m["pan"] as? Int ?? 0))
                for cm in m["clips"] as? [[String: Any]] ?? [] {
                    let n = cm["count"] as? Int ?? 0
                    let c = Clip(id: cm["id"] as? String ?? UUID().uuidString, start: cm["start"] as? Double ?? 0, seconds: Double(max(n, 1)) / RATE)
                    c.enabled = cm["enabled"] as? Bool ?? true
                    c.gain = (cm["gain"] as? Double).map(Float.init) ?? 1
                    if let a = try? Data(contentsOf: d.appendingPathComponent(c.id + ".f32")) {
                        let k = min(a.count / 4, c.cap)
                        a.withUnsafeBytes { raw in c.buf.update(from: raw.bindMemory(to: Float.self).baseAddress!, count: k) }
                        c.count = k
                    }
                    if c.count > 0 { t.clips.append(c) }
                }
                tracks[i] = t
            }
        }
        pushClips(); refreshTrackRows()
        if recording == nil { recStatus.stringValue = "" }
    }

    // ==== カラオケモニタ出力 ====
    func buildMonitor(_ v: NSView) {
        popup = NSPopUpButton(frame: NSRect(x: 8, y: 236, width: 184, height: 26), pullsDown: false)
        popup.target = self; popup.action = #selector(monChosen)
        v.addSubview(popup)
        knob = Knob(frame: NSRect(x: 25, y: 82, width: 150, height: 150))
        knob.onChange = { [weak self] val in
            guard let self, let d = self.current else { return }
            self.lastTouch = Date(); self.knob.muted = false; Audio.setVolume(d.id, val)
        }
        knob.onDoubleClick = { [weak self] in self?.monToggleMute() }
        v.addSubview(knob)
        monNote = NSTextField(wrappingLabelWithString: ""); monNote.frame = NSRect(x: 8, y: 50, width: 184, height: 30)
        monNote.font = .systemFont(ofSize: 11); monNote.alignment = .center
        v.addSubview(monNote)
    }
    // 使う機器を決める: 選んだ機器 → 有線イヤホン → Mac のスピーカー
    func pick() -> Out? {
        if let u = preferredUID, let o = outs.first(where: { $0.uid == u }) { return o }
        if let n = preferredName, let o = outs.first(where: { $0.name == n }) { return o }
        for f in FALLBACKS { if let o = outs.first(where: { $0.name.contains(f) }) { return o } }
        return outs.first
    }
    func devicesChanged(force: Bool = false) {
        let before = Set(outs.map(\.uid))
        outs = Audio.outputs()
        popup.removeAllItems()
        popup.addItems(withTitles: outs.map { displayName($0.name) })
        let t = pick()
        // 出力先が変わったとき、または同じ機器がつなぎ直されたとき（一度消えて戻った）は OBS に反映させる
        let rejoined = t.map { !before.contains($0.uid) } ?? false
        if force || t?.uid != current?.uid || rejoined { monApply(t) }
        if let c = current, let i = outs.firstIndex(where: { $0.uid == c.uid }) { popup.selectItem(at: i) }
    }
    @objc func monChosen() {
        let o = outs[popup.indexOfSelectedItem]
        defaults.set(o.uid, forKey: "preferredUID"); defaults.set(o.name, forKey: "preferredName"); defaults.synchronize()
        monApply(o)
    }
    // target.txt に書く（OBS の Lua スクリプトが読む）。3 行目の回数は、同じ機器でも反映し直させるために毎回増やす
    func monApply(_ o: Out?) {
        current = o
        guard let o else { monNote.stringValue = "出力できる機器がありません"; return }
        let gen = defaults.integer(forKey: "gen") + 1
        defaults.set(gen, forKey: "gen")
        try? "\(o.uid)\n\(o.name)\n\(gen)\n".write(to: target, atomically: true, encoding: .utf8)
        knob.muted = false; lastTouch = .distantPast
        monNote.stringValue = "OBS に反映中…"
    }
    func monRefresh() {
        if let a = try? String(contentsOf: applied, encoding: .utf8),
           let g = Int(a.split(separator: "\n").first ?? ""), g == defaults.integer(forKey: "gen") {
            monNote.stringValue = "OBS のモニター:\n\(displayName(current?.name ?? ""))"
        }
        guard let d = current, let v = Audio.volume(d.id) else { knob.enabled = false; return }
        knob.enabled = true
        guard Date().timeIntervalSince(lastTouch) > 1 else { return }
        if knob.muted && v > 0.001 { knob.muted = false }
        if !knob.muted { knob.value = v }
    }
    func monToggleMute() {
        guard let d = current else { return }
        if knob.muted { knob.muted = false; knob.value = beforeMute; Audio.setVolume(d.id, beforeMute) }
        else { beforeMute = max(knob.value, 0.05); knob.muted = true; Audio.setVolume(d.id, 0) }
        lastTouch = Date()
    }
}

let app = NSApplication.shared
let delegate = App()
app.delegate = delegate
app.setActivationPolicy(.accessory)   // Dock には出さない
app.run()
