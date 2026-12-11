# リップシンク（カメラの顔で Live2D を動かす最小の例）

カメラに映った顔に合わせて、Live2D のモデルの首・目・口を動かすページ（HTML 1 枚、約 110 行）です。VTube Studio は使いません。無料の OSS（MediaPipe・Kalidokit・pixi-live2d-display）だけで、ブラウザの中で動きます。OBS にはブラウザソースで重ねます。

GridJapan がキャラクター「部長」を配信で動かしているページ（[../カラオケ歌っちゃ王の部屋/avatar/](../カラオケ歌っちゃ王の部屋/avatar/README.md)）から、顔の追跡の芯だけを抜き出しました。部長のモデル・OBS の接続・パレットには頼りません。

## 使い方

`file://` ではカメラもモデルも読めないので、このフォルダで手元のサーバーを立てます。

```bash
cd リップシンク
python3 -m http.server 8000 --bind 127.0.0.1
```

ブラウザで `http://127.0.0.1:8000/index.html` を開き、カメラを許可します。OBS では、ブラウザソース（1280x720）の URL にこれを入れます。OBS のブラウザソースでカメラを使うには、OBS を `--enable-media-stream` を付けて起動します（[../docs/OBSのセットアップ.md](../docs/OBSのセットアップ.md)）。

| URL の引数 | 中身 |
| --- | --- |
| `?model=<model3.json の URL>` | 自分のモデル。既定は Live2D 社のサンプルモデル Haru（pixi-live2d-display のテスト用の写しを CDN から読む） |
| `?image=<顔の画像の URL>` | カメラの代わりに静止画で試す |

## 流れ

1. カメラの映像 → MediaPipe FaceMesh で顔の点 468 個（`refineLandmarks` で目の点も）
2. Kalidokit の `Face.solve` で首の角度・目の開き
3. 口の開きは、唇の内側の間（点 13・14）÷ 両目の外の端の間（点 33・263）。カメラとの距離で変わらない
4. One Euro フィルタでぶれを消す（首の上下は強く、口は弱く）
5. pixi-live2d-display の `beforeModelUpdate` で、毎コマ `ParamAngleX` などに書く

## 調整の目安（部長の配信用ページの値）

| 部位 | One Euro の minCutoff | beta | 倍率・しきい値 |
| --- | --: | --: | --- |
| 首の左右 | 0.8 | 0.05 | 1.3 倍、±30 度で切る |
| 首の上下 | 0.5 | 0.04 | 2.0 倍（カメラ越しだと小さく出るので強め）、±30 度で切る |
| 首の傾き | 0.8 | 0.05 | 1.0 倍、±30 度で切る |
| 口の開き | 4 | 3 | 唇の比 0.004 で閉、0.32 で全開、0.6 乗で持ち上げる |

部長のページでは、このほかに「追い始めの約 2 秒の平均を正面にする」「目は 0.35 以下を閉・0.7 以上を開に切る」「口は 0.75 と 1.0 のあいだを約 0.15 秒で寄せる」「左右の鏡写し」も入れています（[../カラオケ歌っちゃ王の部屋/avatar/index.html](../カラオケ歌っちゃ王の部屋/avatar/index.html)）。

## つまずきやすい所

更新のあとで `coreModel.getParameterValueById("ParamMouthOpenY")` を外から読むと、書いた値が見えません（0 や待機モーションの値が返る）。pixi-live2d-display（Cubism 4）は、更新の最後に、モーションのあとで保存した値へ戻すためです。確かめるときは、`beforeModelUpdate` の中で読みます。

## 確かめたこと・確かめていないこと

- 確かめた（2026-11-29）: Chromium で `?image=https://storage.googleapis.com/mediapipe-assets/portrait.jpg`（MediaPipe の公開のテスト画像）を開き、6 秒で 238 コマの顔が見つかり、描く直前に `ParamMouthOpenY` 0.76・`ParamAngleX` -2.1 が入ること。Haru が表示された
- 確かめていない: このページをカメラで動かすこと。部長のページは同じ作りで、外付けのカメラ（eMeet C980 Pro）で動いている

## 使っているもの

| もの | 版 | ライセンス |
| --- | --- | --- |
| Live2D Cubism Core | `cubism.live2d.com/sdk-web/cubismcore/` の最新 | Live2D Proprietary Software License（再配布可能コード）。使うときは Live2D の利用規約を確かめる |
| pixi.js | 6.5.10 | MIT |
| pixi-live2d-display | 0.4.0（Cubism 4 用） | MIT |
| @mediapipe/face_mesh | 0.4.1633559619 | Apache-2.0 |
| kalidokit | 1.1.5 | MIT |
| サンプルモデル Haru | pixi-live2d-display の test/assets の写しを CDN から読む（このリポジトリには入っていない） | Live2D の無償提供素材の規約 |

このページのコードは、リポジトリの [LICENSE](../LICENSE)（MIT）で配ります。
