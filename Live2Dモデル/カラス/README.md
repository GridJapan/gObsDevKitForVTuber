# カラス（写真調の Live2D モデル）

写真のようなハシブトガラスの Live2D モデルです。GridJapan の歌枠で、「不可幸力」を歌うときの背景に重ねるために作りました。絵は Codex の画像生成で描いた1枚を切り分けたもので、Live2D 社の素材は使っていません。Cubism Editor は使わず、AI（Claude）にコードで組ませました。

![カラス](プレビュー/カラス_リアル_全身.png)

![待機中の揺れ](プレビュー/カラス_リアル_ゆらゆら.gif)

## ファイル

| ファイル | 中身 |
|---|---|
| `Crow.model3.json` | 読み込みの入口。pixi-live2d-display などにはこれを渡す |
| `Crow.moc3` | moc3 5.0 形式 |
| `Crow.physics3.json` | 物理演算（尾の揺れだけ） |
| `Crow.2048/texture_00.png` | テクスチャ（2048x2048、1枚） |
| `元の絵/` | 元の絵3枚（通常・目を閉じた版・くちばしを開いた版。緑の背景） |
| `diff_layer.py` | 元の絵と描き変えた絵を比べ、違う画素だけを透明な PNG（差分の部品）にするスクリプト |
| `crow.html` | GitHub からこのモデルを読み込み、首を振りながらくちばしを開け閉めする見本のページ（pixi-live2d-display） |
| `プレビュー/` | 全身・まばたきとくちばし・頭の向き4通りの画像と、待機中の揺れの GIF |

`model3.json` には `EyeBlink`（まばたき）と `LipSync`（口パク）のグループを入れてあります。

## 使い方

このフォルダの4つ（`Crow.model3.json`・`Crow.moc3`・`Crow.physics3.json`・`Crow.2048/`）を、同じ並びのまま置いて `Crow.model3.json` を読み込みます。moc3 は Cubism 5.0 形式（moc3 のバージョン 5）です。Live2D 公式の Cubism Core 5.1 の整合性チェック（`hasMocConsistency`）を通ることを確かめています。

ブラウザで試すなら、`crow.html` を置いたフォルダで手元の HTTP サーバーを起動し、`http://127.0.0.1:8000/crow.html` を開きます。

```bash
python3 -m http.server 8000 --bind 127.0.0.1
```

カラスを重ねる背景は [背景/カラスのあそびば](../../背景/カラスのあそびば/README.md) にあります。

## パラメータ

| ID | 範囲 | 動き |
|---|---|---|
| `ParamAngleX` | -30〜30 | 頭を左右に向ける |
| `ParamAngleY` | -30〜30 | 頭を上下に向ける |
| `ParamAngleZ` | -30〜30 | 首をかしげる |
| `ParamBodyAngleX` | -10〜10 | 体を左右に傾ける（足は地面に着いたまま） |
| `ParamBodyAngleY` | -10〜10 | 体を前後に傾ける |
| `ParamBodyAngleZ` | -10〜10 | 体を足元を中心に回す |
| `ParamBreath` | 0〜1 | 呼吸でふくらむ |
| `ParamEyeLOpen` / `ParamEyeROpen` | 0〜1（既定 1） | まばたき。0 で白っぽい瞬膜が閉じる |
| `ParamMouthOpenY` | 0〜1 | くちばしを開く（口の中が見える） |
| `ParamTail` | -1〜1 | 尾の揺れ。物理演算が `ParamBodyAngleX` と `ParamBodyAngleZ` から動かす |

目玉の左右・上下（`ParamEyeBallX/Y`）はありません。実物のカラスは目が小さく、動かしても見えないためです。

## 大きさと位置

- キャンバスは 1024x1536 ピクセル
- 正面を向いて立っている全身。頭の中心はキャンバスの (650, 340) 付近、足の先は y = 1375 付近
- 尾が左下に伸びているので、体の中心は横方向で少し右寄り

## 差分の部品を自分の絵で作る

`diff_layer.py` は Python 3 と Pillow・NumPy・SciPy で動きます。`元の絵/` の3枚で試せます。

```bash
python3 diff_layer.py 元の絵/crow_raw.png 元の絵/crow_eyes_closed.png eyes_closed.png
python3 diff_layer.py 元の絵/crow_raw.png 元の絵/crow_beak_open.png beak_open.png
```

```
eyes_closed.png: 違う画素 1605 個、範囲 x=550〜739 y=315〜359
beak_open.png: 違う画素 3360 個、範囲 x=601〜696 y=402〜493
```

## ライセンス

このリポジトリの [LICENSE](../../LICENSE)（MIT）に従います。
