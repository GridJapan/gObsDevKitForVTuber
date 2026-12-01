#!/usr/bin/env python3
"""
YouTube Data API v3 で、いま配信中の動画の概要欄とサムネを書き換える道具（汎用パレットの「ボイトレで見た動画」から呼ぶ）。
追加のパッケージは使わない（標準ライブラリだけ）。結果は 1 行の JSON で標準出力に出す（パレットが読む）。

  python3 youtube_live.py auth            ブラウザで Google の許可画面を開き、許可をもらってトークンを保存する（最初の 1 回）
  python3 youtube_live.py status          つながっているか、いま配信中の動画は何かを返す
  python3 youtube_live.py describe        watched.json（ボイトレ部屋で見た動画の一覧）を、配信中の動画の概要欄に書き込む
  python3 youtube_live.py thumb <画像>    配信中の動画のサムネを差し替える（2MB を超える画像は JPEG に縮めてから送る）

準備（本人がやる。2026-11-06 時点）:
  1. Google Cloud のプロジェクトで「YouTube Data API v3」を有効にする
  2. OAuth クライアント ID を「デスクトップ アプリ」で作り、JSON を ~/.config/gridvtuber-youtube/client_secret.json に置く
  3. パレットの「YouTube に接続」を押し、配信しているチャンネルの Google アカウントで許可する
トークンは ~/.config/gridvtuber-youtube/token.json（自分だけが読める権限で保存。共有しない）。

概要欄は、本人が書いた部分を残し、MARK_START〜MARK_END の間だけを書き換える（なければ末尾に足す）。
videos.update は snippet を丸ごと置き換えるので、タイトルとカテゴリも今の値を読んでから一緒に送る（送らないと消える）。
YouTube の概要欄は 5000 文字までで、< と > は使えない。書き換え 1 回で 50 ユニット（1 日の上限 10,000）を使う。
使ったユニットは ~/.config/gridvtuber-youtube/usage.json に {day: 太平洋時間の日付, used} で数える（パレットが残りを出す）。
この道具の外（YouTube Studio など）で使った分は入らない。読むだけの要求 1、概要欄の書き換え 50、サムネ 50。
"""
import json, os, subprocess, sys, tempfile, time, urllib.parse, urllib.request, urllib.error, webbrowser, secrets, hashlib, base64
from http.server import BaseHTTPRequestHandler, HTTPServer

HERE = os.path.dirname(os.path.abspath(__file__))
WATCHED = os.path.join(HERE, "watched.json")
CONF = os.path.expanduser("~/.config/gridvtuber-youtube")
CLIENT = os.path.join(CONF, "client_secret.json")
TOKEN = os.path.join(CONF, "token.json")
SCOPE = "https://www.googleapis.com/auth/youtube"
API = "https://www.googleapis.com/youtube/v3"
MARK_START = "▼ ボイトレ部屋で見た動画（自動で更新）"
MARK_END = "▲ ここまで"
LIMIT = 5000
USAGE = os.path.join(CONF, "usage.json")   # 今日使ったユニット。YouTube は残りを問い合わせる手段がないので、この道具が使った分を数える
QUOTA = 10000                              # 1 日の上限（太平洋時間の 0 時に戻る）


def pacific_day():
    """太平洋時間の日付（YouTube の割り当てが戻る区切り）。夏時間は 3 月第 2 日曜〜11 月第 1 日曜"""
    import datetime as dt
    u = dt.datetime.now(dt.timezone.utc)
    y = u.year
    def nth_sunday(m, n):
        d = dt.datetime(y, m, 1, tzinfo=dt.timezone.utc); d += dt.timedelta(days=(6 - d.weekday()) % 7)
        return d + dt.timedelta(weeks=n - 1)
    dst = nth_sunday(3, 2) + dt.timedelta(hours=10) <= u < nth_sunday(11, 1) + dt.timedelta(hours=9)
    return (u - dt.timedelta(hours=7 if dst else 8)).strftime("%Y-%m-%d")


def spend(n):
    os.makedirs(CONF, exist_ok=True)
    try: u = json.load(open(USAGE))
    except Exception: u = {}
    day = pacific_day()
    if u.get("day") != day: u = {"day": day, "used": 0}
    u["used"] += n
    json.dump(u, open(USAGE, "w"))


def out(**d):
    print(json.dumps(d, ensure_ascii=False)); sys.exit(0 if d.get("ok") else 1)


def client():
    if not os.path.exists(CLIENT):
        out(ok=False, error=f"OAuth クライアントの JSON がありません: {CLIENT}")
    c = json.load(open(CLIENT))
    return c.get("installed") or c.get("web")


def http(method, url, data=None, headers=None, raw=None):
    body = raw if raw is not None else (json.dumps(data).encode() if data is not None else None)
    h = dict(headers or {})
    if data is not None and raw is None: h["Content-Type"] = "application/json"
    req = urllib.request.Request(url, data=body, method=method, headers=h)
    try:
        with urllib.request.urlopen(req, timeout=60) as r: return json.loads(r.read() or b"{}")
    except urllib.error.HTTPError as e:
        try: msg = json.loads(e.read()).get("error", {})
        except Exception: msg = {}
        m = msg.get("message") if isinstance(msg, dict) else str(msg)
        out(ok=False, error=f"YouTube が断りました（{e.code}）: {m or e.reason}")
    except urllib.error.URLError as e:
        out(ok=False, error=f"つながりません: {e.reason}")


def save_token(t):
    os.makedirs(CONF, exist_ok=True)
    fd = os.open(TOKEN, os.O_WRONLY | os.O_CREAT | os.O_TRUNC, 0o600)
    with os.fdopen(fd, "w") as f: json.dump(t, f)


def token():
    if not os.path.exists(TOKEN): out(ok=False, error="まだ YouTube に接続していません（「YouTube に接続」を押してください）")
    t = json.load(open(TOKEN))
    if t.get("expires_at", 0) > time.time() + 60: return t["access_token"]
    c = client()
    form = urllib.parse.urlencode({"client_id": c["client_id"], "client_secret": c["client_secret"],
                                   "refresh_token": t["refresh_token"], "grant_type": "refresh_token"}).encode()
    r = http("POST", c.get("token_uri", "https://oauth2.googleapis.com/token"), raw=form,
             headers={"Content-Type": "application/x-www-form-urlencoded"})
    t["access_token"] = r["access_token"]; t["expires_at"] = time.time() + r.get("expires_in", 3600)
    save_token(t)
    return t["access_token"]


def auth():
    """ループバック（127.0.0.1 の空いた番号）で許可の返事を受ける。PKCE を使う"""
    c = client()
    got = {}
    class H(BaseHTTPRequestHandler):
        def do_GET(self):
            q = urllib.parse.parse_qs(urllib.parse.urlparse(self.path).query)
            got.update({k: v[0] for k, v in q.items()})
            self.send_response(200); self.send_header("Content-Type", "text/html; charset=utf-8"); self.end_headers()
            self.wfile.write("<p style='font-size:20px'>受け取りました。このタブは閉じてかまいません。</p>".encode())
        def log_message(self, *a): pass
    srv = HTTPServer(("127.0.0.1", 0), H)
    redirect = f"http://127.0.0.1:{srv.server_port}/"
    verifier = secrets.token_urlsafe(64)
    challenge = base64.urlsafe_b64encode(hashlib.sha256(verifier.encode()).digest()).rstrip(b"=").decode()
    state = secrets.token_urlsafe(16)
    url = c.get("auth_uri", "https://accounts.google.com/o/oauth2/auth") + "?" + urllib.parse.urlencode({
        "client_id": c["client_id"], "redirect_uri": redirect, "response_type": "code", "scope": SCOPE,
        "access_type": "offline", "prompt": "consent", "state": state,
        "code_challenge": challenge, "code_challenge_method": "S256"})
    webbrowser.open(url)
    srv.timeout = 300
    deadline = time.time() + 300
    while "code" not in got and "error" not in got and time.time() < deadline: srv.handle_request()
    if got.get("state") != state or "code" not in got:
        out(ok=False, error="許可をもらえませんでした: " + got.get("error", "時間切れ（5 分）"))
    form = urllib.parse.urlencode({"code": got["code"], "client_id": c["client_id"], "client_secret": c["client_secret"],
                                   "redirect_uri": redirect, "grant_type": "authorization_code", "code_verifier": verifier}).encode()
    r = http("POST", c.get("token_uri", "https://oauth2.googleapis.com/token"), raw=form,
             headers={"Content-Type": "application/x-www-form-urlencoded"})
    if "refresh_token" not in r: out(ok=False, error="リフレッシュトークンが来ませんでした")
    save_token({"access_token": r["access_token"], "refresh_token": r["refresh_token"], "expires_at": time.time() + r.get("expires_in", 3600)})
    ch = channel()
    out(ok=True, message=f"接続しました: {ch}")


def get(path, **q):
    spend(1)   # 読むだけの要求は 1 ユニット
    return http("GET", f"{API}/{path}?" + urllib.parse.urlencode(q), headers={"Authorization": "Bearer " + token()})


def channel():
    items = get("channels", part="snippet", mine="true").get("items", [])
    return items[0]["snippet"]["title"] if items else "（チャンネルなし）"


def live_video():
    """いま配信中（active）の配信。なければ None"""
    items = get("liveBroadcasts", part="snippet", broadcastStatus="active", broadcastType="all").get("items", [])
    return items[0] if items else None


def status():
    ch = channel()
    b = live_video()
    out(ok=True, channel=ch, live=bool(b), videoId=b["id"] if b else "", title=b["snippet"]["title"] if b else "")


def clean(s):
    return str(s or "").replace("<", "＜").replace(">", "＞").strip()


def block(items, room):
    """watched.json の動画を、概要欄の区切りの中身にする。入りきらないときは古いほうから落とす"""
    lines = []
    for e in items:
        lines.append(f"・{clean(e.get('title'))}（{clean(e.get('author'))}）\nhttps://youtu.be/{e['videoId']}")
    while lines:
        text = MARK_START + "\n" + "\n".join(lines) + "\n" + MARK_END
        if len(text) <= room: return text, len(lines)
        lines.pop(0)
    return "", 0


def describe():
    items = json.load(open(WATCHED)).get("entries", []) if os.path.exists(WATCHED) else []
    if not items: out(ok=False, error="まだ記録された動画がありません")
    b = live_video()
    if not b: out(ok=False, error="いま配信中の動画が見つかりません")
    vid = b["id"]
    v = get("videos", part="snippet", id=vid)["items"][0]["snippet"]
    desc = v.get("description", "")
    i, j = desc.find(MARK_START), desc.find(MARK_END)
    mine = (desc[:i].rstrip() + ("\n\n" + desc[j + len(MARK_END):].strip() if desc[j + len(MARK_END):].strip() else "")) if i >= 0 and j > i else desc.rstrip()
    room = LIMIT - len(mine) - 2
    text, n = block(items, room)
    if not text: out(ok=False, error="概要欄に入る余地がありません（5000 文字まで）")
    new = (mine + "\n\n" + text) if mine else text
    snip = {k: v[k] for k in ["title", "categoryId", "tags", "defaultLanguage", "defaultAudioLanguage"] if k in v}
    snip["description"] = new
    spend(50)
    http("PUT", f"{API}/videos?part=snippet", {"id": vid, "snippet": snip}, headers={"Authorization": "Bearer " + token()})
    out(ok=True, message=f"概要欄に {n} 本を書き込みました（{v.get('title')}）" + (f"。入りきらない {len(items) - n} 本は省きました" if n < len(items) else ""))


def thumb(path):
    if not os.path.exists(path): out(ok=False, error="画像がありません: " + path)
    b = live_video()
    if not b: out(ok=False, error="いま配信中の動画が見つかりません")
    send, ctype = path, "image/png" if path.lower().endswith(".png") else "image/jpeg"
    if os.path.getsize(path) > 2 * 1024 * 1024 or not path.lower().endswith((".png", ".jpg", ".jpeg")):   # 2MB まで。大きいものは縮めて JPEG に
        tmp = tempfile.mkdtemp()
        send = os.path.join(tmp, "thumb.jpg"); ctype = "image/jpeg"
        subprocess.run(["sips", "-s", "format", "jpeg", "-s", "formatOptions", "85", "-Z", "1920", path, "--out", send], capture_output=True)
        if os.path.getsize(send) > 2 * 1024 * 1024:
            subprocess.run(["sips", "-s", "format", "jpeg", "-s", "formatOptions", "70", "-Z", "1280", path, "--out", send], capture_output=True)
    data = open(send, "rb").read()
    spend(50)
    http("POST", f"https://www.googleapis.com/upload/youtube/v3/thumbnails/set?videoId={b['id']}&uploadType=media", raw=data,
         headers={"Authorization": "Bearer " + token(), "Content-Type": ctype})
    out(ok=True, message=f"サムネを差し替えました（{b['snippet']['title']}）")


if __name__ == "__main__":
    cmd = sys.argv[1] if len(sys.argv) > 1 else ""
    if cmd == "auth": auth()
    elif cmd == "status": status()
    elif cmd == "describe": describe()
    elif cmd == "thumb" and len(sys.argv) > 2: thumb(sys.argv[2])
    else: out(ok=False, error="使い方: auth | status | describe | thumb <画像>")
