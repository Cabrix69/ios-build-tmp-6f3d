#!/bin/bash
# Compila ABT Wallet e crea un IPA non firmato (da firmare con Sideloadly/AltStore).
# Richiede Xcode installato: sudo xcode-select -s /Applications/Xcode.app/Contents/Developer
set -euo pipefail

cd "$(dirname "$0")"

if ! xcodebuild -version >/dev/null 2>&1; then
  echo "Errore: xcodebuild non disponibile. Installa Xcode e lancia:"
  echo "  sudo xcode-select -s /Applications/Xcode.app/Contents/Developer"
  exit 1
fi

xcodebuild \
  -project ABTWallet.xcodeproj \
  -scheme ABTWallet \
  -configuration Release \
  -destination 'generic/platform=iOS' \
  -derivedDataPath build \
  CODE_SIGNING_ALLOWED=NO \
  CODE_SIGNING_REQUIRED=NO \
  CODE_SIGN_IDENTITY="" \
  clean build

APP_PATH="build/Build/Products/Release-iphoneos/ABTWallet1.app"

if [ ! -d "$APP_PATH" ]; then
  echo "Errore: build non trovata in $APP_PATH"
  exit 1
fi

rm -rf build/Payload ABTWallet1.ipa
mkdir -p build/Payload
cp -R "$APP_PATH" build/Payload/
(cd build && zip -qry ../ABTWallet1.ipa Payload)
rm -rf build/Payload

echo "IPA creato: $(pwd)/ABTWallet1.ipa"
