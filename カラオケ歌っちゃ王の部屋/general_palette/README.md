# 汎用パレット（どのシーンでも出しておく道具の Swift アプリ）

GridJapan の環境で、配信のときにいつも出しておく Mac のアプリ（1 ファイル、約 1,100 行）の写しです。**参考実装です。** 歌っちゃ王パレット（[../palette/](../palette/README.md)）と、ファイルと obs-websocket の合図でつながっています。なくても部屋は動きますが、マイクの切り替え・声の入口の大きさ・「配信中」の札は、この汎用パレットが受け持ちます。

![汎用パレットの画面（番号つき）](画面_番号つき.png)

GridJapan の環境で撮った画面です（2026-12-01。Yeti をつないでいなかったので「Yeti が見つかりません」と出ている）。

| 番号 | 枠 | 中身 |
| --- | --- | --- |
| 1 | マイク | 声を拾うマイクを 2 本から選ぶ（初期値 Yeti ｜ HORI）。選んだものは `mic_select.txt` に書き、歌っちゃ王パレットもこれを読んで、声を取るマイクを替える。OBS の入力「マイク」「マイク エコー1〜3」の機器も替える（`SetInputSettings`）。「OBS に入るマイクの音量」は、声の入口の大きさ（`mic_gain_db.txt`。歌っちゃ王パレットがいちばん先にかける）と、OBS の「マイク」のフェーダー |
| 2 | OBS 出力モニタ | OBS が配信に出す音を鳴らす機器（初期値 CalDigit）の音量のつまみ。機器の側の音量なので、配信の音は変わらない |
| 3 | テスト録音・再生 | OBS が配信に出す音を、プロセスタップで録り（最長 5 分）、くり返し聞く |
| 4 | カメラ モーションキャプチャ | アバターのページ（[../avatar/](../avatar/README.md)）が使うカメラを選ぶ（`camera.txt` に書き、`{to: "bucho", cmd: "camera"}` で知らせる）。顔を捉えた回数を出す。「リセット」で正面の向きを測り直させる |
| 5 | ECHO | 「マイク エコー1〜3」の ON/OFF と大きさ（OFF は音量を -100 dB にする） |
| 6 | 配信 | 今 YouTube で配信しているかの札（手で押す）。「配信中」の間は `{from: "general_palette", live: true}` を 2 秒ごとに送り、歌っちゃ王パレットのキーを原曲に固定する |

このほかに、離席中などのシーン（名前が「シーン_離席中」「シーン_Now_Loading」「ルーム_メンテナンス中」のもの。`AFK_SCENES` で変える）では、OBS の「マイク」「モニタリングミックス」を消音し、ほかのシーンでは消音を外します。画面の右には、GridJapan のボイトレ部屋用の枠（「ボイトレで見た動画」。[youtube/youtube_live.py](youtube/youtube_live.py) で YouTube Data API を使い、配信中の動画の概要欄に一覧を書く）もあります。カラオケ歌っちゃ王の部屋には関係ありません。

obs-websocket で何を送っているかは [../obs-websocket.md](../obs-websocket.md) にあります。

## GridJapan の環境から変えたところ（公開版）

中身は GridJapan の環境のコード（GRID-VTuber の `OBS/general_palette/general_palette.swift`）と同じです。違いは次だけです。

- 接続先・パスワード・ファイルの置き場・機器の名前を、`.app` と同じフォルダの `config.json` で変えられるようにした（ファイルの先頭の `GConfig`）
- 署名の初期値を、その Mac だけで使える仮の署名（`-`）にした（`build.sh`）

## 作り方と起動

```bash
cd カラオケ歌っちゃ王の部屋/general_palette
cp config.example.json config.json   # パスワード・マイクの名前などを書き換える
./build.sh
open 汎用パレット.app
```

## config.json の項目

| 項目 | 初期値 | 中身 |
| --- | --- | --- |
| `obsUrl` | `ws://127.0.0.1:4455` | obs-websocket の接続先 |
| `obsPassword` / `obsPasswordFile` | 空 / `~/.config/obs-studio-mcp/credentials.json` | パスワード。`obsPassword` が空なら、`obsPasswordFile` の JSON の `password` を読む |
| `dataDir` | `../palette` | `mic_select.txt`・`mic_gain_db.txt` を置くフォルダ。歌っちゃ王パレットの `dataDir` と同じ場所にする（初期値どうしなら同じ） |
| `cameraFile` | `../avatar/camera.txt` | アバターのページが読む、カメラの名前のファイル |
| `micName` | `Yeti` | 1 本目のマイク（入力と出力を持つ USB マイク）の名前の一部 |
| `altMicUid` | `HORI` | 2 本目のマイク（入力だけ）の UID の一部 |
| `monitorOutputName` | `CalDigit` | OBS のモニター音声の出力先の機器の名前の一部（OBS 出力モニタ・テスト録音・再生） |

`config.json`・`汎用パレット.app`・`youtube/watched.json` は git に入れません（`.gitignore` 済み）。

## 確かめたこと・確かめていないこと

- 確かめた: 公開版のコードが `swiftc -O` でビルドできる（2026-12-01、GridJapan の Mac）。GridJapan は、これと同じコードの汎用パレットで配信している
- 確かめていない: 公開版を起動すること、ほかの人の Mac で動かすこと
