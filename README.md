# gObsDevKitForVTuber

VTuber 配信のための **OBS 開発キット**です。**完成品を配るものではありません。** Claude Code や Codex などの AI と一緒に、**自分で OBS の配信環境を作る**ための、手引きと小さな部品を置いています。

作者（GridJapan）が、Mac で VTuber 配信（歌枠）の環境を作ったときの記録から、他の人にも使える部分だけを取り出しました。

![OBS を中心にした配線図](docs/配線図.png)

## このリポジトリでやること

- 「作る順番」と「できたの判定」を示す（[docs/手引き.md](docs/手引き.md)）
- AI に渡す作業ルールの雛形を渡す（[kit/AGENTS_OBS雛形.md](kit/AGENTS_OBS雛形.md)）。配信中に OBS を落とした、など、実際に踏んだ穴だけを書いている
- 動作を確かめた小さな部品を置く（[kit/](kit/)）
- OBS のセットアップ、音の設計、トラブル事例を、全部書く（下の「文書の一覧」）

## いまの範囲と、これから

| 対象 | 状態 |
| --- | --- |
| 共通（OBS・音・背景・アプリの音） | 手引き・セットアップ・音の設計・トラブル事例と、部品 2 つ（下表）。作者の Mac（Apple シリコン・macOS 27.2・OBS 33.0.1）で確認 |
| 歌っちゃ王（YouTube のカラオケ音源）対応 | **いまここを進めている。** 手がかりを [歌っちゃ王/README.md](歌っちゃ王/README.md) に書いていく |
| JOYSOUND（JOYSOUND for STREAMER）対応 | 後日。[JOYSOUND/README.md](JOYSOUND/README.md)（予定の置き場） |

## 文書の一覧

| 文書 | 中身 |
| --- | --- |
| [docs/手引き.md](docs/手引き.md) | 作る順番（6 段階）と、「できた」の判定 |
| [docs/OBSのセットアップ.md](docs/OBSのセットアップ.md) | OBS のインストール、許可、WebSocket、映像・出力の設定値、YouTube への配信設定、プラグイン、点検 |
| [docs/音の設計.md](docs/音の設計.md) | マイク・伴奏・耳返し・配信の音の流れ、遅れの測り方、決めごと、壊れたときの調べ方 |
| [docs/トラブル事例.md](docs/トラブル事例.md) | 実際に起きたこと、原因、直し方 |
| [docs/OBSに背景を出す.md](docs/OBSに背景を出す.md) | 背景（HTML）を OBS に出すスクリプトの使い方 |
| [docs/アプリの音をOBSへ.md](docs/アプリの音をOBSへ.md) | 特定のアプリの音だけを OBS に渡す道具（Mac） |
| [歌っちゃ王/README.md](歌っちゃ王/README.md) | 歌っちゃ王（YouTube のカラオケ音源）対応（書き進めている） |
| [JOYSOUND/README.md](JOYSOUND/README.md) | JOYSOUND 対応（後日） |

## 部品

| 部品 | 中身 | 確かめたこと | 説明 |
| --- | --- | --- | --- |
| [kit/add_to_obs.py](kit/add_to_obs.py) | OBS に、HTML の背景（ブラウザソース）と音声入力を置く Python | OBS 33.0.1 で、背景が画面に出ることを確認 | [docs/OBSに背景を出す.md](docs/OBSに背景を出す.md) |
| [kit/app_tap.swift](kit/app_tap.swift) | 特定のアプリの音だけを、仮の入力機器として見せる Swift（macOS 14.2 以降） | ビルドが通り、`afplay` の音を拾えた | [docs/アプリの音をOBSへ.md](docs/アプリの音をOBSへ.md) |
| [kit/starry.html](kit/starry.html) | 見本の背景（星月夜。外部ファイルなし） | OBS の画面で表示を確認 | 同上 |

## 確かめていないこと

- 他の人の Mac、macOS 14.2〜15、OBS 32 以前、Windows
- 手引きの指示文で、他の人が同じ環境を作れるか
- 音声メーターが実際に振れるか（アプリの音を OBS の入力にするところまで）

## 注意

- **配信しない状態で作る。** 本番の配信で試さない
- 歌っちゃ王・JOYSOUND の音源・ロゴ・映像は、このリポジトリに入れていない。使うときは、それぞれの公式の利用条件に従う（[歌っちゃ王/README.md](歌っちゃ王/README.md)）
- ライセンスは MIT（[LICENSE](LICENSE)）。**このリポジトリの文書とコードに対するものです。** 歌っちゃ王・JOYSOUND など、第三者の音源・ロゴ・映像・規約には及びません

## 代わりに入れてほしい方へ

【要確認: 問い合わせ先・料金・対応範囲。決まったらここに書く】
