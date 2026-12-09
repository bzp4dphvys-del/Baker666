#!/bin/bash
set -euo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
mkdir -p "$root/.build"
output="$(mktemp -d "$root/.build/apps.XXXXXXXX")"
scratch="$(mktemp -d)"
trap 'rm -rf "$scratch"' EXIT

xcrun swiftc -O "$root/ChromeAccountLauncher.swift" -o "$scratch/ChromeAccountLauncher"

build_app() {
  local name="$1" directory="$2" identifier="$3" port="$4" secure="$5"
  local contents="$output/$name.app/Contents"
  local plist="$contents/Info.plist"
  mkdir -p "$contents/MacOS" "$contents/Resources"
  install -m 755 "$scratch/ChromeAccountLauncher" "$contents/MacOS/ChromeAccountLauncher"

  plutil -create xml1 "$plist"
  plutil -insert CFBundleDisplayName -string "$name" "$plist"
  plutil -insert CFBundleName -string "$name" "$plist"
  plutil -insert CFBundleExecutable -string ChromeAccountLauncher "$plist"
  plutil -insert CFBundleIdentifier -string "$identifier" "$plist"
  plutil -insert CFBundlePackageType -string APPL "$plist"
  plutil -insert CFBundleShortVersionString -string 1.0 "$plist"
  plutil -insert CFBundleVersion -string 1 "$plist"
  plutil -insert LSUIElement -bool YES "$plist"
  plutil -insert ChromeAccountDirectory -string "$directory" "$plist"
  plutil -insert ChromeAccountProxyPort -integer "$port" "$plist"
  plutil -insert ChromeSecureMode -bool "$secure" "$plist"

  if [[ "$secure" == YES ]]; then
    cp "$root"/Secure*.json "$contents/Resources/"
  fi

  codesign --sign - "$output/$name.app"
  codesign --verify --strict "$output/$name.app"
}

build_app 'Chrome 账号 1' 'Account 1' local.chromeaccounts.launcher.account1 17898 NO
build_app 'Chrome 账号 2' 'Account 2' local.chromeaccounts.launcher.account2 17899 NO
build_app 'Chrome 安全账号' 'Secure Account' local.chromeaccounts.launcher.secure 17897 YES

printf '启动器位置：%s\n' "$output"
