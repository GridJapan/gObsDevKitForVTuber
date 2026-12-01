"""カラオケ歌っちゃ王の YouTube チャンネルから、指定したアーティストの曲を抜き出して、部屋の曲の一覧を作る。

作るもの（上書きする）:
  room/songs.json … パレットの「曲を選ぶ」が読む
  room/songs.js   … 部屋のページ（テレビの選曲画面）が読む
  1 曲は {"title", "artist", "guide"（ガイドありの動画 ID）, "noguide"（ガイドなしの動画 ID）, "yomi"（読み）, "seconds"（長さ）}
  songs.js には、選曲画面の見出しに出すアーティスト名 SONGS_ARTIST も書く

しくみ:
  1. yt-dlp で、チャンネルの「動画」タブの一覧（題名と動画 ID だけ）を取る。動画はダウンロードしない
     （1.7 万本あり、2〜3 分かかる。channel_videos.tsv に覚えておき、次からはそれを使う。--refresh で取り直す）
  2. 題名を読む。歌っちゃ王の題名は、ほとんどが次の 2 つの形:
       【カラオケ】曲名 / アーティスト            … ガイドメロあり
       【ガイドなし】曲名 / アーティスト【カラオケ】 … ガイドメロなし
     生コーラス版・立体音響版・ショート動画（#shorts）は使わない
  3. アーティストが一致する動画を、曲名ごとに「ガイドあり」「ガイドなし」の組にする（同じ曲が何本もあれば、新しいほう）。
     題名の「 - アニメ『…』OP」のような説明と、曲名の「feat.〇〇」は外す
     部屋はガイドなしを流すので、ガイドなしがない曲は入れない（一覧に出す）
  4. 曲の長さを yt-dlp で調べる（動画の情報だけ。ダウンロードしない）
  5. 読み（ひらがな）の五十音順に並べる。読みは --readings の JSON（{"曲名": "よみ"}）、
     なければ pykakasi で自動で付ける（uv run --with pykakasi で動かしたとき）、それもなければ曲名のまま

使い方（このフォルダで）:
  uv run --with pykakasi python make_songs.py --artist "YOASOBI"
  uv run python make_songs.py --artist "Vaundy" --readings readings_vaundy.json   # 今入っている 25 曲を作り直す
  uv run python make_songs.py --artist "Vaundy" --dry-run                        # 書き込まずに、見つかった曲を表示する
"""
import argparse
import json
import pathlib
import re
import subprocess
import sys
import unicodedata

HERE = pathlib.Path(__file__).resolve().parent
CHANNEL = "https://www.youtube.com/@uta-cha-oh/videos"

ap = argparse.ArgumentParser(description="歌っちゃ王のチャンネルから、アーティストの曲の一覧を作る")
ap.add_argument("--artist", required=True, action="append", help="アーティスト名（題名の「/」のあと）。何度でも指定できる（複数のアーティストを 1 つの一覧に）")
ap.add_argument("--contains", action="store_true", help="アーティスト名が含まれていればよい（「A × B」のような共作も拾う）。初期値は名前が一致するものだけ")
ap.add_argument("--readings", help="読みの JSON（{\"曲名\": \"よみ\"}）")
ap.add_argument("--cache", default=str(HERE / "channel_videos.tsv"), help="チャンネルの動画の一覧を覚えておくファイル")
ap.add_argument("--refresh", action="store_true", help="チャンネルの動画の一覧を取り直す")
ap.add_argument("--dry-run", action="store_true", help="room/ に書き込まず、見つかった曲を表示するだけ")
ap.add_argument("--out", default=str(HERE / "room"), help="songs.json と songs.js を書くフォルダ（初期値は room/）")
a = ap.parse_args()


def norm(s):
    """比べるための形: 全角・半角をそろえ、小文字にし、空白を除く"""
    return re.sub(r"\s+", "", unicodedata.normalize("NFKC", s)).lower()


# 1. チャンネルの動画の一覧
cache = pathlib.Path(a.cache)
if a.refresh or not cache.exists():
    print("チャンネルの動画の一覧を取っています（2〜3 分）…", file=sys.stderr)
    r = subprocess.run(["yt-dlp", "--flat-playlist", "--no-warnings", "--print", "%(id)s\t%(title)s", CHANNEL],
                       capture_output=True, text=True)
    if r.returncode != 0 or not r.stdout.strip():
        sys.exit("yt-dlp で一覧を取れませんでした: " + r.stderr[-500:])
    cache.write_text(r.stdout)
videos = [l.split("\t", 1) for l in cache.read_text().splitlines() if "\t" in l]
print(f"チャンネルの動画: {len(videos)} 本（{cache.name}）", file=sys.stderr)

# 2・3. 題名を読んで、アーティストで絞り、曲ごとにガイドあり・なしの組にする（一覧は新しい順なので、最初に見つけたものを使う）
want = [norm(x) for x in a.artist]
songs, order, skipped = {}, [], 0
for vid, t in videos:
    if "#shorts" in t.lower():
        continue
    m = re.match(r"^【([^】]*)】(.*?)(?:【[^】]*】)?\s*$", t.strip())
    if not m:
        continue
    # 「曲名 / アーティスト」。アーティストのあとに「 - アニメ『…』OP」のような説明が付くことがある
    m2 = re.match(r"^(.*?)\s*/\s*([^/]+?)(?:\s+-\s+.*)?$", m.group(2).replace("／", "/"))
    if not m2:
        continue
    kind = {"カラオケ": "guide", "ガイドなし": "noguide"}.get(m.group(1).strip())
    title, artist = m2.group(1).strip(), m2.group(2).strip()
    title = re.sub(r"\s*[(（]?\s*(feat|ft)\..*$", "", title, flags=re.I) or title   # 「曲名 feat.〇〇」は曲名だけにする
    na = norm(artist)
    if not any((w in na) if a.contains else (w == na) for w in want):
        continue
    if kind is None:
        skipped += 1   # 生コーラス・立体音響など
        continue
    key = norm(title)
    if key not in songs:
        songs[key] = {"title": title, "artist": artist}
        order.append(key)
    if kind not in songs[key]:
        songs[key][kind] = vid
        if kind == "guide":
            songs[key]["title"] = title   # 曲名は、ガイドありの動画の題名の書き方にそろえる

found = [songs[k] for k in order]
ok = [s for s in found if "guide" in s and "noguide" in s]
print(f"見つかった曲: {len(found)} 曲（ガイドあり・なしがそろった曲 {len(ok)} 曲。生コーラス版などで使わなかった動画 {skipped} 本）", file=sys.stderr)
for s in found:
    if s not in ok:
        print(f"  入れない: {s['title']} / {s['artist']}（{'ガイドなし' if 'guide' in s else 'ガイドあり'}の動画がない）", file=sys.stderr)
if not ok:
    sys.exit("曲が見つかりません。アーティスト名を、歌っちゃ王の動画の題名の「/」のあとと同じ書き方にしてください（--contains で部分一致）")

# 4. 長さ（秒）。動画の情報だけを読む
# 動画 ID が「-」で始まることがあるので、URL で渡す（ID のままだと yt-dlp がオプションと読み違える）
r = subprocess.run(["yt-dlp", "--skip-download", "--no-warnings", "--print", "%(id)s %(duration)s",
                    *["https://www.youtube.com/watch?v=" + s["guide"] for s in ok]],
                   capture_output=True, text=True)
dur = {}
for line in r.stdout.splitlines():
    vid, _, sec = line.partition(" ")
    if sec.strip().isdigit():
        dur[vid] = int(sec)

# 5. 読みと並べ方
readings = json.loads(pathlib.Path(a.readings).read_text()) if a.readings else {}
try:
    import pykakasi
    kks = pykakasi.kakasi()
    auto = lambda s: "".join(x["hira"] for x in kks.convert(s))
except ImportError:
    kks = None
    auto = lambda s: s
SMALL = str.maketrans("ぁぃぅぇぉっゃゅょゎ", "あいうえおつやゆよわ")


def order_key(yomi):
    """五十音順: 濁点・半濁点と小さい字を外した読み、同じなら元の読み"""
    plain = "".join(ch for ch in unicodedata.normalize("NFD", yomi) if not unicodedata.combining(ch)).translate(SMALL)
    return plain, yomi


out = []
for s in ok:
    yomi = readings.get(s["title"]) or auto(s["title"])
    out.append({"title": s["title"], "artist": s["artist"], "guide": s["guide"], "noguide": s["noguide"], "yomi": yomi, "seconds": dur.get(s["guide"], 0)})
out.sort(key=lambda x: order_key(x["yomi"]))
if not readings and kks is None:
    print("注意: 読みがないので、曲名のまま並べました（uv run --with pykakasi で動かすか、--readings を付ける）", file=sys.stderr)

for i, s in enumerate(out, 1):
    print(f"{i:02d} {s['title']}（{s['yomi']}）{s['seconds'] // 60}:{s['seconds'] % 60:02d}  ガイドあり {s['guide']}  ガイドなし {s['noguide']}")
if a.dry_run:
    sys.exit(0)
outdir = pathlib.Path(a.out); outdir.mkdir(parents=True, exist_ok=True)
(outdir / "songs.json").write_text(json.dumps(out, ensure_ascii=False, indent=1))
artists = list(dict.fromkeys(s["artist"] for s in out))   # 選曲画面の見出しに出すアーティスト名
(outdir / "songs.js").write_text("// make_songs.py が書く。歌っちゃ王の曲（ガイドあり・ガイドなしの動画 ID）\n"
                                 + "const SONGS_ARTIST = " + json.dumps(" / ".join(artists), ensure_ascii=False) + ";\n"
                                 + "const SONGS = " + json.dumps(out, ensure_ascii=False, indent=1) + ";\n")
print(f"{outdir}/songs.json と songs.js に {len(out)} 曲を書きました。OBS の部屋のソースを読み込み直し、パレットを起動し直してください", file=sys.stderr)
