"""OBS に、ローカルの HTML（背景）をブラウザソースとして置く。--tap-device を付けると、音声入力キャプチャも置く。

準備: OBS の「ツール → WebSocket サーバー設定」で WebSocket を有効にし、パスワードを決める（既定のポート 4455）
実行: OBS_WS_PASSWORD='決めたパスワード' uvx --with obsws-python python add_to_obs.py starry.html
      OBS_WS_PASSWORD='…' uvx --with obsws-python python add_to_obs.py starry.html --scene 星月夜 --tap-device app-tap.app-tap
"""
import argparse
import os
import pathlib
import sys

import obsws_python as obs

ap = argparse.ArgumentParser()
ap.add_argument("html", help="OBS に出す HTML ファイル")
ap.add_argument("--scene", default="背景テスト")
ap.add_argument("--source", default="背景")
ap.add_argument("--tap-device", help="音声入力キャプチャに使う機器の UID（app_tap の既定は app-tap.app-tap）")
ap.add_argument("--host", default="127.0.0.1")
ap.add_argument("--port", type=int, default=4455)
a = ap.parse_args()

html = pathlib.Path(a.html).resolve()
if not html.exists():
    sys.exit(f"{html} がありません")
pw = os.environ.get("OBS_WS_PASSWORD")
if not pw:
    sys.exit("環境変数 OBS_WS_PASSWORD に、OBS の WebSocket のパスワードを入れてください")

c = obs.ReqClient(host=a.host, port=a.port, password=pw, timeout=10)
if c.get_stream_status().output_active:
    sys.exit("配信中です。配信を止めてから実行してください")

if a.scene not in [s["sceneName"] for s in c.get_scene_list().scenes]:
    c.create_scene(a.scene)
names = [i["inputName"] for i in c.get_input_list().inputs]

browser = {"is_local_file": True, "local_file": str(html), "width": 1920, "height": 1080,
           "fps_custom": True, "fps": 30, "reroute_audio": True, "shutdown": False}
if a.source in names:
    c.set_input_settings(a.source, browser, True)
else:
    c.create_input(a.scene, a.source, "browser_source", browser, True)
print(f"ブラウザソース「{a.source}」を、シーン「{a.scene}」に置きました")

if a.tap_device:
    audio = f"{a.source} の音声"
    if audio not in names:
        c.create_input(a.scene, audio, "coreaudio_input_capture", {"device_id": a.tap_device}, True)
    else:
        c.set_input_settings(audio, {"device_id": a.tap_device}, True)
    print(f"音声入力キャプチャ「{audio}」（機器 {a.tap_device}）を置きました")

c.set_current_program_scene(a.scene)   # ブラウザソースは表示中でないと描画されない
print("シーンに切り替えました。OBS のプレビューを見てください")
