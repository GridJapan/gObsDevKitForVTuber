# Mac で「特定のアプリの音だけ」を OBS に渡す

OBS の「アプリ音声キャプチャ」は、アプリの bundle ID で相手を選ぶ。Wine のアプリのように bundle ID が空のものは選べない（一覧を開くだけで OBS が落ちたことがある）。そこで macOS 14.2 以降の「プロセスタップ」で、プロセスから直接音を取り、仮の入力機器として見せる。

- ソース: [kit/app_tap.swift](../kit/app_tap.swift)（約 130 行）

## 確かめたこと（2026-11-29・GridJapan の Mac）

- Apple Swift 6.4.2・macOS 27.2（arm64）で `swiftc -O app_tap.swift -o app_tap` が通る（Swift 6 向けの警告が出るが、動く）
- `./app_tap --list` で、音を扱っているプロセスの一覧が出る
- 25 秒のサイン波を `afplay` で流し、`./app_tap --name afplay --meter` を動かすと、機器「App Tap」が作られ、音の大きさ（`peak`）が 0 でない値で出た（0.0056）。**音は拾えている**。原音との比は測っていない
- 止めると、機器は消える
- OBS の音声入力キャプチャを、この機器の UID（`app-tap.app-tap`）で作るところまで確かめた。**OBS のメーターが振れるかまでは見ていない**
- **確かめていないこと**: 他の Mac・macOS 14.2〜15。初回に、端末アプリへ「システムの音声録音」の許可が出る場合がある

## 使い方

```bash
swiftc -O app_tap.swift -o app_tap
./app_tap --list                         # 音を扱っているプロセスの一覧
./app_tap --name Safari                  # 実行ファイル名に Safari を含むプロセスの音を、機器「App Tap」として出す
./app_tap --name Safari --device "Safari Tap"
./app_tap --name Safari --meter          # 1 秒ごとに音の大きさを出す
```

OBS では「音声入力キャプチャ」を足し、デバイスで「App Tap」を選ぶ。機器は、このプログラムが動いている間だけ見える。`--name` を使えば、対象のアプリを起動し直しても 2 秒ごとに付け替える。スピーカーへの音は消さない（`muteBehavior = .unmuted`）。

## 仕組み

- `CATapDescription(stereoMixdownOfProcesses:)` で対象の音を 2ch に混ぜる。`isPrivate = false` にしないと OBS から見えない
- そのタップを入れた集約機器（`AudioHardwareCreateAggregateDevice`）を作る。機器の UID は毎回同じにして、OBS が自動でつなぎ直せるようにする
- 音を出していないプロセスにタップを入れると、集約機器ごと止まることがある（GridJapan の環境で、約 6 分間に 283 回止まって作り直した記録がある）。使うときは、音が出てから動かす
