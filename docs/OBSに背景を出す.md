# OBS に自作の背景（HTML）を出す

背景は HTML 1 枚（外部の画像なし）、OBS への登録は Python 1 本です。

- スクリプト: [kit/add_to_obs.py](../kit/add_to_obs.py)
- 見本の背景（星月夜。173 行・外部ファイルなし）: [kit/starry.html](../kit/starry.html)

## 確かめたこと（2026-11-29・GridJapan の Mac・OBS 33.0.1）

- OBS を起動したまま実行 → シーンとブラウザソース、音声入力キャプチャが作られ、シーンに切り替わった。OBS の画面を撮ると、星月夜が出た（![星月夜](星月夜をOBSに出した画面.png)）。そのあと、テスト用のシーンと入力は消した
- 配信中は実行しない作り（`GetStreamStatus` が配信中なら止まる）
- **確かめていないこと**: 他の人の Mac・Windows。OBS 32 以前

## 手順

1. OBS 28 以降（obs-websocket が入っている）。「ツール → WebSocket サーバー設定」で「WebSocket サーバーを有効にする」を ON、パスワードを決める（既定のポート 4455）
2. Python の道具 `uv`（`brew install uv`）。`uvx` が `obsws-python` を自動で入れる
3. `kit/starry.html` と `kit/add_to_obs.py` を同じフォルダに置く
4. 実行（パスワードは環境変数で渡す。履歴に残したくないときは、先に `read -s OBS_WS_PASSWORD; export OBS_WS_PASSWORD`）:

```bash
OBS_WS_PASSWORD='決めたパスワード' uvx --with obsws-python python add_to_obs.py starry.html --scene 星月夜
```

5. OBS のシーン「星月夜」に背景が出る。自分の背景は、`starry.html` を書き換える（1920x1080。Canvas・CSS・three.js のどれでもよい）

## つまずきやすいところ

- `ConnectionRefusedError`: OBS の WebSocket サーバーが OFF、またはポートが違う
- 背景が真っ黒: ブラウザソースは「表示中のシーン」でしか描画されない。スクリプトは最後にシーンへ切り替える
- 配信中に実行すると止まる（安全のため）
