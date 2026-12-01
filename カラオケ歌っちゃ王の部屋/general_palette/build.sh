#!/bin/zsh
# 汎用パレット.app を作る。使い方: ./build.sh（できた app は open で起動する）
cd "$(dirname "$0")"
APP="汎用パレット.app"
mkdir -p "$APP/Contents/MacOS"
swiftc -O general_palette.swift -o "$APP/Contents/MacOS/general_palette" || exit 1
cat > "$APP/Contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundleExecutable</key><string>general_palette</string>
<key>CFBundleIdentifier</key><string>jp.gridjapan.general_palette</string>
<key>CFBundleName</key><string>汎用パレット</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>LSUIElement</key><true/>
<key>NSHighResolutionCapable</key><true/>
<key>NSAudioCaptureUsageDescription</key><string>テスト録音・再生で、OBS が配信に出す音（CalDigit に出ている音）を録り、CalDigit で鳴らし直すために使います。</string>
<key>NSCameraUsageDescription</key><string>部長の顔を追うカメラを選ぶために、カメラの一覧を読みます。</string>
</dict></plist>
PLIST
codesign --force --sign "${SIGN_ID:--}" "$APP"   # 公開版: 初期値はその Mac だけで使える仮の署名（-）。自分の証明書なら SIGN_ID="名前" ./build.sh
echo "$APP を作りました"
