# obs-websocket の使い方（カラオケ歌っちゃ王の部屋）

カラオケ歌っちゃ王の部屋は、部品どうし・部品と OBS のやりとりを、すべて **obs-websocket** で行っています。この文書に、どの部品が、何のために、どの要求とイベントを使っているかを全部書きます。コードは全部このフォルダに入っています。

## 全体構成

![カラオケ歌っちゃ王の部屋の全体構成（obs-websocket を中心に）](全体構成図.png)

OBS の中の obs-websocket を真ん中に、OBS の外の部品（パレット 2 つ・Python のスクリプト）と、OBS の中のブラウザソースのページ（部屋・BGM・アバター）が、すべて obs-websocket でつながっています（橙の線）。音（緑）は、パレットと OBS の間を、Audio Monitor と USB マイクの出力端子と仮想の入力機器「モニタリングミックス」で行き来します。元の図: [全体構成図.svg](全体構成図.svg)。

## OBS を拡張する方法と、このキットが obs-websocket を使う理由

OBS を自動化・拡張する方法は、大きく 4 つあります（2026-12-01 に Grok に聞いた答えを、GridJapan で整理したもの）。

| 方法 | 向いている用途 | 例 |
| --- | --- | --- |
| **obs-websocket** | OBS の外のアプリ・ボット・スクリプト・操作盤から操作する | Streamer.bot・Touch Portal・Macro Deck・Stream Deck の OBS 連携など、有名な道具の多くが使っている。外から OBS を動かすときの事実上の標準 |
| Lua・Python のスクリプト | OBS の中で完結する軽い自動化 | OBS の「ツール → スクリプト」で読み込む |
| ネイティブのプラグイン（C・C++） | 新しいソースやフィルターを作るなど、OBS そのものに機能を足す | このキットが使っている Audio Monitor（exeldro）。作るのは難しい |
| 専用のプラグイン | 決まった用途の自動化 | Advanced Scene Switcher（シーンの自動切り替え） |

このキットは、部品が OBS の外にあります（Mac のアプリ 2 つ、OBS のブラウザソースで開くページ 3 つ、Python のスクリプト）。外の部品から OBS を操作し、部品どうしで合図を送り合うので、obs-websocket を使っています。音を処理する部分（モニタリング・伴奏のタップ・キー・多重録音）は、OBS のプラグインではなく、OBS の外の Mac のアプリ（Swift）で作りました。macOS の音の機能（CoreAudio・プロセスタップ）を直接使い、操作の窓も自由に作れるためです。OBS とのやりとりは、ほかの部品と同じく obs-websocket です。

## obs-websocket とは

OBS を外から操作するための仕組みです。OBS 28 以降は最初から入っています。WebSocket（ブラウザやアプリが使う通信の決まった形）で、JSON を送り合います。

- 有効にする: OBS の「ツール → WebSocket サーバー設定」で「WebSocket サーバーを有効にする」を ON にし、パスワードを決める（ポートは既定の 4455）
- 仕様（英語）: https://github.com/obsproject/obs-websocket/blob/master/docs/generated/protocol.md
- パスワードは、画面にもコミットにも出さない。このフォルダでは `room/config.js`・`palette/config.json`・`general_palette/config.json` に書き、どれも `.gitignore` で git に入らない

WebSocket が使える言語なら、どれでもつなげます。このフォルダでは、部品ごとに次の言語を使っています。

| 部品 | 言語 | つなぎ方 |
| --- | --- | --- |
| 歌っちゃ王パレット（[palette/palette.swift](palette/palette.swift)） | Swift | 自前の接続部品（`final class OBS`）。`URLSessionWebSocketTask` を使う |
| 汎用パレット（[general_palette/general_palette.swift](general_palette/general_palette.swift)） | Swift | 同じ作りの自前の接続部品 |
| 部屋のページ（[room/index.html](room/index.html)）・BGM のページ（[bgm/index.html](bgm/index.html)） | JavaScript | 自前の小さな接続部品 [room/obs_link.js](room/obs_link.js)（73 行） |
| アバターのページ（[avatar/index.html](avatar/index.html)） | JavaScript | ページの中に、同じ作りの接続部分 |
| OBS に部屋を作るスクリプト（[setup_obs.py](setup_obs.py)） | Python | ライブラリ `obsws-python` |

Swift と JavaScript では、ライブラリを使わず、仕様どおりのやりとりを自分で書いています（短く、依存が増えないため）。Python は、ライブラリのほうが短く書けるので、`obsws-python` を使っています。

## つなぎ方（どの部品も同じ流れ）

1. OBS につなぐと、OBS が `Hello`（op 0）を送ってくる。パスワードがあれば、`salt` と `challenge` が入っている
2. `Identify`（op 1）を送る。認証の文字列は `base64(sha256(base64(sha256(パスワード + salt)) + challenge))`。受け取りたいイベントの種類（`eventSubscriptions`）もここで決める
3. OBS が `Identified`（op 2）を返したら、つながった
4. 要求は `Request`（op 6）で送り、答えは `RequestResponse`（op 7）で届く。`requestId` で対応を取る
5. イベントは `Event`（op 5）で届く
6. 切れたら 3 秒おいてつなぎ直す

Swift では、[palette/palette.swift](palette/palette.swift) の `OBS.handle` で次のように書いています。

```swift
case 0:   // Hello: パスワードがあれば認証を付けて Identify
    var ident: [String: Any] = ["rpcVersion": 1, "eventSubscriptions": 1 | 4 | 64]   // General（CustomEvent）と Scenes（シーンの切り替え）と Outputs（配信・録画の開始と終了）
    if let a = d["authentication"] as? [String: String], let ch = a["challenge"], let salt = a["salt"] {
        let pw = /* config.json の obsPassword、なければ obsPasswordFile の JSON の password */
        ident["authentication"] = b64sha(b64sha(pw + salt) + ch)
    }
    send(["op": 1, "d": ident])
case 2: ready = true   // Identified。ここから要求を送れる
case 5: /* イベント（CustomEvent・CurrentProgramSceneChanged・StreamStateChanged・RecordStateChanged） */
case 7: /* 要求の答え。requestId で、待っている処理に渡す */
```

```swift
func request(_ type: String, _ data: [String: Any] = [:], _ cb: @escaping ([String: Any]) -> Void = { _ in }) {
    guard ready else { return }
    seq += 1; let id = "r\(seq)"; pending[id] = cb
    send(["op": 6, "d": ["requestType": type, "requestId": id, "requestData": data]])
}
```

JavaScript では、[room/obs_link.js](room/obs_link.js) で次のように書いています。

```js
ws = new WebSocket(OBS_WS.url);
ws.onmessage = async ev => {
  const m = JSON.parse(ev.data);
  if (m.op === 0) {  // Hello → Identify（General のイベントだけ購読。CustomEvent はここに入る）
    const d = { rpcVersion: 1, eventSubscriptions: 1 };
    if (m.d.authentication) {
      const { salt, challenge } = m.d.authentication;
      d.authentication = await sha256b64((await sha256b64(OBS_WS.password + salt)) + challenge);
    }
    ws.send(JSON.stringify({ op: 1, d }));
  } else if (m.op === 2) { ready = true; onReady(); }
  else if (m.op === 7 && pending[m.d.requestId]) { pending[m.d.requestId](m.d.responseData || {}); delete pending[m.d.requestId]; }
  else if (m.op === 5 && m.d.eventType === "CustomEvent") onEvent(m.d.eventData);
};
ws.onclose = () => { ready = false; setTimeout(connect, 3000); };
```

Python では、`obsws-python` が上の流れを全部行うので、[setup_obs.py](setup_obs.py) は次のように短く書けます。

```python
import obsws_python as obs
c = obs.ReqClient(host="127.0.0.1", port=4455, password=pw, timeout=10)
if c.get_stream_status().output_active:
    sys.exit("配信中です。配信を止めてから実行してください")
c.create_scene("ルーム_歌っちゃ王練習部屋")
```

## 部品が使っている要求（Request）

### 歌っちゃ王パレット（palette/palette.swift）

| 要求 | いつ・何のために |
| --- | --- |
| `GetCurrentProgramScene` | つないだとき。今のシーンが部屋なら、窓を出してミキサーを動かす |
| `GetStreamStatus`・`GetRecordStatus` | つないだとき。配信か録画をしていたら、キーを原曲に固定する |
| `SetCurrentProgramScene` | 「この部屋を表示」ボタン |
| `SetInputAudioTracks` | 「モニタリングミキサーの調整で配信する」（`setStream`）。ON のとき、「マイク」「マイク エコー1〜3」と伴奏のソースを配信のトラック 1 から外し、「モニタリングミックス」をトラック 1 に乗せる。OFF のときは逆 |
| `SetInputAudioMonitorType` | 同上。ON のとき伴奏のソースのモニターを切る（伴奏はパレットが耳に届けるため） |
| `SetInputAudioSyncOffset` | 同上。ON のとき伴奏のソースの同期オフセットを 0 ms、OFF のとき 110 ms |
| `SetSourceFilterEnabled` | 同上。伴奏のソースのフィルター「モニタリングへ」（Audio Monitor）を ON・OFF する。ON の間、伴奏が USB マイクの出力端子（通り道）へ出て、パレットがタップで拾う |
| `SetInputVolume`・`GetInputVolume` | 「停止中 BGM」の大きさのスライダー（BGM のソースのフェーダー） |
| `BroadcastCustomEvent` | 部屋のページ・BGM のページへの合図（下の「部品どうしの合図」） |

### 汎用パレット（general_palette/general_palette.swift）

| 要求 | いつ・何のために |
| --- | --- |
| `GetCurrentProgramScene` | つないだとき。今のシーンを知る |
| `GetInputMute`・`SetInputMute` | 離席中などのシーン（`AFK_SCENES`）に入ったら、「マイク」「モニタリングミックス」を消音し、ほかのシーンでは必ず消音を外す |
| `GetInputAudioMonitorType`・`SetInputAudioMonitorType` | 「マイク」の入力を OBS のモニターで聞く部屋の切り替え（いまは対象の部屋なし） |
| `GetInputVolume`・`SetInputVolume` | 「OBS に入るマイクの音量」（「マイク」のフェーダー）と、ECHO（「マイク エコー1〜3」。OFF は音量を -100 dB にする） |
| `GetInputSettings`・`SetInputSettings` | マイクの切り替え（Yeti ｜ HORI）。「マイク」「マイク エコー1〜3」の `device_id` を、選んだマイクにする |
| `BroadcastCustomEvent` | 「配信中」の札（2 秒ごと）、アバターへのカメラの切り替え・正面の測り直し |

### 部屋のページ（room/index.html）

| 要求 | いつ・何のために |
| --- | --- |
| `GetSceneItemId`・`GetSceneItemTransform` | アバターのソース（`config.js` の `avatarSource`）の場所を知る |
| `SetSceneItemTransform` | 曲を流している間、アバターを左はしへ動かし、止めたら戻す |
| `BroadcastCustomEvent` | 部屋の状態をパレット・BGM・アバターに知らせる（[room/obs_link.js](room/obs_link.js) の `broadcast`） |

### BGM のページ（bgm/index.html）・アバターのページ（avatar/index.html）

`BroadcastCustomEvent` だけを使います（今の曲名・顔の追跡の状態を知らせる）。

### setup_obs.py

`GetStreamStatus`（配信中なら止まる）・`GetSceneList`・`CreateScene`・`GetInputList`・`CreateInput`・`SetInputSettings`・`GetSourceFilterList`・`CreateSourceFilter`・`SetSourceFilterSettings`・`SetSourceFilterEnabled`・`SetInputAudioMonitorType`・`SetCurrentProgramScene`。シーン・部屋のページ・BGM のページ・フィルター「モニタリングへ」・音声入力「モニタリングミックス」を作ります。

## 受け取っているイベント（Event）

| 部品 | 購読（`eventSubscriptions`） | 使うイベント |
| --- | --- | --- |
| 歌っちゃ王パレット | `1 \| 4 \| 64`（General・Scenes・Outputs） | `CustomEvent`（部屋・BGM・汎用パレットからの合図）、`CurrentProgramSceneChanged`（部屋のシーンの間だけ窓を出す）、`StreamStateChanged`・`RecordStateChanged`（配信・録画の間はキーを固定） |
| 汎用パレット | `1 \| 4 \| (1 << 16)`（General・Scenes・InputVolumeMeters） | `CustomEvent`、`CurrentProgramSceneChanged`（離席中の消音）、`InputVolumeMeters`（メーター） |
| 部屋・BGM・アバターのページ | `1`（General） | `CustomEvent` |

## 部品どうしの合図（CustomEvent）

部品どうしは、`BroadcastCustomEvent` で JSON を送り、全員が `CustomEvent` として受け取ります。宛先は `to`、送り主は `from` で書き、関係ない合図は読み飛ばします。

### パレット → 部屋のページ（`to: "utachaoh"`）

| `cmd` | 中身 | 何をするか |
| --- | --- | --- |
| `select` | `index`, `guide` | 選曲画面のカーソルを動かす（クリック・上下キー・▲▼） |
| `play` | `index`, `guide` | その曲を流す（`guide: true` でガイドメロあり） |
| `pause` | | 一時停止・再開 |
| `seek` | `time` | 再生位置を動かす |
| `stop` | | 止めて選曲画面に戻る |
| `key` | `key` | 今のキー（-6〜+6）を、画面の右上に出す |
| `tracks` | `song`, `selected`, `tracks` | 多重録音の 8 トラックの並びを、画面の下に描く |
| `autoReturn` | `on` | 曲が終わったら選曲画面に戻るか |
| `hello` | | 今の状態を送り直してもらう（BGM・アバターも送る） |
| `bars` | `on` | 声がとぎれたらカラーバーにする機能を止める・戻す（確かめるとき用） |

### パレット → 部屋のページ（`to: "utachaoh_mix"`）

0.1 秒ごと（声の高さと周波数は 0.05 秒ごと）。`mic`・`kar`（メーター 0〜1）、`micDb`・`karDb`（マイク音量・カラオケ音量）、`fxOn`・`fxName`・`fxDb`・`fxSec`（響き）、`pitch`（声の高さ。MIDI の音の番号、声がないときは -1）、`spec`（周波数の 18 本の棒）。部屋のページは、これでモニタリングミキサーの表示・声の高さ・液晶パネルの棒を描き、**`pitch` が 0 以上のときを「声がある」として、カラーバーとピー音を切り替える**。

### 部屋のページ → 全員（`from: "utachaoh_tv"`）

`mode`（`menu`・`playing`・`paused`・`ended`）、`index`、`guide`、`key`、`autoReturn`、`title`、`time`、`duration`、`url`、`tv`（テレビの位置）。流している間は 0.25 秒ごと。

- パレット: 再生位置のスライダー、曲を流している間だけ伴奏のタップを入れる、多重録音
- BGM のページ: `mode` が `menu` の間だけ BGM を流す
- アバターのページ: `?stand=auto` のとき、`mode` が `menu` 以外の間、マイクスタンドを握る

### BGM のページ ↔ パレット

- BGM → パレット `from: "utachaoh_bgm"`: `title`（流れている曲名）、`on`（流しているか）、`enabled`
- パレット → BGM `to: "utachaoh_bgm"`, `cmd: "enable"`, `on`: 「BGM 再生」のチェック

### 汎用パレット → 全員

- `from: "general_palette"`, `live`: 「配信中」の札。2 秒ごと。歌っちゃ王パレットは、`live: true` の間キーを原曲に固定する（OBS が配信・録画をしている間も固定する）
- `to: "bucho"`, `cmd: "camera"`, `name`: アバターのページが使うカメラを替える
- `to: "bucho"`, `cmd: "reset"`: アバターの正面の向きを測り直す
- `to: "general_palette"`, `cmd: "test"`, `op`（`rec`・`stop`・`play`）: テスト録音・再生のボタンを、ほかの部品から押す

### アバターのページ

- アバター → 全員 `from: "bucho_track"`: 使っているカメラ・顔を捉えた回数など（2 秒ごと。OBS の中のブラウザはログが見えないため）
- 全員 → アバター `to: "bucho"`, `cmd: "puppet"`: `yaw`・`pitch`・`roll`・`eyeX`・`eyeY`・`mouth` で、顔の追跡の代わりに動かす（撮影用。5 秒来なければ追跡に戻る。`on: false` で戻す）

## 1 曲歌うときの流れ

1. パレットで曲をダブルクリック → パレットが `{to: "utachaoh", cmd: "play", index, guide}` を送る
2. 部屋のページが YouTube の動画を流し、テレビに寄る。アバターを `SetSceneItemTransform` で左へ動かす。`{from: "utachaoh_tv", mode: "playing", …}` を 0.25 秒ごとに送る
3. BGM のページが `mode: "playing"` を見て BGM を消す。アバターのページがマイクスタンドを握る
4. パレットが再生位置 0.3 秒を超えたのを見て、伴奏のタップを入れる（OBS がフィルター「モニタリングへ」で USB マイクの出力端子に出している伴奏を拾う）。声と伴奏を混ぜてイヤホンへ出し、同じ音を「モニタリングミックス」として OBS に渡す
5. パレットが `{to: "utachaoh_mix", pitch, …}` を 0.05 秒ごとに送る。部屋のページは、再生の最初から 15 秒（待機期間）が過ぎてから、3 秒 `pitch` が -1 のままなら、テレビをカラーバー、音をピー音にする
6. 曲が終わる → 部屋のページが選曲画面に戻り `mode: "menu"` を送る → BGM が戻り、アバターがスタンドを離す

## 決まり（実際に困ったこと）

- **配信中に、初めて使う要求を送らない。** `GetInputPropertiesListPropertyItems` で、配信中の OBS が落ちたことがある
- **Audio Monitor が付いた入力の消音を、obs-websocket で切り替えない。** OBS が固まることがある。代わりに、音量を -100 dB にするか、トラックの ON/OFF で切り替える（汎用パレットの ECHO、歌っちゃ王パレットの `setStream`）
- **OBS の名前（シーン・ソース・フィルター）で相手を探す。** 名前を変えたら、`config.json`・`config.js`・`setup_obs.py` の引数をそろえる
- 部屋のページは、OBS のブラウザソースの中で開いたときだけ OBS につなぐ（`window.obsstudio` があるとき。`?link=1` で外でもつなぐ）。普通のブラウザで開いたページまで合図を受けて、YouTube が二重に鳴ったことがあるため
- 合図は全員に届くので、`to` と `from` を必ず見て、自分宛て以外は読み飛ばす
