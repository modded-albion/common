#!/usr/bin/env bash
# Get the pinned toolchain that builds the Windows DLLs on Linux: LLVM (clang-cl, lld-link), the MSVC and Windows SDK
# headers and libraries (with xwin), CMake, Ninja and vcpkg. Each download must have the SHA-256 in pins.sh.
#
# Usage: ci/setup-toolchain.sh TOOLCHAIN_DIR DOWNLOAD_DIR
#
# DOWNLOAD_DIR keeps the downloads, so a CI cache can keep it. The script checks each file again before it uses it.
# In GitHub Actions the script writes the variables to GITHUB_ENV and GITHUB_PATH. Otherwise it prints them.
set -euo pipefail

here=$(cd "$(dirname "$0")" && pwd)
# shellcheck source=pins.sh
source "$here/pins.sh"

root=${1:?Usage: setup-toolchain.sh TOOLCHAIN_DIR DOWNLOAD_DIR}
dl=${2:?Usage: setup-toolchain.sh TOOLCHAIN_DIR DOWNLOAD_DIR}
mkdir -p "$root" "$dl"
root=$(cd "$root" && pwd)
dl=$(cd "$dl" && pwd)

fail() {
  echo "::error::$*" >&2
  exit 1
}

# fetch URL SHA256 NAME: download URL to DOWNLOAD_DIR/NAME, unless a file with the correct SHA-256 is there.
fetch() {
  local url=$1 sha=$2 out=$dl/$3
  if [[ -f $out ]] && echo "$sha  $out" | sha256sum -c --status; then
    echo "Use the downloaded $3"
    return
  fi
  rm -f "$out" "$out.part"
  echo "Download $url"
  curl --proto '=https' --tlsv1.2 -sSfL --retry 3 -o "$out.part" "$url"
  echo "$sha  $out.part" | sha256sum -c --status || {
    rm -f "$out.part"
    fail "$3 does not have the pinned SHA-256 $sha"
  }
  mv "$out.part" "$out"
}

setenv() {
  if [[ -n ${GITHUB_ENV:-} ]]; then
    echo "$1=$2" >>"$GITHUB_ENV"
  else
    echo "export $1=\"$2\""
  fi
}

addpath() {
  if [[ -n ${GITHUB_PATH:-} ]]; then
    echo "$1" >>"$GITHUB_PATH"
  else
    echo "export PATH=\"$1:\$PATH\""
  fi
}

# LLVM: only the programs that the build uses, and the clang headers.
fetch "$LLVM_URL" "$LLVM_SHA256" llvm.tar.zst
llvm_top=LLVM-$LLVM_VERSION-Linux-X64
rm -rf "$root/llvm"
mkdir -p "$root/llvm"
llvm_files=()
for f in clang "clang-${LLVM_VERSION%%.*}" clang-cl lld lld-link llvm-ml llvm-ml64 llvm-ar llvm-lib llvm-rc llvm-mt; do
  llvm_files+=("$llvm_top/bin/$f")
done
tar -I "zstd -d --long=31" -xf "$dl/llvm.tar.zst" -C "$root/llvm" --strip-components=1 "${llvm_files[@]}" "$llvm_top/lib/clang"
"$root/llvm/bin/clang-cl" --version | head -1

# CMake and Ninja.
fetch "$CMAKE_URL" "$CMAKE_SHA256" cmake.tar.gz
rm -rf "$root/cmake"
mkdir -p "$root/cmake" "$root/bin"
tar -xzf "$dl/cmake.tar.gz" -C "$root/cmake" --strip-components=1
fetch "$NINJA_URL" "$NINJA_SHA256" ninja.zip
unzip -q -o "$dl/ninja.zip" ninja -d "$root/bin"
"$root/cmake/bin/cmake" --version | head -1
echo "ninja $("$root/bin/ninja" --version)"

# The MSVC and Windows SDK files. xwin reads the package manifest from its cache when the file is there, so put the
# checked file there first. xwin then checks the SHA-256 of each package that it downloads.
fetch "$XWIN_URL" "$XWIN_SHA256" xwin.tar.gz
rm -rf "$root/xwin"
mkdir -p "$root/xwin"
tar -xzf "$dl/xwin.tar.gz" -C "$root/xwin" --strip-components=1
manifest_key=$(python3 -I -c '
import json, sys
channel = json.load(open(sys.argv[1]))
item = next(i for i in channel["channelItems"] if i["id"] == "Microsoft.VisualStudio.Manifests.VisualStudio")
print(item["payloads"][0]["url"], item["payloads"][0]["sha256"])
' "$here/vs-channel.json")
read -r manifest_url manifest_name <<<"$manifest_key"
fetch "$manifest_url" "$VS_PACKAGE_MANIFEST_SHA256" vs-package-manifest.vsman
mkdir -p "$dl/xwin/dl"
cp "$dl/vs-package-manifest.vsman" "$dl/xwin/dl/pkg_manifest_$manifest_name.vsman"
rm -rf "$root/winsysroot"
"$root/xwin/xwin" --accept-license --log-level warn --cache-dir "$dl/xwin" --manifest "$here/vs-channel.json" \
  --arch x86_64 --variant desktop --crt-version "$MSVC_CRT_VERSION" --sdk-version "$WINDOWS_SDK_VERSION" \
  splat --include-debug-libs --use-winsysroot-style --preserve-ms-arch-notation --output "$root/winsysroot"
# The unpacked packages are large and xwin makes them again from the downloads.
rm -rf "$dl/xwin/unpack"
ls "$root/winsysroot/VC/Tools/MSVC" "$root/winsysroot/Windows Kits/10/Include"

# The HLSL compiler, where the Windows SDK keeps it. Only the builds that compile Direct3D shaders need it.
if [[ ${MOA_WITH_D3DCOMPILER:-0} == 1 ]]; then
  fetch "$D3DCOMPILER_CAB_URL" "$D3DCOMPILER_CAB_SHA256" d3dcompiler.cab
  bin="$root/winsysroot/Windows Kits/10/bin/$WINDOWS_SDK_VERSION.0/x64"
  mkdir -p "$bin"
  7z e -y -bso0 -o"$bin" "$dl/d3dcompiler.cab" "$D3DCOMPILER_CAB_FILE"
  mv "$bin/$D3DCOMPILER_CAB_FILE" "$bin/d3dcompiler_47.dll"
  echo "$D3DCOMPILER_SHA256  $bin/d3dcompiler_47.dll" | sha256sum -c --status ||
    fail "d3dcompiler_47.dll does not have the pinned SHA-256 $D3DCOMPILER_SHA256"
fi

# vcpkg at the pinned commit. The bootstrap script downloads the vcpkg program and checks its SHA-512.
rm -rf "$root/vcpkg"
git init -q "$root/vcpkg"
git -C "$root/vcpkg" fetch -q --depth 1 https://github.com/microsoft/vcpkg.git "$VCPKG_COMMIT"
git -C "$root/vcpkg" -c advice.detachedHead=false checkout -q FETCH_HEAD
[[ $(git -C "$root/vcpkg" rev-parse HEAD) == "$VCPKG_COMMIT" ]] || fail "vcpkg is not at $VCPKG_COMMIT"
"$root/vcpkg/bootstrap-vcpkg.sh" -disableMetrics
mkdir -p "$dl/vcpkg" "$root/vcpkg-archives"

setenv MOA_LLVM_ROOT "$root/llvm"
setenv MOA_WINSYSROOT "$root/winsysroot"
setenv VCPKG_ROOT "$root/vcpkg"
setenv VCPKG_DOWNLOADS "$dl/vcpkg"
setenv VCPKG_DEFAULT_BINARY_CACHE "$root/vcpkg-archives"
setenv VCPKG_DISABLE_METRICS 1
addpath "$root/bin"
addpath "$root/cmake/bin"
