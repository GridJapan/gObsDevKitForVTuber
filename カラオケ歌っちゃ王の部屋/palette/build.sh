#!/bin/zsh
# 歌っちゃ王.app を作る。使い方: ./build.sh（できた app は open で起動する）
# 署名: 初期値はその Mac だけで使える仮の署名（-）。自分の証明書で署名するときは SIGN_ID="証明書の名前" ./build.sh
#   作り直すたびに仮の署名だと、macOS のマイク・録音の許可を聞き直されることがある。自分の証明書で署名すると引き継がれる
# 識別名 jp.gridjapan.earmix は GridJapan の環境のまま（変えてもよい。変えたら、マイク・録音の許可は取り直しになる）
cd "$(dirname "$0")"
APP="歌っちゃ王.app"
mkdir -p "$APP/Contents/MacOS"
swiftc -O palette.swift -o "$APP/Contents/MacOS/utachaoh_palette" || exit 1
cat > "$APP/Contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundleExecutable</key><string>utachaoh_palette</string>
<key>CFBundleIdentifier</key><string>jp.gridjapan.earmix</string>
<key>CFBundleName</key><string>歌っちゃ王</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>LSUIElement</key><true/>
<key>NSHighResolutionCapable</key><true/>
<key>NSAudioCaptureUsageDescription</key><string>OBS の伴奏を取り込み、モニタリングの音を OBS に渡すために使います。</string>
<key>NSMicrophoneUsageDescription</key><string>マイクの声に響きをかけて、イヤホンで聞けるようにするために使います。</string>
</dict></plist>
PLIST
codesign --force --sign "${SIGN_ID:--}" "$APP"
echo "$APP を作りました"
