#!/usr/bin/env bash
# SPDX-License-Identifier: MPL-2.0
# Mozilla が同じ release で取った PGO profile を、引数の path に置く。
# linux-aarch64 は、Mozilla も x86_64 で取った profile で焼いている。
# Mozilla の CI が公開している物を取る。build で読むだけで、repo にも産物にも入れない。
set -eu
set -o pipefail

source $BSYS6/exports/target.sh
source $BSYS6/exports/version.sh

out="$1"

case "$TARGET-$ARCH" in
linux-*) job=linux64-profile ;;
macos-x86_64) job=macosx64-profile ;;
macos-aarch64) job=macosx64-aarch64-profile ;;
*)
  echo "Error: the upstream PGO profile is not wired up for $TARGET-$ARCH" >&2
  exit 1
  ;;
esac

version="$(cat "$SOURCEDIR/browser/config/version.txt")"
tag="FIREFOX_${version//./_}_RELEASE"
rev="$(git ls-remote https://github.com/mozilla-firefox/firefox "refs/tags/$tag" "refs/tags/$tag^{}" | tail -n1 | cut -f1)"
if [ -z "$rev" ]; then
  echo "Error: no upstream tag $tag, so there is no profile to match this tree" >&2
  exit 1
fi

url="https://firefox-ci-tc.services.mozilla.com/api/index/v1/task/gecko.v2.mozilla-release.revision.$rev.firefox.$job/artifacts/public/build/profdata.tar.xz"
echo "-> PGO profile: $job, $tag ($rev)" >&2

work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
curl -fsSL --retry 5 --retry-all-errors --connect-timeout 20 "$url" -o "$work/profdata.tar.xz"
tar -xJf "$work/profdata.tar.xz" -C "$work" merged.profdata

# clang の major が Mozilla と違うと、読めても関数が合わず、効き目だけが黙って減る。
theirs="$("$MOZBUILD/clang/bin/clang" -dumpversion | cut -d. -f1)"
ours="$(llvm-profdata --version | sed -n 's/.*LLVM version \([0-9]*\).*/\1/p')"
if [ "$theirs" != "$ours" ]; then
  echo "::warning::PGO: Mozilla は clang $theirs、こちらは $ours。prepare.sh の LLVM_VERSION と mozconfig の CC/CXX を揃える" >&2
fi

# static 関数の名前には Mozilla の checkout の path が付いている。こちらの path に替えないと合わない。
# 読めない版の profile なら、ここで止まる(build を始める前に分かる)。
llvm-profdata merge -text "$work/merged.profdata" -o "$work/profile.txt"
sed -i "s#/builds/worker/checkouts/gecko/#$SOURCEDIR/#g" "$work/profile.txt"
mkdir -p "$(dirname "$out")"
llvm-profdata merge "$work/profile.txt" -o "$out"
llvm-profdata show "$out" >&2
