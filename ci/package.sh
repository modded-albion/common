#!/usr/bin/env bash
# Make the release files of a mod: NAME-VERSION.zip with the DLL in it, and SHA256SUMS for the zip.
# The DLL is also copied to OUT_DIR, so the workflow can attest the DLL and the zip.
#
# Usage: ci/package.sh DLL NAME VERSION OUT_DIR
#
# The zip has the time of the last commit, so two builds of one commit make the same zip.
set -euo pipefail

dll=${1:?Usage: package.sh DLL NAME VERSION OUT_DIR}
name=${2:?}
version=${3:?}
out=${4:?}

[[ -f $dll ]] || {
  echo "::error::$dll does not exist" >&2
  exit 1
}
mkdir -p "$out"
out=$(cd "$out" && pwd)
epoch=${SOURCE_DATE_EPOCH:-$(git log -1 --format=%ct)}

stage=$(mktemp -d)
trap 'rm -rf "$stage"' EXIT
cp "$dll" "$stage/"
touch -d "@$epoch" "$stage/$(basename "$dll")"
zip_name=$name-$version.zip
rm -f "$out/$zip_name"
(cd "$stage" && TZ=UTC zip -X -q "$out/$zip_name" "$(basename "$dll")")
cp "$dll" "$out/"
(cd "$out" && sha256sum -- "$zip_name" >SHA256SUMS)
cat "$out/SHA256SUMS"
