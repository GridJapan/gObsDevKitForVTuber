# 曲の一覧（アーティストごと）

部屋で選べる曲の一覧です。[../make_songs.py](../make_songs.py) が、カラオケ歌っちゃ王の YouTube チャンネルの動画の題名から作りました（2026-12-01）。動画そのものは入っていません（中身は、曲名・読み・長さと、YouTube の動画 ID だけ）。

| フォルダ | 曲数 | 読み |
| --- | --- | --- |
| [Vaundy/](Vaundy/songs.json) | 25 曲 | [readings_Vaundy.json](readings_Vaundy.json)（手で付けた読み）。最初から `room/` に入っている一覧と同じ |
| [YOASOBI/](YOASOBI/songs.json) | 27 曲 | pykakasi で自動で付けた |
| [米津玄師/](米津玄師/songs.json) | 34 曲 | pykakasi で自動で付けた。誤っていた 2 曲だけ [readings_米津玄師.json](readings_米津玄師.json) で直した |

- YOASOBI の「勇者」は、ガイドメロありの動画がチャンネルになかったので、入れていない
- 歌い出しの時刻（`room/index.html` の `VOCAL_START`）は、Vaundy の「怪獣の花唄」しか測っていない。ほかの曲は、再生の最初から声を調べるので、前奏の間に声がなくてもカラーバーになる

## 使い方（一覧を入れ替える）

使いたいアーティストのフォルダの 2 つのファイルを、`room/` に写します（このフォルダの 1 つ上で実行）。

```bash
cp songs/YOASOBI/songs.json songs/YOASOBI/songs.js room/
```

そのあと、OBS の部屋のソース（`背景 歌っちゃ王練習部屋`）のプロパティで「現在のページを再読み込み」を押し、パレットを起動し直します。選曲画面の見出しと、曲を流したときの帯のアーティスト名も、一覧に合わせて変わります。

Vaundy に戻すときは、`songs/Vaundy/` の 2 つを同じように写します。

## ほかのアーティストの一覧を作る

[../make_songs.py](../make_songs.py) で、アーティスト名を指定して作ります。アーティスト名は、歌っちゃ王の動画の題名の「/」のあとと同じ書き方にします（例: `【カラオケ】夜に駆ける/YOASOBI` なら `YOASOBI`）。

```bash
uv run --with pykakasi python make_songs.py --artist "あいみょん" --dry-run
```

`--dry-run` は、書き込まずに見つかった曲を並べます。よければ、書き出し先を付けて作ります。

```bash
uv run --with pykakasi python make_songs.py --artist "あいみょん" --out songs/あいみょん
```

- 初めて動かすと、チャンネルの動画の一覧（題名と ID、1.7 万本）を yt-dlp で取ります。2〜3 分かかります。一覧は `channel_videos.tsv` に覚えておき、次からはそれを使います（`--refresh` で取り直す。git には入れない）
- 曲の長さも yt-dlp で調べます（動画の情報だけ。ダウンロードはしません）
- 読みは pykakasi で自動で付けます。英語の曲名はそのまま、漢字の読みを誤ることがあります（例: 「月を見ていた」→「がつをみていた」）。誤りは `{"曲名": "よみ"}` の JSON に書いて `--readings` で渡します。読みは並べる順にだけ使います
- `--artist` は何度でも書けます（複数のアーティストを 1 つの一覧に）。「A × B」のような共作も拾うときは `--contains`
- 使わない動画: 生コーラス版・立体音響版・ショート動画。ガイドメロあり・なしのどちらかがない曲も入れません（出力に「入れない」と出ます）

用意するもの: [uv](https://docs.astral.sh/uv/)（`brew install uv`）と [yt-dlp](https://github.com/yt-dlp/yt-dlp)（`brew install yt-dlp`）。

## 注意

- 歌っちゃ王の利用条件（[../利用条件.md](../利用条件.md)）は、どの曲でも同じです。配信の説明欄に、流した動画の URL を書きます
- 楽曲の著作権（作詞・作曲）は、曲ごとの権利者のものです
