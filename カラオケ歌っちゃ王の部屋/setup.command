#!/bin/zsh
# カラオケ歌っちゃ王の部屋を、この Mac の OBS にセットアップする。Finder でダブルクリックしても、ターミナルで ./setup.command でも動く。
# 中身は install.py（前提の確認 → OBS の WebSocket → USB マイク → 設定ファイル → OBS に部屋を作る → パレットのビルド → 画面の確認）。
# 引数はそのまま install.py に渡す（例: ./setup.command --mic "Yeti"）。
cd "$(dirname "$0")"
if ! command -v uv >/dev/null 2>&1; then
  for p in /opt/homebrew/bin/uv /usr/local/bin/uv "$HOME/.local/bin/uv" "$HOME/.cargo/bin/uv"; do [ -x "$p" ] && export PATH="$(dirname "$p"):$PATH" && break; done
fi
if ! command -v uv >/dev/null 2>&1; then
  echo "✗ uv（Python のスクリプトを動かす道具）がありません"
  echo "  → ターミナルで  brew install uv  を実行してから、もう一度実行してください（Homebrew がなければ https://docs.astral.sh/uv/ の手順で入れる）"
  [ -t 0 ] && read -r "?Enter で閉じます"
  exit 1
fi
uv run --quiet --with obsws-python python install.py "$@"
st=$?
[ -t 0 ] && [ -z "$CLAUDECODE" ] && read -r "?Enter で閉じます"
exit $st
