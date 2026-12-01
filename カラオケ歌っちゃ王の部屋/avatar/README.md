# アバターのページ（カメラの顔の動きで Live2D を動かす）

GridJapan の環境で、キャラクター「部長」を動かしているページ（HTML 1 枚）の写しです。**参考実装です。Live2D のモデルは入っていません。** 自分のモデル（`.model3.json`）の場所を指定して使います。

- カメラの映像から MediaPipe で顔を見つけ、Kalidokit で首・体の傾き・目・視線・口の開きに直して、pixi-live2d-display でモデルを動かす。VTube Studio は使わない
- 口の開きは、唇の内側の間の長さで決める。マイクの音量では口を動かさない
- 首と目は One Euro フィルタでぶれを抑える。片目をはっきり閉じた状態が 1 秒続いたときだけウィンクにする
- `?stand=auto` で、部屋のページが曲を流している間だけマイクスタンドを握る（[mic_stand/](mic_stand/) の絵。GridJapan が Codex の画像生成で描いたもの）
- 背景は透明。OBS のブラウザソース（1920x1080）で部屋に重ねる

obs-websocket では、部屋のページの状態（`{from: "utachaoh_tv"}`）を受けてマイクスタンドを出し入れし、汎用パレットからカメラの切り替え・正面の測り直しを受け、顔の追跡の状態（`{from: "bucho_track"}`）を 2 秒ごとに送ります（[../obs-websocket.md](../obs-websocket.md)）。

## 使い方

1. `../room/config.js` の `avatarModel` に、自分の Live2D モデルの `model3.json` の場所を書く（このページから見た場所。または `?model_url=` で渡す）
2. カメラは安全な接続（https か http://127.0.0.1）でしか開けず、`file://` ではモデルも読めない。このフォルダの 1 つ上で、手元のサーバーを立てる:

```bash
cd カラオケ歌っちゃ王の部屋
python3 -m http.server 8770 --bind 127.0.0.1
```

3. OBS で、部屋のシーンにブラウザソース（1920x1080、URL は `http://127.0.0.1:8770/avatar/index.html?stand=auto`）を足す。ソースの名前を `../room/config.js` の `avatarSource` に書くと、曲を流している間、部屋のページがアバターを左へ寄せる
4. OBS を起動するときに `--enable-media-stream` を付ける（ブラウザソースでカメラを使うため。[../../docs/OBSのセットアップ.md](../../docs/OBSのセットアップ.md)）
5. 使うカメラは、汎用パレットの「カメラ モーションキャプチャ」で選ぶ（`camera.txt`）。`?cam=カメラの名前の一部` でも決められる

主な URL の引数: `?x=960&h=5400&top=-150`（左右の位置・全身の高さ・上端）、`?track=0`（追跡しない）、`?bg=1`（確かめる用の背景色）、`?look=night`（夜の背景になじませる見た目）、`?outline=strong`（白い縁取り）、`?res=2`（高精細）。全部の説明はページの先頭のコメントにあります。

## GridJapan の環境から変えたところ（公開版）

- OBS の接続先とパスワードを、部屋のページと同じ `../room/config.js` から読む
- モデルの場所を、`?model_url=` か `ROOM.avatarModel` で指定するようにした（GridJapan のモデルは入れていない）

## 確かめたこと・確かめていないこと

- 確かめていない: 公開版のページで、ほかのモデルを動かすこと。GridJapan は、これと同じコードのページで、自分のモデルを配信で動かしている
- Live2D の Cubism Core は、Live2D 社の配布元（cubism.live2d.com）から読み込む。使うときは、Live2D の利用規約（出版許諾など）を確かめる
