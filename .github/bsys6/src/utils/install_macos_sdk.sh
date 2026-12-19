#!/usr/bin/env bash
# SPDX-License-Identifier: MPL-2.0
# Fetch and unpack macOS SDK for cross-compilation
set -eu

source $BSYS6/source.sh

# 冪等ガード: 展開済みなら触らない(unpack-sdk.py は symlink 衝突で死ぬ)。
# 途中死の食い残しは消してやり直す。
if [ -f "$MOZBUILD/MacOSX27.2.sdk/SDKSettings.plist" ]; then
  echo "-> macOS SDK already present, skipping"
  return 0 2>/dev/null || exit 0
fi
rm -rf "$MOZBUILD/MacOSX27.2.sdk"

echo "-> Fetching macOS SDK"
SDK_PKG="$(mktemp)"
curl -fsSL --retry 5 --retry-delay 20 --retry-all-errors -o "$SDK_PKG" \
  "https://swcdn.apple.com/content/downloads/53/49/142-50405-A_WOBLDDXP4W/wk3d2yw94ir1jieuddcu9b9tffxrb09bq8/CLTools_macOSNMOS_SDK.pkg"
$SOURCE/mach python --virtualenv build \
  $SOURCE/taskcluster/scripts/misc/unpack-sdk.py \
  "file://$SDK_PKG" \
  "b070a3381fc960addbd3043e3871acf42be5373f34ead26f4f2b0e440707248a7da963a7b734e226d491f6feb8dea68ad090de514e090b05c888e427eb0d1e5f" \
  "Library/Developer/CommandLineTools/SDKs/MacOSX27.2.sdk" \
  "$MOZBUILD/MacOSX27.2.sdk"
rm -f "$SDK_PKG"
