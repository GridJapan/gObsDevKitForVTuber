"""カラオケ歌っちゃ王の部屋を、この Mac の OBS に 1 回でセットアップする（setup.command から呼ぶ）。

やること（何度実行してもよい）:
  1. 前提を確かめる: macOS 14.2 以降・OBS・Xcode のコマンドラインツール・OBS のプラグイン Audio Monitor
  2. OBS の WebSocket: 設定ファイルからパスワードを読む。無効なら、OBS が止まっているときに限り、有効にしてパスワードを作る
  3. USB マイク（入力と出力の両方を持つもの）を選ぶ。1 本だけなら自動。--mic で名前の一部を指定できる
  4. 設定ファイルを作る: room/config.js・palette/config.json・general_palette/config.json（パスワードは、ここにだけ書く。どれも git に入らない）
  5. OBS を起動し（止まっていれば）、配信・録画をしていないことを確かめて、部屋のシーンを作る（setup_obs.py）
  6. パレット（歌っちゃ王・汎用）をビルドする
  7. OBS の画面を撮って、部屋が出ていることを確かめる（確認用の画像を書き出す）
  8. 人がやること（許可の画面・イヤホン）を表示する

使い方（このフォルダで）: ./setup.command   または   uv run --with obsws-python python install.py [--mic "Yeti"]
"""
import argparse
import base64
import json
import os
import pathlib
import platform
import secrets
import shutil
import socket
import subprocess
import sys
import time

HERE = pathlib.Path(__file__).resolve().parent
OBS_APP = pathlib.Path("/Applications/OBS.app")
OBS_DIR = pathlib.Path.home() / "Library/Application Support/obs-studio"
WS_CONF = OBS_DIR / "plugin_config/obs-websocket/config.json"
PLUGIN_DIRS = [OBS_DIR / "plugins", pathlib.Path("/Library/Application Support/obs-studio/plugins")]
AUDIO_MONITOR_URL = "https://obsproject.com/forum/resources/audio-monitor.1186/"

ap = argparse.ArgumentParser(description="カラオケ歌っちゃ王の部屋を、この Mac の OBS にセットアップする")
ap.add_argument("--mic", help="伴奏の通り道にもする USB マイクの名前の一部（入力と出力の両方を持つもの）。省くと、候補が 1 本なら自動で選ぶ")
ap.add_argument("--scene", default="ルーム_歌っちゃ王練習部屋")
ap.add_argument("--source", default="背景 歌っちゃ王練習部屋")
ap.add_argument("--filter", default="モニタリングへ")
ap.add_argument("--mix-input", default="モニタリングミックス")
ap.add_argument("--bgm-source", default="BGM 歌っちゃ王")
ap.add_argument("--no-general", action="store_true", help="汎用パレットを作らない")
ap.add_argument("--no-build", action="store_true", help="パレットをビルドしない（確かめるとき用）")
ap.add_argument("--yes", action="store_true", help="確認を聞かずに進める（AI が動かすとき用）")
a = ap.parse_args()

def say(s=""):
    print(s, flush=True)


def step(n, s):
    say(f"\n== {n}. {s}")


def fail(msg, hint=None):
    say(f"✗ {msg}")
    if hint:
        say(f"  → {hint}")
    sys.exit(1)


def port_open(port, host="127.0.0.1"):
    with socket.socket() as s:
        s.settimeout(0.5)
        return s.connect_ex((host, port)) == 0


def obs_running():
    return subprocess.run(["pgrep", "-x", "OBS"], capture_output=True).returncode == 0


# ---- 1. 前提 ----
step(1, "前提を確かめる")
ver = platform.mac_ver()[0]
if not ver:
    fail("macOS ではありません。このキットは Mac 専用です")
major, minor = (int(x) for x in (ver.split(".") + ["0"])[:2])
if (major, minor) < (14, 2):
    fail(f"macOS {ver} です。14.2 以降が要ります（ほかのアプリの音を拾う機能を使うため）")
say(f"✓ macOS {ver}")
if not OBS_APP.exists():
    fail("OBS が /Applications にありません", "https://obsproject.com/ から入れて、一度起動して終了してから、もう一度実行してください")
obs_ver = subprocess.run(["defaults", "read", str(OBS_APP / "Contents/Info.plist"), "CFBundleShortVersionString"], capture_output=True, text=True).stdout.strip()
if obs_ver and int(obs_ver.split(".")[0]) < 28:
    fail(f"OBS {obs_ver} です。28 以降が要ります（obs-websocket が入っている版）")
say(f"✓ OBS {obs_ver}")
if subprocess.run(["xcode-select", "-p"], capture_output=True).returncode != 0 or not shutil.which("swiftc"):
    fail("Xcode のコマンドラインツールがありません", "ターミナルで xcode-select --install を実行し、終わったら、もう一度実行してください")
say("✓ Xcode のコマンドラインツール（swiftc）")
if not any(list(d.glob("audio-monitor*")) for d in PLUGIN_DIRS if d.exists()):
    fail("OBS のプラグイン Audio Monitor（exeldro）が入っていません",
         f"{AUDIO_MONITOR_URL} から macOS 版を入れて（OBS を終了してから）、もう一度実行してください。伴奏を USB マイクの出力端子へ出すのに使います")
say("✓ OBS のプラグイン Audio Monitor")

# ---- 2. WebSocket ----
step(2, "OBS の WebSocket")
conf = json.loads(WS_CONF.read_text()) if WS_CONF.exists() else {}
if not conf.get("server_enabled") or (conf.get("auth_required", True) and not conf.get("server_password")):
    if obs_running():
        fail("OBS の WebSocket が有効になっていません。OBS を起動したまま設定ファイルは書き換えられません",
             "OBS を終了してから、もう一度実行してください（有効にしてパスワードを作ります）。または OBS の「ツール → WebSocket サーバー設定」で有効にしてください")
    if not OBS_DIR.exists():
        fail("OBS の設定フォルダがありません", "OBS を一度起動して終了してから、もう一度実行してください")
    if WS_CONF.exists():
        shutil.copy(WS_CONF, WS_CONF.with_suffix(".json.bak"))
    conf.update({"server_enabled": True, "auth_required": True, "server_port": conf.get("server_port", 4455),
                 "server_password": conf.get("server_password") or secrets.token_urlsafe(12), "first_load": False})
    WS_CONF.parent.mkdir(parents=True, exist_ok=True)
    WS_CONF.write_text(json.dumps(conf, indent=4))
    say("✓ WebSocket を有効にして、パスワードを作りました（OBS の設定ファイルに保存。画面には出しません）")
else:
    say("✓ WebSocket は有効です（パスワードは OBS の設定から読みました）")
PORT = int(conf.get("server_port", 4455))
PW = conf.get("server_password", "") if conf.get("auth_required", True) else ""
URL = f"ws://127.0.0.1:{PORT}"

# ---- 3. USB マイク ----
step(3, "USB マイク（入力と出力の両方を持つもの）")
out = subprocess.run(["swift", str(HERE / "list_audio_devices.swift")], capture_output=True, text=True).stdout
devs = []
for line in out.splitlines():
    p = line.split("\t")
    if len(p) == 4:
        devs.append({"name": p[0], "uid": p[1], "in": int(p[2].split()[-1]), "out": int(p[3].split()[-1])})
# 入力のある機器の名前のうち、同じ名前で出力もあるもの（USB マイクは入力と出力が別の機器として見えることがある）
in_names = {d["name"] for d in devs if d["in"] > 0}
cands = sorted({d["name"] for d in devs if d["out"] > 0 and d["name"] in in_names and "MacBook" not in d["name"]})
if a.mic:
    hit = [n for n in cands if a.mic.lower() in n.lower()]
    if not hit:
        fail(f"「{a.mic}」を名前に含み、入力と出力の両方を持つ機器が見つかりません。候補: {', '.join(cands) or 'なし'}",
             "USB マイクをつないで、名前の一部を --mic に書いてください（ヘッドホン端子のないマイクは使えません）")
    mic = hit[0]
elif len(cands) == 1:
    mic = cands[0]
elif not cands:
    fail("入力と出力の両方を持つ USB マイクが見つかりません",
         "ヘッドホン端子の付いた USB マイク（Yeti Nano など）をつないで、もう一度実行してください")
else:
    if a.yes or not sys.stdin.isatty():
        fail(f"候補が {len(cands)} 本あります: {', '.join(cands)}", "--mic で名前の一部を指定してください")
    for i, n in enumerate(cands, 1):
        say(f"  {i}. {n}")
    mic = cands[int(input("どれを使いますか（番号）: ")) - 1]
MIC_KEY = mic.split()[0]   # 設定ファイルには名前の一部（最初の語）を書く
say(f"✓ {mic}（設定には「{MIC_KEY}」と書きます）")

# ---- 4. 設定ファイル ----
step(4, "設定ファイルを作る（パスワード入り。git に入りません）")
cj = (HERE / "room/config.example.js").read_text()
cj = cj.replace('url: "ws://127.0.0.1:4455", password: ""', f"url: {json.dumps(URL)}, password: {json.dumps(PW)}")
cj = cj.replace('scene: "ルーム_歌っちゃ王練習部屋"', f"scene: {json.dumps(a.scene, ensure_ascii=False)}")
(HERE / "room/config.js").write_text(cj)
pc = json.loads((HERE / "palette/config.example.json").read_text())
pc.update({"obsUrl": URL, "obsPassword": PW, "micName": MIC_KEY, "scene": a.scene, "backingSource": a.source,
           "backingFilter": a.filter, "bgmSource": a.bgm_source})
(HERE / "palette/config.json").write_text(json.dumps(pc, ensure_ascii=False, indent=2))
gc = json.loads((HERE / "general_palette/config.example.json").read_text())
gc.update({"obsUrl": URL, "obsPassword": PW, "micName": MIC_KEY})
(HERE / "general_palette/config.json").write_text(json.dumps(gc, ensure_ascii=False, indent=2))
for p in ("room/config.js", "palette/config.json", "general_palette/config.json"):
    os.chmod(HERE / p, 0o600)
say("✓ room/config.js・palette/config.json・general_palette/config.json")
say("  （2 本目のマイクや、聞く機器にドックなどを使うときは、palette/config.json の altMicUid・dockOutputName を書き換える）")

# ---- 5. OBS に部屋を作る ----
step(5, "OBS に部屋のシーンを作る")
if not port_open(PORT):
    say("OBS を起動します…")
    subprocess.run(["open", "-a", str(OBS_APP), "--args", "--enable-media-stream", "--disable-shutdown-check"])
    for _ in range(60):
        if port_open(PORT):
            break
        time.sleep(1)
    else:
        fail("OBS の WebSocket につながりません", "OBS が起動しているか、「ツール → WebSocket サーバー設定」が有効かを確かめてください")
    time.sleep(3)
import obsws_python as obs   # noqa: E402（uv run --with obsws-python で入る）
c = obs.ReqClient(host="127.0.0.1", port=PORT, password=PW, timeout=10)
if c.get_stream_status().output_active or c.get_record_status().output_active:
    fail("OBS が配信か録画をしています", "止めてから、もう一度実行してください（配信中に OBS を組み替えない）")
env = dict(os.environ, OBS_WS_PASSWORD=PW)
r = subprocess.run([sys.executable, str(HERE / "setup_obs.py"), "--mic", MIC_KEY, "--scene", a.scene, "--source", a.source,
                    "--filter", a.filter, "--mix-input", a.mix_input, "--bgm-source", a.bgm_source, "--port", str(PORT)],
                   env=env, capture_output=True, text=True)
say(r.stdout.strip())
if r.returncode != 0:
    fail("OBS に部屋を作れませんでした: " + (r.stderr.strip() or r.stdout.strip())[-400:])

# ---- 6. パレットのビルド ----
step(6, "パレットをビルドする")
targets = [] if a.no_build else [("palette", "歌っちゃ王.app")] + ([] if a.no_general else [("general_palette", "汎用パレット.app")])
for d, app in targets:
    r = subprocess.run(["zsh", str(HERE / d / "build.sh")], capture_output=True, text=True)
    if r.returncode != 0 or not (HERE / d / app).exists():
        fail(f"{d} をビルドできませんでした: " + (r.stderr or r.stdout)[-400:])
    say(f"✓ {d}/{app}")
if a.no_build:
    say("（--no-build のため、ビルドしていません）")

# ---- 7. 確かめる ----
step(7, "OBS の画面を確かめる")
time.sleep(4)
shot = HERE / "setup_check.png"
img = c.get_source_screenshot(a.source, "png", 960, 540, -1).image_data
shot.write_bytes(base64.b64decode(img.split(",", 1)[1]))
items = [i["sourceName"] for i in c.get_scene_item_list(a.scene).scene_items]
say(f"✓ シーン「{a.scene}」のソース: {', '.join(items)}")
say(f"✓ 部屋の画面を撮りました: {shot}（部屋の絵と、テレビの選曲画面が写っていれば成功）")
n_bgm = len(list((HERE / "bgm/sounds").glob("*.mp3")))
say(f"  停止中 BGM の曲: {n_bgm} 曲" + ("（入れるなら bgm/README.md の手順で bgm/sounds/ に置く。なくても動く）" if n_bgm == 0 else ""))

# ---- 8. 人がやること ----
step(8, "ここからは、人がやること")
say("1. 有線のイヤホンを Mac 本体に挿す")
if not a.no_build:
    say("2. パレットを起動する:  open palette/歌っちゃ王.app" + ("   と   open general_palette/汎用パレット.app" if not a.no_general else ""))
    say("3. 初めての起動で出る、マイクと「システムの音声の録音」の許可を、両方「許可」にする（システム設定 →「プライバシーとセキュリティ」）")
say("4. OBS で部屋のシーンを出すと、パレットの窓が出る。「曲を選ぶ」の ▲▼ で曲を選び、ダブルクリックで流す")
say("5. 配信しない状態で、伴奏と声がイヤホンで聞こえ、歌うのをやめて 3 秒でカラーバーになることを確かめる（作り方.md の手順 8）")
say("\nセットアップが終わりました。")
