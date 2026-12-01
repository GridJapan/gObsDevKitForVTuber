"""OBS に「カラオケ歌っちゃ王の部屋」のシーンを作る（何度実行してもよい。あれば設定を上書きする）。

作るもの（名前は引数で変えられる。パレットの config.json と同じ名前にする）:
  1. シーン「ルーム_歌っちゃ王練習部屋」
  2. ブラウザソース「背景 歌っちゃ王練習部屋」（room/index.html。1920x1080。音は OBS で扱う）
  3. 2 に付けるフィルター「モニタリングへ」（プラグイン Audio Monitor）。伴奏を、USB マイクの出力端子（通り道）へ出す
  4. 音声入力キャプチャ「モニタリングミックス」（パレットが作る仮想の入力機器 jp.gridjapan.earmix.mix を読む）
  5. ブラウザソース「BGM 歌っちゃ王」（bgm/index.html。選曲画面の間だけ BGM を流す。音のファイルは bgm/README.md の手順で自分で置く。--no-bgm で作らない）

準備:
  - OBS の「ツール → WebSocket サーバー設定」で WebSocket を有効にし、パスワードを決める
  - プラグイン Audio Monitor（exeldro）を入れて、OBS を起動し直す
  - 入力と出力の両方を持つ USB マイクを、OBS を起動する前につなぐ

実行（このフォルダで）:
  OBS_WS_PASSWORD='決めたパスワード' uvx --with obsws-python python setup_obs.py --mic "Yeti"
  --mic には、USB マイクの名前の一部を書く（swift list_audio_devices.swift で一覧が出る）
"""
import argparse
import os
import pathlib
import subprocess
import sys

import obsws_python as obs

HERE = pathlib.Path(__file__).resolve().parent
MIX_UID = "jp.gridjapan.earmix.mix"   # palette.swift の MIX_UID と同じ

ap = argparse.ArgumentParser(description="OBS にカラオケ歌っちゃ王の部屋を作る")
ap.add_argument("--mic", required=True, help="伴奏の通り道にする USB マイクの名前の一部（出力端子のあるもの）")
ap.add_argument("--scene", default="ルーム_歌っちゃ王練習部屋")
ap.add_argument("--source", default="背景 歌っちゃ王練習部屋", help="部屋のページのブラウザソース（伴奏のソース）")
ap.add_argument("--filter", default="モニタリングへ", help="伴奏のソースに付ける Audio Monitor のフィルター")
ap.add_argument("--mix-input", default="モニタリングミックス", help="パレットの混ぜた音を読む音声入力")
ap.add_argument("--bgm-source", default="BGM 歌っちゃ王", help="停止中 BGM のブラウザソース（パレットの config.json の bgmSource と同じ名前）")
ap.add_argument("--no-bgm", action="store_true", help="停止中 BGM のソースを作らない")
ap.add_argument("--host", default="127.0.0.1")
ap.add_argument("--port", type=int, default=4455)
a = ap.parse_args()

pw = os.environ.get("OBS_WS_PASSWORD")
if not pw:
    sys.exit("環境変数 OBS_WS_PASSWORD に、OBS の WebSocket のパスワードを入れてください")
html = HERE / "room" / "index.html"
if not (HERE / "room" / "config.js").exists():
    print("注意: room/config.js がありません。room/config.example.js を写して作らないと、部屋のページが OBS につながりません")

# 1. 伴奏の通り道（USB マイクの出力端子）の UID を探す
out = subprocess.run(["swift", str(HERE / "list_audio_devices.swift")], capture_output=True, text=True).stdout
devices = []
for line in out.splitlines():
    p = line.split("\t")
    if len(p) == 4:
        devices.append((p[0], p[1], int(p[2].split()[-1]), int(p[3].split()[-1])))
outs = [d for d in devices if a.mic.lower() in d[0].lower() and d[3] > 0]
if not outs:
    print(f"「{a.mic}」を名前に含み、出力端子のある機器が見つかりません。出力のある機器:")
    for d in devices:
        if d[3] > 0:
            print(f"  {d[0]}")
    sys.exit("USB マイクをつないで、名前の一部を --mic に書いてください（出力端子がないマイクは、通り道に使えません）")
dev_name, dev_uid = outs[0][0], outs[0][1]
print(f"伴奏の通り道: {dev_name}（{dev_uid}）")

c = obs.ReqClient(host=a.host, port=a.port, password=pw, timeout=10)
if c.get_stream_status().output_active:
    sys.exit("配信中です。配信を止めてから実行してください")

# 2. シーン
if a.scene not in [s["sceneName"] for s in c.get_scene_list().scenes]:
    c.create_scene(a.scene)
    print(f"シーン「{a.scene}」を作りました")
names = [i["inputName"] for i in c.get_input_list().inputs]

# 3. 部屋のページ（伴奏のソース）
browser = {"is_local_file": True, "local_file": str(html), "width": 1920, "height": 1080,
           "fps_custom": True, "fps": 30, "reroute_audio": True, "shutdown": False, "restart_when_active": False}
if a.source in names:
    c.set_input_settings(a.source, browser, True)
else:
    c.create_input(a.scene, a.source, "browser_source", browser, True)
print(f"ブラウザソース「{a.source}」を置きました（{html}）")

# 4. 伴奏を通り道へ出すフィルター（Audio Monitor）。ON/OFF はパレットが切り替えるので、ここでは OFF で作る
monitor = {"device": dev_uid, "deviceName": dev_name, "volume": 100.0, "mute": 0, "linked": False}
filters = [f["filterName"] for f in c.get_source_filter_list(a.source).filters]
try:
    if a.filter in filters:
        c.set_source_filter_settings(a.source, a.filter, monitor, True)
    else:
        c.create_source_filter(a.source, a.filter, "audio_monitor", monitor)
        c.set_source_filter_enabled(a.source, a.filter, False)
except Exception as e:   # プラグインがないと、フィルターの種類 audio_monitor がない
    sys.exit(f"フィルター「{a.filter}」を作れませんでした（{e}）。プラグイン Audio Monitor を入れて、OBS を起動し直してください")
print(f"フィルター「{a.filter}」（Audio Monitor → {dev_name}）を付けました")

# 5. パレットの混ぜた音を読む入力
if a.mix_input in names:
    c.set_input_settings(a.mix_input, {"device_id": MIX_UID}, True)
else:
    c.create_input(a.scene, a.mix_input, "coreaudio_input_capture", {"device_id": MIX_UID}, True)
print(f"音声入力「{a.mix_input}」（機器 {MIX_UID}。パレットを起動すると現れる）を置きました")

# 6. 停止中 BGM（選曲画面の間だけ流す）。音は配信に乗せ、モニターでも聞く
if not a.no_bgm:
    bgm = {"is_local_file": True, "local_file": str(HERE / "bgm" / "index.html"), "width": 16, "height": 16,
           "reroute_audio": True, "shutdown": True, "restart_when_active": False}
    if a.bgm_source in names:
        c.set_input_settings(a.bgm_source, bgm, True)
    else:
        c.create_input(a.scene, a.bgm_source, "browser_source", bgm, True)
    c.set_input_audio_monitor_type(a.bgm_source, "OBS_MONITORING_TYPE_MONITOR_AND_OUTPUT")
    n = len([f for f in (HERE / "bgm" / "sounds").glob("*.mp3")])
    print(f"ブラウザソース「{a.bgm_source}」（停止中 BGM）を置きました。bgm/sounds/ の曲: {n} 曲" + ("（bgm/README.md の手順で置いてください）" if n == 0 else ""))

c.set_current_program_scene(a.scene)   # ブラウザソースは表示中でないと描画されない
print(f"シーン「{a.scene}」に切り替えました。次は、パレットを起動します（作り方.md の手順 6）")
