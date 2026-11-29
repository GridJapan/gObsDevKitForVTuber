// app_tap.swift: 特定のアプリ（プロセス）の音だけを取り出し、仮の入力機器として OBS などに見せる（macOS 14.2 以降）
//
// 使い方:
//   ./app_tap --list                    音を扱っているプロセスの一覧（PID・出力中か・実行ファイル）
//   ./app_tap --name Safari             実行ファイル名に Safari を含むプロセスの音を、機器「App Tap」として出す
//   ./app_tap 1234 5678                 PID を指定する
//   ./app_tap --name Safari --device "Safari Tap"   機器の名前を変える
//   ./app_tap --name Safari --meter     1 秒ごとに音の大きさ（最大値）を出す（無音かどうかの確認用）
// このプログラムが動いている間だけ機器が見える。OBS では「音声入力キャプチャ」でその機器を選ぶ。
// 対象のアプリを起動し直しても、--name を使っていれば自動でつなぎ直す。スピーカーへの音は消さない。
import CoreAudio
import Foundation

func prop<T>(_ obj: AudioObjectID, _ sel: AudioObjectPropertySelector, _ initial: T) -> T? {
    var addr = AudioObjectPropertyAddress(mSelector: sel, mScope: kAudioObjectPropertyScopeGlobal, mElement: kAudioObjectPropertyElementMain)
    var v = initial
    var size = UInt32(MemoryLayout<T>.size)
    return AudioObjectGetPropertyData(obj, &addr, 0, nil, &size, &v) == noErr ? v : nil
}

func processObjects() -> [AudioObjectID] {
    var addr = AudioObjectPropertyAddress(mSelector: kAudioHardwarePropertyProcessObjectList, mScope: kAudioObjectPropertyScopeGlobal, mElement: kAudioObjectPropertyElementMain)
    var size: UInt32 = 0
    AudioObjectGetPropertyDataSize(AudioObjectID(kAudioObjectSystemObject), &addr, 0, nil, &size)
    var ids = [AudioObjectID](repeating: 0, count: Int(size) / MemoryLayout<AudioObjectID>.size)
    AudioObjectGetPropertyData(AudioObjectID(kAudioObjectSystemObject), &addr, 0, nil, &size, &ids)
    return ids
}

func psCommand(_ pid: pid_t) -> String {
    if pid < 0 { return "" }
    let p = Process(); p.executableURL = URL(fileURLWithPath: "/bin/ps"); p.arguments = ["-o", "comm=", "-p", String(pid)]
    let pipe = Pipe(); p.standardOutput = pipe; try? p.run(); p.waitUntilExit()
    return String(data: pipe.fileHandleForReading.readDataToEndOfFile(), encoding: .utf8)?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
}

var args = Array(CommandLine.arguments.dropFirst())
func option(_ name: String) -> String? {
    guard let i = args.firstIndex(of: name), i + 1 < args.count else { return nil }
    let v = args[i + 1]; args.removeSubrange(i...(i + 1)); return v
}
let namePart = option("--name")
let deviceName = option("--device") ?? "App Tap"
let wantMeter = args.contains("--meter")
let objs = processObjects()
func pidOf(_ o: AudioObjectID) -> pid_t { prop(o, kAudioProcessPropertyPID, pid_t(-1)) ?? -1 }

if args.contains("--list") {
    for o in objs {
        let pid = pidOf(o)
        let out = (prop(o, kAudioProcessPropertyIsRunningOutput, UInt32(0)) ?? 0) != 0
        print(pid, out ? "出力中" : "-", psCommand(pid))
    }
    exit(0)
}

let fixedPIDs = args.compactMap { pid_t($0) }
guard namePart != nil || !fixedPIDs.isEmpty else {
    fputs("--name <実行ファイル名の一部> か PID を指定してください（--list で一覧）\n", stderr); exit(2)
}
func findTargets() -> [AudioObjectID] {
    let all = processObjects()
    if !fixedPIDs.isEmpty { return all.filter { fixedPIDs.contains(pidOf($0)) } }
    return all.filter { psCommand(pidOf($0)).localizedCaseInsensitiveContains(namePart!) }
}

let uid = "app-tap." + deviceName.lowercased().replacingOccurrences(of: " ", with: "-")   // 機器の UID は毎回同じ（OBS が自動でつなぎ直す）
var tapID = AudioObjectID(kAudioObjectUnknown), aggID = AudioObjectID(kAudioObjectUnknown)
var currentPIDs: [pid_t] = []

func teardown() {
    if aggID != kAudioObjectUnknown { AudioHardwareDestroyAggregateDevice(aggID); aggID = AudioObjectID(kAudioObjectUnknown) }
    if tapID != kAudioObjectUnknown { AudioHardwareDestroyProcessTap(tapID); tapID = AudioObjectID(kAudioObjectUnknown) }
    currentPIDs = []
}

func build(_ targets: [AudioObjectID]) -> Bool {
    let desc = CATapDescription(stereoMixdownOfProcesses: targets)   // 対象の音を 2ch に混ぜて取り出す
    desc.name = deviceName
    desc.isPrivate = false                // 非公開にしない（OBS など別のアプリから見えるように）
    desc.muteBehavior = .unmuted          // スピーカーへの音はそのまま
    var err = AudioHardwareCreateProcessTap(desc, &tapID)
    guard err == noErr else { fputs("タップを作れません: \(err)（システム設定の「プライバシーとセキュリティ」で、このツールを動かしている端末アプリの音声録音を許可してください）\n", stderr); return false }
    let agg: [String: Any] = [
        kAudioAggregateDeviceNameKey: deviceName,
        kAudioAggregateDeviceUIDKey: uid,
        kAudioAggregateDeviceIsPrivateKey: false,
        kAudioAggregateDeviceIsStackedKey: false,
        kAudioAggregateDeviceTapAutoStartKey: true,
        kAudioAggregateDeviceTapListKey: [[kAudioSubTapUIDKey: desc.uuid.uuidString, kAudioSubTapDriftCompensationKey: true]],
    ]
    err = AudioHardwareCreateAggregateDevice(agg as CFDictionary, &aggID)
    guard err == noErr else { teardown(); fputs("集約機器を作れません: \(err)\n", stderr); return false }
    currentPIDs = targets.map(pidOf)
    print("機器「\(deviceName)」を作りました（対象 PID: \(currentPIDs)）。止めるときは Control + C"); fflush(stdout)
    return true
}

// 2 秒ごとに見直す。対象が消えたら機器を外し、また音を扱い始めたら作り直す
var announcedWaiting = false
func check() {
    let t = findTargets(), pids = t.map(pidOf)
    if t.isEmpty, !announcedWaiting { announcedWaiting = true; print("対象のプロセスが見つかりません。起動して音を出すのを待ちます"); fflush(stdout) }
    guard pids.sorted() != currentPIDs.sorted() else { return }
    teardown()
    if t.isEmpty { return }
    _ = build(t)
}
check()
if fixedPIDs.isEmpty { Timer.scheduledTimer(withTimeInterval: 2, repeats: true) { _ in check() } }
else if currentPIDs.isEmpty { exit(1) }

if wantMeter, aggID != kAudioObjectUnknown {
    var peak: Float = 0
    var procID: AudioDeviceIOProcID?
    AudioDeviceCreateIOProcIDWithBlock(&procID, aggID, nil) { _, input, _, _, _ in
        for buf in UnsafeMutableAudioBufferListPointer(UnsafeMutablePointer(mutating: input)) {
            guard let d = buf.mData else { continue }
            let p = d.assumingMemoryBound(to: Float.self)
            for i in 0..<Int(buf.mDataByteSize) / 4 { peak = max(peak, abs(p[i])) }
        }
    }
    AudioDeviceStart(aggID, procID)
    Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { _ in print(String(format: "peak %.4f", peak)); fflush(stdout); peak = 0 }
}
let handlers = [SIGINT, SIGTERM, SIGHUP].map { s -> DispatchSourceSignal in
    signal(s, SIG_IGN)
    let ds = DispatchSource.makeSignalSource(signal: s)
    ds.setEventHandler { teardown(); exit(0) }
    ds.resume()
    return ds
}
withExtendedLifetime(handlers) { RunLoop.main.run() }
